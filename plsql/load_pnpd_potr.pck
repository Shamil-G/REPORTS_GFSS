create or replace package load_pnpd_potr is

  -- Purpose : load SSWH.PNPD_POTR from LOADER.PNPD_POTR, window by PNCP_DATE
  -- Window  : reload_from comes from load_tables_status.filter (see load_pnpd_potr_register.sql),
  --           rows with pncp_date >= reload_from are replaced, older months stay untouched.
  -- Group   : WEEKLY. Pattern: LOAD_PNAP_ACT_PRT.

  PROCEDURE MAKE;

end load_pnpd_potr;
/
create or replace package body load_pnpd_potr is

  c_max_window_rows constant pls_integer := 3000000; -- protection: window is ~400 thousand rows per month

  reload_from  date;
  status       pls_integer default 0;
  cnt_rows     pls_integer default 0;
  cnt_src      pls_integer default 0;

  v_table_name varchar2(32) default 'PNPD_POTR';

  procedure log(iaction in varchar2, imsg in nvarchar2 default '')
  is
  PRAGMA AUTONOMOUS_TRANSACTION;
  begin
    insert into log_load_tables(atime, pkg, proc, object, action, info)
    values(CURRENT_TIMESTAMP, 'LOAD_PNPD_POTR', 'MAKE', v_table_name, iaction, imsg);
    commit;
  end log;

  procedure remove_window
  is
  begin
    dbms_application_info.set_module('RM WINDOW '||v_table_name, 'FROM '||to_char(reload_from, 'dd.mm.yyyy'));
    log('DELETE', 'Start, pncp_date >= '||to_char(reload_from, 'dd.mm.yyyy'));

    -- window of SSWH rows is checked before delete
    select count(*) into cnt_rows from sswh.pnpd_potr where pncp_date >= reload_from;
    if cnt_rows > c_max_window_rows then
      log('ERROR', 'Window holds '||cnt_rows||' rows, limit '||c_max_window_rows);
      raise_application_error(-20100, 'PNPD_POTR: window holds more than '||c_max_window_rows||' rows, check filter');
    end if;

    delete from sswh.pnpd_potr where pncp_date >= reload_from;
    cnt_rows := sql%rowcount;
    log('DELETE FINISH', 'Deleted '||cnt_rows||' rows (not committed until insert ends)');
  end remove_window;

  procedure insert_window
  is
  begin
    dbms_application_info.set_module('LOAD '||v_table_name, 'FROM '||to_char(reload_from, 'dd.mm.yyyy'));
    log('INSERT', 'Start');

    insert into sswh.pnpd_potr(
        part_id, pncp_date, ridt_id, rfbr_id, rfbn_id, pnsp_id, rfpw_id, rfpm_id,
        rfrc_id, sign_forceorg, all_sum, all_cnt, debt_sum, debt_cnt
    )
    select /*+ parallel(4)*/
        part_id, pncp_date, ridt_id, rfbr_id, rfbn_id, pnsp_id, rfpw_id, rfpm_id,
        rfrc_id, sign_forceorg, all_sum, all_cnt, debt_sum, debt_cnt
    from loader.pnpd_potr
    where pncp_date >= reload_from;

    cnt_rows := sql%rowcount;
    log('INSERT FINISH', 'Inserted '||cnt_rows||' rows');
  end insert_window;

  procedure make
  is
  begin
    log('START');
    load_procedurs.init(v_table_name, reload_from, status);
    if status = 0 then return; end if;

    -- source must have the window: otherwise delete would wipe data for nothing
    select count(*) into cnt_src from loader.pnpd_potr where pncp_date >= reload_from;
    if cnt_src = 0 then
      raise_application_error(-20101, 'LOADER.PNPD_POTR has no rows with pncp_date >= '||to_char(reload_from, 'dd.mm.yyyy'));
    end if;

    remove_window;
    insert_window;
    commit; -- delete and insert are one transaction: readers never see an empty window

    load_procedurs.stop(v_table_name, cnt_rows);
    load_procedurs.shrink_table(v_table_name, 'N');

    log('MAKE FINISH');

    exception when others then
      begin
        dbms_application_info.set_module(v_table_name, 'LOADING FAULT');
        load_procedurs.fault(v_table_name);
      end;
  end make;

end load_pnpd_potr;
/

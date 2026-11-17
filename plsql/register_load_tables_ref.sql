-- Register report tables in load_tables_status (REPORTS_GFSS). NOT executed, run by hand.
-- Source: LOADER stream STREAM_REF (monthly references), same group as S_KNP, S_STATE, ...
-- Check before: local table columns match LOADER.<table>; M falls back to full-row compare if no unique key.

-- 1. Rows created earlier by Register with load_type = 'X': switch to M, put into group REF.
update load_tables_status set load_type = 'M' where table_name = 'RFRG_REGION';  -- already in group REF
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 13 where table_name = 'PNDY_DAYPAY'            and group_name is null;
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 14 where table_name = 'RFDT_DOC_TYPE'           and group_name is null;
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 15 where table_name = 'RFRC_RECIPIENT_ALL'      and group_name is null;
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 16 where table_name = 'RF_CONSTANTS'            and group_name is null;
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 17 where table_name = 'SRDC_DEPENDANT_CATEGORY' and group_name is null;
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 18 where table_name = 'SRPM_PAYMENT'            and group_name is null;
-- used by reports 3115 / 603 / app_58, LOADER stream STREAM_REF
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 19 where table_name = 'RIDT_DOC_TYPE'           and group_name is null;
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 20 where table_name = 'SRMS_MAKET_STATE'        and group_name is null;
update load_tables_status set load_type = 'M', group_name = 'REF', order_num = 21 where table_name = 'SRSS_SOURCE'             and group_name is null;

-- 2. (SIFL_FILE_MAKET is NOT loaded: frozen archive, see section 3.)

-- 3. Frozen archives: not loaded (load_type = 'X'), last data date kept in info. Reports on them are commented out.
insert into load_tables_status (table_name, load_type, info)
values ('SIFL_FILE', 'X', 'Archive, not loaded. Last data in content: 2017-12-30 (appoint_date). Checked 17.11.2026');
insert into load_tables_status (table_name, load_type, info)
values ('SIAP_ACTION_PROTOCOL', 'X', 'Archive, not loaded. Last data in content: 2020-05-28 (act_date). Checked 17.11.2026');

insert into load_tables_status (table_name, load_type, info)
values ('SIFL_FILE_MAKET', 'X', 'Archive, not loaded. Last data in content: 2017-12-26 (appoint_date). Checked 17.11.2026');
insert into load_tables_status (table_name, load_type, info)
values ('SIPR_PAYER', 'X', 'Archive, not loaded (LOADER stream EXCLUDE). Last data in content: 2017-11-16. Checked 17.11.2026');
insert into load_tables_status (table_name, load_type, info)
values ('SIPR_PAYER_ARC', 'X', 'Archive, not loaded (LOADER stream EXCLUDE). Last data in content: 2017-11-16. Checked 17.11.2026');
insert into load_tables_status (table_name, load_type, info)
values ('SIPR_PAYER_MAKET', 'X', 'Archive, not loaded (LOADER stream EXCLUDE). Last data in content: 2017-11-16. Checked 17.11.2026');
insert into load_tables_status (table_name, load_type, info)
values ('SIHS_HISTORY', 'X', 'Archive, not loaded (LOADER stream EXCLUDE). Last data in content: 2017-11-01 (act_month). Checked 17.11.2026');

-- 4. PNPD_POTR: own package LOAD_PNPD_POTR (window by PNCP_DATE), group WEEKLY. Not written yet.

commit;

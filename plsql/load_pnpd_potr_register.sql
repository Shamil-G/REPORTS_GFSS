-- Register PNPD_POTR for the package LOAD_PNPD_POTR. NOT executed, run by hand.
-- Window: 3 months back from the start of the current month (filter is read by load_procedurs.init).
-- Same layout as PNAP_ACT_PRT_2 (group WEEKLY, load_type NULL = own package LOAD_<table>.MAKE).

insert into load_tables_status (table_name, group_name, order_num, load_type, freq, filter, state, info)
select 'PNPD_POTR', 'WEEKLY',
       (select nvl(max(order_num), 0) + 1 from load_tables_status where group_name = 'WEEKLY'),
       null, 'N', 'TRUNC(ADD_MONTHS(SYSDATE,-3),''MM'')', 2, null
from dual
where not exists (select 1 from load_tables_status where table_name = 'PNPD_POTR');

commit;

-- Check after first run:
--   select table_name, state, loaded_rows, last_success_date, info from load_tables_status where table_name = 'PNPD_POTR';
--   select * from log_load_tables where pkg = 'LOAD_PNPD_POTR' order by atime desc;
--   select count(*) from sswh.pnpd_potr where pncp_date >= add_months(trunc(sysdate,'mm'),-3);   -- must equal the same count in loader.pnpd_potr
-- Then regenerate the WEEKLY group (batch_upload_table.Make) so that the package is called.

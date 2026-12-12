-- ⚠⚠⚠ 仅测试环境执行，生产禁止执行 ⚠⚠⚠
-- 来源：原 08_copy_sample_data.sql（docs 治理时隔离）
-- 用途：从 wlwglpt 库导入 1000 条测试数据到 sjsj2_dev（结构一致）
-- ⚠ 非幂等：裸 INSERT … SELECT，重复执行会因主键冲突报错
-- ⚠ 不在 sjsj_config_all.sql 主执行脚本内
-- 大表迁移 1000 条测试数据（源库 wlwglpt → 自建 sjsj2_dev，结构一致）
INSERT INTO sjsj2_dev.zhxf_wlw_ycsb SELECT * FROM wlwglpt.zhxf_wlw_ycsb ORDER BY id DESC LIMIT 1000;
INSERT INTO sjsj2_dev.zhxf_wlw_ckcj SELECT * FROM wlwglpt.zhxf_wlw_ckcj ORDER BY id DESC LIMIT 1000;
INSERT INTO sjsj2_dev.zhxf_sjjr_sbysxx SELECT * FROM wlwglpt.zhxf_sjjr_sbysxx ORDER BY id DESC LIMIT 1000;
INSERT INTO sjsj2_dev.buildings SELECT * FROM wlwglpt.buildings ORDER BY id DESC LIMIT 1000;
SELECT 'zhxf_wlw_ycsb' t,COUNT(*) c FROM sjsj2_dev.zhxf_wlw_ycsb
UNION ALL SELECT 'zhxf_wlw_ckcj',COUNT(*) FROM sjsj2_dev.zhxf_wlw_ckcj
UNION ALL SELECT 'zhxf_sjjr_sbysxx',COUNT(*) FROM sjsj2_dev.zhxf_sjjr_sbysxx
UNION ALL SELECT 'buildings',COUNT(*) FROM sjsj2_dev.buildings;

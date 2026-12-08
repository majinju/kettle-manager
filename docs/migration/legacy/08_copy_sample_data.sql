-- 大表迁移 1000 条测试数据（源库 wlwglpt → 自建 sjsj2_dev，结构一致）
INSERT INTO sjsj2_dev.zhxf_wlw_ycsb SELECT * FROM wlwglpt.zhxf_wlw_ycsb ORDER BY id DESC LIMIT 1000;
INSERT INTO sjsj2_dev.zhxf_wlw_ckcj SELECT * FROM wlwglpt.zhxf_wlw_ckcj ORDER BY id DESC LIMIT 1000;
INSERT INTO sjsj2_dev.zhxf_sjjr_sbysxx SELECT * FROM wlwglpt.zhxf_sjjr_sbysxx ORDER BY id DESC LIMIT 1000;
INSERT INTO sjsj2_dev.buildings SELECT * FROM wlwglpt.buildings ORDER BY id DESC LIMIT 1000;
SELECT 'zhxf_wlw_ycsb' t,COUNT(*) c FROM sjsj2_dev.zhxf_wlw_ycsb
UNION ALL SELECT 'zhxf_wlw_ckcj',COUNT(*) FROM sjsj2_dev.zhxf_wlw_ckcj
UNION ALL SELECT 'zhxf_sjjr_sbysxx',COUNT(*) FROM sjsj2_dev.zhxf_sjjr_sbysxx
UNION ALL SELECT 'buildings',COUNT(*) FROM sjsj2_dev.buildings;

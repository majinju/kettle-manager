-- $switch 后端写死用 SYS_COMMON_LJPD 字典翻译，加 true/false 项让状态列显示勾选
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'SYS_COMMON_LJPD','true','✓',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_LJPD' AND dm='true');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'SYS_COMMON_LJPD','false','',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_LJPD' AND dm='false');

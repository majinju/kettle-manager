-- 修复：恢复 SYS_COMMON_LJPD 的 true/false 字典项（删掉后导致 dictCache 某类别为空，jcxx 报 zc is null）
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'SYS_COMMON_LJPD','true','是',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_LJPD' AND dm='true');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'SYS_COMMON_LJPD','false','否',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_LJPD' AND dm='false');

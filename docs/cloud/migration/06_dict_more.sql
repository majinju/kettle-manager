INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','2','停用',30,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='2');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','3','离线',40,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='3');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','4','故障',50,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='4');
SELECT zddm,zdmc,kjlx,zdzdlb FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm LIKE 'WLWGL%') AND kjlx='$select';

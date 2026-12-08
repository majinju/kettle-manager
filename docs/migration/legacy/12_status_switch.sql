-- 状态字段显示为勾选：字典项改成 true/false，并配置开关值
DELETE FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm IN ('1','0');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','true','是',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='true');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','false','否',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='false');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$switch',zdzdlb='WLWGL_ZT',
  kzxx=JSON_SET(COALESCE(kzxx,'{}'),'$.kjkz',JSON_OBJECT('openValue','true','closeValue','false'))
WHERE zddm='zt' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

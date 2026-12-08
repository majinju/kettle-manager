-- 注册字典类别
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_ZT','物联网-网关状态',NULL,99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_ZT');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_YWLX','物联网-业务类型',NULL,99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_YWLX');
-- 字典项
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','1','是',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','0','否',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='0');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_YWLX','sb','上报',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_YWLX' AND dm='sb');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_YWLX','fk','反控',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_YWLX' AND dm='fk');
-- 字段绑定字典类别
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdzdlb='WLWGL_ZT' WHERE zddm='zt' AND sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdzdlb='WLWGL_YWLX' WHERE zddm='lx' AND sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH');
-- 无字典的下拉改文本框，避免查询报错
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$input' WHERE kjlx='$select' AND zdzdlb IS NULL AND sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm LIKE 'WLWGL%');

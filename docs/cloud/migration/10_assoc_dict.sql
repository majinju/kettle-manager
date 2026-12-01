-- 关联字段显示名称：用 SQL 字典把 ID 翻译成名称
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_XQ','物联网-小区',"select id dm,xqmc mc,1 px from sjsj2_dev.zhxf_xtgl_xqgl",99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_XQ');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_CZFS','物联网-控制/解析方式',"select id dm,czmc mc,1 px from sjsj2_dev.zhxf_xtgl_zczjxh",99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_CZFS');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_USER','物联网-用户',"select id dm,yhxm mc,1 px from sjsj2_dev.sys_qx_yhxx",99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_USER');

-- 绑定字段到字典
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_XQ' WHERE zddm='xqId' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_CZFS' WHERE zddm IN ('kongzhiId','jiexiId') AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_USER' WHERE zddm='createdById' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

-- 控制弹窗对象需要 authCode 对应的权限记录（findSjdx 按 qx.dm=authCode 且 qx.sjdx=t.id 查对象）
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,sjdx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_KZ','网关控制弹窗',id,'03','01','04','120','sjsj','1',
       (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ'),
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL'
AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_KZ');

INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT r.js,q.id,NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL')) r
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm='WLWGL_KZ'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

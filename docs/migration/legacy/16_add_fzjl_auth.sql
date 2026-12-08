-- 补 fzjl(复制) 按钮权限并授权：之前缺该权限导致复制按钮被 tHasAuth 过滤
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_WGGL_fzjl','复制',id,'03','01','04','95','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL' AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL_fzjl');

INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT DISTINCT r.js, q.id, NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM sjsj2_dev.sys_qx_jsqxgl r JOIN sjsj2_dev.sys_qx_qxxx parent ON r.qx=parent.id AND parent.dm='WLWGL_WGGL'
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm='WLWGL_WGGL_fzjl'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

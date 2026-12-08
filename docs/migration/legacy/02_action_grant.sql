-- 给所有物联网新菜单授权（两个管理员角色）
INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT r.js, q.id, NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL')) r
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm IN ('WLWGL_WLW','WLWGL_XTGL','WLWGL_SJJR','WLWGL_WGGL_synGateway','WLWGL_WGGL_control','WLWGL_WGGL_collect','WLWGL_CJCJ_collect')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

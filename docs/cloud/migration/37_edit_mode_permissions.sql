-- 修复"编辑模式"点击后不出现"取消编辑"按钮：
-- 根因：默认配置 sjdx.jcxx1 的 plclLeft 含 bjms/qxbj，但本对象只建了 WLWGL_WGGL_bjms 权限，
-- 缺 WLWGL_WGGL_qxbj（和保存用的 plbc），hqqxlb 的 tHasAuth 把 qxbj 过滤掉。
SET @pid = (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_WGGL');
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_qxbj', '取消编辑', @pid, '03','01','04',175,'sjsj','1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT 1 AS n) t
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_WGGL_qxbj');

INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_plbc', '批量保存', @pid, '03','01','04',290,'sjsj','1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT 1 AS n) t
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_WGGL_plbc');

INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT r.js, q.id, NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL')) r
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm IN ('WLWGL_WGGL_qxbj','WLWGL_WGGL_plbc')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

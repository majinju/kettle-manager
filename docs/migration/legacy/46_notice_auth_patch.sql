-- 46: 【兜底模板，默认不执行】通知对象鉴权补丁
-- 背景：PC Home.getXtxx 与移动定制首页通知报文均不带 authCode，线上实测 code=200。
-- sys 用户的 qxMap 中「无 SYS_PTGL_XTXX、有 QTQX_XTXX」，因此绝不能把 dxdm 当 authCode 传。
-- 只有当某个环境调用 SYS_PTGL_XTXX 的 select 明确返回 403 时，才执行下面两步：
--   1) 前端 net 层 getNoticeList() 已实现 403 自动补 sys.authCode='QTQX_XTXX' 重试（无需改代码）；
--   2) 若该环境连 QTQX_XTXX 也未授权，用下面的模板补授权后重启 sjsj-cloud 清缓存。

-- -- 步骤 1：确认 QTQX_XTXX 权限存在（通常已存在）
-- SELECT id, dm, mc FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'QTQX_XTXX';

-- -- 步骤 2：给已有 QTQX_XTXX 的角色补授权（幂等）
-- INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js, qx, bz, kzxx, px, yxx, cjsj, gxsj, cjrxm, cjrdm, cjrdwmc, cjrdwdm)
-- SELECT r.js, q.id, NULL, '{}', 9999, '1',
--        DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
--        '系统管理员', 'BC5D77315CA84C6C807988E3CD17E70D', '临时机构', '141B1AFC7E634176BDA7DB7F491A9004'
--   FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl
--          WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL')) r
--   JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm = 'QTQX_XTXX'
--  WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j
--                     WHERE j.js = r.js AND j.qx = q.id);

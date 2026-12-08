-- 45: 「型号按键」补全增删改查：5 个子权限 + 同角色授权 + 工具栏/行内按钮配置
-- 根因：43 号脚本建了菜单 WLWGL_XHAJ，但 qxMap 中缺
--       WLWGL_XHAJ_select / _dxjcxx / _insert / _update / _delete，
--       MySelectGrid.hqqxlb() 的 tHasAuth() 把按钮全部过滤掉了。
-- 目标库：sjsj2_dev；幂等；mc 列必须写纯 JSON 并与 kzxx 同步。

SET @pid = (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_XHAJ' LIMIT 1);

-- 中文字面量统一用 UTF-8 十六进制字面量生成，避免 SQL 文件经 scp/mysql 客户端时被当 latin1 二次编码。
SET @mc_query  = CONVERT(0xE69FA5E8AFA2 USING utf8mb4);                 -- 查询
SET @mc_detail = CONVERT(0xE8AFA6E68385 USING utf8mb4);                 -- 详情
SET @mc_insert = CONVERT(0xE696B0E5A29E USING utf8mb4);                 -- 新增
SET @mc_edit   = CONVERT(0xE7BC96E8BE91 USING utf8mb4);                 -- 编辑
SET @mc_delete = CONVERT(0xE588A0E999A4 USING utf8mb4);                 -- 删除
SET @mc_copy   = CONVERT(0xE5A48DE588B6 USING utf8mb4);                 -- 复制
SET @creator   = CONVERT(0xE7B3BBE7BB9FE7AEA1E79086E59198 USING utf8mb4); -- 系统管理员
SET @org       = CONVERT(0xE4B8B4E697B6E69CBAE69E84 USING utf8mb4);     -- 临时机构

-- 1) 5 个子权限（WHERE NOT EXISTS 幂等）
INSERT INTO sjsj2_dev.sys_qx_qxxx
 (id, dm, mc, fqx, lx, dkfs, dzlx, px, ssyy, yxx, cjsj, gxsj, cjrxm, cjrdm, cjrdwmc, cjrdwdm)
SELECT REPLACE(UUID(), '-', ''), p.dm, p.mc, @pid, '03', '01', '04', p.px, 'sjsj', '1',
       DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
       @creator, 'BC5D77315CA84C6C807988E3CD17E70D', @org, '141B1AFC7E634176BDA7DB7F491A9004'
  FROM (SELECT 'WLWGL_XHAJ_select' AS dm, @mc_query AS mc, 110 AS px
        UNION ALL SELECT 'WLWGL_XHAJ_dxjcxx', @mc_detail, 120
        UNION ALL SELECT 'WLWGL_XHAJ_insert',  @mc_insert, 130
        UNION ALL SELECT 'WLWGL_XHAJ_update',  @mc_edit, 140
        UNION ALL SELECT 'WLWGL_XHAJ_delete',  @mc_delete, 150) p
 WHERE @pid IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx q WHERE q.dm = p.dm);

-- 编码修复：历史执行若写成 latin1 二次编码，这里按码点重建（幂等）
UPDATE sjsj2_dev.sys_qx_qxxx
   SET mc = CASE dm WHEN 'WLWGL_XHAJ_select' THEN @mc_query
                    WHEN 'WLWGL_XHAJ_dxjcxx' THEN @mc_detail
                    WHEN 'WLWGL_XHAJ_insert' THEN @mc_insert
                    WHEN 'WLWGL_XHAJ_update' THEN @mc_edit
                    WHEN 'WLWGL_XHAJ_delete' THEN @mc_delete END
 WHERE dm IN ('WLWGL_XHAJ_select','WLWGL_XHAJ_dxjcxx','WLWGL_XHAJ_insert',
              'WLWGL_XHAJ_update','WLWGL_XHAJ_delete');

-- 2) 授权：与菜单 WLWGL_XHAJ 的现有角色完全一致
INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js, qx, bz, kzxx, px, yxx, cjsj, gxsj, cjrxm, cjrdm, cjrdwmc, cjrdwdm)
SELECT r.js, q.id, NULL, '{}', 9999, '1',
       DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
       '系统管理员', 'BC5D77315CA84C6C807988E3CD17E70D', '临时机构', '141B1AFC7E634176BDA7DB7F491A9004'
  FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl
         WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_XHAJ')) r
  JOIN sjsj2_dev.sys_qx_qxxx q
    ON q.dm IN ('WLWGL_XHAJ_select', 'WLWGL_XHAJ_dxjcxx', 'WLWGL_XHAJ_insert',
                'WLWGL_XHAJ_update', 'WLWGL_XHAJ_delete')
 WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j
                    WHERE j.js = r.js AND j.qx = q.id);

-- 3) 工具栏“新增”按钮：对象 kzxx 幂等补 qxpz.plclLeft.insert
--    用 JSON_MERGE_PATCH 深度合并，保留既有 sys.fields / cllxkz.select.zscxxsl。
UPDATE sjsj2_dev.sys_sjgl_sjdx
   SET kzxx = JSON_MERGE_PATCH(COALESCE(kzxx, '{}'),
                JSON_OBJECT('cllxkz', JSON_OBJECT('select', JSON_OBJECT('qxpz',
                  JSON_OBJECT('plclLeft', JSON_OBJECT('insert',
                    JSON_OBJECT('type', 'primary', 'content', @mc_insert,
                      'buttonOptions', JSON_OBJECT('clfs', 'tcck', 'sfxyxzjl', FALSE)))))))),
       gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
 WHERE dxdm = 'WLWGL_XHAJ';

-- 4) 行内“编辑/删除/详情”按钮：写在 SYS_SJGL_APPCONFIG，dm=<对象DXDM>.kzxx
--    整段 JSON 用 UTF-8 十六进制字面量给出，彻底规避 scp/mysql 客户端字符集导致的二次编码。
--    原文：{"fields":{"myLbcz":{"px":1,"kzxxObj":{"kjkz":{"fixed":"right","zdans":4,"width":"200px",
--    "btns":{"update":{...编辑...},"delete":{...删除...},"dxjcxx":{...详情...},"fzjl":{...复制...}}}}}}}
SET @xhaj_btn = CONVERT(0x7B226669656C6473223A7B226D794C62637A223A7B227078223A312C226B7A78784F626A223A7B226B6A6B7A223A7B226669786564223A227269676874222C227A64616E73223A342C227769647468223A223230307078222C2262746E73223A7B22757064617465223A7B227078223A31302C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E7BC96E8BE91222C22627574746F6E4F7074696F6E73223A7B22636C6673223A227463636B222C22626A7178223A747275652C2264786A637878223A7B22737973223A7B22636C6C78223A22757064617465227D2C22736A6478223A7B226478646D223A22574C57474C5F5848414A227D7D7D7D2C2264656C657465223A7B227078223A32302C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E588A0E999A4222C22627574746F6E4F7074696F6E73223A7B22636C6673223A2268747171222C22687471717473223A747275652C22626A7178223A747275657D7D2C2264786A637878223A7B227078223A33302C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E8AFA6E68385222C22627574746F6E4F7074696F6E73223A7B22636C6673223A227463636B222C2264786A637878223A7B22737973223A7B22636C6C78223A2264786A637878227D2C22736A6478223A7B226478646D223A22574C57474C5F5848414A227D7D7D7D2C22667A6A6C223A7B227078223A393939392C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E5A48DE588B6222C22627574746F6E4F7074696F6E73223A7B22636C6673223A2268747171222C22687471717473223A747275652C22626A7178223A747275652C22706172616D73223A7B22737973223A7B227A78637A223A22706C636C227D7D7D7D7D7D7D7D7D7D USING utf8mb4);
INSERT INTO sjsj2_dev.sys_sjgl_dzd
 (id, dm, px, zdlb, mc, ms, jp, qp, bzzd, cjsj, gxsj, sjly, upnode, yxx, cjrxm, cjrdm, cjrdwmc, cjrdwdm, kzxx, sjdj)
SELECT REPLACE(UUID(), '-', ''), 'WLWGL_XHAJ.kzxx', 99999, 'SYS_SJGL_APPCONFIG', @xhaj_btn,
       '', '', '', NULL, DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
       NULL, NULL, '1', @creator, 'BC5D77315CA84C6C807988E3CD17E70D', @org, '141B1AFC7E634176BDA7DB7F491A9004',
       @xhaj_btn, 3
 WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_dzd
                    WHERE zdlb = 'SYS_SJGL_APPCONFIG' AND dm = 'WLWGL_XHAJ.kzxx');
-- Conf.getVal 读 mc 字段，必须保持纯 JSON；历史记录一并修复（幂等）
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc = @xhaj_btn, kzxx = @xhaj_btn
 WHERE zdlb = 'SYS_SJGL_APPCONFIG' AND dm = 'WLWGL_XHAJ.kzxx';

-- 5) 校验输出
SELECT dm, mc FROM sjsj2_dev.sys_qx_qxxx
 WHERE dm LIKE 'WLWGL_XHAJ\_%' ORDER BY px;
SELECT q.dm AS role, COUNT(*) AS child_permissions
  FROM sjsj2_dev.sys_qx_jsqxgl j
  JOIN sjsj2_dev.sys_qx_qxxx q ON q.id = j.qx
 WHERE q.dm LIKE 'WLWGL_XHAJ\_%' GROUP BY q.dm;

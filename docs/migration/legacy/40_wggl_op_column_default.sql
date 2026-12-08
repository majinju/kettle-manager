-- 网关管理操作列：恢复本系统默认排序（由字段配置 px 决定，默认排最后），并加宽以完整显示行内按钮。
-- 背景：此前把 myLbcz.px 设为 1、前端又强制把操作列移到首列，导致与系统默认顺序不一致。
-- 本脚本只保留默认行为，不指定固定首列；保留 fixed:right（默认跟随末尾）。

UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc = JSON_SET(
        JSON_REMOVE(mc, '$.fields.myLbcz.px'),
        '$.fields.myLbcz.kzxxObj.kjkz.width', 300,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 260
    ),
    kzxx = JSON_SET(
        JSON_REMOVE(kzxx, '$.fields.myLbcz.px'),
        '$.fields.myLbcz.kzxxObj.kjkz.width', 300,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 260
    )
WHERE zdlb = 'SYS_SJGL_APPCONFIG'
  AND dm = 'WLWGL_WGGL.kzxx';

-- 网关管理操作列：按 vxe 原生能力在字段扩展信息(kzxx.kzxxObj.kjkz)里配置 right 固定，
-- 让操作列浮动固定在表格最后，宽度跟随内容。前端 initTableColumn 通过
-- assignDeep(fi, f.kzxxObj.kjkz) 合并该配置，无需写死在组件里。
-- 同时把宽度适当加宽，保证行内按钮信息完整展示。
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc = JSON_SET(mc,
        '$.fields.myLbcz.kzxxObj.kjkz.fixed', 'right',
        '$.fields.myLbcz.kzxxObj.kjkz.width', 320,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 280),
    kzxx = JSON_SET(kzxx,
        '$.fields.myLbcz.kzxxObj.kjkz.fixed', 'right',
        '$.fields.myLbcz.kzxxObj.kjkz.width', 320,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 280)
WHERE zdlb = 'SYS_SJGL_APPCONFIG'
  AND dm = 'WLWGL_WGGL.kzxx';

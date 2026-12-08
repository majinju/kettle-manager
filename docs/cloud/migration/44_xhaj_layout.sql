-- 44: 「型号按键」页面布局字段元数据（列宽 / 占行 / 查询折叠 / 表单多选下拉）
-- 目标库：sjsj2_dev；无新增接口、不改业务表结构、不改通用组件。
-- 覆盖优先级：cllxkz[cllx].kjkz > 字段公共 kzxx.kjkz > zdkd > 语义默认。
-- 本脚本幂等，可重复执行。

-- 说明：本环境 MySQL 8.0.43 的 JSON_SET 无法一次性创建多级不存在的父节点
--       （JSON_SET('{}','$.kjkz.width','200px') 返回 '{}'），因此统一用
--       JSON_MERGE_PATCH 做深度合并：既有键保留，仅覆盖指定键。

-- 1) 控制器 kzq：表格列宽 200px，查询区占 8 栅格
UPDATE sjsj2_dev.sys_sjgl_sjzd
   SET kzxx = JSON_MERGE_PATCH(COALESCE(kzxx, '{}'),
                JSON_OBJECT('kjkz', JSON_OBJECT('width', '200px', 'span', 8))),
       gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
 WHERE sjdx = 'XHAJDX000000000000000000000001' AND zddm = 'kzq';

-- 2) 支持按键 ajs：
--    表格列宽 220px、查询/表单占整行；
--    kjkz.folding=true 让查询区默认收起（不依赖 formItems 序号，避免 zscxxsl 口径差异）；
--    表单新增/编辑用多选下拉 MyDownListMultiple，查询区仍保留字典 checkbox。
UPDATE sjsj2_dev.sys_sjgl_sjzd
   SET kzxx = JSON_MERGE_PATCH(COALESCE(kzxx, '{}'),
                JSON_OBJECT(
                  'kjkz', JSON_OBJECT('width', '220px', 'span', 24, 'folding', TRUE),
                  'cllxkz', JSON_OBJECT(
                    'insert', JSON_OBJECT('span', 24, 'kjkz', JSON_OBJECT('itemRender',
                      JSON_OBJECT('name', 'MyDownListMultiple', 'props',
                        JSON_OBJECT('zdlb', 'WLWGL_AJZL', 'multiple', TRUE)))),
                    'update', JSON_OBJECT('span', 24, 'kjkz', JSON_OBJECT('itemRender',
                      JSON_OBJECT('name', 'MyDownListMultiple', 'props',
                        JSON_OBJECT('zdlb', 'WLWGL_AJZL', 'multiple', TRUE))))
                  )
                )),
       gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
 WHERE sjdx = 'XHAJDX000000000000000000000001' AND zddm = 'ajs';

-- 3) 备注 bz：列宽 180px，超长由 vxe 默认 tooltip 展示全文
UPDATE sjsj2_dev.sys_sjgl_sjzd
   SET kzxx = JSON_MERGE_PATCH(COALESCE(kzxx, '{}'),
                JSON_OBJECT('kjkz', JSON_OBJECT('width', '180px'))),
       gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
 WHERE sjdx = 'XHAJDX000000000000000000000001' AND zddm = 'bz';

-- 4) 对象级：查询区最多显示 5 项，与字段级 folding 双保险
UPDATE sjsj2_dev.sys_sjgl_sjdx
   SET kzxx = JSON_MERGE_PATCH(COALESCE(kzxx, '{}'),
                JSON_OBJECT('cllxkz', JSON_OBJECT('select', JSON_OBJECT('zscxxsl', 5)))),
       gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
 WHERE dxdm = 'WLWGL_XHAJ';

-- 5) 校验：三条字段配置 + 一个对象配置均应存在
SELECT zddm, JSON_EXTRACT(kzxx, '$.kjkz.width') AS width,
       JSON_EXTRACT(kzxx, '$.kjkz.folding') AS folding
  FROM sjsj2_dev.sys_sjgl_sjzd
 WHERE sjdx = 'XHAJDX000000000000000000000001' AND zddm IN ('kzq', 'ajs', 'bz');

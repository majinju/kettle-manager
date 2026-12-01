-- 用传上报：把关联网关表的冗余列显示出来（参考系统 belongsTo 带出的字段）
-- 34_ycsb_assoc.sql 已回填数据并插入字段配置，但已存在字段的 lbzs 仍为 0，导致列表不显示。
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET lbzs = '1',
    px = CASE zddm
      WHEN 'wgbh' THEN 105
      WHEN 'jtwz' THEN 110
      WHEN 'azld' THEN 115
      WHEN 'azlc' THEN 120
      WHEN 'xqId' THEN 125
    END,
    zdkd = CASE zddm
      WHEN 'wgbh' THEN 160
      WHEN 'jtwz' THEN 160
      WHEN 'azld' THEN 100
      WHEN 'azlc' THEN 100
      WHEN 'xqId' THEN 140
    END,
    bjzs = 1
WHERE sjdx = (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm = 'WLWGL_YCSB')
  AND zddm IN ('jtwz', 'azld', 'azlc', 'xqId', 'wgbh');

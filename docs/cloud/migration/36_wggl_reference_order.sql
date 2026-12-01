-- 网关管理列顺序对齐参考系统（来源：f:/workspace/nb-cli/v2-wggl-full.json 的 TableColumnModel.sortIndex）
-- 参考顺序：wgbh, sbxh, zt, jtwz, azld, xq, ssdw, bz, sbydz, can_btl, btl_485_1,
--          createdAt, updatedAt, kongzhi, jiexi, createdBy, azlc（创建/修改时间在中间靠后，不是最前）
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET px = CASE zddm
  WHEN 'myLbxz'      THEN 1
  WHEN 'myLbxh'      THEN 2
  WHEN 'wgbh'        THEN 10
  WHEN 'sbxh'        THEN 20
  WHEN 'zt'          THEN 30
  WHEN 'jtwz'        THEN 40
  WHEN 'azld'        THEN 50
  WHEN 'xqId'        THEN 60
  WHEN 'ssdwId'      THEN 70
  WHEN 'bz'          THEN 80
  WHEN 'sbydz'       THEN 90
  WHEN 'canBtl'      THEN 100
  WHEN 'btl_485_1'   THEN 110
  WHEN 'createdAt'   THEN 120
  WHEN 'updatedAt'   THEN 130
  WHEN 'kongzhiId'   THEN 140
  WHEN 'jiexiId'     THEN 150
  WHEN 'createdById' THEN 160
  WHEN 'azlc'        THEN 170
  WHEN 'myLbcz'      THEN 5000
END,
bjzs = 1
WHERE sjdx = (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm = 'WLWGL_WGGL')
  AND zddm IN ('myLbxz','myLbxh','wgbh','sbxh','zt','jtwz','azld','xqId','ssdwId','bz',
               'sbydz','canBtl','btl_485_1','createdAt','updatedAt','kongzhiId','jiexiId',
               'createdById','azlc','myLbcz');

-- 网关管理列表列顺序按参考系统 trimdata.cn:2002 当前页面重新对齐
-- 来源：2026-12-03 浏览器实测（操作列含勾选框与行内按钮，首列；参考页无「序号」列）
-- 注意：36_wggl_reference_order.sql 把 myLbcz 放到 5000 导致操作列跑到末列，本脚本覆盖之。

UPDATE sjsj2_dev.sys_sjgl_sjzd
SET px = CASE zddm
  WHEN 'myLbcz'      THEN 1
  WHEN 'wgbh'        THEN 10
  WHEN 'zt'          THEN 20
  WHEN 'jtwz'        THEN 30
  WHEN 'xqId'        THEN 40
  WHEN 'kongzhiId'   THEN 50
  WHEN 'jiexiId'     THEN 60
  WHEN 'ssdwId'      THEN 70
  WHEN 'bz'          THEN 80
  WHEN 'sbydz'       THEN 90
  WHEN 'sbxh'        THEN 100
  WHEN 'btl_485_1'   THEN 110
  WHEN 'canBtl'      THEN 120
  WHEN 'createdAt'   THEN 130
  WHEN 'updatedAt'   THEN 140
  WHEN 'createdById' THEN 150
  WHEN 'azld'        THEN 160
  WHEN 'azlc'        THEN 170
END
WHERE sjdx = (SELECT id FROM (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') t)
  AND zddm IN ('myLbcz','wgbh','zt','jtwz','xqId','kongzhiId','jiexiId','ssdwId',
               'bz','sbydz','sbxh','btl_485_1','canBtl','createdAt','updatedAt',
               'createdById','azld','azlc');

-- 参考系统没有独立「序号」列，隐藏虚拟字段
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET lbzs = '0'
WHERE sjdx = (SELECT id FROM (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') t)
  AND zddm = 'myLbxh';

-- 用传上报列对齐参考系统 blueprint-ycsb.json 的字段组与字段顺序
-- 参考字段组：基本信息 wgsb(网关设备)/wgsb_sbydz(网关源地址)/fssj(发送时间)/xxms(消息描述)/mingling(命令)/zjh(主机号)
--             数据信息 bjdz(部件地址)/sjcd(数据长度)/dataUnitIdentifier(数据单元类型)/dataUnitIdentifierDesc(应用数据单元)/sbsj(上报数据)
-- 本系统用冗余列 wgbh 表示关联网关设备号，关联带出的 jtwz/azld/azlc/xqId 不再作为独立列显示
UPDATE sjsj2_dev.sys_sjgl_sjzd SET lbzs='0'
WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB')
  AND zddm IN ('jtwz','azld','azlc','xqId');

UPDATE sjsj2_dev.sys_sjgl_sjzd
SET px = CASE zddm
  WHEN 'myLbxh' THEN 2
  WHEN 'wgbh' THEN 10
  WHEN 'sbydz' THEN 20
  WHEN 'fssj' THEN 30
  WHEN 'xxms' THEN 40
  WHEN 'mingling' THEN 50
  WHEN 'zjh' THEN 60
  WHEN 'bjdz' THEN 70
  WHEN 'sjcd' THEN 80
  WHEN 'dataUnitIdentifier' THEN 90
  WHEN 'dataUnitIdentifierDesc' THEN 100
  WHEN 'sbsj' THEN 110
  WHEN 'myLbcz' THEN 5000
END,
lbzs = CASE WHEN zddm IN ('wgbh','sbydz','fssj','xxms','mingling','zjh','bjdz','sjcd','dataUnitIdentifier','dataUnitIdentifierDesc','sbsj') THEN '1' ELSE lbzs END,
bjzs = 1
WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB')
  AND zddm IN ('myLbxh','wgbh','sbydz','fssj','xxms','mingling','zjh','bjdz','sjcd','dataUnitIdentifier','dataUnitIdentifierDesc','sbsj','myLbcz');

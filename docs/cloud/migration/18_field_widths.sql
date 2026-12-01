-- 字段宽度按参考系统实测列宽 + 开发规范（字段名称不换行，默认100）设置
-- 规则：zdkd<10000 列表按配置宽度；1**** 列表宽度自动（2-3位=新增编辑span，4-5位=查询span）

-- ===== 网关管理 WLWGL_WGGL：参考系统实测列宽 =====
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=120 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='wgbh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=50  WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='zt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=150 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='jtwz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=150 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='xqId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=100 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm IN ('kongzhiId','jiexiId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=120 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm IN ('ssdwId','sbydz');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=150 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm IN ('bz','btl_485_1','canBtl','createdAt','updatedAt','createdById','azlc');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=100 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='sbxh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=80  WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='azld';

-- ===== 用传上报 WLWGL_YCSB：参考系统实测列宽 =====
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=150 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm IN ('fssj','createdAt','dataUnitIdentifierDesc');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=200 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='xxms';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=60  WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='zjh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=80  WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='bjdz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=120 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='wgsbSbydz';

-- ===== 其他5页：按开发规范默认100（字段名长的120-150，短的固定70-80）=====
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=100 WHERE zdkd=80 AND sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm LIKE 'WLWGL%');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=70  WHERE sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm LIKE 'WLWGL%') AND zddm IN ('zt','yxx');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=150 WHERE sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm LIKE 'WLWGL%') AND zddm IN ('bz','xxms','dz','dzdz') AND zdkd<150;

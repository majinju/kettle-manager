-- 用传上报：通过 wgsb_sbydz 关联网关表补齐列表关联列（参考系统 belongsTo 带出）
ALTER TABLE sjsj2_dev.zhxf_wlw_ycsb
  ADD COLUMN jtwz VARCHAR(255) COMMENT '具体位置',
  ADD COLUMN azld VARCHAR(255) COMMENT '安装楼栋',
  ADD COLUMN azlc VARCHAR(255) COMMENT '安装楼层',
  ADD COLUMN xq_id BIGINT COMMENT '小区',
  ADD COLUMN wgbh VARCHAR(255) COMMENT '网关编号';

UPDATE sjsj2_dev.zhxf_wlw_ycsb y
LEFT JOIN sjsj2_dev.zhxf_wlw_wggl g ON g.sbydz=y.wgsb_sbydz
SET y.jtwz=g.jtwz, y.azld=g.azld, y.azlc=g.azlc, y.xq_id=g.xq_id, y.wgbh=g.wgbh;

-- 补字段配置（用传对象）
INSERT INTO sjsj2_dev.sys_sjgl_sjzd (id,sjdx,zddm,zdmc,zdlx,zdkd,px,cxzs,xzzs,bjzs,yxbj,yxx,kjlx,zdzdlb,cjsj,gxsj)
SELECT REPLACE(UUID(),'-',''),(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB'),'jtwz','具体位置','varchar',160,150,1,1,1,'1','1','$input',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='jtwz');
INSERT INTO sjsj2_dev.sys_sjgl_sjzd (id,sjdx,zddm,zdmc,zdlx,zdkd,px,cxzs,xzzs,bjzs,yxbj,yxx,kjlx,zdzdlb,cjsj,gxsj)
SELECT REPLACE(UUID(),'-',''),(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB'),'azld','安装楼栋','varchar',100,160,0,1,1,'1','1','$input',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='azld');
INSERT INTO sjsj2_dev.sys_sjgl_sjzd (id,sjdx,zddm,zdmc,zdlx,zdkd,px,cxzs,xzzs,bjzs,yxbj,yxx,kjlx,zdzdlb,cjsj,gxsj)
SELECT REPLACE(UUID(),'-',''),(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB'),'azlc','安装楼层','varchar',100,170,0,1,1,'1','1','$input',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='azlc');
INSERT INTO sjsj2_dev.sys_sjgl_sjzd (id,sjdx,zddm,zdmc,zdlx,zdkd,px,cxzs,xzzs,bjzs,yxbj,yxx,kjlx,zdzdlb,cjsj,gxsj)
SELECT REPLACE(UUID(),'-',''),(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB'),'xqId','小区','bigint',140,180,1,1,1,'1','1','$select','WLWGL_XQ',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='xqId');
INSERT INTO sjsj2_dev.sys_sjgl_sjzd (id,sjdx,zddm,zdmc,zdlx,zdkd,px,cxzs,xzzs,bjzs,yxbj,yxx,kjlx,zdzdlb,cjsj,gxsj)
SELECT REPLACE(UUID(),'-',''),(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB'),'wgbh','网关编号','varchar',160,190,0,1,1,'1','1','$input',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='wgbh');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET bjzs=1 WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='wgsbSbydz';

-- 网关字段控件类型对齐参考系统 wggl-fields.json
-- bz: 参考 textarea；xgtp: 参考 Upload.Attachment（附件）
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET kjlx='$textarea', zdkd=200
WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='bz';

-- xgtp 附件字段（表列已存在则仅补字段配置，不存在则加列）
SET @col=(SELECT COUNT(*) FROM information_schema.COLUMNS WHERE TABLE_SCHEMA='sjsj2_dev' AND TABLE_NAME='zhxf_wlw_wggl' AND COLUMN_NAME='xgtp');
SET @sql=IF(@col=0,'ALTER TABLE sjsj2_dev.zhxf_wlw_wggl ADD COLUMN xgtp TEXT','SELECT 1');
PREPARE st FROM @sql; EXECUTE st; DEALLOCATE PREPARE st;

INSERT INTO sjsj2_dev.sys_sjgl_sjzd (zddm,zdmc,px,kjlx,zdkd,bjzs,sjdx,zdlx,zdcd)
SELECT 'xgtp','图片附件',175,'MyFile',200,'1','WLWGL_WGGL','VARCHAR2',1024
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_sjzd WHERE sjdx='WLWGL_WGGL' AND zddm='xgtp');

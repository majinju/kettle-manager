-- 网关管理字段顺序/控件按 V2 截图重排
-- 注意：查询字段与列表列共用 px 排序，无法独立配置
-- 列表列顺序：网关编号→状态→具体位置→小区→控制方式→解析方式→所属单位→备注→设备源地址→设备型号→485-1波特率→can1波特率→创建日期→最后修改日期→创建人→安装楼栋→安装楼层
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=10 WHERE zddm='wgbh' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=20,kjlx='$switch' WHERE zddm='zt' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=30 WHERE zddm='jtwz' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=40 WHERE zddm='xqId' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=50 WHERE zddm='kongzhiId' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=60 WHERE zddm='jiexiId' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=70 WHERE zddm='ssdwId' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=80 WHERE zddm='bz' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=90 WHERE zddm='sbydz' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=100 WHERE zddm='sbxh' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=110 WHERE zddm='btl_485_1' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=120 WHERE zddm='canBtl' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=130,zdmc='创建日期' WHERE zddm='createdAt' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=140,zdmc='最后修改日期' WHERE zddm='updatedAt' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=150 WHERE zddm='createdById' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=160 WHERE zddm='azld' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=170 WHERE zddm='azlc' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

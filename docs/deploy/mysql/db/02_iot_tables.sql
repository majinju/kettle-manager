-- ============================================================================
-- zhxf_iot_tables.sql —— 物联网管理业务表（master 功能，源库 wlwglpt 结构 + 配置增量最终态）
-- 表名统一为下划线（代码/配置用 zhxf_wlw_wggl 等），created_by_id/updated_by_id 用 varchar(64)
-- 来源：2026-12-11 从 25 宿主 mysql(3306) wlwglpt 库 mysqldump --no-data 导出，连字符表名改下划线，
--       并合并 sjsj_config_all.sql 段 2 的 ALTER 增量（ycsb 加 5 列、wggl 加 xgtp、dw 手写 CREATE）。
-- 建表在 mysql 容器 docker-entrypoint-initdb.d 自动执行，库跟随 MYSQL_DATABASE（无库限定）。
-- ============================================================================

CREATE TABLE IF NOT EXISTS `zhxf_wlw_wggl` (
  `created_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) DEFAULT NULL,
  `id` bigint NOT NULL AUTO_INCREMENT,
  `created_by_id` varchar(64) DEFAULT NULL,
  `updated_by_id` varchar(64) DEFAULT NULL,
  `wgbh` varchar(255) DEFAULT NULL COMMENT '网关编号',
  `bz` text,
  `sbxh` varchar(255) DEFAULT NULL,
  `zt` tinyint(1) DEFAULT NULL,
  `jtwz` varchar(255) DEFAULT NULL COMMENT '具体位置',
  `azld` varchar(255) DEFAULT NULL COMMENT '安装楼栋',
  `azlc` bigint DEFAULT NULL COMMENT '安装楼层',
  `xq_id` bigint DEFAULT NULL COMMENT '小区',
  `can_btl` bigint DEFAULT NULL,
  `btl_485_1` bigint DEFAULT NULL,
  `sbydz` varchar(255) DEFAULT NULL,
  `jiexi_id` bigint DEFAULT NULL,
  `kongzhi_id` bigint DEFAULT NULL,
  `zl` varchar(255) DEFAULT NULL,
  `zlzjh` bigint DEFAULT NULL,
  `zlsbh` bigint DEFAULT NULL,
  `zlhlh` bigint DEFAULT NULL,
  `ssdw_id` bigint DEFAULT NULL,
  `dtpzcs` text,
  `bjlx` bigint DEFAULT NULL,
  `zlbjdz` varchar(255) DEFAULT NULL,
  `kzfs` varchar(255) DEFAULT '1',
  `ajzl_id` bigint DEFAULT NULL,
  `xgtp` text COMMENT '关联图片（配置脚本增量）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `sbydz` (`sbydz`),
  KEY `idx_wggl_created_by_id` (`created_by_id`),
  KEY `idx_wggl_updated_by_id` (`updated_by_id`),
  KEY `idx_wggl_xq_id` (`xq_id`),
  KEY `idx_wggl_jiexi_id` (`jiexi_id`),
  KEY `idx_wggl_kongzhi_id` (`kongzhi_id`),
  KEY `idx_wggl_ssdw_id` (`ssdw_id`),
  KEY `idx_wggl_ajzl_id` (`ajzl_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='网关管理';

CREATE TABLE IF NOT EXISTS `zhxf_xtgl_xqgl` (
  `created_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) DEFAULT NULL,
  `id` bigint NOT NULL AUTO_INCREMENT,
  `created_by_id` varchar(64) DEFAULT NULL,
  `updated_by_id` varchar(64) DEFAULT NULL,
  `xqmc` varchar(255) DEFAULT NULL COMMENT '小区名称',
  `lxr` varchar(255) DEFAULT NULL,
  `lxdh` varchar(255) DEFAULT NULL,
  `pinpai` varchar(255) DEFAULT NULL,
  `xinghao` varchar(255) DEFAULT NULL,
  `sl` bigint DEFAULT NULL,
  `ljzs` bigint DEFAULT NULL,
  `crt` varchar(255) DEFAULT NULL,
  `can` tinyint(1) DEFAULT NULL,
  `weizhi` point DEFAULT NULL,
  `quhua` varchar(255) DEFAULT NULL,
  `bz` text,
  `loudong` varchar(255) DEFAULT NULL,
  `louceng` bigint DEFAULT NULL,
  `ssdw_id` bigint DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_xqgl_created_by_id` (`created_by_id`),
  KEY `idx_xqgl_updated_by_id` (`updated_by_id`),
  KEY `idx_xqgl_ssdw_id` (`ssdw_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='小区管理';

CREATE TABLE IF NOT EXISTS `zhxf_sjjr_sbysxx` (
  `created_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) DEFAULT NULL,
  `id` bigint NOT NULL AUTO_INCREMENT,
  `device_no` varchar(255) DEFAULT NULL,
  `product_model` varchar(255) DEFAULT NULL,
  `installation_area` varchar(255) DEFAULT NULL,
  `specific_location` text,
  `source_address` varchar(255) DEFAULT NULL,
  `building_no` varchar(255) DEFAULT NULL,
  `floor` varchar(255) DEFAULT NULL,
  `data` text,
  `merged_name` varchar(255) DEFAULT NULL,
  `chengtou_access` varchar(255) DEFAULT NULL,
  `zongdui_access` varchar(255) DEFAULT NULL,
  `zongdui_project_no` varchar(255) DEFAULT NULL,
  `zongdui_project_name` varchar(255) DEFAULT NULL,
  `date` datetime(3) DEFAULT NULL,
  `details_address` text,
  `lat` varchar(255) DEFAULT NULL,
  `lon` varchar(255) DEFAULT NULL,
  `work_order_name` varchar(255) DEFAULT NULL,
  `product_id` varchar(255) DEFAULT NULL,
  `product_name` varchar(255) DEFAULT NULL,
  `created_by_id` varchar(64) DEFAULT NULL,
  `updated_by_id` varchar(64) DEFAULT NULL,
  `building_id` varchar(255) DEFAULT NULL,
  `building` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_device_no` (`device_no`),
  KEY `idx_sbysxx_created_by_id` (`created_by_id`),
  KEY `idx_sbysxx_updated_by_id` (`updated_by_id`),
  KEY `idx_sbysxx_building_id` (`building_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='设备原始信息';

CREATE TABLE IF NOT EXISTS `zhxf_wlw_ckcj` (
  `created_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) DEFAULT NULL,
  `id` bigint NOT NULL AUTO_INCREMENT,
  `created_by_id` varchar(64) DEFAULT NULL,
  `updated_by_id` varchar(64) DEFAULT NULL,
  `xiaoqu` varchar(255) DEFAULT NULL,
  `zjxh` varchar(255) DEFAULT NULL,
  `cksj` varchar(255) DEFAULT NULL,
  `port` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='数据采集';

CREATE TABLE IF NOT EXISTS `zhxf_wlw_ycsb` (
  `created_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) DEFAULT NULL,
  `id` bigint NOT NULL AUTO_INCREMENT,
  `created_by_id` varchar(64) DEFAULT NULL,
  `updated_by_id` varchar(64) DEFAULT NULL,
  `sbsj` json DEFAULT NULL,
  `sjcd` double DEFAULT NULL,
  `mingling` varchar(255) DEFAULT NULL,
  `data_unit_identifier` double DEFAULT NULL,
  `wgsb_sbydz` varchar(255) DEFAULT NULL,
  `xxms` varchar(255) DEFAULT NULL,
  `bjdz` varchar(255) DEFAULT NULL,
  `data_unit_identifier_desc` varchar(255) DEFAULT NULL,
  `fssj` datetime(3) DEFAULT NULL,
  `zjh` varchar(255) DEFAULT NULL,
  `jtwz` varchar(255) DEFAULT NULL COMMENT '具体位置',
  `azld` varchar(255) DEFAULT NULL COMMENT '安装楼栋',
  `azlc` varchar(255) DEFAULT NULL COMMENT '安装楼层',
  `xq_id` bigint DEFAULT NULL COMMENT '小区',
  `wgbh` varchar(255) DEFAULT NULL COMMENT '网关编号',
  PRIMARY KEY (`id`),
  KEY `idx_ycsb_created_by_id` (`created_by_id`),
  KEY `idx_ycsb_updated_by_id` (`updated_by_id`),
  KEY `idx_ycsb_wgsb_sbydz` (`wgsb_sbydz`),
  KEY `idx_ycsb_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用传上报';

CREATE TABLE IF NOT EXISTS `zhxf_xtgl_zczjxh` (
  `created_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) DEFAULT NULL,
  `id` bigint NOT NULL AUTO_INCREMENT,
  `created_by_id` varchar(64) DEFAULT NULL,
  `updated_by_id` varchar(64) DEFAULT NULL,
  `bz` text,
  `lx` varchar(255) DEFAULT NULL,
  `czdm` varchar(255) DEFAULT NULL,
  `czmc` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_zczjxh_created_by_id` (`created_by_id`),
  KEY `idx_zczjxh_updated_by_id` (`updated_by_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='支持型号/控制器';

CREATE TABLE IF NOT EXISTS `zhxf_xtgl_dw` (
  `id` bigint PRIMARY KEY,
  `title` varchar(255) COMMENT '单位名称',
  `parent_id` bigint COMMENT '父单位',
  `is_leaf` tinyint(1) DEFAULT 1,
  `px` int DEFAULT 0,
  `yxx` char(1) DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='单位信息';


-- ===== WLWGL 业务对象元数据（sys_sjgl_sjdx，供 03_sys_config.sql 字段配置依赖）=====
-- WLWGL 业务对象元数据（源：25 宿主 sjsj2_dev.sys_sjgl_sjdx，列顺序与 01_schema_base.sql 同源）
-- 注意：INSERT ... VALUES 全省略列名，依赖表结构列顺序；仅在 01 导入后使用。
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_XQGL','小区管理',100,NULL,NULL,'02','table','default','sjsj2_zs','zhxf_xtgl_xqgl','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1',NULL,NULL,NULL,'20261201010904','20261201010904','06','1','{\r\n  \"sys\":{\r\n    \"fields\": {\r\n      \"cjrdm\": {\r\n        \"zdms\": \"创建人代码\",\r\n        \"zddm\": \"cjrdm\"\r\n      },\r\n      \"cjrxm\": {\r\n        \"zdms\": \"创建人名称\",\r\n        \"zddm\": \"cjrxm\"\r\n      },\r\n      \"cjrdwdm\": {\r\n        \"zdms\": \"创建人单位代码\",\r\n        \"zddm\": \"cjrdwdm\"\r\n      },\r\n      \"cjrdwmc\": {\r\n        \"zdms\": \"创建人单位名称\",\r\n        \"zddm\": \"cjrdwmc\"\r\n      }\r\n    }\r\n  }\r\n}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','XQGL','XIAOQUGUANLI','0416C8F801AF4ACEA4B90C29A4DC0352');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_KZ','物联网-网关控制弹窗',999,NULL,NULL,'02','table','default','sjsj2_zs','zhxf_wlw_wggl','id','id','gxsj',NULL,NULL,NULL,'yxx','1','1','1','1','1','cn.benma666.sjsj.wlwgl.WgglLjq',NULL,NULL,'20261201125232','20261201125232','06','1','{\r\n  \"sys\":{\r\n    \"fields\": {\r\n      \"cjrdm\": {\r\n        \"zdms\": \"创建人代码\",\r\n        \"zddm\": \"cjrdm\"\r\n      },\r\n      \"cjrxm\": {\r\n        \"zdms\": \"创建人名称\",\r\n        \"zddm\": \"cjrxm\"\r\n      },\r\n      \"cjrdwdm\": {\r\n        \"zdms\": \"创建人单位代码\",\r\n        \"zddm\": \"cjrdwdm\"\r\n      },\r\n      \"cjrdwmc\": {\r\n        \"zdms\": \"创建人单位名称\",\r\n        \"zddm\": \"cjrdwmc\"\r\n      }\r\n    }\r\n  }\r\n}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','KZ','WANGGUANKONGZHI','04bb859eed4311f1afad0242ac1d0004');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_WGGL','网关管理',100,NULL,NULL,'02','table','default','sjsj2_zs','zhxf_wlw_wggl','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1','cn.benma666.sjsj.wlwgl.WgglLjq',NULL,NULL,'20261201010803','20261201010803','06','1','{\"sys\": {\"fields\": {\"cjrdm\": {\"zddm\": \"cjrdm\", \"zdms\": \"创建人代码\"}, \"cjrxm\": {\"zddm\": \"cjrxm\", \"zdms\": \"创建人名称\"}, \"cjrdwdm\": {\"zddm\": \"cjrdwdm\", \"zdms\": \"创建人单位代码\"}, \"cjrdwmc\": {\"zddm\": \"cjrdwmc\", \"zdms\": \"创建人单位名称\"}}}}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','WGGL','WANGGUANGUANLI','7A2CCA547ADE496AAD29A15B8BFF0CC0');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_CJCJ','数据采集',100,NULL,NULL,'02','table','default','sjsj2_zs','zhxf_wlw_ckcj','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1','cn.benma666.sjsj.wlwgl.WgglLjq',NULL,NULL,'20261201010904','20261201010904','06','1','{\"sys\": {\"fields\": {\"cjrdm\": {\"zddm\": \"cjrdm\", \"zdms\": \"创建人代码\"}, \"cjrxm\": {\"zddm\": \"cjrxm\", \"zdms\": \"创建人名称\"}, \"cjrdwdm\": {\"zddm\": \"cjrdwdm\", \"zdms\": \"创建人单位代码\"}, \"cjrdwmc\": {\"zddm\": \"cjrdwmc\", \"zdms\": \"创建人单位名称\"}}}}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','SJCJ','SHUJUCAIJI','7C6E05A5E63A4F7D8346CD57862B6BB7');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_SBYSXX','设备原始信息',100,NULL,NULL,'02','table','default','sjsj2_zs','zhxf_sjjr_sbysxx','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1',NULL,NULL,NULL,'20261201010904','20261201010904','06','1','{\r\n  \"sys\":{\r\n    \"fields\": {\r\n      \"cjrdm\": {\r\n        \"zdms\": \"创建人代码\",\r\n        \"zddm\": \"cjrdm\"\r\n      },\r\n      \"cjrxm\": {\r\n        \"zdms\": \"创建人名称\",\r\n        \"zddm\": \"cjrxm\"\r\n      },\r\n      \"cjrdwdm\": {\r\n        \"zdms\": \"创建人单位代码\",\r\n        \"zddm\": \"cjrdwdm\"\r\n      },\r\n      \"cjrdwmc\": {\r\n        \"zdms\": \"创建人单位名称\",\r\n        \"zddm\": \"cjrdwmc\"\r\n      }\r\n    }\r\n  }\r\n}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','SBYSXX','SHEBEIYUANSHIXINXI','9DBC38F60477402E8CDD3156BDB0D66A');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_ZCZXH','支持型号',100,NULL,NULL,'02','table','default','sjsj2_zs','zhxf_xtgl_zczjxh','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1',NULL,NULL,NULL,'20261201010904','20261201010904','06','1','{\r\n  \"sys\":{\r\n    \"fields\": {\r\n      \"cjrdm\": {\r\n        \"zdms\": \"创建人代码\",\r\n        \"zddm\": \"cjrdm\"\r\n      },\r\n      \"cjrxm\": {\r\n        \"zdms\": \"创建人名称\",\r\n        \"zddm\": \"cjrxm\"\r\n      },\r\n      \"cjrdwdm\": {\r\n        \"zdms\": \"创建人单位代码\",\r\n        \"zddm\": \"cjrdwdm\"\r\n      },\r\n      \"cjrdwmc\": {\r\n        \"zdms\": \"创建人单位名称\",\r\n        \"zddm\": \"cjrdwmc\"\r\n      }\r\n    }\r\n  }\r\n}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','ZCXH','ZHICHIXINGHAO','C9D7C43977584602A289FD2F3ADA3DAE');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_BUILDINGS','总队建筑',100,NULL,NULL,'02','table','default','sjsj2_zs','buildings','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1',NULL,NULL,NULL,'20261201010905','20261201010905','06','1','{\r\n  \"sys\":{\r\n    \"fields\": {\r\n      \"cjrdm\": {\r\n        \"zdms\": \"创建人代码\",\r\n        \"zddm\": \"cjrdm\"\r\n      },\r\n      \"cjrxm\": {\r\n        \"zdms\": \"创建人名称\",\r\n        \"zddm\": \"cjrxm\"\r\n      },\r\n      \"cjrdwdm\": {\r\n        \"zdms\": \"创建人单位代码\",\r\n        \"zddm\": \"cjrdwdm\"\r\n      },\r\n      \"cjrdwmc\": {\r\n        \"zdms\": \"创建人单位名称\",\r\n        \"zddm\": \"cjrdwmc\"\r\n      }\r\n    }\r\n  }\r\n}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','ZDJZ','ZONGDUIJIANZHU','DEDC22FF2A05434686AADF4315B45880');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_YCSB','用传上报',100,NULL,NULL,'02','table','default','sjsj2_zs','zhxf_wlw_ycsb','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1',NULL,NULL,NULL,'20261201010903','20261201010903','06','1','{\r\n  \"sys\":{\r\n    \"fields\": {\r\n      \"cjrdm\": {\r\n        \"zdms\": \"创建人代码\",\r\n        \"zddm\": \"cjrdm\"\r\n      },\r\n      \"cjrxm\": {\r\n        \"zdms\": \"创建人名称\",\r\n        \"zddm\": \"cjrxm\"\r\n      },\r\n      \"cjrdwdm\": {\r\n        \"zdms\": \"创建人单位代码\",\r\n        \"zddm\": \"cjrdwdm\"\r\n      },\r\n      \"cjrdwmc\": {\r\n        \"zdms\": \"创建人单位名称\",\r\n        \"zddm\": \"cjrdwmc\"\r\n      }\r\n    }\r\n  }\r\n}','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','YCSB','YONGCHUANSHANGBAO','F404995AEFE2412BBB0AC33D7543B14C');
INSERT IGNORE INTO `sys_sjgl_sjdx` VALUES ('WLWGL_XHAJ','型号按键',110,NULL,NULL,'02','table','default','sjsj2_zs','wlwgl_xhaj','id',NULL,'gxsj',NULL,NULL,NULL,'yxx','1','id','1','1','1',NULL,NULL,NULL,'20261205170042','20261207201606','06','1','{\"sys\": {\"fields\": {\"cjrdm\": {\"zddm\": \"cjrdm\", \"zdms\": \"创建人代码\"}, \"cjrxm\": {\"zddm\": \"cjrxm\", \"zdms\": \"创建人名称\"}, \"cjrdwdm\": {\"zddm\": \"cjrdwdm\", \"zdms\": \"创建人单位代码\"}, \"cjrdwmc\": {\"zddm\": \"cjrdwmc\", \"zdms\": \"创建人单位名称\"}}}, \"cllxkz\": {\"select\": {\"qxpz\": {\"plclLeft\": {\"insert\": {\"type\": \"primary\", \"content\": \"新增\", \"buttonOptions\": {\"clfs\": \"tcck\", \"sfxyxzjl\": false}}}}, \"zscxxsl\": 5}}}',NULL,NULL,NULL,NULL,'XHAJ','XINGHAOANJIAN','XHAJDX000000000000000000000001');

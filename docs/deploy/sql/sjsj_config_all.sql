-- ============================================================================
-- sjsj_config_all.sql  —— 数据大师 UI 整改系统配置总执行脚本（唯一执行入口）
-- ============================================================================
-- 用途：一次性落地 2026-12-03 ~ 12-08 UI 整改期间全部【仍有效】的系统配置变更
--       （数据对象/字段/按钮/字典/菜单/权限），由原 48 个迁移 SQL 合并而来。
--       每个有效脚本只出现一次；15 个"已被覆盖"的中间态脚本不进入本脚本。
-- 目标库：sjsj2_dev   后端统一入口：/sjsj-ht/default（无新增接口）
--
-- ★★★ 幂等守卫 / 执行约定（务必先读）★★★
-- 1. 本脚本【仅设计执行一次】。重复执行前必须先备份 6 张核心配置表，或将库
--    重置到执行前状态；否则段 2 的 DDL（ADD COLUMN）与段 4 的裸 INSERT 会报错
--    或产生重复菜单/权限数据。
-- 2. 6 张核心表（执行前后各做一次行数/关键字段快照比对）：
--      sys_sjgl_sjdx / sys_sjgl_sjzd / sys_sjgl_dzd / sys_sjgl_tyzd /
--      sys_qx_qxxx   / sys_qx_jsqxgl
-- 3. 建议用客户端【单语句逐条执行】或按段执行，不要整份一次性提交。
-- 4. 段 11（通知兜底）默认整段注释，仅当某环境 select SYS_PTGL_XTXX 返回 403
--    时才手工放开；切勿随其它段一起放开。
-- 5. 测试数据不在此脚本内，见同目录 sample_data_TESTONLY.sql（仅测试环境）。
-- 6. 配置变更后需重启 sjsj-cloud 清后端缓存；前端字典缓存需新浏览器上下文验证。
-- 7. 原始 48 个 SQL 已于 2026-12-11 删除（内容与本脚本重复），历史版本可由
--    git log --all --diff-filter=D -- docs/cloud/migration/ 回溯，无需在版本库保留副本。
-- ============================================================================

-- ============ 段 0：幂等守卫与执行前置（来源：全局约定）============
-- 本段为纯说明性守卫，无 DML。执行前请人工确认已备份 6 张核心配置表。
-- 生产环境建议先在测试库全量执行并做页面烟测后，再到生产执行。

-- ============ 段 1：环境校验 SELECT（来源：新增）============
SELECT DATABASE() AS current_db, VERSION() AS mysql_version;
SELECT 'sys_sjgl_sjdx' AS tbl, COUNT(*) AS n FROM sjsj2_dev.sys_sjgl_sjdx
UNION ALL SELECT 'sys_sjgl_sjzd', COUNT(*) FROM sjsj2_dev.sys_sjgl_sjzd
UNION ALL SELECT 'sys_sjgl_dzd', COUNT(*) FROM sjsj2_dev.sys_sjgl_dzd
UNION ALL SELECT 'sys_sjgl_tyzd', COUNT(*) FROM sjsj2_dev.sys_sjgl_tyzd
UNION ALL SELECT 'sys_qx_qxxx', COUNT(*) FROM sjsj2_dev.sys_qx_qxxx
UNION ALL SELECT 'sys_qx_jsqxgl', COUNT(*) FROM sjsj2_dev.sys_qx_jsqxgl;

-- ============ 段 2：DDL 与表结构（来源：28_fix_creator / 33_full_align / 34_ycsb_assoc）============
-- [来源 28_fix_creator.sql] 业务表 created_by_id 改 varchar(64)
-- created_by_id/updated_by_id 原按原库int迁移，存不下本系统GUID用户ID；改varchar(64)后填真实sys用户ID
ALTER TABLE sjsj2_dev.zhxf_wlw_wggl MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_wlw_ycsb MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_wlw_ckcj MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_sjjr_sbysxx MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_xtgl_xqgl MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;
ALTER TABLE sjsj2_dev.zhxf_xtgl_zczjxh MODIFY created_by_id varchar(64) NULL, MODIFY updated_by_id varchar(64) NULL;

UPDATE sjsj2_dev.zhxf_wlw_wggl SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
UPDATE sjsj2_dev.zhxf_wlw_ycsb SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
UPDATE sjsj2_dev.zhxf_wlw_ckcj SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
UPDATE sjsj2_dev.zhxf_sjjr_sbysxx SET created_by_id='BC5D77315CA84C6C807988E3CD17E70D' WHERE created_by_id='1';
DELETE FROM sjsj2_dev.sys_qx_yhxx WHERE id='1' AND yhdm='1' AND yhxm='Super Admin';
SELECT created_by_id,COUNT(*) FROM sjsj2_dev.zhxf_wlw_wggl GROUP BY created_by_id;

-- [来源 33_full_align.sql] 单位表 + 55 按键字典 + 字段重排（列顺序/列宽最终态见段 7）
-- ========== 1. 单位表（对应参考系统 departments）==========
CREATE TABLE IF NOT EXISTS sjsj2_dev.zhxf_xtgl_dw (
  id BIGINT PRIMARY KEY,
  title VARCHAR(255) COMMENT '单位名称',
  parent_id BIGINT COMMENT '父单位',
  is_leaf TINYINT(1) DEFAULT 1,
  px INT DEFAULT 0,
  yxx CHAR(1) DEFAULT '1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='单位信息';
INSERT INTO sjsj2_dev.zhxf_xtgl_dw (id,title,parent_id,is_leaf,px) VALUES
 (354956943228928,'测试部门',NULL,1,10),
 (373532567863296,'客户单位',NULL,0,20),
 (373532645457920,'安畅',373532567863296,1,30)
ON DUPLICATE KEY UPDATE title=VALUES(title),parent_id=VALUES(parent_id);

-- 注册单位字典类别（parent 下拉）
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_SSDW','物联网-所属单位',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_SSDW');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'WLWGL_SSDW',CAST(id AS CHAR),title,NULL,px,'1'
FROM sjsj2_dev.zhxf_xtgl_dw WHERE yxx='1'
AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SSDW' AND dm=CAST(sjsj2_dev.zhxf_xtgl_dw.id AS CHAR));

-- ========== 2. 55 个按键字典 ==========
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_AJZL','物联网-按键指令',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_AJZL');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) VALUES
('WLWGL_AJZL','0','运行状态',10,'1'),('WLWGL_AJZL','1','火警',20,'1'),('WLWGL_AJZL','2','故障',30,'1'),
('WLWGL_AJZL','3','屏蔽',40,'1'),('WLWGL_AJZL','4','监管',50,'1'),('WLWGL_AJZL','5','启停',60,'1'),
('WLWGL_AJZL','6','反馈',70,'1'),('WLWGL_AJZL','7','延时',80,'1'),('WLWGL_AJZL','8','主电故障',90,'1'),
('WLWGL_AJZL','9','备电故障',100,'1'),('WLWGL_AJZL','10','总线故障',110,'1'),
('WLWGL_AJZL','11','手动状态',120,'1'),('WLWGL_AJZL','12','配置改变',130,'1'),('WLWGL_AJZL','13','复位状态',140,'1'),
('WLWGL_AJZL','14','消音状态',150,'1'),('WLWGL_AJZL','21','上',160,'1'),('WLWGL_AJZL','22','下',170,'1'),
('WLWGL_AJZL','23','确定',180,'1'),('WLWGL_AJZL','24','取消',190,'1'),('WLWGL_AJZL','25','删除(退出)',200,'1'),
('WLWGL_AJZL','26','功能菜单',210,'1'),('WLWGL_AJZL','27','*',220,'1'),('WLWGL_AJZL','28','#',230,'1'),
('WLWGL_AJZL','29','左',240,'1'),('WLWGL_AJZL','30','右',250,'1'),('WLWGL_AJZL','41','信息',260,'1'),
('WLWGL_AJZL','42','隔离',270,'1'),('WLWGL_AJZL','43','报警',280,'1'),('WLWGL_AJZL','44','故障',290,'1'),
('WLWGL_AJZL','45','报警设备关闭(声光停)',300,'1'),('WLWGL_AJZL','46','报警设备启动(声光启)',310,'1'),
('WLWGL_AJZL','47','报警延迟关闭',320,'1'),('WLWGL_AJZL','48','建筑物内有人值班',330,'1'),
('WLWGL_AJZL','49','远程报警关闭',340,'1'),('WLWGL_AJZL','50','检查',350,'1'),('WLWGL_AJZL','51','自检',360,'1'),
('WLWGL_AJZL','60','0',370,'1'),('WLWGL_AJZL','61','1',380,'1'),('WLWGL_AJZL','62','2',390,'1'),
('WLWGL_AJZL','63','3',400,'1'),('WLWGL_AJZL','64','4',410,'1'),('WLWGL_AJZL','65','5',420,'1'),
('WLWGL_AJZL','66','6',430,'1'),('WLWGL_AJZL','67','7',440,'1'),('WLWGL_AJZL','68','8',450,'1'),
('WLWGL_AJZL','69','9',460,'1'),('WLWGL_AJZL','71','F1',470,'1'),('WLWGL_AJZL','72','F2',480,'1'),
('WLWGL_AJZL','73','F3',490,'1'),('WLWGL_AJZL','74','F4',500,'1'),('WLWGL_AJZL','75','F5',510,'1'),
('WLWGL_AJZL','76','F6',520,'1'),('WLWGL_AJZL','77','F7',530,'1'),('WLWGL_AJZL','78','F8',540,'1'),
('WLWGL_AJZL','79','F9',550,'1')
ON DUPLICATE KEY UPDATE mc=VALUES(mc),px=VALUES(px);

-- ========== 3. 所属单位字段绑定字典 ==========
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_SSDW'
WHERE zddm='ssdwId' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

-- ========== 4. 列顺序按参考系统（用户给定顺序）重排 px，全部列表显示 ==========
UPDATE sjsj2_dev.sys_sjgl_sjzd SET px=CASE zddm
  WHEN 'createdAt' THEN 10 WHEN 'updatedAt' THEN 20 WHEN 'createdById' THEN 30
  WHEN 'wgbh' THEN 40 WHEN 'bz' THEN 50 WHEN 'sbxh' THEN 60 WHEN 'zt' THEN 70
  WHEN 'jtwz' THEN 80 WHEN 'azld' THEN 90 WHEN 'azlc' THEN 100 WHEN 'xqId' THEN 110
  WHEN 'canBtl' THEN 120 WHEN 'btl_485_1' THEN 130 WHEN 'sbydz' THEN 140
  WHEN 'jiexiId' THEN 150 WHEN 'kongzhiId' THEN 160 WHEN 'ssdwId' THEN 170
  ELSE px END,
  bjzs=CASE WHEN zddm IN ('createdAt','updatedAt','createdById','wgbh','bz','sbxh','zt','jtwz','azld','azlc','xqId','canBtl','btl_485_1','sbydz','jiexiId','kongzhiId','ssdwId') THEN 1 ELSE bjzs END
WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

-- ========== 5. 列宽：按参考实测，足够宽不换行 ==========
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdkd=CASE zddm
  WHEN 'createdAt' THEN 150 WHEN 'updatedAt' THEN 150 WHEN 'createdById' THEN 120
  WHEN 'wgbh' THEN 160 WHEN 'bz' THEN 200 WHEN 'sbxh' THEN 160 WHEN 'zt' THEN 70
  WHEN 'jtwz' THEN 160 WHEN 'azld' THEN 100 WHEN 'azlc' THEN 100 WHEN 'xqId' THEN 140
  WHEN 'canBtl' THEN 120 WHEN 'btl_485_1' THEN 130 WHEN 'sbydz' THEN 160
  WHEN 'jiexiId' THEN 120 WHEN 'kongzhiId' THEN 120 WHEN 'ssdwId' THEN 140
  ELSE zdkd END
WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

-- [来源 34_ycsb_assoc.sql] 用传上报加关联列 + 回填（⚠ 非幂等：ADD COLUMN，重复执行报错；字段显示最终态见段 9）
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

-- ============ 段 3：字典种子（来源：05_dict / 10_assoc_dict / 22_field_mapping）============
-- [来源 05_dict.sql] 网关状态/业务类型字典类别与项
-- 注册字典类别
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_ZT','物联网-网关状态',NULL,99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_ZT');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_YWLX','物联网-业务类型',NULL,99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_YWLX');
-- 字典项
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','1','是',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZT','0','否',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm='0');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_YWLX','sb','上报',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_YWLX' AND dm='sb');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_YWLX','fk','反控',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_YWLX' AND dm='fk');
-- 字段绑定字典类别
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdzdlb='WLWGL_ZT' WHERE zddm='zt' AND sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdzdlb='WLWGL_YWLX' WHERE zddm='lx' AND sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH');
-- 无字典的下拉改文本框，避免查询报错
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$input' WHERE kjlx='$select' AND zdzdlb IS NULL AND sjdx IN (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm LIKE 'WLWGL%');

-- [来源 10_assoc_dict.sql] 小区/控制方式等 SQL 字典
-- 关联字段显示名称：用 SQL 字典把 ID 翻译成名称
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_XQ','物联网-小区',"select id dm,xqmc mc,1 px from sjsj2_dev.zhxf_xtgl_xqgl",99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_XQ');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_CZFS','物联网-控制/解析方式',"select id dm,czmc mc,1 px from sjsj2_dev.zhxf_xtgl_zczjxh",99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_CZFS');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_USER','物联网-用户',"select id dm,yhxm mc,1 px from sjsj2_dev.sys_qx_yhxx",99999,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004','1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_USER');

-- 绑定字段到字典
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_XQ' WHERE zddm='xqId' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_CZFS' WHERE zddm IN ('kongzhiId','jiexiId') AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_USER' WHERE zddm='createdById' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

-- [来源 22_field_mapping.sql] 创建人/设备型号/解析方式映射（字典注册 + 字段 UPDATE）
-- 逐字段还原：创建人显示姓名、设备型号显示名称、指令/控制方式显示中文（来源：参考系统 collections:list fields uiSchema.enum + belongsTo）

-- 1) 用户映射：原库 created_by_id=1 对应 nocobase root(Super Admin)，本系统用 GUID 主键，补一条 id=1 专供字典翻译
INSERT INTO sjsj2_dev.sys_qx_yhxx (id,yhxm,yhdm,lxdh,yhmm,yxx,px)
SELECT '1','Super Admin','1','','', '1',99999
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_yhxx WHERE id='1');

-- 2) 字典类别注册（在 SYS_COMMON_ZDLB 下）
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_SBXH','物联网-设备型号(枚举)',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_SBXH');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_ZL','物联网-指令(枚举)',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_ZL');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,lbsql,px,yxx)
SELECT 'SYS_COMMON_ZDLB','WLWGL_KZFS','物联网-控制方式(枚举)',NULL,99999,'1'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_ZDLB' AND dm='WLWGL_KZFS');

-- 3) 枚举项（参考系统 uiSchema.enum 原样）
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','1','纵横-EC100',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','2','纵横-EG8200',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='2');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','3','有人-EG228',30,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='3');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','4','辉为-DTU706',40,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='4');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_SBXH','5','远众-TSI07BW-1G+8G',50,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_SBXH' AND dm='5');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','1','复位',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','2','消音',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='2');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','3','自动',30,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='3');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','4','手动',40,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='4');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','5','启动',50,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='5');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_ZL','6','停止',60,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZL' AND dm='6');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_KZFS','1','协议',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_KZFS' AND dm='1');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'WLWGL_KZFS','2','按键',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_KZFS' AND dm='2');

-- 4) 绑定字段
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_SBXH'
WHERE zddm='sbxh' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_ZL'
WHERE zddm='zl' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select',zdzdlb='WLWGL_KZFS'
WHERE zddm='kzfs' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

-- ============ 段 4：菜单与权限（来源：01_action / 02_action_grant / 03_menu / 04_menu_parent / 16_add_fzjl_auth / 25_control_auth / 31_control_auth / 37_edit_mode_permissions / 45_xhaj_crud_permissions）============
-- [来源 01_action.sql] 网关动作按钮权限 + 菜单项
UPDATE sjsj2_dev.sys_sjgl_sjdx
SET ljq='cn.trimdata.sjsj.wlwgl.WgglLjq',
    kzxx=JSON_SET(kzxx, '$.cllxkz', JSON_OBJECT(
      'select', JSON_OBJECT(
        'qxpz', JSON_OBJECT(
          'plclLeft', JSON_OBJECT(
            'synGateway', JSON_OBJECT('type','primary','content','同步网关','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false)),
            'control', JSON_OBJECT('type','primary','content','控制','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false)),
            'collect', JSON_OBJECT('type','primary','content','采集','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false))
          )
        )
      )
    ))
WHERE dxdm='WLWGL_WGGL';

UPDATE sjsj2_dev.sys_sjgl_sjdx
SET ljq='cn.trimdata.sjsj.wlwgl.WgglLjq',
    kzxx=JSON_SET(kzxx, '$.cllxkz', JSON_OBJECT(
      'select', JSON_OBJECT(
        'qxpz', JSON_OBJECT(
          'plclLeft', JSON_OBJECT(
            'collect', JSON_OBJECT('type','primary','content','采集','buttonOptions',JSON_OBJECT('clfs','htqq','sfxyxzjl',true,'htqqts',false))
          )
        )
      )
    ))
WHERE dxdm='WLWGL_CJCJ';

INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_synGateway','同步网关',id,'03','01','04','90','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_control','控制',id,'03','01','04','100','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_collect','采集',id,'03','01','04','110','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_CJCJ_collect','采集',id,'03','01','04','90','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_CJCJ';

-- [来源 02_action_grant.sql] 物联网菜单授权（幂等 WHERE NOT EXISTS）
-- 给所有物联网新菜单授权（两个管理员角色）
INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT r.js, q.id, NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL')) r
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm IN ('WLWGL_WLW','WLWGL_XTGL','WLWGL_SJJR','WLWGL_WGGL_synGateway','WLWGL_WGGL_control','WLWGL_WGGL_collect','WLWGL_CJCJ_collect')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

-- [来源 03_menu.sql] 三个二级菜单（⚠ 非幂等：裸 INSERT，重复执行产生重复菜单）
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,tb,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_WLW','物联网管理',id,'02','01','03','10','fa fa-wifi','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,tb,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_XTGL','系统管理',id,'02','01','03','20','fa fa-cog','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL';
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,tb,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_SJJR','数据接入',id,'02','01','03','30','fa fa-database','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004' FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL';
UPDATE sjsj2_dev.sys_qx_qxxx SET fqx=(SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WLW') WHERE dm IN ('WLWGL_WGGL','WLWGL_YCSB','WLWGL_CJCJ');
UPDATE sjsj2_dev.sys_qx_qxxx SET fqx=(SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_XTGL') WHERE dm IN ('WLWGL_XQGL','WLWGL_ZCZXH');
UPDATE sjsj2_dev.sys_qx_qxxx SET fqx=(SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_SJJR') WHERE dm IN ('WLWGL_SBYSXX','WLWGL_BUILDINGS');
SELECT dm,mc,fqx,lx,px FROM sjsj2_dev.sys_qx_qxxx WHERE dm LIKE 'WLWGL%' AND lx IN ('01','02') ORDER BY lx DESC,px;

-- [来源 04_menu_parent.sql] 菜单父级修正
UPDATE sjsj2_dev.sys_qx_qxxx c JOIN sjsj2_dev.sys_qx_qxxx p ON p.dm='WLWGL_WLW' SET c.fqx=p.id WHERE c.dm IN ('WLWGL_WGGL','WLWGL_YCSB','WLWGL_CJCJ');
UPDATE sjsj2_dev.sys_qx_qxxx c JOIN sjsj2_dev.sys_qx_qxxx p ON p.dm='WLWGL_XTGL' SET c.fqx=p.id WHERE c.dm IN ('WLWGL_XQGL','WLWGL_ZCZXH');
UPDATE sjsj2_dev.sys_qx_qxxx c JOIN sjsj2_dev.sys_qx_qxxx p ON p.dm='WLWGL_SJJR' SET c.fqx=p.id WHERE c.dm IN ('WLWGL_SBYSXX','WLWGL_BUILDINGS');
SELECT dm,mc,fqx,lx,px FROM sjsj2_dev.sys_qx_qxxx WHERE dm LIKE 'WLWGL%' AND lx IN ('01','02') ORDER BY lx DESC,px;

-- [来源 16_add_fzjl_auth.sql] 复制按钮权限与授权
-- 补 fzjl(复制) 按钮权限并授权：之前缺该权限导致复制按钮被 tHasAuth 过滤
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_WGGL_fzjl','复制',id,'03','01','04','95','sjsj','1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL' AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL_fzjl');

INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT DISTINCT r.js, q.id, NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM sjsj2_dev.sys_qx_jsqxgl r JOIN sjsj2_dev.sys_qx_qxxx parent ON r.qx=parent.id AND parent.dm='WLWGL_WGGL'
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm='WLWGL_WGGL_fzjl'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

-- [来源 25_control_auth.sql] WLWGL_KZ 控制弹窗对象权限
-- 控制弹窗对象需要 authCode 对应的权限记录（findSjdx 按 qx.dm=authCode 且 qx.sjdx=t.id 查对象）
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,sjdx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''),'WLWGL_KZ','网关控制弹窗',id,'03','01','04','120','sjsj','1',
       (SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_KZ'),
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_WGGL'
AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL_KZ');

INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT r.js,q.id,NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL')) r
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm='WLWGL_KZ'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

-- [来源 31_control_auth.sql] WLWGL_CONTROL 控制页菜单授权
-- 控制页面菜单权限授权给管理员角色（否则新标签页报"没有该系统权限"）
INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT r.js,q.id,NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),'系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL')) r
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm='WLWGL_CONTROL'
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

-- [来源 37_edit_mode_permissions.sql] 编辑模式 qxbj/plbc 权限
-- 修复"编辑模式"点击后不出现"取消编辑"按钮：
-- 根因：默认配置 sjdx.jcxx1 的 plclLeft 含 bjms/qxbj，但本对象只建了 WLWGL_WGGL_bjms 权限，
-- 缺 WLWGL_WGGL_qxbj（和保存用的 plbc），hqqxlb 的 tHasAuth 把 qxbj 过滤掉。
SET @pid = (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_WGGL');
INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_qxbj', '取消编辑', @pid, '03','01','04',175,'sjsj','1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT 1 AS n) t
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_WGGL_qxbj');

INSERT INTO sjsj2_dev.sys_qx_qxxx (id,dm,mc,fqx,lx,dkfs,dzlx,px,ssyy,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT REPLACE(UUID(),'-',''), 'WLWGL_WGGL_plbc', '批量保存', @pid, '03','01','04',290,'sjsj','1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT 1 AS n) t
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_WGGL_plbc');

INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,cjsj,gxsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm)
SELECT r.js, q.id, NULL,'{}',9999,'1',DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),
       '系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004'
FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm='WLWGL')) r
JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm IN ('WLWGL_WGGL_qxbj','WLWGL_WGGL_plbc')
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j WHERE j.js=r.js AND j.qx=q.id);

-- [来源 45_xhaj_crud_permissions.sql] 型号按键 CRUD 子权限与授权（sfxyxzjl=FALSE 修复版）
-- 45: 「型号按键」补全增删改查：5 个子权限 + 同角色授权 + 工具栏/行内按钮配置
-- 根因：43 号脚本建了菜单 WLWGL_XHAJ，但 qxMap 中缺
--       WLWGL_XHAJ_select / _dxjcxx / _insert / _update / _delete，
--       MySelectGrid.hqqxlb() 的 tHasAuth() 把按钮全部过滤掉了。
-- 目标库：sjsj2_dev；幂等；mc 列必须写纯 JSON 并与 kzxx 同步。

SET @pid = (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_XHAJ' LIMIT 1);

-- 中文字面量统一用 UTF-8 十六进制字面量生成，避免 SQL 文件经 scp/mysql 客户端时被当 latin1 二次编码。
SET @mc_query  = CONVERT(0xE69FA5E8AFA2 USING utf8mb4);                 -- 查询
SET @mc_detail = CONVERT(0xE8AFA6E68385 USING utf8mb4);                 -- 详情
SET @mc_insert = CONVERT(0xE696B0E5A29E USING utf8mb4);                 -- 新增
SET @mc_edit   = CONVERT(0xE7BC96E8BE91 USING utf8mb4);                 -- 编辑
SET @mc_delete = CONVERT(0xE588A0E999A4 USING utf8mb4);                 -- 删除
SET @mc_copy   = CONVERT(0xE5A48DE588B6 USING utf8mb4);                 -- 复制
SET @creator   = CONVERT(0xE7B3BBE7BB9FE7AEA1E79086E59198 USING utf8mb4); -- 系统管理员
SET @org       = CONVERT(0xE4B8B4E697B6E69CBAE69E84 USING utf8mb4);     -- 临时机构

-- 1) 5 个子权限（WHERE NOT EXISTS 幂等）
INSERT INTO sjsj2_dev.sys_qx_qxxx
 (id, dm, mc, fqx, lx, dkfs, dzlx, px, ssyy, yxx, cjsj, gxsj, cjrxm, cjrdm, cjrdwmc, cjrdwdm)
SELECT REPLACE(UUID(), '-', ''), p.dm, p.mc, @pid, '03', '01', '04', p.px, 'sjsj', '1',
       DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
       @creator, 'BC5D77315CA84C6C807988E3CD17E70D', @org, '141B1AFC7E634176BDA7DB7F491A9004'
  FROM (SELECT 'WLWGL_XHAJ_select' AS dm, @mc_query AS mc, 110 AS px
        UNION ALL SELECT 'WLWGL_XHAJ_dxjcxx', @mc_detail, 120
        UNION ALL SELECT 'WLWGL_XHAJ_insert',  @mc_insert, 130
        UNION ALL SELECT 'WLWGL_XHAJ_update',  @mc_edit, 140
        UNION ALL SELECT 'WLWGL_XHAJ_delete',  @mc_delete, 150) p
 WHERE @pid IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_qxxx q WHERE q.dm = p.dm);

-- 编码修复：历史执行若写成 latin1 二次编码，这里按码点重建（幂等）
UPDATE sjsj2_dev.sys_qx_qxxx
   SET mc = CASE dm WHEN 'WLWGL_XHAJ_select' THEN @mc_query
                    WHEN 'WLWGL_XHAJ_dxjcxx' THEN @mc_detail
                    WHEN 'WLWGL_XHAJ_insert' THEN @mc_insert
                    WHEN 'WLWGL_XHAJ_update' THEN @mc_edit
                    WHEN 'WLWGL_XHAJ_delete' THEN @mc_delete END
 WHERE dm IN ('WLWGL_XHAJ_select','WLWGL_XHAJ_dxjcxx','WLWGL_XHAJ_insert',
              'WLWGL_XHAJ_update','WLWGL_XHAJ_delete');

-- 2) 授权：与菜单 WLWGL_XHAJ 的现有角色完全一致
INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js, qx, bz, kzxx, px, yxx, cjsj, gxsj, cjrxm, cjrdm, cjrdwmc, cjrdwdm)
SELECT r.js, q.id, NULL, '{}', 9999, '1',
       DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
       '系统管理员', 'BC5D77315CA84C6C807988E3CD17E70D', '临时机构', '141B1AFC7E634176BDA7DB7F491A9004'
  FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl
         WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL_XHAJ')) r
  JOIN sjsj2_dev.sys_qx_qxxx q
    ON q.dm IN ('WLWGL_XHAJ_select', 'WLWGL_XHAJ_dxjcxx', 'WLWGL_XHAJ_insert',
                'WLWGL_XHAJ_update', 'WLWGL_XHAJ_delete')
 WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j
                    WHERE j.js = r.js AND j.qx = q.id);

-- 3) 工具栏“新增”按钮：对象 kzxx 幂等补 qxpz.plclLeft.insert
--    用 JSON_MERGE_PATCH 深度合并，保留既有 sys.fields / cllxkz.select.zscxxsl。
UPDATE sjsj2_dev.sys_sjgl_sjdx
   SET kzxx = JSON_MERGE_PATCH(COALESCE(kzxx, '{}'),
                JSON_OBJECT('cllxkz', JSON_OBJECT('select', JSON_OBJECT('qxpz',
                  JSON_OBJECT('plclLeft', JSON_OBJECT('insert',
                    JSON_OBJECT('type', 'primary', 'content', @mc_insert,
                      'buttonOptions', JSON_OBJECT('clfs', 'tcck', 'sfxyxzjl', FALSE)))))))),
       gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
 WHERE dxdm = 'WLWGL_XHAJ';

-- 4) 行内“编辑/删除/详情”按钮：写在 SYS_SJGL_APPCONFIG，dm=<对象DXDM>.kzxx
--    整段 JSON 用 UTF-8 十六进制字面量给出，彻底规避 scp/mysql 客户端字符集导致的二次编码。
--    原文：{"fields":{"myLbcz":{"px":1,"kzxxObj":{"kjkz":{"fixed":"right","zdans":4,"width":"200px",
--    "btns":{"update":{...编辑...},"delete":{...删除...},"dxjcxx":{...详情...},"fzjl":{...复制...}}}}}}}
SET @xhaj_btn = CONVERT(0x7B226669656C6473223A7B226D794C62637A223A7B227078223A312C226B7A78784F626A223A7B226B6A6B7A223A7B226669786564223A227269676874222C227A64616E73223A342C227769647468223A223230307078222C2262746E73223A7B22757064617465223A7B227078223A31302C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E7BC96E8BE91222C22627574746F6E4F7074696F6E73223A7B22636C6673223A227463636B222C22626A7178223A747275652C2264786A637878223A7B22737973223A7B22636C6C78223A22757064617465227D2C22736A6478223A7B226478646D223A22574C57474C5F5848414A227D7D7D7D2C2264656C657465223A7B227078223A32302C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E588A0E999A4222C22627574746F6E4F7074696F6E73223A7B22636C6673223A2268747171222C22687471717473223A747275652C22626A7178223A747275657D7D2C2264786A637878223A7B227078223A33302C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E8AFA6E68385222C22627574746F6E4F7074696F6E73223A7B22636C6673223A227463636B222C2264786A637878223A7B22737973223A7B22636C6C78223A2264786A637878227D2C22736A6478223A7B226478646D223A22574C57474C5F5848414A227D7D7D7D2C22667A6A6C223A7B227078223A393939392C2274797065223A2274657874222C22737461747573223A227072696D617279222C22636F6E74656E74223A22E5A48DE588B6222C22627574746F6E4F7074696F6E73223A7B22636C6673223A2268747171222C22687471717473223A747275652C22626A7178223A747275652C22706172616D73223A7B22737973223A7B227A78637A223A22706C636C227D7D7D7D7D7D7D7D7D7D USING utf8mb4);
INSERT INTO sjsj2_dev.sys_sjgl_dzd
 (id, dm, px, zdlb, mc, ms, jp, qp, bzzd, cjsj, gxsj, sjly, upnode, yxx, cjrxm, cjrdm, cjrdwmc, cjrdwdm, kzxx, sjdj)
SELECT REPLACE(UUID(), '-', ''), 'WLWGL_XHAJ.kzxx', 99999, 'SYS_SJGL_APPCONFIG', @xhaj_btn,
       '', '', '', NULL, DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
       NULL, NULL, '1', @creator, 'BC5D77315CA84C6C807988E3CD17E70D', @org, '141B1AFC7E634176BDA7DB7F491A9004',
       @xhaj_btn, 3
 WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_dzd
                    WHERE zdlb = 'SYS_SJGL_APPCONFIG' AND dm = 'WLWGL_XHAJ.kzxx');
-- Conf.getVal 读 mc 字段，必须保持纯 JSON；历史记录一并修复（幂等）
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc = @xhaj_btn, kzxx = @xhaj_btn
 WHERE zdlb = 'SYS_SJGL_APPCONFIG' AND dm = 'WLWGL_XHAJ.kzxx';

-- 5) 校验输出
SELECT dm, mc FROM sjsj2_dev.sys_qx_qxxx
 WHERE dm LIKE 'WLWGL_XHAJ\_%' ORDER BY px;
SELECT q.dm AS role, COUNT(*) AS child_permissions
  FROM sjsj2_dev.sys_qx_jsqxgl j
  JOIN sjsj2_dev.sys_qx_qxxx q ON q.id = j.qx
 WHERE q.dm LIKE 'WLWGL_XHAJ\_%' GROUP BY q.dm;

-- ============ 段 5：字段基础配置（来源：07_fields / 40_control_types / 42_longtext_field_controls）============
-- [来源 07_fields.sql] WGGL 字段初始配置（名称/显示/控件/字典绑定，175 行）
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='报警主机',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='ajzlId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='状态',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='zt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新时间',cxzs='0',lbzs='1',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='updatedAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='485-1波特率',cxzs='0',lbzs='1',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND (zddm='btl_485_1' OR zddm='Btl4851');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='控制方式',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='kzfs';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='指令主机号',cxzs='0',lbzs='0',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='zlzjh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='备注',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='bz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='指令设备号',cxzs='0',lbzs='0',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='zlsbh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='指令部件地址',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='zlbjdz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='指令',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='zl';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='updatedById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='安装楼层',cxzs='0',lbzs='1',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='azlc';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='动态配置参数',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='dtpzcs';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='解析方式',cxzs='0',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='jiexiId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='指令回路号',cxzs='0',lbzs='0',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='zlhlh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='具体位置',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='jtwz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='设备型号',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='sbxh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='网关编号',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='wgbh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='所属单位',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='ssdwId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='部件类型',cxzs='0',lbzs='0',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='bjlx';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='0',lbzs='1',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='createdAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='小区',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='xqId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='can1波特率',cxzs='0',lbzs='1',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='canBtl';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='安装楼栋',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='azld';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建人',cxzs='0',lbzs='1',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='createdById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='控制方式',cxzs='0',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='kongzhiId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='设备源地址',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='sbydz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='ID',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL') AND zddm='id';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='防火等级名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='fire_proof_name' OR zddm='FireProofName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑名称',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='architecture_name' OR zddm='ArchitectureName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑群名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='build_groups_name' OR zddm='BuildGroupsName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='主建筑ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='main_build_id' OR zddm='MainBuildId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='ext_id' OR zddm='ExtId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='悬挂层数',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='hanging_layer' OR zddm='HangingLayer');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑状态',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='jzzt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='updatedAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='createdById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑高度',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='architecture_height' OR zddm='ArchitectureHeight');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='火灾危险等级名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='fire_danger_name' OR zddm='FireDangerName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='审核状态',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='audit_status' OR zddm='AuditStatus');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='经度',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='lon';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='createdAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='是否集团账户',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='is_group_account' OR zddm='IsGroupAccount');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='入驻单位数量',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='settled_unit_quantity' OR zddm='SettledUnitQuantity');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='updatedById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑类型',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='building_type' OR zddm='BuildingType');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='设备数量',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='device_quantity' OR zddm='DeviceQuantity');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='UUID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='uuid';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑类型名称',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='building_type_name' OR zddm='BuildingTypeName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑性质',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='architecture_nature' OR zddm='ArchitectureNature');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='重点部位数量',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='key_site_quantity' OR zddm='KeySiteQuantity');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑用途',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='architecture_use' OR zddm='ArchitectureUse');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='街道ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='street_id' OR zddm='StreetId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='纬度',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='lat';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='结构类型',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='structure_type' OR zddm='StructureType');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='消防管理单位',cxzs='1',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='fire_manage_unit' OR zddm='FireManageUnit');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='类型名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='type_name' OR zddm='TypeName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑面积',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='architecture_area' OR zddm='ArchitectureArea');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='地址',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='address';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='结构类型名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='structure_type_name' OR zddm='StructureTypeName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='是否安装设备',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='is_install' OR zddm='IsInstall');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='区县名称',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='region_name' OR zddm='RegionName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='社会单位ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='social_unit_id' OR zddm='SocialUnitId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='火灾危险等级',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='fire_danger' OR zddm='FireDanger');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='姓名和电话',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='name_and_phone' OR zddm='NameAndPhone');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='总楼层数',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='floor_total' OR zddm='FloorTotal');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='街道名称',cxzs='1',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='street_name' OR zddm='StreetName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='数据库ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='db_id' OR zddm='DbId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑编号',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='jzbh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='0',lbzs='1',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='create_time' OR zddm='CreateTime');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='记录创建时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='ext_created_at' OR zddm='ExtCreatedAt');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='防火等级',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='fire_proof' OR zddm='FireProof');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='状态',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='status';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='ID',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='id';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='地下楼层数',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='floor_underground' OR zddm='FloorUnderground');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='区县代码',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='region_id' OR zddm='RegionId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑群ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='build_groups_id' OR zddm='BuildGroupsId');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑用途名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='architecture_use_name' OR zddm='ArchitectureUseName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='类型',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND zddm='type';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='二维码URL',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='qr_url' OR zddm='QrUrl');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='消防安全责任人电话',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='fire_dutyer_phone' OR zddm='FireDutyerPhone');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='update_time' OR zddm='UpdateTime');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='扫描次数',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='scan_num' OR zddm='ScanNum');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='下载次数',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='down_num' OR zddm='DownNum');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='记录更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='ext_updated_at' OR zddm='ExtUpdatedAt');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑状态描述',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='jzzt_des' OR zddm='JzztDes');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='社会单位名称',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='social_unit_name' OR zddm='SocialUnitName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='地上楼层数',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='floor_ground' OR zddm='FloorGround');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='消防安全责任人姓名',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_BUILDINGS') AND (zddm='fire_dutyer_name' OR zddm='FireDutyerName');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='ID',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='id';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='createdAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='操作代码',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='czdm';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='操作名称',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='czmc';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='备注',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='bz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='updatedAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='createdById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='updatedById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='类型',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_ZCZXH') AND zddm='lx';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='合并名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='mergedName';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='城投接入',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='chengtouAccess';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='updatedAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='createdById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='buildingId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='产品型号',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='productModel';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='源地址',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='sourceAddress';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='具体位置',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='specificLocation';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='日期',cxzs='0',lbzs='1',xzzs='1',bjzs='1',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='date';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='updatedById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='建筑',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='building';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='数据',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='data';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='经度',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='lon';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='总队接入',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='zongduiAccess';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='纬度',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='lat';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='总队项目名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='zongduiProjectName';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='楼层',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='floor';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='设备编号',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='deviceNo';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='产品名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='productName';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='ID',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='id';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='工单名称',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='workOrderName';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='总队项目编号',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='zongduiProjectNo';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='createdAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='详细地址',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='detailsAddress';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='楼栋号',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='buildingNo';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='安装区域',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='installationArea';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='产品ID',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_SBYSXX') AND zddm='productId';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='主机型号',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='zjxh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='ID',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='id';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='1',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='createdAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='createdById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='小区',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='xiaoqu';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='采集端口',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='port';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='updatedAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='串口数据',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='cksj';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_CJCJ') AND zddm='updatedById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='ID',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='id';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='updatedById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='createdById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='联系人',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='lxr';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='小区名称',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='xqmc';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='createdAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='CRT情况',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='crt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='品牌',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='pinpai';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='主机照片',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='zjzp';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='updatedAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='can情况',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='can';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='区划',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='$select' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='quhua';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='型号',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='xinghao';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='数量',cxzs='0',lbzs='0',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='sl';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='can照片',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND (zddm='can_img' OR zddm='CanImg');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='联系电话',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='ElInputNumber' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='lxdh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='联机组数',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='ljzs';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='位置',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_XQGL') AND zddm='weizhi';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='数据单元类型',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='dataUnitIdentifier';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='消息描述',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='xxms';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='网关源地址',cxzs='1',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND (zddm='wgsb_sbydz' OR zddm='WgsbSbydz');
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='数据长度',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='sjcd';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='ID',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='id';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='部件地址',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='bjdz';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='主机号',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='zjh';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='网关设备',cxzs='1',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='wgsb';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='updatedById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建人',cxzs='0',lbzs='0',xzzs='0',bjzs='0' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='createdById';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='上报数据',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='sbsj';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='应用数据单元',cxzs='0',lbzs='0',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='dataUnitIdentifierDesc';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='最后更新时间',cxzs='0',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='updatedAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='创建时间',cxzs='1',lbzs='0',xzzs='0',bjzs='0',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='createdAt';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='发送时间',cxzs='1',lbzs='1',xzzs='1',bjzs='1',kjlx='ElDatePicker' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='fssj';
UPDATE sjsj2_dev.sys_sjgl_sjzd SET zdmc='命令',cxzs='0',lbzs='1',xzzs='1',bjzs='1' WHERE sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_YCSB') AND zddm='mingling';

-- [来源 40_control_types.sql] 网关 bz→textarea / xgtp 附件（含 xgtp 动态加列，幂等）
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

-- [来源 42_longtext_field_controls.sql] 大内容字段 jsoneditor/textarea 整行
-- 大内容字段统一用正确的控件类型并占整行（全系统复盘 2026-12-04）
-- 问题：sbsj(上报数据)/dtpzcs(动态配置参数) 的 kjlx 都是 $input（单行文本框），
--       大段 JSON/文本被压在一行里显示不全；参考系统中「动态配置参数」是整行大文本框。
-- 方案：
--   - sbsj  : kjlx=jsoneditor → MyMarkDown 代码编辑器（codeType=json，带格式化），占整行
--   - dtpzcs: kjlx=$textarea  → 多行大文本框（自适应高度），占整行
--   - 同时在 kzxx.kjkz.span 显式写 24，前端 resolveSpan/assignDeep(kjkz) 双保险
-- 说明：前端新增 src/utils/fieldSemantic.ts 统一语义分类，三处入口（表单/查询/列）共用；
--       zdlx 大小写不敏感，kjlx 缺失时用 zdlx 兜底，避免历史数据失配。

-- 注意：kzxx 是 varchar(4000) 而非 JSON 列，且库/连接字符集下 JSON_SET 的 $ 路径不生效，
-- 因此这里直接整体赋值（原值为 '{}'，无其它需保留的扩展项）。
-- 1) 上报数据：JSON 代码编辑器 + 整行
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET kjlx = 'jsoneditor',
    kzxx = '{"kjkz":{"span":24}}'
WHERE zddm = 'sbsj';

-- 2) 动态配置参数：大文本框 + 整行
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET kjlx = '$textarea',
    kzxx = '{"kjkz":{"span":24}}'
WHERE zddm = 'dtpzcs';

-- 3) 校验结果
SELECT zddm, kjlx, zdlx, JSON_EXTRACT(kzxx, '$.kjkz.span') AS span
FROM sjsj2_dev.sys_sjgl_sjzd
WHERE zddm IN ('sbsj', 'dtpzcs');

-- ============ 段 6：状态字段最终态（来源：19_status_final / 20_restore_ljpd / 21_clean_status_dict；弃用 06/12/15/17 中间态）============
-- [来源 19_status_final.sql] zt 字段最终态 $select + WLWGL_ZT
-- 状态查询必须是下拉($select)，选项"是/否"；$checkbox 在查询区渲染成全选复选框，错误
UPDATE sjsj2_dev.sys_sjgl_sjzd SET kjlx='$select', zdzdlb='WLWGL_ZT'
WHERE zddm='zt' AND sjdx=(SELECT id FROM sjsj2_dev.sys_sjgl_sjdx WHERE dxdm='WLWGL_WGGL');

-- [来源 20_restore_ljpd.sql] 恢复 SYS_COMMON_LJPD true/false
-- 修复：恢复 SYS_COMMON_LJPD 的 true/false 字典项（删掉后导致 dictCache 某类别为空，jcxx 报 zc is null）
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'SYS_COMMON_LJPD','true','是',10,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_LJPD' AND dm='true');
INSERT INTO sjsj2_dev.sys_sjgl_tyzd (zdlb,dm,mc,px,yxx) SELECT 'SYS_COMMON_LJPD','false','否',20,'1' WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='SYS_COMMON_LJPD' AND dm='false');

-- [来源 21_clean_status_dict.sql] 清理 WLWGL_ZT 多余项 2/3/4
-- 清理状态字典多余项：参考系统下拉只有"是/否"，之前的"停用/离线/故障"是臆测加的，删掉
DELETE FROM sjsj2_dev.sys_sjgl_tyzd WHERE zdlb='WLWGL_ZT' AND dm IN ('2','3','4');

-- ============ 段 7：列顺序与列宽最终态（来源：39_wggl_table_order_reference / 40_wggl_op_column_default / 41_wggl_op_fixed_right / 44_xhaj_layout；弃用 09/18/36 中间态）============
-- [来源 39_wggl_table_order_reference.sql] WGGL 列顺序最终态 + 隐藏 myLbxh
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

-- [来源 40_wggl_op_column_default.sql] 操作列取消固定首列 + 加宽 300
-- 网关管理操作列：恢复本系统默认排序（由字段配置 px 决定，默认排最后），并加宽以完整显示行内按钮。
-- 背景：此前把 myLbcz.px 设为 1、前端又强制把操作列移到首列，导致与系统默认顺序不一致。
-- 本脚本只保留默认行为，不指定固定首列；保留 fixed:right（默认跟随末尾）。

UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc = JSON_SET(
        JSON_REMOVE(mc, '$.fields.myLbcz.px'),
        '$.fields.myLbcz.kzxxObj.kjkz.width', 300,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 260
    ),
    kzxx = JSON_SET(
        JSON_REMOVE(kzxx, '$.fields.myLbcz.px'),
        '$.fields.myLbcz.kzxxObj.kjkz.width', 300,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 260
    )
WHERE zdlb = 'SYS_SJGL_APPCONFIG'
  AND dm = 'WLWGL_WGGL.kzxx';

-- [来源 41_wggl_op_fixed_right.sql] 操作列 fixed=right + 宽 320（最终态）
-- 网关管理操作列：按 vxe 原生能力在字段扩展信息(kzxx.kzxxObj.kjkz)里配置 right 固定，
-- 让操作列浮动固定在表格最后，宽度跟随内容。前端 initTableColumn 通过
-- assignDeep(fi, f.kzxxObj.kjkz) 合并该配置，无需写死在组件里。
-- 同时把宽度适当加宽，保证行内按钮信息完整展示。
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc = JSON_SET(mc,
        '$.fields.myLbcz.kzxxObj.kjkz.fixed', 'right',
        '$.fields.myLbcz.kzxxObj.kjkz.width', 320,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 280),
    kzxx = JSON_SET(kzxx,
        '$.fields.myLbcz.kzxxObj.kjkz.fixed', 'right',
        '$.fields.myLbcz.kzxxObj.kjkz.width', 320,
        '$.fields.myLbcz.kzxxObj.kjkz.minWidth', 280)
WHERE zdlb = 'SYS_SJGL_APPCONFIG'
  AND dm = 'WLWGL_WGGL.kzxx';

-- [来源 44_xhaj_layout.sql] 型号按键列宽/占行/折叠/多选（幂等）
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

-- ============ 段 8：按钮与控制最终态（来源：11_row_buttons / 13_fix_button_config / 27_row_btn_fix / 29_fix_detail_buttons / 39_cjcj_fix / 32_control_tcck；弃用 23/24/26/30 废弃方案）============
-- [来源 11_row_buttons.sql] 行内操作列按钮基础配置
-- 行内操作列按钮必须配在系统参数 sys_sjgl_dzd（SYS_SJGL_APPCONFIG，dm=<对象DXDM>.kzxx）
-- 注意：Conf.getVal 读 mc 字段，mc 必须是纯 JSON，不能写中文描述！
-- 不是配在 sys_sjgl_sjdx.kzxx（对象 kzxx 不覆盖默认 myLbcz 按钮）
SET @wggl_btn='{"fields":{"myLbcz":{"px":1,"kzxxObj":{"kjkz":{"fixed":"right","zdans":6,"btns":{
"dxjcxx":{"px":10,"type":"text","status":"primary","content":"查看","buttonOptions":{"clfs":"tcck","dxjcxx":{"sys":{"cllx":"dxjcxx"},"sjdx":{"dxdm":"WLWGL_WGGL"}}}},
"update":{"px":20,"type":"text","status":"primary","content":"编辑","buttonOptions":{"clfs":"tcck","bjqx":true,"dxjcxx":{"sys":{"cllx":"update"},"sjdx":{"dxdm":"WLWGL_WGGL"}}}},
"delete":{"px":30,"type":"text","status":"primary","content":"删除","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true}},
"fzjl":{"px":40,"type":"text","status":"primary","content":"复制","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true,"params":{"sys":{"zxcz":"plcl"}}}},
"control":{"px":50,"type":"text","status":"primary","content":"控制","buttonOptions":{"clfs":"htqq","htqqts":false}},
"synGateway":{"px":60,"type":"text","status":"primary","content":"同步网关","buttonOptions":{"clfs":"htqq","htqqts":false}}
}}}}}}';
INSERT INTO sjsj2_dev.sys_sjgl_dzd (id,dm,px,zdlb,mc,ms,jp,qp,bzzd,cjsj,gxsj,sjly,upnode,yxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,kzxx,sjdj)
SELECT REPLACE(UUID(),'-',''),'WLWGL_WGGL.kzxx',99999,'SYS_SJGL_APPCONFIG',@wggl_btn,'','','',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),NULL,NULL,'1','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004',@wggl_btn,3
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx');
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc=kzxx WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';

SET @cjcj_btn='{"fields":{"myLbcz":{"kzxxObj":{"kjkz":{"fixed":"right","zdans":4,"btns":{
"dxjcxx":{"px":10,"type":"text","status":"primary","content":"查看","buttonOptions":{"clfs":"tcck","dxjcxx":{"sys":{"cllx":"dxjcxx"},"sjdx":{"dxdm":"WLWGL_CJCJ"}}}},
"update":{"px":20,"type":"text","status":"primary","content":"编辑","buttonOptions":{"clfs":"tcck","bjqx":true,"dxjcxx":{"sys":{"cllx":"update"},"sjdx":{"dxdm":"WLWGL_CJCJ"}}}},
"delete":{"px":30,"type":"text","status":"primary","content":"删除","buttonOptions":{"clfs":"htqq","htqqts":true,"bjqx":true}},
"collect":{"px":40,"type":"text","status":"primary","content":"采集","buttonOptions":{"clfs":"htqq","htqqts":false}}
}}}}}}';
INSERT INTO sjsj2_dev.sys_sjgl_dzd (id,dm,px,zdlb,mc,ms,jp,qp,bzzd,cjsj,gxsj,sjly,upnode,yxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,kzxx,sjdj)
SELECT REPLACE(UUID(),'-',''),'WLWGL_CJCJ.kzxx',99999,'SYS_SJGL_APPCONFIG',@cjcj_btn,'','','',NULL,DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%S'),NULL,NULL,'1','系统管理员','BC5D77315CA84C6C807988E3CD17E70D','临时机构','141B1AFC7E634176BDA7DB7F491A9004',@cjcj_btn,3
WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx');
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc=kzxx WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx';

-- 清理之前误配在对象表 kzxx 的按钮
UPDATE sjsj2_dev.sys_sjgl_sjdx SET kzxx=JSON_REMOVE(kzxx,'$.fields.myLbcz') WHERE dxdm IN ('WLWGL_WGGL','WLWGL_CJCJ');

-- [来源 13_fix_button_config.sql] dzd.mc 必须是纯 JSON
-- 修正：sys_sjgl_dzd.mc 必须是 JSON（Conf.getVal 读的是 mc），不能写中文描述
UPDATE sjsj2_dev.sys_sjgl_dzd SET mc=kzxx WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm IN ('WLWGL_WGGL.kzxx','WLWGL_CJCJ.kzxx');
SELECT dm,LEFT(mc,60) FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm LIKE 'WLWGL%';

-- [来源 27_row_btn_fix.sql] 行内按钮 sfxyxzjl=0
-- 行内按钮作用于当前行，不需要勾选记录（sfxyxzjl=true 是批量操作区的配置）
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.control.buttonOptions.sfxyxzjl',0,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.synGateway.buttonOptions.sfxyxzjl',0,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.collect.buttonOptions.sfxyxzjl',0
), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,'$.fields.myLbcz.kzxxObj.kjkz.btns.collect.buttonOptions.sfxyxzjl',0), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx';

-- [来源 29_fix_detail_buttons.sql] 详情/编辑按钮去 dxjcxx 重载
-- 修复详情/编辑弹窗为空：查看/编辑处理同一对象，不能配 buttonOptions.dxjcxx
-- 配了会重新加载一个新 dxjcxx（obj为空、不带行数据）导致表单空；不配则框架用当前 dxjcxx + ids 查详情
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.dxjcxx.buttonOptions',JSON_OBJECT('clfs','tcck'),
  '$.fields.myLbcz.kzxxObj.kjkz.btns.update.buttonOptions',JSON_OBJECT('clfs','tcck','bjqx',1)
), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';

-- [来源 39_cjcj_fix.sql] 采集页移除 collect 按钮
-- 数据采集：参考系统无"采集"按钮，移除；详情弹窗为空是 buttonOptions.dxjcxx 重载空对象导致，移除该配置
SET @cjcj = (SELECT mc FROM sjsj2_dev.sys_sjgl_dzd WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx');
SET @cjcj = JSON_REMOVE(@cjcj, '$.fields.myLbcz.kzxxObj.kjkz.btns.collect');
SET @cjcj = JSON_REMOVE(@cjcj, '$.fields.myLbcz.kzxxObj.kjkz.btns.dxjcxx.buttonOptions.dxjcxx');
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=@cjcj, kzxx=@cjcj
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_CJCJ.kzxx';

-- [来源 32_control_tcck.sql] 控制按钮 tcck + dz=/wlwgl/control（当前前端渲染依据）
-- 控制按钮改为 tcck 弹窗 + 自定义页面（MyForm 支持 buttonOptions.dz 渲染自定义组件）
UPDATE sjsj2_dev.sys_sjgl_dzd
SET mc=JSON_SET(mc,
  '$.fields.myLbcz.kzxxObj.kjkz.btns.control',JSON_OBJECT(
    'px',1,'type','text','status','primary','content','控制',
    'buttonOptions',JSON_OBJECT(
      'clfs','tcck','sfxyxzjl',0,
      'dz','/wlwgl/control',
      'tckz',JSON_OBJECT('title','控制【网关管理】','width','80%','height','70%')
    )
  )
), kzxx=mc
WHERE zdlb='SYS_SJGL_APPCONFIG' AND dm='WLWGL_WGGL.kzxx';

-- ============ 段 9：用传上报最终态（来源：38_ycsb_align；加列回填见段 2 的 34）============
-- [来源 38_ycsb_align.sql] YCSB 列顺序/显示最终态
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

-- ============ 段 10：型号按键 WLWGL_XHAJ（汇总参考，无重复 DML）============
-- 型号按键相关配置已按依赖拆分到前序各段，无需重复执行：
--   段 2 [43_xhaj_model_keys.sql]：物理表 + 对象 + 字段 + 字典 + 菜单 + 示例配置
--   段 4 [45_xhaj_crud_permissions.sql]：5 个子权限 + 授权 + 行内按钮（sfxyxzjl=FALSE）
--   段 7 [44_xhaj_layout.sql]：列宽 / 占行 / 查询折叠 / 表单多选下拉

-- ============ 段 11：通知鉴权兜底（来源：46_notice_auth_patch；默认不执行）============
-- ⚠ 本段默认整段注释。仅当某环境调用 SYS_PTGL_XTXX 的 select 明确返回 403 时，
--   才手工放开。前端 net 层 getNoticeList() 已实现 403 自动补 sys.authCode='QTQX_XTXX' 重试。
-- 原始模板见 docs/migration/legacy/46_notice_auth_patch.sql，以下为注释版：
-- -- 46: 【兜底模板，默认不执行】通知对象鉴权补丁
-- -- 背景：PC Home.getXtxx 与移动定制首页通知报文均不带 authCode，线上实测 code=200。
-- -- sys 用户的 qxMap 中「无 SYS_PTGL_XTXX、有 QTQX_XTXX」，因此绝不能把 dxdm 当 authCode 传。
-- -- 只有当某个环境调用 SYS_PTGL_XTXX 的 select 明确返回 403 时，才执行下面两步：
-- --   1) 前端 net 层 getNoticeList() 已实现 403 自动补 sys.authCode='QTQX_XTXX' 重试（无需改代码）；
-- --   2) 若该环境连 QTQX_XTXX 也未授权，用下面的模板补授权后重启 sjsj-cloud 清缓存。
-- 
-- -- -- 步骤 1：确认 QTQX_XTXX 权限存在（通常已存在）
-- -- SELECT id, dm, mc FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'QTQX_XTXX';
-- 
-- -- -- 步骤 2：给已有 QTQX_XTXX 的角色补授权（幂等）
-- -- INSERT INTO sjsj2_dev.sys_qx_jsqxgl (js, qx, bz, kzxx, px, yxx, cjsj, gxsj, cjrxm, cjrdm, cjrdwmc, cjrdwdm)
-- -- SELECT r.js, q.id, NULL, '{}', 9999, '1',
-- --        DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'), DATE_FORMAT(NOW(), '%Y%m%d%H%i%S'),
-- --        '系统管理员', 'BC5D77315CA84C6C807988E3CD17E70D', '临时机构', '141B1AFC7E634176BDA7DB7F491A9004'
-- --   FROM (SELECT DISTINCT js FROM sjsj2_dev.sys_qx_jsqxgl
-- --          WHERE qx IN (SELECT id FROM sjsj2_dev.sys_qx_qxxx WHERE dm = 'WLWGL')) r
-- --   JOIN sjsj2_dev.sys_qx_qxxx q ON q.dm = 'QTQX_XTXX'
-- --  WHERE NOT EXISTS (SELECT 1 FROM sjsj2_dev.sys_qx_jsqxgl j
-- --                     WHERE j.js = r.js AND j.qx = q.id);

-- ============================================================================
-- 脚本结束。执行后请重启 sjsj-cloud 清缓存，并按 docs/migration/README.md 的验证清单逐项核对。
-- ============================================================================

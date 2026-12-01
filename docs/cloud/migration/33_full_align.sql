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

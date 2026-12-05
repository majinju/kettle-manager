-- 43: 新增「型号按键」配置（支持型号 > 型号按键），并让网关控制页按控制器过滤按键
-- 目标库：sjsj2_dev；后端仍走统一入口 /sjsj-ht/default，无新增接口。
-- 控制器取自「支持型号」中 lx='fk'（反控）的记录 id；支持按键取自字典 WLWGL_AJZL。

-- 1) 物理表
CREATE TABLE IF NOT EXISTS sjsj2_dev.wlwgl_xhaj (
  id varchar(32) NOT NULL,
  kzq varchar(64) NOT NULL COMMENT '控制器：支持型号反控范围记录 id',
  ajs text COMMENT '支持按键代码，逗号分隔（WLWGL_AJZL）',
  bz varchar(500) DEFAULT NULL COMMENT '备注',
  yxx varchar(8) DEFAULT '1',
  cjsj varchar(14) DEFAULT NULL,
  gxsj varchar(14) DEFAULT NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uk_wlwgl_xhaj_kzq (kzq)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='型号按键配置';

-- 2) 从「支持型号」反控范围同步控制器下拉字典（dm=记录 id，mc=操作名称）
INSERT IGNORE INTO sjsj2_dev.sys_sjgl_tyzd (id,dm,zdlb,mc,px,yxx,cache,sjdj,cjsj,gxsj)
SELECT CONCAT('XHAJFK', LPAD(id, 26, '0')), CAST(id AS CHAR), 'WLWGL_FKFW', czmc, CAST(id AS UNSIGNED), '1', '1', '06', DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
FROM sjsj2_dev.zhxf_xtgl_zczjxh WHERE lx='fk';

-- 2b) 字典类别必须先在 SYS_COMMON_ZDLB 中登记，否则后端报"该字典类别不存在"
INSERT IGNORE INTO sjsj2_dev.sys_sjgl_tyzd (id,dm,zdlb,mc,px,yxx,cache,sjdj)
VALUES
 ('XHAJDL000000000000000000000001','WLWGL_FKFW','SYS_COMMON_ZDLB','物联网-反控控制器(枚举)',99999,'1','1','06'),
 ('XHAJDL000000000000000000000002','WLWGL_AJZL','SYS_COMMON_ZDLB','物联网-按键指令(枚举)',99999,'1','1','06');

-- 3) 数据对象
INSERT IGNORE INTO sjsj2_dev.sys_sjgl_sjdx
 (dxdm,dxmc,px,dxlb,dxlx,dxzt,dxgs,jtdx,zjzd,zlzd,yxxzd,fytjxs,mrpx,cscx,cxtj,bjxh,zydj,yxx,kzxx,dxjp,dxqp,id,cjsj,gxsj)
VALUES
 ('WLWGL_XHAJ','型号按键',110,'02','table','default','sjsj2_dev','wlwgl_xhaj','id','gxsj','yxx','1','id','1','1','1','06','1',
  '{"sys":{"fields":{"cjrdm":{"zdms":"创建人代码","zddm":"cjrdm"},"cjrxm":{"zdms":"创建人名称","zddm":"cjrxm"},"cjrdwdm":{"zdms":"创建人单位代码","zddm":"cjrdwdm"},"cjrdwmc":{"zdms":"创建人单位名称","zddm":"cjrdwmc"}}}}',
  'XHAJ','XINGHAOANJIAN','XHAJDX000000000000000000000001',DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'));

-- 4) 字段配置
INSERT IGNORE INTO sjsj2_dev.sys_sjgl_sjzd
 (zddm,zdmc,px,kjlx,zdlx,zdzdlb,cxzs,lbzs,xzzs,bjzs,xqzs,mbzs,yxx,sjdx,kzxx,id)
VALUES
 ('kzq','控制器',10,'$select','VARCHAR2','WLWGL_FKFW','1','1','1','1','1','1','1','XHAJDX000000000000000000000001','{}','XHAJZD000000000000000000000001'),
 ('ajs','支持按键',20,'$checkbox','VARCHAR2','WLWGL_AJZL','1','1','1','1','1','1','1','XHAJDX000000000000000000000001','{"kjkz":{"span":24}}','XHAJZD000000000000000000000002'),
 ('bz','备注',30,'$textarea','CLOB',NULL,'0','1','1','1','1','1','1','XHAJDX000000000000000000000001','{"kjkz":{"span":24}}','XHAJZD000000000000000000000003'),
 ('id','ID',80,'$input','NUMBER',NULL,'0','0','0','0','0','0','1','XHAJDX000000000000000000000001','{}','XHAJZD000000000000000000000004'),
 ('createdAt','创建时间',90,'ElDatePicker','DATE',NULL,'0','0','0','0','0','0','1','XHAJDX000000000000000000000001','{}','XHAJZD000000000000000000000005'),
 ('updatedAt','更新时间',100,'ElDatePicker','DATE',NULL,'0','0','0','0','0','0','1','XHAJDX000000000000000000000001','{}','XHAJZD000000000000000000000006');

-- 5) 菜单：挂在「支持型号」同级（父级 WLWGL_XTGL）
INSERT IGNORE INTO sjsj2_dev.sys_qx_qxxx
 (fqx,dm,mc,lx,ssyy,zcsjd,dzlx,dkfs,sjdx,px,yxx,id,kzxx,cjsj,gxsj)
VALUES
 ('f55881fced1c11f1afad0242ac1d0004','WLWGL_XHAJ','型号按键','0','sjsj','1','04','01','XHAJDX000000000000000000000001',45,'1',
  'XHAJCD000000000000000000000001','{}',DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'));

-- 6) 示例配置：泰和安主机仅显示 F1~F6、自检、手自动（可在页面里改）
INSERT IGNORE INTO sjsj2_dev.wlwgl_xhaj (id,kzq,ajs,bz,yxx,cjsj,gxsj)
SELECT 'XHAJROW000000000000000000000001', CAST(id AS CHAR), '71,72,73,74,75,76,51,5,4', '示例：泰和安主机支持的按键', '1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
FROM sjsj2_dev.zhxf_xtgl_zczjxh WHERE czdm='tahean' AND lx='fk' LIMIT 1;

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

-- 7) 【修复】型号按键菜单不可见
-- 根因（已通过只读 SQL 核对 SYS_QX_QXXX.cds.mysql 模板确认）：
--   a) cds 查询带 EXISTS(SELECT 1 FROM sys_qx_jsqxgl jq ... WHERE jq.qx = t.id AND jq.yxx='1' AND js.yxx='1')，
--      本行从未授权给任何角色，因此菜单树接口直接过滤掉；
--   b) lx='0' 为非法值（同级「支持型号」为 '01'），前端 getRouterTree 仅在 lx='01'/'03' 时生成组件；
--   c) ssyy/dzlx 与同级菜单不一致（同级为 wlwgl/03），dzlx='04' 在无 dz 时路由无内容。
-- 处理：条件 UPDATE 对齐同级菜单取值；按「支持型号」的授权角色补授权，幂等。
UPDATE sjsj2_dev.sys_qx_qxxx
   SET lx = '01', ssyy = 'wlwgl', dzlx = '03', dkfs = '01', yxx = '1',
       gxsj = DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
 WHERE id = 'XHAJCD000000000000000000000001' AND dm = 'WLWGL_XHAJ';

INSERT IGNORE INTO sjsj2_dev.sys_qx_jsqxgl (id, js, qx, yxx, px, cjsj, gxsj)
SELECT CONCAT('XHAJSQ', SUBSTRING(a.id, 1, 26)), a.js,
       'XHAJCD000000000000000000000001', '1', 9999,
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
  FROM sjsj2_dev.sys_qx_jsqxgl a
 WHERE a.qx = 'f4a4a6f9ece011f1afad0242ac1d0004' AND a.yxx = '1';

-- 8) 【修复】移动定制演示入口只保留在「数据世界 > 其他功能 > 移动端演示 > 字典管理」
-- 数据世界系统 dm=KFZFW（根 id=03012012C95D419B8B7E17B47B6F5F23），
-- 「其他功能」id=3B14B7ECB69F4585B35DB801B6B4931D（lx=02 分组，ssyy=sjsj）。
-- 说明：PC 端 dzlx='02' 走 Iframe 组件，dz 原样使用（不用 05，05 会拼 app.dz=/sjsj-ht 导致地址错误）。
--       移动 H5 端由 home 页 dataItemTap 按 dm 精确映射到 /pages/zdgl/view/index，不改菜单渲染逻辑。
SET @mob_folder_id = CONCAT('MOBDMO', LPAD('1', 26, '0'));
SET @mob_leaf_id   = CONCAT('MOBDMO', LPAD('2', 26, '0'));

INSERT IGNORE INTO sjsj2_dev.sys_qx_qxxx
 (id, fqx, dm, mc, lx, ssyy, zcsjd, dzlx, dkfs, sjdx, dz, px, yxx, kzxx, cjsj, gxsj)
VALUES
 (@mob_folder_id, '3B14B7ECB69F4585B35DB801B6B4931D', 'KFZFW_QTGN_MOBDEMO', '移动端演示',
  '02', 'sjsj', '1', '01', '01', NULL, NULL, 9998, '1', '{}',
  DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')),
 (@mob_leaf_id, @mob_folder_id, 'KFZFW_QTGN_MOBDEMO_ZDGL', '字典管理',
  '01', 'sjsj', '1', '02', '01', NULL, '/mobile/#/pages/zdgl/view/index', 10, '1', '{}',
  DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'));

-- 菜单授权：与「其他功能」保持一致的角色范围 + ADMIN，确保 cds 的 EXISTS 校验通过。
-- 授权 id 必须同时携带菜单序号，否则两个菜单会生成相同主键被 INSERT IGNORE 跳过。
DELETE FROM sjsj2_dev.sys_qx_jsqxgl WHERE qx IN (@mob_folder_id, @mob_leaf_id);
INSERT IGNORE INTO sjsj2_dev.sys_qx_jsqxgl (id, js, qx, yxx, px, cjsj, gxsj)
SELECT CONCAT('MOBSQ', SUBSTRING(m.id, 30, 3), SUBSTRING(j.id, 1, 24)), j.id, m.id, '1', 9999,
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'), DATE_FORMAT(NOW(),'%Y%m%d%H%i%s')
  FROM sjsj2_dev.sys_qx_qxxx m
  JOIN sjsj2_dev.sys_qx_jsxx j
    ON j.dm IN ('SYS','ADMIN','ADMIN_DLYH','ADMIN_DLYH_LSYH') AND j.yxx = '1'
 WHERE m.id IN (@mob_folder_id, @mob_leaf_id);

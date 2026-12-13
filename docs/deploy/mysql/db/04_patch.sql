-- ============================================================
-- 通用补丁脚本：新增修复按执行顺序在本文件内累加，不新建编号文件
-- 规则：每个补丁块写清【加入日期】【作用】【根因】【幂等条件】；
--       文件名固定，不按问题/日期拆分，避免文件爆炸。
-- 执行顺序：本文件在 01_schema_base / 02_iot_tables / 03_sys_config 之后执行。
-- ============================================================

-- ------------------------------------------------------------
-- 【2026-12-12 补丁 1】资源智用 bdhc_default 数据源残留旧开发库地址
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- 修复 1：比对核查数据源 bdhc_default 指向不可达的旧开发库
-- 现象：打开资源智用页面报 Communications link failure / No route to host；
--       字典查询（如"系统-比对核查-项目"）全线 400。
-- 根因：bdhc_default 的 ljc 为 jdbc:mysql://192.168.1.22:3306/sjsj2_dev，
--       部署时只修正了 default 数据源，bdhc_default 沿用旧地址。
-- 修法：把 bdhc_default 的连接配置整体对齐当前环境已验证可用的 default，
--       比对核查业务表（sys_bdhc_*）与 default 同在 sjsj2_zs。
--       不改 yxx（启用标志），保留各环境既定开关。
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjzt b
  JOIN sys_sjgl_sjzt d ON d.dm = 'default'
SET b.ljc = d.ljc,
    b.yhm = d.yhm,
    b.mm = d.mm,
    b.lx = d.lx,
    b.sjkqd = d.sjkqd,
    b.csyj = d.csyj,
    b.gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE b.dm = 'bdhc_default'
  AND (b.ljc LIKE '%192.168.1.22%' OR b.ljc IS NULL OR b.ljc = '');

-- ------------------------------------------------------------
-- 【2026-12-12 补丁 2】背景核查/人员核查数据对象主键字段不存在
-- 现象：打开这两个页面报 400 "主键字段配置错误，该字段不存在：sfzh"。
-- 根因：数据对象 QT_HCFW_BJHC / QT_HCFW_RYHC 的主键 zjzd 配为 sfzh，
--       但字段表 sys_sjgl_sjzd 中两对象均无 sfzh 字段，只有 zjhm（证件号码）；
--       且未配去重字段（qczd/qcbh 为空），DefaultLjq.getFields() 校验主键必在字段集合，
--       缺失即抛异常。
-- 修法：把主键改为对象内实际存在、业务语义一致的 zjhm（证件号码，核查唯一标识）。
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjdx
SET zjzd = 'zjhm',
    gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE dxdm IN ('QT_HCFW_BJHC', 'QT_HCFW_RYHC')
  AND zjzd = 'sfzh';

-- ------------------------------------------------------------
-- 待办（非本脚本可解，需业务确认）：
-- SYS_BDHC_JG / SYS_ZNBK_JG 等"结果"对象依赖视图 V_SYS_BDHC_JG，
-- 该视图 DDL 从未纳入仓库，my/ys 库均无定义，导致结果页点查询报
-- "Table 'sjsj2_zs.v_sys_bdhc_jg' doesn't exist"。
-- 需从源头开发库取得视图定义并补入 01_schema_base.sql 后再部署。
-- ------------------------------------------------------------


-- ------------------------------------------------------------
-- 【2026-12-12 补丁 3】补建比对核查结果表与聚合视图（来源：git 历史 b0884adcf/mysql8.sql）
-- 现象：结果页点查询报 Table sjsj2_zs.v_sys_bdhc_jg doesn't exist
-- 根因：SYS_BDHC_JG(结果)对象映射视图 V_SYS_BDHC_JG，但该视图及其基表
--       SYS_BDHC_JG 的 DDL 从未纳入仓库初始化，my/ys 均无定义。
-- 修法：从 git 历史 b0884adcf 的 mysql8.sql 恢复权威 DDL，幂等补建。
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS SYS_BDHC_JG (

  ID VARCHAR(32) DEFAULT (REPLACE(UUID(),'-','')) NOT NULL,
  CJSJ VARCHAR(14) DEFAULT (date_format(now(), '%Y%m%d%H%i%S')),
  GXSJ VARCHAR(14) DEFAULT (date_format(now(), '%Y%m%d%H%i%S')),
  YXX VARCHAR(8) DEFAULT '1',
  PX bigint DEFAULT 99999,
  KZXX VARCHAR(4000) DEFAULT '{}',
  ZYLB VARCHAR(32),
  QCZD text,
  HCZJLX VARCHAR(256),
  HCZJHM VARCHAR(256),
  ZZJLX VARCHAR(256),
  ZZJHM VARCHAR(256),
  HCHM VARCHAR(32),
  HMYKZJ VARCHAR(32),
  ZYYKZJ VARCHAR(256),
  RYKSJ VARCHAR(256),
  HCFS VARCHAR(32),
  JD VARCHAR(256),
  WD VARCHAR(256),
  SFDMC VARCHAR(256),
  SFDDM VARCHAR(64),
  MDDMC VARCHAR(256),
  MDDDM VARCHAR(64),
  HDFSSJ VARCHAR(14),
  HDFSDDQH VARCHAR(32),
  HDFSDDXZ VARCHAR(256),
  HDFSDDSSSHCS VARCHAR(128),
  HDFSDDSSSHCSDM VARCHAR(32),
  HDFSDDSSGAJG VARCHAR(128),
  HDFSDDSSGAJGJGDM VARCHAR(32),
  DJZJLX VARCHAR(8),
  DJZJHM VARCHAR(64),
  DJXM VARCHAR(64),
  DJWWXM VARCHAR(80),
  DJXB VARCHAR(8),
  DJCSRQ VARCHAR(256),
  HDXGXX text,
  DTXXTGDW VARCHAR(128),
  DTXXTGDWJGDM VARCHAR(32),
  FLAG01 text,
  FLAG02 text,
  FLAG03 text,
  FLAG04 text,
  FLAG05 text,
  FLAG06 text,
  FLAG07 text,
  FLAG08 text,
  FLAG09 text,
  FLAG10 text,
  FLAG11 text,
  FLAG12 text,
  FLAG13 text,
  FLAG14 text,
  FLAG15 text,
  FLAG16 text,
  FLAG17 text,
  FLAG18 text,
  FLAG19 text,
  FLAG20 text,
  FLAG21 text,
  FLAG22 text,
  FLAG23 text,
  FLAG24 text,
  FLAG25 text,
  FLAG26 text,
  FLAG27 text,
  FLAG28 text,
  FLAG29 text,
  FLAG30 text,
  FLAG31 text,
  FLAG32 text,
  FLAG33 text,
  FLAG34 text,
  FLAG35 text,
  FLAG36 text,
  FLAG37 text,
  FLAG38 text,
  FLAG39 text,
  FLAG40 text,
  HDXGWJ longblob,
  PPGZ VARCHAR(1024),
  QSRXM VARCHAR(64),
  QSRDM VARCHAR(32),
  QSRDWMC VARCHAR(256),
  QSRDWDM VARCHAR(32),
  QSSJ VARCHAR(14),
  ZLZT VARCHAR(8) DEFAULT '0'

) DEFAULT CHARSET=utf8mb4;

CREATE OR REPLACE VIEW V_SYS_BDHC_JG AS select jg.ID,
       jg.CJSJ,
       jg.GXSJ,
       jg.YXX,
       jg.PX,
       jg.KZXX,
       jg.ZYLB,
       jg.QCZD,
       jg.HCZJLX,
       jg.HCZJHM,
       jg.ZZJLX,
       jg.ZZJHM,
       jg.HCHM,
       jg.HMYKZJ,
       jg.ZYYKZJ,
       jg.RYKSJ,
       jg.HCFS,
       jg.JD,
       jg.WD,
       jg.SFDMC,
       jg.SFDDM,
       jg.MDDMC,
       jg.MDDDM,
       jg.HDFSSJ,
       jg.HDFSDDQH,
       jg.HDFSDDXZ,
       jg.HDFSDDSSSHCS,
       jg.HDFSDDSSSHCSDM,
       jg.HDFSDDSSGAJG,
       jg.HDFSDDSSGAJGJGDM,
       jg.DJZJLX,
       jg.DJZJHM,
       jg.DJXM,
       jg.DJWWXM,
       jg.DJXB,
       jg.DJCSRQ,
       jg.HDXGXX,
       jg.DTXXTGDW,
       jg.DTXXTGDWJGDM,
       jg.FLAG01,
       jg.FLAG02,
       jg.FLAG03,
       jg.FLAG04,
       jg.FLAG05,
       jg.FLAG06,
       jg.FLAG07,
       jg.FLAG08,
       jg.FLAG09,
       jg.FLAG10,
       jg.FLAG11,
       jg.FLAG12,
       jg.FLAG13,
       jg.FLAG14,
       jg.FLAG15,
       jg.FLAG16,
       jg.FLAG17,
       jg.FLAG18,
       jg.FLAG19,
       jg.FLAG20,
       jg.FLAG21,
       jg.FLAG22,
       jg.FLAG23,
       jg.FLAG24,
       jg.FLAG25,
       jg.FLAG26,
       jg.FLAG27,
       jg.FLAG28,
       jg.FLAG29,
       jg.FLAG30,
       jg.FLAG31,
       jg.FLAG32,
       jg.FLAG33,
       jg.FLAG34,
       jg.FLAG35,
       jg.FLAG36,
       jg.FLAG37,
       jg.FLAG38,
       jg.FLAG39,
       jg.FLAG40,
       jg.HDXGWJ,
       jg.PPGZ,
       jg.QSRXM,
       jg.QSRDM,
       jg.QSRDWMC,
       jg.QSRDWDM,
       jg.QSSJ,
       jg.ZLZT,
       hm.cjsj               hm_cjsj,
       hm.gxsj               hm_gxsj,
       hm.yxx                hm_yxx,
       hm.px                 hm_px,
       hm.kzxx               hm_kzxx,
       hm.mc                 hm_mc,
       hm.ms                 hm_ms,
       hm.lb                 hm_lb,
       hm.ssrw               hm_ssrw,
       hm.ssxm               hm_ssxm,
       hm.hczjlx             hm_hczjlx,
       hm.hczjhm             hm_hczjhm,
       hm.qcbz               hm_qcbz,
       hm.zzjlx              hm_zzjlx,
       hm.zzjhm              hm_zzjhm,
       hm.kssj               hm_kssj,
       hm.jssj               hm_jssj,
       hm.bz                 hm_bz,
       hm.hmykzj             hm_hmykzj,
       hm.flag01             hm_flag01,
       hm.flag02             hm_flag02,
       hm.flag03             hm_flag03,
       hm.flag04             hm_flag04,
       hm.flag05             hm_flag05,
       hm.flag06             hm_flag06,
       hm.flag07             hm_flag07,
       hm.flag08             hm_flag08,
       hm.flag09             hm_flag09,
       hm.flag10             hm_flag10,
       rw.cjsj               rw_cjsj,
       rw.gxsj               rw_gxsj,
       rw.yxx                rw_yxx,
       rw.px                 rw_px,
       rw.kzxx               rw_kzxx,
       rw.cjrxm              rw_cjrxm,
       rw.cjrdm              rw_cjrdm,
       rw.cjrdwmc            rw_cjrdwmc,
       rw.cjrdwdm            rw_cjrdwdm,
       rw.cjrlxfs            rw_cjrlxfs,
       rw.sqsj               rw_sqsj,
       rw.mc                 rw_mc,
       rw.ms                 rw_ms,
       rw.ssxm               rw_ssxm,
       rw.sy                 rw_sy,
       rw.bdzy               rw_bdzy,
       rw.pczy               rw_pczy,
       rw.fhzy               rw_fhzy,
       rw.jczy               rw_jczy,
       rw.bz                 rw_bz,
       rw.shrxm              rw_shrxm,
       rw.shrzjhm            rw_shrzjhm,
       rw.shdw               rw_shdw,
       rw.shsj               rw_shsj
  from SYS_BDHC_JG jg
 inner join sys_bdhc_hm hm
    on hm.id = jg.hchm
 inner join sys_bdhc_rw rw
    on hm.ssrw = rw.id;
-- 系统-比对核查-比对结果关联视图（来源 git 历史 b0884adcf/mysql8.sql）

-- ------------------------------------------------------------
-- 【2026-12-12 补丁 4】修正资源智用拦截器包名为失效的根因（撤销补丁误判）
-- 作用：全域摸排/全域智搜点查询报 Table sys_plbd_hm doesn't exist 的真正根因修复
-- 根因：数据对象 SYS_PLBD_HM / _QYMP / _QYZS 配置的拦截器为
--       cn.trimdata.other.ljq.*（旧包名），当前及历史 jar 中均无此类，
--       框架加载不到拦截器→回退默认 Ljq→执行默认 select 查 sys_plbd_hm 表→缺表报错。
--       实际拦截器源码在 cn.trimdata.sjsj.ljq.zyzy.*（已编入 myutils-spring-boot-starter）。
--       拦截器接管后不查 sys_plbd_hm，故该表本不该存在，撤销补丁误建的空表。
-- 幂等：UPDATE 带 old-value 条件；DROP TABLE IF EXISTS 可重复执行。
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjdx
SET ljq = REPLACE(ljq, 'cn.trimdata.other.ljq.', 'cn.trimdata.sjsj.ljq.zyzy.'),
    gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE dxdm IN ('SYS_PLBD_HM','SYS_PLBD_HM_QYMP','SYS_PLBD_HM_QYZS')
  AND ljq LIKE 'cn.trimdata.other.ljq.%';

DROP TABLE IF EXISTS sys_plbd_hm;

-- 【2026-12-12 补丁 5】删除已弃用的定制功能：机场用工(JCGA_JCYG_*)、核查服务(QT_HCFW_*)
-- 作用：用户确认这两组功能不再需要，清除数据对象、字段、菜单配置
-- 根因：这两组功能的拦截器 cn.trimdata.other.ljq.* 源码从未移植进仓库、
--       类在 jar 中不存在，功能早已不可用且无恢复计划。
-- 幂等：全部用 WHERE 条件，可重复执行。
-- ------------------------------------------------------------
DELETE FROM sys_sjgl_sjzd WHERE sjdx IN (
  SELECT id FROM sys_sjgl_sjdx WHERE dxdm LIKE 'JCGA_JCYG%' OR dxdm LIKE 'QT_HCFW%'
);
DELETE FROM sys_qx_qxxx WHERE dm LIKE 'ZYZY_HCGN_BJHC%' OR dm LIKE 'ZYZY_HCGN_RYHC%';
DELETE FROM sys_sjgl_sjdx WHERE dxdm LIKE 'JCGA_JCYG%' OR dxdm LIKE 'QT_HCFW%';


-- 【2026-12-13 补丁 6】my 切宿主 3306（lower_case_table_names=0）前：数据对象表名引用统一小写
-- 作用：把 sys_sjgl_sjdx.jtdx（dxlx='table' 时存物理表名）里的大写 SYS_* 表名改为小写，
--       使 3306（大小写敏感）能按配置找到实际的小写 sys_* 表，避免 Table 'SYS_XXX' doesn't exist。
-- 根因：ys 容器库 3416 用 lower_case_table_names=1，大写表名引用不报错；my 宿主 3306=0，
--       配置数据值中的大写表名无法匹配实际小写表。
-- 幂等：WHERE jtdx <> LOWER(jtdx)，重复执行无副作用；只动 jtdx 字段，不改其他配置。
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjdx
SET jtdx = LOWER(jtdx)
WHERE dxlx = 'table' AND jtdx IS NOT NULL AND jtdx <> LOWER(jtdx);

-- 【2026-12-13 补丁 7】Kettle 资源库字典 lbsql 被对调指向 kettle_oracle 导致启动 DES 解密异常
-- 作用：把 KETTLE_GLPT_ZYGL_ZYK 字典的 lbsql 改回基线（dm in ('kettle_default')），ms 恢复为 ,'kettle_oracle'（仅描述/搜索关键字）。
-- 根因：运行库该字典 lbsql/ms 两字段被对写，启动线程 DictManager→Kettle.use 取到不可达的 kettle_oracle
--       （Oracle 192.168.1.22、坏密码），DES 解密失败中断 KettleManager.init（日志监听器/作业扫描未执行）。
-- 幂等：WHERE 限定仅当 lbsql 仍指向 kettle_oracle 时才更新；已是基线则跳过，重复执行无副作用。
-- 影响库：sys_sjgl_tyzd（字典定义），不动业务数据/载体记录。
-- ------------------------------------------------------------
UPDATE sys_sjgl_tyzd
SET lbsql = 'select t.*,ms as search_key from sys_sjgl_sjzt t where t.yxx=''1'' and t.dm in (''kettle_default'')',
    ms = ',''kettle_oracle'''
WHERE dm = 'KETTLE_GLPT_ZYGL_ZYK'
  AND lbsql LIKE '%kettle_oracle%';

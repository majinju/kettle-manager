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

-- 【2026-12-13 补丁 8】补齐登录验证码权限 QTQX_MRDL_scyzm（my 库缺失导致验证码接口403、登录死锁）
-- 作用：向 sys_qx_qxxx 补验证码权限项，向 sys_qx_jsqxgl 补管理员角色关联。
-- 根因：my 库(3306)缺该权限项，ys 库(3316)有；登录失败触发验证码后，验证码接口返回"没有操作权限 QTQX_MRDL_scyzm"，
--       形成"必须输验证码但拿不到验证码"的死锁，表现为"提示登录成功/失败但进不了首页"。
-- 幂等：NOT EXISTS 限定，已存在则跳过，重复执行无副作用。行级备份在改前写入 sjsj2_backup.*_20261213。
-- ------------------------------------------------------------
INSERT INTO sys_qx_qxxx (id,dm,mc,lx,ssyy,zcsjd,dzlx,dkfs,px,yxx,cjsj,gxsj,kzxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,fqx,sjdx,dz,tb)
SELECT '790C61BCA1614E3F82EF65B1D85B7958','QTQX_MRDL_scyzm','生成验证码','03','sjsj','1','03','01',9999,'1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'),'{}','管理员','sys','数据世界','sjsj',NULL,NULL,NULL,NULL
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_qx_qxxx WHERE dm='QTQX_MRDL_scyzm');

INSERT INTO sys_qx_jsqxgl (js,qx,bz,kzxx,px,yxx,gxsj,cjsj,id)
SELECT '422403C6FBE743CAAF974179484E3391','790c61bca1614e3f82ef65b1d85b7958',NULL,'{}',9999,'1',
       DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'),DATE_FORMAT(NOW(),'%Y%m%d%H%i%s'),REPLACE(UUID(),'-','')
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM sys_qx_jsqxgl WHERE js='422403C6FBE743CAAF974179484E3391' AND qx='790c61bca1614e3f82ef65b1d85b7958');

-- 【2026-12-13 补丁 9】修正 my 库应用地址：/sjsj-zs-ht -> /sjds-ht（登录后不进首页）
-- 作用：sys_qx_app.dz 统一为正确后端上下文 /sjds-ht。
-- 根因：my 库 sjsj/sjds 两个应用的 dz 被写成 /sjsj-zs-ht（内网旧上下文，对外 401）；
--       登录成功后 setRouter() 按系统 ssyydz 把 axios baseURL 切到该错误上下文，后续请求数据异常、
--       router.push("/") 不执行，表现为"提示登录成功但不进首页"。ys 库对应值为 /sjds-ht。
-- 幂等：WHERE 限定仅仍为错误值时更新；备份在改前写入 sjsj2_backup.sys_qx_app_20261213。
-- ------------------------------------------------------------
UPDATE sys_qx_app SET dz = '/sjds-ht' WHERE dz = '/sjsj-zs-ht';

-- 【2026-12-13 补丁 10】作业管理页 zyk 字段查询默认值 kettle_oracle -> kettle_default（DES 解密错误弹窗）
-- 作用：sys_sjgl_sjzd 中 KETTLE_GLPT_ZYGL 载体(sjdx=123190AB67534D9A93A54BA2114B1D67)的 zyk 字段 cxmrz 改回 kettle_default。
-- 根因：my 库该字段 cxmrz 被写成 kettle_oracle（Oracle 192.168.1.22 + 坏密码），作业管理页默认选中它查询，
--       后端 BasicSjzt.getSjzt("kettle_oracle") DES 解密失败弹窗并要求验证码。ys 库该值为 kettle_default。
-- 幂等：WHERE 限定仅 cxmrz='kettle_oracle' 时更新；备份写入 sjsj2_backup.sjzd_zyk_cxmrz_20261213。
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjzd SET cxmrz = 'kettle_default'
WHERE sjdx = '123190AB67534D9A93A54BA2114B1D67' AND zddm = 'zyk' AND cxmrz = 'kettle_oracle';

-- 【2026-12-13 补丁 11】新增 Seata AT 模式 undo_log 表（my 切 mysql,cloud 后应用启动失败）
-- 作用：业务库 sjsj2_zs 建 Seata AT 分布式事务回滚日志表。
-- 根因：my 应用切 SPRING_PROFILES_ACTIVE=mysql,cloud 后 seata.enabled=true，Druid 数据源自动配置
--       在 AT 模式检查 undo_log 表，缺失导致 "in AT mode, undo_log table not exist"，
--       Spring 上下文启动失败、应用陷入重启循环（8090 端口不通）。seata 库四表已存在，唯独业务库缺 undo_log。
-- 幂等：CREATE TABLE IF NOT EXISTS，重复执行无副作用。该表为空表、无业务数据，无需备份。
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `undo_log` (
  `branch_id`     BIGINT       NOT NULL COMMENT 'branch transaction id',
  `xid`           VARCHAR(128) NOT NULL COMMENT 'global transaction id',
  `context`       VARCHAR(128) NOT NULL COMMENT 'undo_log context,such as serialization',
  `rollback_info` LONGBLOB     NOT NULL COMMENT 'rollback info',
  `log_status`    INT(11)      NOT NULL COMMENT '0:normal status,1:defense status',
  `log_created`   DATETIME(6)  NOT NULL COMMENT 'create datetime',
  `log_modified`  DATETIME(6)  NOT NULL COMMENT 'modify datetime',
  UNIQUE KEY `ux_undo_log` (`xid`, `branch_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='AT transaction mode undo table';

-- 【2026-12-13 补丁 13】Kettle 资源库旧包名 JobManager：cn.benma666 → cn.trimdata（作业报"类不存在"）
-- 作用：把 my 资源库作业定义中的旧类名更新为迁移后的新类名。
-- 根因：包名从 cn.benma666 迁移到 cn.trimdata 后，Kettle 资源库历史作业定义(kmlm)与
--       jobentry 属性(VALUE_STR)仍存旧类全名 cn.benma666.kettle.job.JobManager，
--       作业执行报 "类不存在：cn.benma666.kettle.job.JobManager"，easy-expand 插件运行失败。
--       新类实际为 cn.trimdata.kettle.job.JobManager(libs/myutils-kettle)。
-- 幂等：WHERE LIKE 限定仅旧值时更新；只改作业定义表，执行日志历史(kettle_kz_zyyj.xx)不动。
-- ------------------------------------------------------------
UPDATE kettle_default.kettle_kz_zykz SET kmlm = REPLACE(kmlm,'cn.benma666.kettle.job.JobManager','cn.trimdata.kettle.job.JobManager') WHERE kmlm LIKE '%cn.benma666.kettle.job.JobManager%';
UPDATE kettle_default.r_jobentry_attribute SET VALUE_STR = REPLACE(VALUE_STR,'cn.benma666.kettle.job.JobManager','cn.trimdata.kettle.job.JobManager') WHERE VALUE_STR LIKE '%cn.benma666.kettle.job.JobManager%';

-- 【2026-12-15 补丁 14】宿主 3306（lower_case_table_names=0）精确物理表名小写化
-- 作用：把 my 库（宿主 3306）里历史遗留的大写物理表名精确改为小写，
--       与 01_schema_base.sql 统一下、与 sys_sjgl_sjdx.jtdx 配置里的表名字面量对齐。
-- 根因：宿主 3306 lower_case_table_names=0 区分大小写，物理表为大写 SYS_* 时，
--       代码/配置里的小写引用会报 Table 'sjsj2_zs.sys_xxx' doesn't exist。
--       还原备份后配置层（补丁 6）已对齐小写，但物理表名本身仍有历史大写遗留。
--       MySQL 8.0 可用 RENAME TABLE 直接改大小写；ys 库 3316=1（不区分）不会执行有副作用。
-- 幂等：先用 information_schema 判断大写表是否存在，存在才 RENAME；
--       已是小写或 ys 库（=1）无大写残留时 PREPARE 空语句跳过，重复执行无副作用。
-- 影响：仅动物理表名，不动数据；行级备份不需要（RENAME 不改数据内容，只是改表标识符）。
-- ------------------------------------------------------------
-- shrmyy 系列 HL_* 物理表大写 -> 小写
SET @sql = IF(EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = BINARY 'SHRMYY_HLB_ZLJCX'),
  'RENAME TABLE `SHRMYY_HLB_ZLJCX` TO `shrmyy_hlb_zljcx`', 'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @sql = IF(EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = BINARY 'SHRMYY_HLB_ZLJCZB'),
  'RENAME TABLE `SHRMYY_HLB_ZLJCZB` TO `shrmyy_hlb_zljczb`', 'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 系统管理 GRBJ 物理表大写 -> 小写
SET @sql = IF(EXISTS(SELECT 1 FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = BINARY 'SYS_SJGL_GRBJ'),
  'RENAME TABLE `SYS_SJGL_GRBJ` TO `sys_sjgl_grbj`', 'SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 【2026-12-15 补丁 15】sys_sjgl_sjdx.sqlmb 中 beetl 模板标识符被历史 LOWER() 改坏还原
-- 作用：还原 sqlmb 字段里被全字段 LOWER() 误改的 beetl SQL 模板标识符，使 beetsql SqlIdFactory
--       动态生成的 SQL 模板能正确匹配 Db.java 注册的驼峰 tag/函数/变量名。
-- 根因：某个"改表名小写"的脚本对 sys_sjgl_sjdx.sqlmb 整字段做 LOWER()，没有控制范围，
--       把 SQL 模板里的 beetl 标识符也一并改成小写：@pageTag→@pagetag、isEmpty→isempty、
--       @selectField→@selectfield、@whereStr→@wherestr 等。
--       beetsql/btsql.properties 注册的是驼峰 PageQueryTag/SelectField/WhereStr，
--       找不到小写 tag → 报 TAG_NOT_FOUND:pagetag，登录/翻页/数据对象查询全线 400。
--       my 环境用宝塔备份还原过 sqlmb 所以没事，ys 环境被遗忘，12-15 修复时 18 处驼峰已还原。
-- 幂等：WHERE sqlmb LIKE BINARY '%@pagetag(%' 只在仍有小写化时执行；已是正确驼峰的行不触发更新。
--       同一 UPDATE 里 17 组 REPLACE 对应 17 类被小写化的标识符，按 beetl 模板规范逐个还原。
-- 影响：仅改 sqlmb 文本内容，不动物理表名、字段名、拦截器等其他配置。
-- 行级备份参考：ys 环境修复时已备份到 sjsj2_backup.sys_sjgl_sjdx_sqlmb_before_fix_20261215
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjdx
SET sqlmb = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
             sqlmb,
             '@pagetag', '@pageTag'),
             '@pageignoretag', '@pageIgnoreTag'),
             'isempty(', 'isEmpty('),
             'isnotempty(', 'isNotEmpty('),
             'isblank(', 'isBlank('),
             'hasauth(', 'hasAuth('),
             '@selectfield', '@selectField'),
             '@wherestr', '@whereStr'),
             '@wherestr1', '@whereStr1'),
             '@authwhere', '@authWhere'),
             '@orderby', '@orderBy'),
             '@tablename', '@tableName'),
             '@globaluse', '@globalUse'),
             '@keyin', '@keyIn'),
             '@keynot', '@keyNot'),
             '@expconcatws', '@expConcatWs'),
             '@expnvl', '@expNvl'),
             '@defaultsql', '@defaultSql'),
    gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE sqlmb LIKE BINARY '%@pagetag%' OR sqlmb LIKE BINARY '%@pageignoretag%' OR sqlmb LIKE BINARY '%isempty(%' OR sqlmb LIKE BINARY '%isnotempty(%' OR sqlmb LIKE BINARY '%isblank(%' OR sqlmb LIKE BINARY '%hasauth(%' OR sqlmb LIKE BINARY '%@selectfield%' OR sqlmb LIKE BINARY '%@wherestr%' OR sqlmb LIKE BINARY '%@authwhere%' OR sqlmb LIKE BINARY '%@orderby%' OR sqlmb LIKE BINARY '%@tablename%' OR sqlmb LIKE BINARY '%@globaluse%' OR sqlmb LIKE BINARY '%@keyin%' OR sqlmb LIKE BINARY '%@keynot%' OR sqlmb LIKE BINARY '%@expconcatws%' OR sqlmb LIKE BINARY '%@expnvl%' OR sqlmb LIKE BINARY '%@defaultsql%';

-- 同时修复 sys_sjgl_sjzd.sqlmb（小字典也可能有 beetl 模板）
UPDATE sys_sjgl_sjzd
SET sqlmb = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(
             sqlmb,
             '@pagetag', '@pageTag'),
             '@pageignoretag', '@pageIgnoreTag'),
             'isempty(', 'isEmpty('),
             'isnotempty(', 'isNotEmpty('),
             'isblank(', 'isBlank('),
             'hasauth(', 'hasAuth('),
             '@selectfield', '@selectField'),
             '@wherestr', '@whereStr'),
             '@wherestr1', '@whereStr1'),
             '@authwhere', '@authWhere'),
             '@orderby', '@orderBy'),
             '@tablename', '@tableName'),
             '@globaluse', '@globalUse'),
             '@keyin', '@keyIn'),
             '@keynot', '@keyNot'),
             '@expconcatws', '@expConcatWs'),
             '@expnvl', '@expNvl'),
             '@defaultsql', '@defaultSql'),
    gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE sqlmb LIKE BINARY '%@pagetag%' OR sqlmb LIKE BINARY '%@pageignoretag%' OR sqlmb LIKE BINARY '%isempty(%' OR sqlmb LIKE BINARY '%isnotempty(%' OR sqlmb LIKE BINARY '%isblank(%' OR sqlmb LIKE BINARY '%hasauth(%' OR sqlmb LIKE BINARY '%@selectfield%' OR sqlmb LIKE BINARY '%@wherestr%' OR sqlmb LIKE BINARY '%@authwhere%' OR sqlmb LIKE BINARY '%@orderby%' OR sqlmb LIKE BINARY '%@tablename%' OR sqlmb LIKE BINARY '%@globaluse%' OR sqlmb LIKE BINARY '%@keyin%' OR sqlmb LIKE BINARY '%@keynot%' OR sqlmb LIKE BINARY '%@expconcatws%' OR sqlmb LIKE BINARY '%@expnvl%' OR sqlmb LIKE BINARY '%@defaultsql%';

-- 【2026-12-15 补丁 16】my 环境 sys_sjgl_sjzt mc/ms 字段双 UTF-8 编码还原
-- 作用：sys_sjgl_sjzt（数据源表）的 mc（名称）/ms（描述）字段中特定记录的中文被
--       二次 UTF-8 编码污染——"默认"的 UTF-8 字节 E9BB98E8AEA4 被当成 Latin-1
--       每个字节再加 C2/C3 前缀，变成 C3A9C2BBCB9CC3A8C2AEC2A4 双编码，
--       Java 应用读出来显示为 é»˜è®¤ 而不是"默认"。
-- 根因：历史脚本用 CHARSET=latin1 写入包含中文的 VARCHAR，MySQL 自动 UTF-8→Latin1
--       编码转换后，再被当成 Latin1→UTF8mb4 转回，两个 round trip 多了一层 C2/C3 前缀。
-- 证据：HEX(kettle_default.mc) = C3A9C2BBCB9CC3A8C2AEC2A46B6574746C65
--       正确应为                = E9BB98E8AEA46B6574746C65（默认kettle）
-- 幂等：HEX(mc) REGEXP '^(C3|C2)' 只匹配双编码特征字节（C2/C3 是 Latin-1 转 UTF-8 的固定前缀）
UPDATE sys_sjgl_sjzt SET
  mc = CONVERT(CAST(CONVERT(mc USING latin1) AS BINARY) USING utf8mb4),
  ms = CONVERT(CAST(CONVERT(ms USING latin1) AS BINARY) USING utf8mb4)
WHERE HEX(mc) REGEXP BINARY '^(C3|C2)' OR HEX(ms) REGEXP BINARY '^(C3|C2)';

-- 【2026-12-15 补丁 17】数据对象 lbsql 里的 SQL 表名大写 -> 小写（通知公告等下拉数据源 500）
-- 作用：把 sys_sjgl_tyzd.lbsql 中硬编码的大写物理表名替换为小写，与补丁14已改的小写物理表名对齐。
-- 根因：my 宿主 3306 lower_case_table_names=0 区分大小写；补丁14 把物理表 SYS_SJGL_GRBJ 等改为小写后，
--       配置层 lbsql 仍写 'from SYS_SJGL_GRBJ'（字典数据源/下拉），执行报 Table 'sjsj2_zs.SYS_SJGL_GRBJ' doesn't exist，
--       #39 通知公告报错 / #43 系统不可用均由此链引发。仅替换确认为物理表名的大写 token；
--       zdzdlb 里的大写（SYS_COMMON_LJPD 等）是字典编码，不是表名，禁止 LOWER 整字段。
-- 来源：本地 master 2840e4fc（#43）独有；并入主线时因与 kettle 线补丁15编号撞车，重编号为补丁17（两补丁内容均保留）。
-- 幂等：WHERE BINARY LIKE 限定仅含大写的行执行 REPLACE，已是小写或 ys(=1) 无大写残留时跳过，重跑安全。
-- 备份：变更前 sys_sjgl_tyzd 已备份至 sjsj2_backup.bak_20261215_sys_sjgl_tyzd_lbsql。
-- ------------------------------------------------------------
UPDATE sys_sjgl_tyzd SET lbsql = REPLACE(lbsql,'SYS_SJGL_GRBJ','sys_sjgl_grbj') WHERE BINARY lbsql LIKE '%SYS_SJGL_GRBJ%';
UPDATE sys_sjgl_tyzd SET lbsql = REPLACE(lbsql,'SYS_QX_FWQ','sys_qx_fwq') WHERE BINARY lbsql LIKE '%SYS_QX_FWQ%';
UPDATE sys_sjgl_tyzd SET lbsql = REPLACE(lbsql,'SYS_SJGL_SJDX','sys_sjgl_sjdx') WHERE BINARY lbsql LIKE '%SYS_SJGL_SJDX%';
UPDATE sys_sjgl_tyzd SET lbsql = REPLACE(lbsql,'SYS_ZNJH_JHRW','sys_znjh_jhrw') WHERE BINARY lbsql LIKE '%SYS_ZNJH_JHRW%';

-- ------------------------------------------------------------
-- 【2026-12-16 补丁 18】sqlmb 中 ${sql.xxx} 变量名与 sys.searchkey 被历史 LOWER() 改坏还原（#47）
-- 作用：还原 sys_sjgl_sjdx.sqlmb 里被全字段 LOWER() 误改的 beetl 变量名 ${sql.selectField}/
--       ${sql.whereStr}/${sql.authWhere}/${sql.orderBy} 及 sys.searchKey。
-- 根因：补丁15只处理了 @xxx 标签和 isempty( 函数，遗漏了 ${sql.xxx} 变量引用和 sys.searchKey——
--       变量小写时渲染为空值，导致 SYS_SJGL_GRBJ 报 "cai_dqyh, from ..." druid SQL 语法错误
--       （非 TAG_NOT_FOUND，是补丁15修复后暴露的第二层问题）。#47 现场 ys 库实测确认。
-- 幂等：每组 REPLACE 独立 UPDATE，WHERE LIKE BINARY 限定仅含小写变量的行执行；已是驼峰时跳过。
-- 备份：ys 3306.sjsj2_dev.sys_sjgl_sjdx 变更前行级备份至 sjsj2_backup.sjsj2_dev_sjdx_20261216_issue47。
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjdx SET sqlmb = REPLACE(sqlmb,'${sql.selectfield}','${sql.selectField}') WHERE sqlmb LIKE BINARY '%${sql.selectfield}%';
UPDATE sys_sjgl_sjdx SET sqlmb = REPLACE(sqlmb,'${sql.wherestr}','${sql.whereStr}') WHERE sqlmb LIKE BINARY '%${sql.wherestr}%';
UPDATE sys_sjgl_sjdx SET sqlmb = REPLACE(sqlmb,'${sql.authwhere}','${sql.authWhere}') WHERE sqlmb LIKE BINARY '%${sql.authwhere}%';
UPDATE sys_sjgl_sjdx SET sqlmb = REPLACE(sqlmb,'${sql.orderby}','${sql.orderBy}') WHERE sqlmb LIKE BINARY '%${sql.orderby}%';
UPDATE sys_sjgl_sjdx SET sqlmb = REPLACE(sqlmb,'sys.searchkey','sys.searchKey') WHERE sqlmb LIKE BINARY '%sys.searchkey%';

-- ------------------------------------------------------------
-- 【2026-12-17 补丁 19】数据对象 ljq 拦截器旧包名 cn.benma666 -> cn.trimdata 全量迁移（#51）
-- 作用：修复数据对象页 Query 弹窗"没有配置对应的sql模板：zdList"。
-- 根因：ys 运行库 sjsj2_dev 从 sb2/cn.benma666 历史继承，43 条 sys_sjgl_sjdx.ljq
--       残留旧包名 cn.benma666.*，而运行 jar(0.5.0) 与仓库基线 01_schema_base.sql
--       均为 cn.trimdata.*。LjqManager 按 ljq 反射加载拦截器时 Class.forName
--       (cn.benma666...) 失败→回退默认 Ljq→DefaultLjq.getSql 去找不存在的
--       "zdList" SQL 模板→抛"没有配置对应的sql模板：zdList"。字典对象
--       SYS_SJGL_TYZD/SYS_SJGL_DZD(TyzdLjq) 首当其冲，数据对象页下拉字典全挂。
-- 证据：浏览器点 Query 弹窗 + HTTP 400 响应体 ljq="cn.benma666.sjsj.ljq.sjgl.TyzdLjq"；
--       ys jar myutils-spring-boot-starter-0.5.0 内仅 cn/trimdata/.../TyzdLjq.class；
--       仓库 01_schema_base.sql cn.benma666 命中数=0。
-- 幂等：只替换仍含 cn.benma666. 前缀的行；已是 cn.trimdata. 时 WHERE 不命中，重跑安全。
-- 对齐基线：01_schema_base.sql 全量使用 cn.trimdata.*（含 jar 中不存在的历史废弃类），
--           本补丁按同规则整段替换，废弃类维持其原有"回退默认"行为，无新增副作用。
-- 备份：变更前 sjsj2_dev.sys_sjgl_sjdx 中 43 条残留行已备份至
--       sjsj2_backup.bak_20261217_issue51_sjdx（可回滚）。
-- ------------------------------------------------------------
UPDATE sys_sjgl_sjdx
SET ljq = REPLACE(ljq, 'cn.benma666.', 'cn.trimdata.'),
    gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE ljq LIKE 'cn.benma666.%';

-- ------------------------------------------------------------
-- 【2026-12-18 补丁 21】通知公告正文图片/附件下载URL规范化（#54）
-- 作用：把公告 46C58B01399E4A0AB1D319351D66141C 正文 nr 里历史下载URL统一为
--       ##urlRoot## 占位符格式，前端 MyDocument 渲染前替换为当前 baseURL 绝对路径。
-- 现象：ys 演示环境(前端 /sjds/ 子路径)通知公告图片破图、附件打不开；my 环境正常。
-- 根因：ys 运行库该公告正文被人改成相对路径+路径式接口 ../sjds-ht/default/SYS_QX_QTQX/download?yobj.id=，
--       在 hash 路由 /sjds/#/KFZFW/TZGG 下解析为 /sjds-ht/...，nginx rewrite 后后端返回 HTTP 400；
--       基线 01_schema_base.sql 存的 sjsj-ht/default?... 相对路径在 /sjds/ 子路径下同样会解析为
--       /sjds/sjsj-ht/... 而失效。两种相对写法都依赖页面上下文，跨环境拷贝必坏。
-- 修法：统一改为 ##urlRoot##default?sjdx.dxdm=SYS_QX_QTQX&sys.cllx=download&yobj.id=...
--       （HTML 属性内 & 转义为 &amp;），前端替换为绝对 /<context>/default?...，
--       my(/sjsj-ht /sjds-ht) 与 ys 实测均 HTTP 200 image/jpeg|audio/mpeg。
-- 幂等：WHERE 仅匹配两种历史脏格式，替换后不再命中；重复执行无副作用。
-- 备份：变更前行已备份至 sjsj2_backup.bak_20261218_issue54_grbj（ys 3316）。
-- ------------------------------------------------------------
UPDATE sys_sjgl_grbj
SET nr = REPLACE(
          REPLACE(nr,
            '../sjds-ht/default/SYS_QX_QTQX/download?yobj.id=',
            '##urlRoot##default?sjdx.dxdm=SYS_QX_QTQX&amp;sys.cllx=download&amp;yobj.id='),
          'sjsj-ht/default?sjdx.dxdm=SYS_QX_QTQX&amp;sys.cllx=download&amp;yobj.id=',
          '##urlRoot##default?sjdx.dxdm=SYS_QX_QTQX&amp;sys.cllx=download&amp;yobj.id='),
    gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE id = '46C58B01399E4A0AB1D319351D66141C'
  AND (nr LIKE '%../sjds-ht/%' OR nr LIKE '%sjsj-ht/default?%');

-- ------------------------------------------------------------
-- 作业管理操作列宽度不再用单对象 SQL 配置（#54 修订）：
--   原补丁22给 KETTLE_GLPT_ZYGL 配 width=320，用户反馈过宽且治标不治本。
--   列宽上限已提为前端全局配置参数 options.column.maxWidth=250px（见 web/sjsj-vue3-ts/src/plugins/vxe-table.ts），
--   所有列表页操作列统一生效，无需逐对象配置，故撤销该补丁。
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- 【2026-12-21 补丁 23】"获取公网ip"作业 HTTP client 2 报 SSL 证书不匹配（#60）
-- 作用：把 Kettle 资源库中获取公网ip转换(TRANSFORMATION=1)的 HTTP client 2 步骤
--       (ID_STEP=55) 的 url 属性由 https://benma666.cn/myip 改为 https://trimdata.cn/myip。
-- 现象：ys 演示环境作业每 5 分钟循环报
--       "Unable to get result from specified URL : https://benma666.cn/myip"
--       "Certificate for <benma666.cn> doesn't match any of the subject alternative
--        names: [trimdata.cn, www.trimdata.cn]"，HTTP client 2 以 E=1 失败，
--       后续"设置变量"收不到行，公网 IP 取不到，aliyun-dns 更新链路失效。
-- 根因：benma666.cn 的 TLS 证书 SAN 仅含 trimdata.cn / www.trimdata.cn，不含
--       benma666.cn；Kettle HTTP client 2.0 按默认 SSL 校验访问该域名时主机名
--       校验失败。该 URL 是历史遗留，域名已迁到 trimdata.cn 但资源库步骤未同步。
-- 修法：改用已实测 200 且返回公网 IP 的 https://trimdata.cn/myip（同证书 SAN 内）。
-- 幂等：WHERE 限定仅 VALUE_STR 仍为旧 URL 时更新，重跑无副作用。
-- 影响库：kettle_default.r_step_attribute（Kettle 资源库），不动业务库数据。
-- 备份：变更前 ys 3316 该行已备份至 sjsj2_backup.bak_20261221_issue60_r_step_attribute。
-- ------------------------------------------------------------
UPDATE kettle_default.r_step_attribute
SET VALUE_STR = 'https://trimdata.cn/myip'
WHERE ID_STEP_ATTRIBUTE = 1175
  AND ID_TRANSFORMATION = 1
  AND ID_STEP = 55
  AND CODE = 'url'
  AND VALUE_STR = 'https://benma666.cn/myip';

-- ------------------------------------------------------------
-- 【2026-12-21 补丁 24】"获取公网ip"作业发件邮箱域名 benma666.cn→trimdata.cn（#60 用户回复）
-- 作用：把 Kettle 资源库中获取公网ip转换(TRANSFORMATION=1)的"获取变量"步骤
--       (ID_STEP=61) 的 yx_zh（发件账号，ID_STEP_ATTRIBUTE=1326）由
--       test@benma666.cn 改为 test@trimdata.cn。
-- 根因：benma666.cn 域名已弃用（与补丁23 的 URL 同源迁移），发件账号域名随之变更。
--       注意：smtp.exmail.qq.com 凭据认证仍报 535，需用户提供 trimdata.cn 邮箱的有效
--       密码后另行更新 step60 的 auth_password；本补丁只改域名，不影响认证逻辑。
-- 幂等：WHERE 限定仅 VALUE_STR 仍为旧邮箱时更新，重跑无副作用。
-- 影响库：kettle_default.r_step_attribute（Kettle 资源库），不动业务库数据。
-- 备份：变更前 ys 3316 该行已备份至 sjsj2_backup.bak_20261221_issue60_email。
-- ------------------------------------------------------------
UPDATE kettle_default.r_step_attribute
SET VALUE_STR = 'test@trimdata.cn'
WHERE ID_STEP_ATTRIBUTE = 1326
  AND ID_TRANSFORMATION = 1
  AND ID_STEP = 61
  AND CODE = 'field_variable'
  AND NR = 1
  AND VALUE_STR = 'test@benma666.cn';

-- ------------------------------------------------------------
-- 【2026-12-21 补丁 25】"获取公网ip"作业 myip 接口返回多字段导致 dqip 非法 / DNS 更新 400（#46/#60）
-- 作用：修 JavaScript2(step57, ID_STEP_ATTRIBUTE=1224) 的 zxip1 提取——myip 接口
--       (https://trimdata.cn/myip) 现返回逗号分隔多字段(如 1.2.3.4,1.2.3.4,host:443,,,host)，
--       旧脚本 trim(result) 把整串当 IP，导致：① dqip 变量非法；② aliyun-dns 的 A 记录值
--       传入整串 → 阿里云返回 code:400 "The DNS record is invalid or in the wrong format"。
--       改为只取第一个逗号前字段作为 IP。
-- 现象：my 环境 #46 用户 12-17 日志 "当前主机公网IP为：${dqip}"、code:400 DNS record invalid。
-- 根因：接口返回格式变化，作业脚本未按新格式解析。
-- 幂等：WHERE 限定 VALUE_STR 仍含旧表达式 trim(result) 时更新，重跑无副作用。
-- 影响库：当前 kettle 资源库 r_step_attribute（Kettle 资源库），不动业务库数据。
-- 备份：变更前两库该行已备份至 sjsj2_backup.bak_20261221_issue46_js。
-- ------------------------------------------------------------
UPDATE kettle_default.r_step_attribute
SET VALUE_STR = REPLACE(VALUE_STR, 'trim(result)', 'trim(result.split('','')[0])')
WHERE ID_STEP_ATTRIBUTE = 1224
  AND ID_TRANSFORMATION = 1
  AND ID_STEP = 57
  AND CODE = 'jsScript_script'
  AND VALUE_STR LIKE '%trim(result)%';

-- ------------------------------------------------------------
-- 【2026-12-21 补丁 26】"获取公网ip"作业 myip 接口内网回显导致 DNS 被写成内网 IP（#46/#60）
-- 作用：把 step55(HTTP client 2, ID_STEP_ATTRIBUTE=1175) 的 url 由
--       https://trimdata.cn/myip 改为 https://ip.3322.net。
-- 现象：补丁25 修好 dqip 格式后，作业 aliyun-dns 把 trimdata.cn 的 A 记录写成了
--       192.168.1.21（内网 IP），导致域名外网不可访问。实测已紧急恢复为 8.138.223.167。
-- 根因：trimdata.cn/myip 是宝塔 nginx 的 $remote_addr 回显接口，从内网访问必然返回
--       客户端内网 IP（192.168.1.21,...），不是服务器公网出口 IP。服务器真实公网出口
--       IP 为 27.10.218.149（ip.3322.net / myip.ipip.net 实测一致）。
-- 修法：改用 ip.3322.net（国内老牌 DDNS 服务，实测服务器可达、返回纯公网 IP 文本，
--       兼容现有 trim(result.split(',')[0]) 解析）。
-- 幂等：WHERE 限定 VALUE_STR 仍为旧 URL 时更新，重跑无副作用。
-- 影响库：当前 kettle 资源库 r_step_attribute，不动业务库数据。
-- 备份：变更前两库该行已备份至 sjsj2_backup.bak_20261221_issue46_js。
-- 注意：恢复作业后 DDNS 会把 trimdata.cn 指向真实公网出口 IP 27.10.218.149；
--       若需固定指向其他 IP（如 CDN 8.138.223.167），请勿启用该 DDNS 作业。
-- ------------------------------------------------------------
UPDATE kettle_default.r_step_attribute
SET VALUE_STR = 'https://ip.3322.net'
WHERE ID_STEP_ATTRIBUTE = 1175
  AND ID_TRANSFORMATION = 1
  AND ID_STEP = 55
  AND CODE = 'url'
  AND VALUE_STR = 'https://trimdata.cn/myip';

-- ------------------------------------------------------------
-- 【2026-12-22 补丁 27】my 库验证码权限 QTQX_MRDL_scyzm 的 fqx 为空导致权限树错位（工单27）
-- 作用：把 my 库 sys_qx_qxxx 中验证码权限的 fqx 从 NULL 修正为父节点 QTQX_MRDL（默认登陆）的 id，
--       权限信息页/角色授权树不再把"生成验证码"误显示为根级菜单，权限树层级恢复与 ys 库一致。
-- 现象：my 环境权限树根节点多出"生成验证码"，与"数据世界/数据大师/资源智用/其他权限"并列；
--       角色授权弹窗的权限树因此显得"乱了"。权限信息页其余节点正常。
-- 根因：补丁8（2026-12-13）INSERT 验证码权限时 fqx 写死为 NULL（当作根节点插入）；同一权限在 ys 库
--       fqx=29DB855EDC804553ABD4B2EC056814FE（QTQX_MRDL 默认登陆），其兄弟节点 wxdl/sxyhqx/yhtc/yhdl
--       的 fqx 也都指向该 id。只有 my 库这条是 NULL，前端 buildTree 把它当作根节点挂到顶层，形成错位。
-- 修法：UPDATE 该权限 fqx 为 QTQX_MRDL 的 id（从 dm 子查询取，避免硬编码），与 ys 库及兄弟节点保持一致。
-- 幂等：WHERE 限定 dm='QTQX_MRDL_scyzm' 且 fqx IS NULL，重跑无副作用；已修正则跳过。
-- 影响库：my 业务库 sjsj2_zs（3306）的 sys_qx_qxxx 单行，不动 ys 库（ys 该值本就正确）。
-- 备份：变更前该行已备份至 sjsj2_backup.bak_20261222_issue27_scyzm。
-- ------------------------------------------------------------
UPDATE sys_qx_qxxx c
  JOIN sys_qx_qxxx p ON p.dm = 'QTQX_MRDL'
SET c.fqx = p.id,
    c.gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE c.dm = 'QTQX_MRDL_scyzm'
  AND c.fqx IS NULL;

-- ------------------------------------------------------------
-- 【2026-12-24 补丁 28】验证码权限 QTQX_MRDL_scyzm 名称双重编码乱码（工单27）
-- 作用：把 my 库 sys_qx_qxxx 中验证码权限的 mc 从乱码修正为"生成验证码"，
--       角色授权树/权限信息树中该节点恢复显示正确中文。
-- 现象：角色授权弹窗展开「其他权限→默认登陆」后，验证码节点显示为 ç”ŸæˆéªŒè¯ç 。
-- 根因：该行入库时 UTF-8 字节被按 Windows-1252 解码后再以 UTF-8 存储（mojibake），
--       全表仅此一行受影响；补丁27 只修 fqx，未修 mc。
-- 幂等：WHERE 限定 dm='QTQX_MRDL_scyzm' AND mc LIKE 'ç%'，重跑 affected=0。
-- 影响库：my 业务库 sjsj2_zs（3306）单行，不动 ys 库。
-- 备份：变更前该行已备份至 sjsj2_backup.bak_20261224_issue27_scyzm_mc。
-- ------------------------------------------------------------
UPDATE sys_qx_qxxx c
SET c.mc = '生成验证码',
    c.cjrxm = '管理员',
    c.gxsj = DATE_FORMAT(NOW(), '%Y%m%d%H%i%s')
WHERE c.dm = 'QTQX_MRDL_scyzm'
  AND c.mc LIKE 'ç%';

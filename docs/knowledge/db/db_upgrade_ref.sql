-- ============================================================================
-- 数据库升级与 Oracle 迁移参考（非本系统执行入口，分节执行）
-- 本文件由多个同源 SQL 合并而成（2026-12-11 docs 治理），按节独立执行。
-- 各节保留原文件的 USE / CREATE DATABASE 语句，请勿整份一次性执行；
-- 历史原文可由 git log --all --diff-filter=D -- <原路径> 回溯。
-- ============================================================================

-- ============ 节：MySQL 系统升级脚本（sjsj2_zs -> sjsj2_dev）（来源：docs/knowledge/db/mysql/upscript.sql）============

-- -------------------------------------------------------------------
-- ---------- 系统升级部署脚本（不换用户），先完整备份线上库，避免数据丢失------------------------
-- -------------------------------------------------------------------
-- - 表结构变化、数据规则变化还是需要单独变更
-- - 本脚本默认线上库用户为sjsj2_zs，将本地数据库导入到sjsj2_dev中，然后支持本脚本进行数据库升级，若用户不一致需要修改本脚本
-- - 本脚本在sjsj2_dev（即本地库的备份库）用户下执行

-- -- 本地会新增，线上存在的数据全部以线上为准的场景，将本地新增的插入线上库----------
-- 编号生成,将新增变化插入原库
insert into sjsj2_zs.sys_sjgl_bhsc
select * from sjsj2_dev.sys_sjgl_bhsc t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_bhsc t1 where t1.id=t.id
    );

-- 新增的应用
insert into sjsj2_zs.sys_qx_app(ID,CJSJ,GXSJ,YXX,PX,KZXX,CJRXM,CJRDM,CJRDWMC,CJRDWDM,DM,MC,MS,JP,QP,SJY,LB,BB,DZ,ZT,MM,ZDDLMS,FWDK,TZDK)
select ID,CJSJ,GXSJ,YXX,PX,KZXX,CJRXM,CJRDM,CJRDWMC,CJRDWDM,DM,MC,MS,JP,QP,SJY,LB,BB,DZ,ZT,MM,ZDDLMS,FWDK,TZDK from sjsj2_dev.sys_qx_app t
where not exists (
        select 1 from sjsj2_zs.sys_qx_app t1 where t1.id=t.id
    );

-- --- 线上存在修改部分数据的场景，且应以线上为准的。
-- --- 增量相关表数据，本地开发过程中不能物理删除，只能进行逻辑删除，不然升级时无法判断删除的数据，线上相关数据不会被删除。
-- --- 通过主键和更新时间过滤先删除线上本地存在的数据，然后增量导入本地数据，本地存在的，线上进行修改时必须同步修改本地相关数据，后续其他部署都是以本地数据为准

-- 删除本地存在且本地更新时间不比线上更新时间小的数据项
select *
-- delete
from sjsj2_zs.sys_sjgl_tyzd t where exists (
                                         select 1 from sjsj2_dev.sys_sjgl_tyzd t1 where t1.id=t.id and t1.gxsj>t.gxsj
                                     );
insert into sjsj2_zs.sys_sjgl_tyzd(ID,CJSJ,GXSJ,YXX,PX,KZXX,CJRXM,CJRDM,CJRDWMC,CJRDWDM,DM,MC,MS,JP,QP,ZDLB,BZZD,LBSQL,SJLY,UPNODE,CACHE,SJDJ,MD5)
select ID,CJSJ,GXSJ,YXX,PX,KZXX,CJRXM,CJRDM,CJRDWMC,CJRDWDM,DM,MC,MS,JP,QP,ZDLB,BZZD,LBSQL,SJLY,UPNODE,CACHE,SJDJ,MD5 from sjsj2_dev.sys_sjgl_tyzd t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_tyzd t1 where t1.id=t.id
    )
      -- and t.gxsj>='20221005092822'
order by t.gxsj desc;

-- 大字典
select *
-- delete
from sjsj2_zs.sys_sjgl_dzd t where exists (
                                           select 1 from sjsj2_dev.sys_sjgl_dzd t1 where t1.id=t.id and t1.gxsj>t.gxsj
                                       );
insert into sjsj2_zs.sys_sjgl_dzd(id,dm,px,zdlb,mc,ms,bzzd,cjsj,gxsj,sjly,upnode,yxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,kzxx,sjdj)
select id,dm,px,zdlb,mc,ms,bzzd,cjsj,gxsj,sjly,upnode,yxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,kzxx,sjdj from sjsj2_dev.sys_sjgl_dzd t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_dzd t1 where t1.id=t.id
    )
      -- and t.gxsj>='20221005092822'
order by t.gxsj desc;

-- 文档资料
delete from sjsj2_zs.sys_sjgl_grbj t where exists (
                                                   select 1 from sjsj2_dev.sys_sjgl_grbj t1 where t1.id=t.id and t1.gxsj>t.gxsj
                                               );
insert into sjsj2_zs.sys_sjgl_grbj
select * from sjsj2_dev.sys_sjgl_grbj t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_grbj t1 where t1.id=t.id
    );

-- 数据字段
select *
-- delete
from sjsj2_zs.sys_sjgl_sjzd t where
    exists (
            select 1 from sjsj2_dev.sys_sjgl_sjzd t1 where t1.id=t.id and t1.gxsj>t.gxsj
        )
-- and t.id in ('3E2EBF693D9147B6B838B33B8DECD184')
;
insert into sjsj2_zs.sys_sjgl_sjzd(zddm,yszddm,zdmc,px,kjlx,zdkd,cxzs,cxms,lbzs,xzzs,bjzs,yxbj,bjbt,xqzs,bzzd,mbzs,yxx,sjdx,zdms,zdjp,zdqp,zdlx,zdcd,cxmrz,xzmrz,zdzdlb,ZDYWLB,zddx,zdfy,yxpx,cxbt,zydj,zdts,cssl,qcbh,cjsj,gxsj,id,kzxx)
select zddm,yszddm,zdmc,px,kjlx,zdkd,cxzs,cxms,lbzs,xzzs,bjzs,yxbj,bjbt,xqzs,bzzd,mbzs,yxx,sjdx,zdms,zdjp,zdqp,zdlx,zdcd,cxmrz,xzmrz,zdzdlb,ZDYWLB,zddx,zdfy,yxpx,cxbt,zydj,zdts,cssl,qcbh,cjsj,gxsj,id,kzxx from sjsj2_dev.sys_sjgl_sjzd t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_sjzd t1 where t1.id=t.id
    )
-- and t.id in ('3E2EBF693D9147B6B838B33B8DECD184')
      --	 and t.gxsj>='20221026145848'
order by t.gxsj desc
;

-- 删除本地存在的对象
select *
-- delete
from sjsj2_zs.sys_sjgl_sjdx t where
    exists (
            select 1 from sjsj2_dev.sys_sjgl_sjdx t1 where t1.id=t.id and t1.gxsj>t.gxsj
        );
-- 导入本地对象
insert into sjsj2_zs.sys_sjgl_sjdx(dxdm,dxmc,px,dxms,dxzy,dxlb,dxlx,dxzt,dxgs,jtdx,zjzd,qxzd,zlzd,qczd,jyzd,pczd,yxxzd,fytjxs,mrpx,cscx,cxtj,bjxh,ljq,zddrsql,sqlmb,cjsj,gxsj,zydj,yxx,kzxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,dxjp,dxqp,id)
select dxdm,dxmc,px,dxms,dxzy,dxlb,dxlx,dxzt,dxgs,jtdx,zjzd,qxzd,zlzd,qczd,jyzd,pczd,yxxzd,fytjxs,mrpx,cscx,cxtj,bjxh,ljq,zddrsql,sqlmb,cjsj,gxsj,zydj,yxx,kzxx,cjrxm,cjrdm,cjrdwmc,cjrdwdm,dxjp,dxqp,id from sjsj2_dev.sys_sjgl_sjdx t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_sjdx t1 where t1.id=t.id
    )
      --	  and t.gxsj>='20221005092822'
order by t.gxsj desc
;

-- 删除本地存在的权限
delete from sjsj2_zs.sys_qx_qxxx t where
    exists (
            select 1 from sjsj2_dev.sys_qx_qxxx t1 where t1.id=t.id
                                                     and t1.gxsj>t.gxsj
        );
-- 导入本地权限
insert into sjsj2_zs.sys_qx_qxxx(fqx,dm,mc,ms,lx,ssyy,zcsjd,bz,dzlx,dkfs,sjdx,dz,tb,px,yxx,gxsj,id,kzxx,cjsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,mcjp,mcqp)
select fqx,dm,mc,ms,lx,ssyy,zcsjd,bz,dzlx,dkfs,sjdx,dz,tb,px,yxx,gxsj,id,kzxx,cjsj,cjrxm,cjrdm,cjrdwmc,cjrdwdm,mcjp,mcqp from sjsj2_dev.sys_qx_qxxx t
where not exists (
        select 1 from sjsj2_zs.sys_qx_qxxx t1 where t1.id=t.id
    )
--		  and t.gxsj>='20221029121621'
order by t.gxsj desc
;


-- 删除本地存在的角色权限关联
delete from sjsj2_zs.sys_qx_jsqxgl t where
    exists (
            select 1 from sjsj2_dev.sys_qx_jsqxgl t1 where t1.id=t.id and t1.gxsj>t.gxsj
        );
-- 导入本地角色权限关联
insert into sjsj2_zs.sys_qx_jsqxgl
select * from sjsj2_dev.sys_qx_jsqxgl t
where not exists (
        select 1 from sjsj2_zs.sys_qx_jsqxgl t1 where t1.id=t.id
    );

-- 删除本地存在的用户授权
delete from sjsj2_zs.sys_qx_yhjsgl t where
    exists (
            select 1 from sjsj2_dev.sys_qx_yhjsgl t1 where t1.id=t.id and t1.gxsj>t.gxsj
        );
-- 导入本地用户授权
insert into sjsj2_zs.sys_qx_yhjsgl
select * from sjsj2_dev.sys_qx_yhjsgl t
where not exists (
        select 1 from sjsj2_zs.sys_qx_yhjsgl t1 where t1.id=t.id
    );

-- 删除本地存在的角色
delete from sjsj2_zs.sys_qx_jsxx t where
    exists (
            select 1 from sjsj2_dev.sys_qx_jsxx t1 where t1.id=t.id and t1.gxsj>t.gxsj
        );
-- 导入本地角色
insert into sjsj2_zs.sys_qx_jsxx
select * from sjsj2_dev.sys_qx_jsxx t
where not exists (
        select 1 from sjsj2_zs.sys_qx_jsxx t1 where t1.id=t.id
    );

-- 删除本地存在的用户
delete from sjsj2_zs.sys_qx_yhxx t where
    exists (
            select 1 from sjsj2_dev.sys_qx_yhxx t1 where t1.id=t.id and t1.gxsj>t.gxsj
        );
-- 导入本地用户
insert into sjsj2_zs.sys_qx_yhxx
select * from sjsj2_dev.sys_qx_yhxx t
where not exists (
        select 1 from sjsj2_zs.sys_qx_yhxx t1 where t1.id=t.id
    );
/*
-- 删除本地存在的文件
delete from sjsj2_zs.sys_sjgl_file t where
exists (
select 1 from sjsj2_dev.sys_sjgl_file t1 where t1.id=t.id and t1.gxsj>t.gxsj
);
*/
-- 导入本地文件
insert into sjsj2_zs.sys_sjgl_file
select * from sjsj2_dev.sys_sjgl_file t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_file t1 where t1.id=t.id
    );

-- 删除本地存在的大字段表数据
delete from sjsj2_zs.sys_sjgl_blob t where
    exists (
            select 1 from sjsj2_dev.sys_sjgl_blob t1 where t1.id=t.id and t1.gxsj>t.gxsj
        );
-- 导入本地大字段表数据
insert into sjsj2_zs.sys_sjgl_blob
select * from sjsj2_dev.sys_sjgl_blob t
where not exists (
        select 1 from sjsj2_zs.sys_sjgl_blob t1 where t1.id=t.id
    );

-- ============ 节：Oracle 系统升级脚本（sjsj1 -> sjsj）（来源：docs/knowledge/db/oracle/upscript.sql）============

---------------------------------------------------------------------
------------系统升级部署脚本（不换用户），先完整备份线上库，避免数据丢失------------------------
---------------------------------------------------------------------
---表结构变化、数据规则变化还是需要单独变更
---本脚本默认线上库用户为sjsj1，将本地数据库导入到sjsj中，然后支持本脚本进行数据库升级，若用户不一致需要修改本脚本
---本脚本在sjsj（即本地库的备份库）用户下执行

----------------oracle数据备份与还原---------------------------------------
-- 远程导出数据：exp sjsj2_dev/Sjsj_123@192.168.1.22/xe file=F:\SJSJ2_DEV.dmp owner=('sjsj2_dev')
-- exp sjsj2_dev/Sjsj_123@127.0.0.1/xe OWNER=SJSJ2_DEV,SJSJ1,KETTLE5 file=/mydata/data/sjsj/20220825/SJSJ2_DEV.dmp
-- imp userid=sjsj2_dev/Sjsj_123@192.168.1.22/xe fromuser=sjsj2_dev touser=sjsj2_dev ignore=y file=F:\data\sjsj\20220823\sjsj2_dev.dmp buffer=512000000
-- imp userid=sjsj2_dev/Sjsj_123@192.168.1.22/xe fromuser=sjsj1 touser=sjsj1 ignore=y file=F:\data\sjsj\20220823\SJSJ1.dmp buffer=512000000
-- imp userid=sjsj2_dev/Sjsj_123@127.0.0.1/xe fromuser=sjsj2_dev touser=sjsj2_dev1 ignore=y file=/mydata/data/sjsj/20220824/SJSJ2_DEV.dmp buffer=512000000
-- imp userid=sjsj2_dev/Sjsj_123@127.0.0.1/xe fromuser=sjsj1 touser=sjsj1 ignore=y file=/mydata/data/sjsj/20220823/SJSJ1.dmp buffer=512000000
-- imp userid=sjsj2_dev/Sjsj_123@127.0.0.1/xe fromuser=kettle_default touser=kettle5 ignore=y file=/mydata/data/sjsj/20220823/SJSJ1.dmp buffer=512000000
-- 远程导入数据：imp userid=sjsj/sjsj@127.0.0.1/mydb fromuser=sjsj2_dev touser=sjsj2_dev ignore=y file=F:\data\sjsj\20220727\SJSJ2_DEV.dmp buffer=512000000
-- 远程备份重要数据：exp sjsj2_dev/sjsj_123@127.0.0.1/mydb file=d:\sjsj2_dev.dmp tables=(sys_sjgl_bhsc,sys_qx_app,sys_sjgl_tyzd,sys_sjgl_dzd,sys_sjgl_grbj,sys_sjgl_sjzd,sys_sjgl_sjdx,sys_qx_jsqxgl,sys_qx_yhjsgl,sys_qx_jsxx,sys_qx_yhxx,sys_qx_qxxx,sys_sjgl_blob)


----本地会新增，线上存在的数据全部以线上为准的场景，将本地新增的插入线上库----------
--编号生成,将新增变化插入原库
insert into sjsj1.sys_sjgl_bhsc
select * from sjsj.sys_sjgl_bhsc t
where not exists (
select 1 from sjsj1.sys_sjgl_bhsc t1 where t1.id=t.id
);
--新增的应用
insert into sjsj1.sys_qx_app
select * from sjsj.sys_qx_app t
where not exists (
select 1 from sjsj1.sys_qx_app t1 where t1.id=t.id
);

-----线上存在修改部分数据的场景，且应以线上为准的。
-----增量相关表数据，本地开发过程中不能物理删除，只能进行逻辑删除，不然升级时无法判断删除的数据，线上相关数据不会被删除。
-----通过主键和更新时间过滤先删除线上本地存在的数据，然后增量导入本地数据，本地存在的，线上进行修改时必须同步修改本地相关数据，后续其他部署都是以本地数据为准

--删除本地存在且本地更新时间不比线上更新时间小的数据项
delete from sjsj1.sys_sjgl_tyzd t where exists (
select 1 from sjsj.sys_sjgl_tyzd t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
insert into sjsj1.sys_sjgl_tyzd
select * from sjsj.sys_sjgl_tyzd t
where not exists (
select 1 from sjsj1.sys_sjgl_tyzd t1 where t1.id=t.id
);

--大字典
delete from sjsj1.sys_sjgl_dzd t where exists (
select 1 from sys_sjgl_dzd t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
insert into sjsj1.sys_sjgl_dzd
select * from sjsj.sys_sjgl_dzd t
where not exists (
select 1 from sjsj1.sys_sjgl_dzd t1 where t1.id=t.id
);

--文档资料
delete from sjsj1.sys_sjgl_grbj t where exists (
select 1 from sjsj.sys_sjgl_grbj t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
insert into sjsj1.sys_sjgl_grbj
select * from sjsj.sys_sjgl_grbj t
where not exists (
select 1 from sjsj1.sys_sjgl_grbj t1 where t1.id=t.id
);

--数据字段
delete from sjsj1.sys_sjgl_sjzd t where
exists (
select 1 from sjsj.sys_sjgl_sjzd t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
insert into sjsj1.sys_sjgl_sjzd
select * from sjsj.sys_sjgl_sjzd t
where not exists (
select 1 from sjsj1.sys_sjgl_sjzd t1 where t1.id=t.id
);

--删除本地存在的对象
delete from sjsj1.sys_sjgl_sjdx t where
exists (
select 1 from sjsj.sys_sjgl_sjdx t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
--导入本地对象
insert into sjsj1.sys_sjgl_sjdx
select * from sjsj.sys_sjgl_sjdx t
where not exists (
select 1 from sjsj1.sys_sjgl_sjdx t1 where t1.id=t.id
);

--删除本地存在的角色权限关联
delete from sjsj1.sys_qx_jsqxgl t where
exists (
select 1 from sjsj.sys_qx_jsqxgl t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
--导入本地角色权限关联
insert into sjsj1.sys_qx_jsqxgl
select * from sjsj.sys_qx_jsqxgl t
where not exists (
select 1 from sjsj1.sys_sjgl_sjdx t1 where t1.id=t.id
);

--删除本地存在的用户授权
delete from sjsj1.sys_qx_yhjsgl t where
exists (
select 1 from sjsj.sys_qx_yhjsgl t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
--导入本地用户授权
insert into sjsj1.sys_qx_yhjsgl
select * from sjsj.sys_qx_yhjsgl t
where not exists (
select 1 from sjsj1.sys_qx_yhjsgl t1 where t1.id=t.id
);

--删除本地存在的角色
delete from sjsj1.sys_qx_jsxx t where
exists (
select 1 from sjsj.sys_qx_jsxx t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
--导入本地角色
insert into sjsj1.sys_qx_jsxx
select * from sjsj.sys_qx_jsxx t
where not exists (
select 1 from sjsj1.sys_qx_jsxx t1 where t1.id=t.id
);

--删除本地存在的用户
delete from sjsj1.sys_qx_yhxx t where
exists (
select 1 from sjsj.sys_qx_yhxx t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
--导入本地用户
insert into sjsj1.sys_qx_yhxx
select * from sjsj.sys_qx_yhxx t
where not exists (
select 1 from sjsj1.sys_qx_yhxx t1 where t1.id=t.id
);

--删除本地存在的权限
delete from sjsj1.sys_qx_qxxx t where
exists (
select 1 from sjsj.sys_qx_qxxx t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
--导入本地权限
insert into sjsj1.sys_qx_qxxx
select * from sjsj.sys_qx_qxxx t
where not exists (
select 1 from sjsj1.sys_qx_qxxx t1 where t1.id=t.id
);

/*
--删除本地存在的文件
delete from sjsj1.sys_sjgl_file t where
exists (
select 1 from sjsj.sys_sjgl_file t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
*/
--导入本地文件
insert into sjsj1.sys_sjgl_file
select * from sjsj.sys_sjgl_file t
where not exists (
select 1 from sjsj1.sys_sjgl_file t1 where t1.id=t.id
);

--删除本地存在的大字段表数据
delete from sjsj1.sys_sjgl_blob t where
exists (
select 1 from sjsj.sys_sjgl_blob t1 where t1.id=t.id and t1.gxsj>=t.gxsj
);
--导入本地大字段表数据
insert into sjsj1.sys_sjgl_blob
select * from sjsj.sys_sjgl_blob t
where not exists (
select 1 from sjsj1.sys_sjgl_blob t1 where t1.id=t.id
);

-- ============ 节：Oracle 全量表结构 SJSJ2_DEV（来源：docs/knowledge/db/oracle/SJSJ2_DEV.sql）============
/*
 Navicat Premium Data Transfer

 Source Server         : 192.168.1.22-oracle
 Source Server Type    : Oracle
 Source Server Version : 110200
 Source Host           : 192.168.1.22:1521
 Source Schema         : SJSJ2_DEV

 Target Server Type    : Oracle
 Target Server Version : 110200
 File Encoding         : 65001

 Date: 25/08/2022 19:11:53
*/


-- ----------------------------
-- Table structure for JCGA_JCYG_JCXX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX";
CREATE TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DW" VARCHAR2(128 BYTE),
  "DKWB" VARCHAR2(128 BYTE) DEFAULT '0',
  "DKWBDWMC" VARCHAR2(128 BYTE),
  "BM" VARCHAR2(128 BYTE),
  "CDYHBW" VARCHAR2(128 BYTE) DEFAULT '0',
  "GWGZ" VARCHAR2(128 BYTE),
  "GWJB" VARCHAR2(128 BYTE),
  "YGXM" VARCHAR2(128 BYTE),
  "XB" VARCHAR2(128 BYTE),
  "NL" VARCHAR2(128 BYTE),
  "CSRQ" VARCHAR2(128 BYTE),
  "ZJLX" VARCHAR2(128 BYTE),
  "GMSFHM" VARCHAR2(128 BYTE),
  "MZ" VARCHAR2(128 BYTE),
  "ZZMM" VARCHAR2(128 BYTE),
  "WHCD" VARCHAR2(128 BYTE),
  "JTDH" VARCHAR2(128 BYTE),
  "BGDH" VARCHAR2(128 BYTE),
  "SJ" VARCHAR2(128 BYTE),
  "JG" VARCHAR2(128 BYTE),
  "HJDZ" VARCHAR2(128 BYTE),
  "XZDZ" VARCHAR2(128 BYTE),
  "ZW" VARCHAR2(128 BYTE),
  "YGXZ" VARCHAR2(128 BYTE),
  "DBDWSJ" VARCHAR2(128 BYTE),
  "JSZC" VARCHAR2(128 BYTE),
  "ZYXKZMC" VARCHAR2(128 BYTE),
  "ZYXKZBH" VARCHAR2(128 BYTE),
  "QTTC" VARCHAR2(128 BYTE),
  "KZQTXZ" VARCHAR2(128 BYTE) DEFAULT '0',
  "KZQTXZLX" VARCHAR2(128 BYTE),
  "YGBH" VARCHAR2(128 BYTE),
  "QQ" VARCHAR2(128 BYTE),
  "MSN" VARCHAR2(128 BYTE),
  "KSCJ" VARCHAR2(128 BYTE),
  "SBGLQTXZ" VARCHAR2(128 BYTE) DEFAULT '0',
  "GLQTXZLX" VARCHAR2(128 BYTE),
  "GLQTXZYXQ" VARCHAR2(128 BYTE),
  "LZSJ" VARCHAR2(128 BYTE),
  "LZYY" VARCHAR2(1024 BYTE),
  "ZZZT" VARCHAR2(128 BYTE) DEFAULT '1',
  "JNHBLJ" VARCHAR2(128 BYTE),
  "JNHBLJRYHQZRYJC" VARCHAR2(128 BYTE),
  "JQFRZZ" VARCHAR2(128 BYTE),
  "JQSFJJHGL" VARCHAR2(128 BYTE),
  "ZXYQFKZS" VARCHAR2(128 BYTE),
  "JSDYWQZ" VARCHAR2(128 BYTE),
  "RCJSCL" VARCHAR2(128 BYTE),
  "SFTZ" VARCHAR2(128 BYTE),
  "SJLY" VARCHAR2(128 BYTE) DEFAULT 'JCGA_JCYG_JCXX'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."DW" IS '单位';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."DKWB" IS '对口/外包';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."DKWBDWMC" IS '对口/外包单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."BM" IS '部门';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."CDYHBW" IS '重点要害部位';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."GWGZ" IS '岗位/工种';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."GWJB" IS '岗位级别';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."YGXM" IS '员工姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."XB" IS '性别';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."NL" IS '年龄';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."CSRQ" IS '出生日期';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ZJLX" IS '证件类型';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."GMSFHM" IS '公民身份号码';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."MZ" IS '民族';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ZZMM" IS '政治面貌';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."WHCD" IS '文化程度';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JTDH" IS '家庭电话';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."BGDH" IS '办公电话';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."SJ" IS '手机';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JG" IS '籍贯';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."HJDZ" IS '户籍地址';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."XZDZ" IS '现住地址';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ZW" IS '职务';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."YGXZ" IS '用工性质';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."DBDWSJ" IS '到本单位时间';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JSZC" IS '技术职称';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ZYXKZMC" IS '执业许可证名称';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ZYXKZBH" IS '执业许可证编号';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."QTTC" IS '其他特长';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."KZQTXZ" IS '控制区通行证';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."KZQTXZLX" IS '控制区通行证类型';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."YGBH" IS '员工编号';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."QQ" IS 'QQ号码';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."MSN" IS 'MSN登录名';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."KSCJ" IS '考试成绩';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."SBGLQTXZ" IS '申办隔离区通行证件';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."GLQTXZLX" IS '隔离区通行证件类型';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."GLQTXZYXQ" IS '隔离区证件有效期';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."LZSJ" IS '离职时间';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."LZYY" IS '离职原因';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ZZZT" IS '在职状态@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JNHBLJ" IS '今年以来有无湖北旅居史@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JNHBLJRYHQZRYJC" IS '今年以来是否与湖北旅居人员/确诊人员有密切接触@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JQFRZZ" IS '近期是否有发热症状@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JQSFJJHGL" IS '近期是否按规定落实居家或在医学地隔离观察@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."ZXYQFKZS" IS '是否知晓疫情防控知识@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."JSDYWQZ" IS '家属（包括但不限下列社会关系）中有无确诊人员@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."RCJSCL" IS '日常驾驶车辆车牌号码';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."SFTZ" IS '是否同住@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_JCXX"."SJLY" IS '数据来源';
COMMENT ON TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" IS '机场公安-机场用工-基础信息';

-- ----------------------------
-- Table structure for JCGA_JCYG_SHGX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX";
CREATE TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "SHGX" VARCHAR2(32 BYTE),
  "XM" VARCHAR2(32 BYTE),
  "XB" VARCHAR2(32 BYTE),
  "ZJLX" VARCHAR2(32 BYTE),
  "ZJHM" VARCHAR2(32 BYTE),
  "XZDZ" VARCHAR2(128 BYTE),
  "LXDH" VARCHAR2(32 BYTE),
  "YGBH" VARCHAR2(128 BYTE),
  "BJHC" VARCHAR2(8 BYTE) DEFAULT '1',
  "HJDZ" VARCHAR2(128 BYTE),
  "BZ" VARCHAR2(1280 BYTE),
  "SFTZ" VARCHAR2(128 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."SHGX" IS '社会关系';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."XM" IS '姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."XB" IS '性别';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."ZJLX" IS '证件类型';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."ZJHM" IS '身份号码';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."XZDZ" IS '现住地址';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."LXDH" IS '联系电话';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."YGBH" IS '员工编号';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."BJHC" IS '背景核查';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."HJDZ" IS '户籍地址';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."JCGA_JCYG_SHGX"."SFTZ" IS '是否同住@SYS_COMMON_LJPD';
COMMENT ON TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" IS '机场公安-机场用工-社会关系';

-- ----------------------------
-- Table structure for QT_DCXT_CZ
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."QT_DCXT_CZ";
CREATE TABLE "SJSJ2_DEV"."QT_DCXT_CZ" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "CZMC" VARCHAR2(256 BYTE),
  "KRRY" NUMBER,
  "JTWZ" VARCHAR2(256 BYTE),
  "SSDP" VARCHAR2(32 BYTE),
  "CS" VARCHAR2(32 BYTE),
  "XX_SS" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."CZMC" IS '餐桌名称';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."KRRY" IS '可容人数';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."JTWZ" IS '具体位置';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."SSDP" IS '所属店铺@QT_DCXT_DPGL';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."CS" IS 'ce@XXXXXX;dsds';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_CZ"."XX_SS" IS '122dw@XXXXXX;dsds';
COMMENT ON TABLE "SJSJ2_DEV"."QT_DCXT_CZ" IS '其他-点餐系统-餐桌';

-- ----------------------------
-- Table structure for QT_DCXT_DPGL
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."QT_DCXT_DPGL";
CREATE TABLE "SJSJ2_DEV"."QT_DCXT_DPGL" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DPMC" VARCHAR2(256 BYTE),
  "DPWZ" VARCHAR2(256 BYTE),
  "DPMS" VARCHAR2(4000 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."DPMC" IS '店铺名称';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."DPWZ" IS '店铺位置';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_DCXT_DPGL"."DPMS" IS '店铺描述';
COMMENT ON TABLE "SJSJ2_DEV"."QT_DCXT_DPGL" IS '其他-点餐系统-店铺管理';

-- ----------------------------
-- Table structure for QT_GJZQ_ZHMX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX";
CREATE TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "YH" VARCHAR2(32 BYTE),
  "RQ" VARCHAR2(32 BYTE),
  "BZ" VARCHAR2(32 BYTE),
  "GDZH" VARCHAR2(32 BYTE),
  "ZQDM" VARCHAR2(32 BYTE),
  "ZQMC" VARCHAR2(256 BYTE),
  "YWBZ" VARCHAR2(32 BYTE),
  "FSSL" VARCHAR2(32 BYTE),
  "CJJJ" VARCHAR2(32 BYTE),
  "YJ" VARCHAR2(32 BYTE),
  "YHS" VARCHAR2(32 BYTE),
  "QTF" VARCHAR2(32 BYTE),
  "SFJE" VARCHAR2(32 BYTE),
  "ZJYE" VARCHAR2(32 BYTE),
  "BZXX" VARCHAR2(2048 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 393216 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."YH" IS '用户';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."RQ" IS '日期';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."BZ" IS '币种';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."GDZH" IS '股东账号';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."ZQDM" IS '证券代码';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."ZQMC" IS '证券名称';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."YWBZ" IS '业务标志';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."FSSL" IS '发生数量';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."CJJJ" IS '成交均价';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."YJ" IS '佣金';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."YHS" IS '印花税';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."QTF" IS '其他费';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."SFJE" IS '收付金额';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."ZJYE" IS '资金余额';
COMMENT ON COLUMN "SJSJ2_DEV"."QT_GJZQ_ZHMX"."BZXX" IS '备注信息';
COMMENT ON TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX" IS '其他-国金证券-账户明细';

-- ----------------------------
-- Table structure for SHRMYY_HLB_GPHSZS
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS";
CREATE TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "XH" VARCHAR2(256 BYTE),
  "TJDJSJ" VARCHAR2(256 BYTE),
  "SYSJ" VARCHAR2(256 BYTE),
  "LY" VARCHAR2(256 BYTE),
  "LYXQ" VARCHAR2(256 BYTE),
  "LZIP" VARCHAR2(256 BYTE),
  "XM" VARCHAR2(256 BYTE),
  "XB" VARCHAR2(256 BYTE),
  "ZJHM" VARCHAR2(256 BYTE),
  "MZ" VARCHAR2(256 BYTE),
  "JG" VARCHAR2(256 BYTE),
  "JTZZ" VARCHAR2(256 BYTE),
  "ZZMM" VARCHAR2(256 BYTE),
  "HYZK" VARCHAR2(256 BYTE),
  "SG" VARCHAR2(256 BYTE),
  "DYXL" VARCHAR2(256 BYTE),
  "DYXLXX" VARCHAR2(256 BYTE),
  "ZGXL" VARCHAR2(256 BYTE),
  "ZGXLXX" VARCHAR2(256 BYTE),
  "YJBYS" VARCHAR2(256 BYTE),
  "DYXLBYSJ" VARCHAR2(256 BYTE),
  "LXDH1" VARCHAR2(256 BYTE),
  "LXDH2" VARCHAR2(256 BYTE),
  "BQ" VARCHAR2(256 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 720896 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."XH" IS '序号';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."TJDJSJ" IS '提交答卷时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."SYSJ" IS '所用时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."LY" IS '来源';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."LYXQ" IS '来源详情';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."LZIP" IS '来自IP';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."XM" IS '姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."XB" IS '性别';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."ZJHM" IS '身份证号码';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."MZ" IS '民族';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."JG" IS '籍贯';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."JTZZ" IS '家庭住址';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."ZZMM" IS '政治面貌';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."HYZK" IS '婚姻状况';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."SG" IS '身高（cm）';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."DYXL" IS '第一学历';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."DYXLXX" IS '第一学历所在或毕业学校名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."ZGXL" IS '最高学历';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."ZGXLXX" IS '最高学历所在或毕业学校名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."YJBYS" IS '是否为应届毕业生';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."DYXLBYSJ" IS '第一学历毕业时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."LXDH1" IS '联系电话1';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."LXDH2" IS '联系电话2';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS"."BQ" IS '标签';
COMMENT ON TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" IS '射洪人员医院-护理部-规培护士招生';

-- ----------------------------
-- Table structure for SHRMYY_HLB_HSRYXX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX";
CREATE TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "KS" VARCHAR2(256 BYTE),
  "BH" VARCHAR2(256 BYTE),
  "XM" VARCHAR2(256 BYTE),
  "XB" VARCHAR2(256 BYTE),
  "GZSJ" VARCHAR2(256 BYTE),
  "XL" VARCHAR2(256 BYTE),
  "BZ" VARCHAR2(256 BYTE),
  "DZ" VARCHAR2(256 BYTE),
  "BYXX" VARCHAR2(256 BYTE),
  "CJ" VARCHAR2(256 BYTE),
  "ZC" VARCHAR2(256 BYTE),
  "NL" VARCHAR2(256 BYTE),
  "ZJHM" VARCHAR2(256 BYTE),
  "ZYZSH" VARCHAR2(256 BYTE),
  "LXDH" VARCHAR2(256 BYTE),
  "YX" VARCHAR2(256 BYTE),
  "GZNX" VARCHAR2(256 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 393216 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."KS" IS '科室';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."BH" IS '编号';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."XM" IS '姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."XB" IS '性别';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."GZSJ" IS '工作时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."XL" IS '学历';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."BZ" IS '编制/聘用';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."DZ" IS '地址';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."BYXX" IS '毕业学校';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."CJ" IS '层级';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."ZC" IS '职称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."NL" IS '年龄';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."ZJHM" IS '身份证号';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."ZYZSH" IS '执业证书号';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."LXDH" IS '联系电话';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."YX" IS '邮箱';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX"."GZNX" IS '工作年限';
COMMENT ON TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" IS '射洪人员医院-护理部-护士人员信息';

-- ----------------------------
-- Table structure for SHRMYY_HLB_ZLJCJL
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL";
CREATE TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "KS" VARCHAR2(32 BYTE),
  "XM" VARCHAR2(32 BYTE),
  "DH" VARCHAR2(32 BYTE),
  "DF" NUMBER
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."KS" IS '科室@SHRMYY_JCXX_KSXX';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."XM" IS '姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."DH" IS '电话';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL"."DF" IS '得分';
COMMENT ON TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" IS '射洪人民医院-护理部-质量检查记录';

-- ----------------------------
-- Table structure for SHRMYY_HLB_ZLJCX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX";
CREATE TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "SSJL" VARCHAR2(32 BYTE),
  "SSZB" VARCHAR2(32 BYTE),
  "SFDB" VARCHAR2(8 BYTE),
  "QKSM" VARCHAR2(512 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."SSJL" IS '所属记录';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."SSZB" IS '所属指标';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."SFDB" IS '是否达标';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX"."QKSM" IS '情况说明';
COMMENT ON TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" IS '射洪人民医院-护理部-质量检查项';

-- ----------------------------
-- Table structure for SHRMYY_HLB_ZLJCZB
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB";
CREATE TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "ZBLB" VARCHAR2(256 BYTE),
  "SSDL" VARCHAR2(256 BYTE),
  "SSXL" VARCHAR2(256 BYTE),
  "ZBMC" VARCHAR2(256 BYTE),
  "ZBMS" VARCHAR2(1024 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."ZBLB" IS '指标类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."SSDL" IS '所属大类';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."SSXL" IS '所属细类';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."ZBMC" IS '指标名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB"."ZBMS" IS '指标描述';
COMMENT ON TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" IS '射洪人民医院-护理部-质量检查指标';

-- ----------------------------
-- Table structure for SHRMYY_JCXX_KSXX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX";
CREATE TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(256 BYTE),
  "MC" VARCHAR2(256 BYTE),
  "FL" VARCHAR2(256 BYTE),
  "FZR" VARCHAR2(256 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."DM" IS '代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."FL" IS '分类';
COMMENT ON COLUMN "SJSJ2_DEV"."SHRMYY_JCXX_KSXX"."FZR" IS '负责人';
COMMENT ON TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" IS '射洪人员医院-基础信息-科室信息';

-- ----------------------------
-- Table structure for SYS_BDHC_FK
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_FK";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_FK" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "CJRLXFS" VARCHAR2(256 BYTE),
  "HCJG" VARCHAR2(32 BYTE),
  "MBFXZT" VARCHAR2(8 BYTE),
  "FXMBHDLB" VARCHAR2(8 BYTE),
  "HDFXSJ" VARCHAR2(14 BYTE),
  "HDFXDDQH" VARCHAR2(8 BYTE),
  "HDFXDDXZ" VARCHAR2(512 BYTE),
  "HDFXDDSSSHCS" VARCHAR2(128 BYTE),
  "HDFXDDSSSHCSDM" VARCHAR2(64 BYTE),
  "FXHDXGXX" CLOB,
  "FXMBZRMJSFZH" VARCHAR2(32 BYTE),
  "FXMBZRMJXM" VARCHAR2(32 BYTE),
  "FXMBZRDW" VARCHAR2(128 BYTE),
  "FXMBZRDWJGDM" VARCHAR2(32 BYTE),
  "CQCZCS" VARCHAR2(200 BYTE),
  "CZSJ" VARCHAR2(14 BYTE),
  "CZDDQH" VARCHAR2(6 BYTE),
  "CZDDXZ" VARCHAR2(500 BYTE),
  "CZZRMJSFZH" VARCHAR2(18 BYTE),
  "CZZRMJXM" VARCHAR2(30 BYTE),
  "CZZRDW" VARCHAR2(70 BYTE),
  "CZZRDWJGDM" VARCHAR2(12 BYTE),
  "CZJGMS" VARCHAR2(400 BYTE),
  "CZJG" VARCHAR2(2 BYTE),
  "CZCS" VARCHAR2(2 BYTE),
  "BKJG" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CJRLXFS" IS '创建人联系方式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."HCJG" IS '核查结果';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."MBFXZT" IS '目标发现状态@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."FXMBHDLB" IS '发现目标活动类别@SYS_BDHC_ZY';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."HDFXSJ" IS '活动发现时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."HDFXDDQH" IS '活动发现地点区划';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."HDFXDDXZ" IS '活动发现地点详址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."HDFXDDSSSHCS" IS '活动发生地点所属社会场所';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."HDFXDDSSSHCSDM" IS '活动发生地点所属社会场所代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."FXHDXGXX" IS '活动相关信息';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."FXMBZRMJSFZH" IS '发现目标责任民警身份证号';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."FXMBZRMJXM" IS '发现目标责任民警姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."FXMBZRDW" IS '发现目标责任单位';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."FXMBZRDWJGDM" IS '发现目标责任单位机构代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CQCZCS" IS '采取处置措施';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZSJ" IS '处置时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZDDQH" IS '处置地点区划';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZDDXZ" IS '处置地点详址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZZRMJSFZH" IS '处置责任民警身份证号';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZZRMJXM" IS '处置责任民警姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZZRDW" IS '处置责任单位';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZZRDWJGDM" IS '处置责任单位机构代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZJGMS" IS '处置经过描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZJG" IS '处置结果@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."CZCS" IS '处置措施@SYS_BDHC_CZCS';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_FK"."BKJG" IS '布控结果;id关联';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_FK" IS '系统-比对核查-反馈';

-- ----------------------------
-- Table structure for SYS_BDHC_GZ
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_GZ";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(256 BYTE),
  "MS" VARCHAR2(256 BYTE),
  "DJ" VARCHAR2(256 BYTE),
  "SSRW" VARCHAR2(32 BYTE),
  "SSXM" VARCHAR2(256 BYTE),
  "ZYLB" VARCHAR2(32 BYTE),
  "HCFS" VARCHAR2(32 BYTE),
  "SCMB" VARCHAR2(256 BYTE),
  "SFSC" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."DJ" IS '等级@SYS_COMMON_DJ;每个等级只配置一条规则，以高等级配置为准，低等级规则为补充规则';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."SSRW" IS '所属任务@SYS_BDHC_RW';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."SSXM" IS '所属项目@SYS_BDHC_XM';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."ZYLB" IS '资源类别@SYS_BDHC_ZY';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."HCFS" IS '核查方式@SYS_BDHC_HCFS;增量和全量';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."SCMB" IS '输出目标@SYS_SJGL_SJDX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZ"."SFSC" IS '是否输出@SYS_COMMON_LJPD';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" IS '系统-比对核查-规则;配置比对核查的规则';

-- ----------------------------
-- Table structure for SYS_BDHC_GZZD
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "GZ" VARCHAR2(32 BYTE),
  "SJZD" VARCHAR2(32 BYTE),
  "HDYZGZ" VARCHAR2(256 BYTE),
  "HDZHGZ" VARCHAR2(256 BYTE),
  "MS" VARCHAR2(512 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."GZ" IS '规则;规则主键，标志该记录属于哪条规则';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."SJZD" IS '数据字段;字段代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."HDYZGZ" IS '后端验证规则;人工输入';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."HDZHGZ" IS '后端转换规则;人工输入';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_GZZD"."MS" IS '描述';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" IS '系统-比对核查-规则字段';

-- ----------------------------
-- Table structure for SYS_BDHC_HM
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_HM";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_HM" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(256 BYTE),
  "MS" VARCHAR2(256 BYTE),
  "LB" VARCHAR2(32 BYTE),
  "SSRW" VARCHAR2(32 BYTE),
  "SSXM" VARCHAR2(256 BYTE),
  "HCZJLX" VARCHAR2(256 BYTE),
  "HCZJHM" VARCHAR2(256 BYTE),
  "QCBZ" VARCHAR2(256 BYTE) DEFAULT sys_guid(),
  "ZZJLX" VARCHAR2(256 BYTE),
  "ZZJHM" VARCHAR2(256 BYTE),
  "KSSJ" VARCHAR2(32 BYTE),
  "JSSJ" VARCHAR2(32 BYTE),
  "BZ" VARCHAR2(4000 BYTE),
  "HMYKZJ" VARCHAR2(32 BYTE),
  "FLAG01" VARCHAR2(256 BYTE),
  "FLAG02" VARCHAR2(256 BYTE),
  "FLAG03" VARCHAR2(256 BYTE),
  "FLAG04" VARCHAR2(256 BYTE),
  "FLAG05" VARCHAR2(256 BYTE),
  "FLAG06" VARCHAR2(256 BYTE),
  "FLAG07" VARCHAR2(256 BYTE),
  "FLAG08" VARCHAR2(256 BYTE),
  "FLAG09" VARCHAR2(256 BYTE),
  "FLAG10" VARCHAR2(256 BYTE),
  "GKDW" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."LB" IS '类别;不用字典，存储中文，可以对应人员类别等信息';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."SSRW" IS '所属任务@SYS_BDHC_RW';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."SSXM" IS '所属项目@SYS_BDHC_XM';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."HCZJLX" IS '核查证件类型@SYS_BDHC_ZJLX;证件类型根据实际需求添加，如车辆比对，建议将车辆类型考虑到证件类型中来';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."HCZJHM" IS '核查证件号码;标准证件号码，方便识别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."QCBZ" IS '去重标志;该去重标志将与资源的去重标志进行合并进行去重,应对场景：同一个人有身份证、手机、护照等证件纳入了核查系统，某类资源同时包含身份证和手机等其他证件号码，可能就会比对出重复记录。一般应为：项目-主证件类型-主证件号码，临控的话还需要增加申请单位';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."ZZJLX" IS '主证件类型@SYS_BDHC_ZJLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."ZZJHM" IS '主证件号码;便于主体识别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."KSSJ" IS '开始时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."JSSJ" IS '结束时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."HMYKZJ" IS '号码源库主键;便于输出结果与源库数据关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG01" IS '备用信息01';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG02" IS '备用信息02';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG03" IS '备用信息03';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG04" IS '备用信息04';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG05" IS '备用信息05';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG06" IS '备用信息06';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG07" IS '备用信息07';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG08" IS '备用信息08';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG09" IS '备用信息09';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."FLAG10" IS '备用信息10';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_HM"."GKDW" IS '管控单位@SYS_COMMON_ORG';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_HM" IS '系统-比对核查-号码';

-- ----------------------------
-- Table structure for SYS_BDHC_JG
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_JG";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_JG" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "ZYLB" VARCHAR2(32 BYTE),
  "QCZD" VARCHAR2(4000 BYTE),
  "HCZJLX" VARCHAR2(256 BYTE),
  "HCZJHM" VARCHAR2(256 BYTE),
  "ZZJLX" VARCHAR2(256 BYTE),
  "ZZJHM" VARCHAR2(256 BYTE),
  "HCHM" VARCHAR2(32 BYTE),
  "HMYKZJ" VARCHAR2(32 BYTE),
  "ZYYKZJ" VARCHAR2(256 BYTE),
  "RYKSJ" VARCHAR2(256 BYTE),
  "HCFS" VARCHAR2(32 BYTE),
  "JD" VARCHAR2(256 BYTE),
  "WD" VARCHAR2(256 BYTE),
  "SFDMC" VARCHAR2(256 BYTE),
  "SFDDM" VARCHAR2(64 BYTE),
  "MDDMC" VARCHAR2(256 BYTE),
  "MDDDM" VARCHAR2(64 BYTE),
  "HDFSSJ" VARCHAR2(14 BYTE),
  "HDFSDDQH" VARCHAR2(32 BYTE),
  "HDFSDDXZ" VARCHAR2(256 BYTE),
  "HDFSDDSSSHCS" VARCHAR2(128 BYTE),
  "HDFSDDSSSHCSDM" VARCHAR2(32 BYTE),
  "HDFSDDSSGAJG" VARCHAR2(128 BYTE),
  "HDFSDDSSGAJGJGDM" VARCHAR2(32 BYTE),
  "DJZJLX" VARCHAR2(8 BYTE),
  "DJZJHM" VARCHAR2(64 BYTE),
  "DJXM" VARCHAR2(64 BYTE),
  "DJWWXM" VARCHAR2(80 BYTE),
  "DJXB" VARCHAR2(8 BYTE),
  "DJCSRQ" VARCHAR2(256 BYTE),
  "HDXGXX" CLOB,
  "DTXXTGDW" VARCHAR2(128 BYTE),
  "DTXXTGDWJGDM" VARCHAR2(32 BYTE),
  "FLAG01" VARCHAR2(4000 BYTE),
  "FLAG02" VARCHAR2(4000 BYTE),
  "FLAG03" VARCHAR2(4000 BYTE),
  "FLAG04" VARCHAR2(4000 BYTE),
  "FLAG05" VARCHAR2(4000 BYTE),
  "FLAG06" VARCHAR2(4000 BYTE),
  "FLAG07" VARCHAR2(4000 BYTE),
  "FLAG08" VARCHAR2(4000 BYTE),
  "FLAG09" VARCHAR2(4000 BYTE),
  "FLAG10" VARCHAR2(4000 BYTE),
  "FLAG11" VARCHAR2(4000 BYTE),
  "FLAG12" VARCHAR2(4000 BYTE),
  "FLAG13" VARCHAR2(4000 BYTE),
  "FLAG14" VARCHAR2(4000 BYTE),
  "FLAG15" VARCHAR2(4000 BYTE),
  "FLAG16" VARCHAR2(4000 BYTE),
  "FLAG17" VARCHAR2(4000 BYTE),
  "FLAG18" VARCHAR2(4000 BYTE),
  "FLAG19" VARCHAR2(4000 BYTE),
  "FLAG20" VARCHAR2(4000 BYTE),
  "FLAG21" VARCHAR2(4000 BYTE),
  "FLAG22" VARCHAR2(4000 BYTE),
  "FLAG23" VARCHAR2(4000 BYTE),
  "FLAG24" VARCHAR2(4000 BYTE),
  "FLAG25" VARCHAR2(4000 BYTE),
  "FLAG26" VARCHAR2(4000 BYTE),
  "FLAG27" VARCHAR2(4000 BYTE),
  "FLAG28" VARCHAR2(4000 BYTE),
  "FLAG29" VARCHAR2(4000 BYTE),
  "FLAG30" VARCHAR2(4000 BYTE),
  "FLAG31" VARCHAR2(4000 BYTE),
  "FLAG32" VARCHAR2(4000 BYTE),
  "FLAG33" VARCHAR2(4000 BYTE),
  "FLAG34" VARCHAR2(4000 BYTE),
  "FLAG35" VARCHAR2(4000 BYTE),
  "FLAG36" VARCHAR2(4000 BYTE),
  "FLAG37" VARCHAR2(4000 BYTE),
  "FLAG38" VARCHAR2(4000 BYTE),
  "FLAG39" VARCHAR2(4000 BYTE),
  "FLAG40" VARCHAR2(4000 BYTE),
  "HDXGWJ" BLOB,
  "PPGZ" VARCHAR2(1024 BYTE),
  "QSRXM" VARCHAR2(64 BYTE),
  "QSRDM" VARCHAR2(32 BYTE),
  "QSRDWMC" VARCHAR2(256 BYTE),
  "QSRDWDM" VARCHAR2(32 BYTE),
  "QSSJ" VARCHAR2(14 BYTE),
  "ZLZT" VARCHAR2(8 BYTE) DEFAULT '0'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."ZYLB" IS '资源类别@SYS_BDHC_ZY';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."QCZD" IS '去重字段;支持多字段组合成业务去重字段对核查结果进行去重';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HCZJLX" IS '核查证件类型@SYS_BDHC_ZJLX;证件类型根据实际需求添加，如车辆比对，建议将车辆类型考虑到证件类型中来';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HCZJHM" IS '核查证件号码;标准证件号码，方便识别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."ZZJLX" IS '主证件类型@SYS_BDHC_ZJLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."ZZJHM" IS '主证件号码;便于主体识别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HCHM" IS '核查号码;存储号码主键用于与号码进行关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HMYKZJ" IS '号码源库主键;便于输出结果与源库数据关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."ZYYKZJ" IS '资源源库主键;核查的信息在源库的主键，便于回溯倒查';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."RYKSJ" IS '入源库时间;资源入源库时间，便于分析核查时差';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HCFS" IS '核查方式@SYS_BDHC_HCFS;增量和全量';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."JD" IS '经度';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."WD" IS '纬度';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."SFDMC" IS '始发地名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."SFDDM" IS '始发地代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."MDDMC" IS '目的地名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."MDDDM" IS '目的地代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDFSSJ" IS '活动发生的时间;格式YYYYMMDDhhmmss，24小时格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDFSDDQH" IS '活动发生地点区划;采用GA/Z 02 D4001';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDFSDDXZ" IS '活动发生地点详址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDFSDDSSSHCS" IS '活动场所名称;活动发生地点所属的社会场所';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDFSDDSSSHCSDM" IS '活动场所代码;活动发生地点所属社会场所代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDFSDDSSGAJG" IS '活动辖区公安名称;活动发生地点的辖区公安机关，采用GA/Z 02 D3006';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDFSDDSSGAJGJGDM" IS '活动辖区公安代码;活动发生地点所属公安机关机构代码，采用GA/Z 02 D3000';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DJZJLX" IS '活动登记证件类型;活动发生时该人所持身份证明证件类型，采用GA/Z 02 D2008';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DJZJHM" IS '活动登记证件号码;活动发生时该人所持身份证明证件号码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DJXM" IS '活动登记中文名;活动发生时该人所持身份证明证件上的中文姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DJWWXM" IS '活动登记英文名;活动发生时该人所持身份证明证件上的英文姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DJXB" IS '活动登记性别;活动发生时该人所持身份证明证件上的性别，采用GA/Z 02 D1006';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DJCSRQ" IS '活动登记出生日期;活动发生时该人所持身份证明证件上的出生日期，采用GA/Z 02 D1007，格式：YYYYMMDD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDXGXX" IS '活动相关信息;人员活动的相关情况信息，内容为json串，会单独拆分到flag01到flag40中';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DTXXTGDW" IS '动态信息提供单位名称;提供动态信息的公安机关单位，采用GA/Z 02 D3006';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."DTXXTGDWJGDM" IS '动态信息提供单位代码;动态信息提供单位机构代码，采用GA/Z 02 D3000';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG01" IS '备用信息01';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG02" IS '备用信息02';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG03" IS '备用信息03';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG04" IS '备用信息04';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG05" IS '备用信息05';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG06" IS '备用信息06';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG07" IS '备用信息07';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG08" IS '备用信息08';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG09" IS '备用信息09';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG10" IS '备用信息10';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG11" IS '备用信息11';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG12" IS '备用信息12';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG13" IS '备用信息13';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG14" IS '备用信息14';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG15" IS '备用信息15';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG16" IS '备用信息16';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG17" IS '备用信息17';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG18" IS '备用信息18';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG19" IS '备用信息19';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG20" IS '备用信息20';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG21" IS '备用信息21';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG22" IS '备用信息22';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG23" IS '备用信息23';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG24" IS '备用信息24';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG25" IS '备用信息25';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG26" IS '备用信息26';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG27" IS '备用信息27';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG28" IS '备用信息28';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG29" IS '备用信息29';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG30" IS '备用信息30';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG31" IS '备用信息31';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG32" IS '备用信息32';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG33" IS '备用信息33';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG34" IS '备用信息34';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG35" IS '备用信息35';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG36" IS '备用信息36';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG37" IS '备用信息37';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG38" IS '备用信息38';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG39" IS '备用信息39';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."FLAG40" IS '备用信息40';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."HDXGWJ" IS '活动相关文件;所有文件类信息存储到该字段中，多个文件请进行压缩处理';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."PPGZ" IS '匹配规则';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."QSRXM" IS '签收人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."QSRDM" IS '签收人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."QSRDWMC" IS '签收人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."QSRDWDM" IS '签收人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."QSSJ" IS '签收时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_JG"."ZLZT" IS '指令状态@SYS_BDHC_ZLZT';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_JG" IS '系统-比对核查-结果;正式环境请采用分区表';

-- ----------------------------
-- Table structure for SYS_BDHC_RW
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_RW";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_RW" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "CJRLXFS" VARCHAR2(256 BYTE),
  "SQSJ" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(256 BYTE),
  "MS" VARCHAR2(256 BYTE),
  "SSXM" VARCHAR2(256 BYTE),
  "SY" VARCHAR2(4000 BYTE),
  "BDZY" VARCHAR2(4000 BYTE),
  "PCZY" VARCHAR2(4000 BYTE),
  "FHZY" VARCHAR2(4000 BYTE),
  "JCZY" VARCHAR2(32 BYTE) DEFAULT '1',
  "BZ" VARCHAR2(4000 BYTE),
  "SHRXM" VARCHAR2(256 BYTE),
  "SHRZJHM" VARCHAR2(256 BYTE),
  "SHDW" VARCHAR2(256 BYTE),
  "SHSJ" VARCHAR2(32 BYTE),
  "SJWJ" VARCHAR2(256 BYTE),
  "SHZT" VARCHAR2(32 BYTE) DEFAULT 0,
  "SHDJ" VARCHAR2(32 BYTE) DEFAULT '01',
  "SHYJ" VARCHAR2(4000 BYTE),
  "KSSJ" VARCHAR2(32 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "JSSJ" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."CJRLXFS" IS '创建人联系方式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SQSJ" IS '申请时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SSXM" IS '所属项目@SYS_BDHC_XM';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SY" IS '事由';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."BDZY" IS '比对资源@SYS_BDHC_ZY;特例配置';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."PCZY" IS '排除资源@SYS_BDHC_ZY;特例配置';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."FHZY" IS '复核资源@SYS_BDHC_ZY;用于新增了一类全量比对资源，对历史数据进行复核，复核完成后系统会自动清空该值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."JCZY" IS '基础资源@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SHRXM" IS '审核人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SHRZJHM" IS '审核人证件号码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SHDW" IS '审核单位';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SHSJ" IS '审核时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SJWJ" IS '数据文件;批量上传布控号码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SHZT" IS '审核状态';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SHDJ" IS '审核等级';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."SHYJ" IS '审核意见';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."KSSJ" IS '开始时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_RW"."JSSJ" IS '结束时间';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_RW" IS '系统-比对核查-任务';

-- ----------------------------
-- Table structure for SYS_BDHC_WXJG
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_WXJG";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_WXJG" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "ZYLB" VARCHAR2(32 BYTE),
  "QCZD" VARCHAR2(4000 BYTE),
  "HCZJLX" VARCHAR2(256 BYTE),
  "HCZJHM" VARCHAR2(256 BYTE),
  "ZZJLX" VARCHAR2(256 BYTE),
  "ZZJHM" VARCHAR2(256 BYTE),
  "HCHM" VARCHAR2(32 BYTE),
  "HMYKZJ" VARCHAR2(256 BYTE),
  "ZYYKZJ" VARCHAR2(256 BYTE),
  "RYKSJ" VARCHAR2(32 BYTE),
  "HCFS" VARCHAR2(32 BYTE),
  "JD" VARCHAR2(256 BYTE),
  "WD" VARCHAR2(256 BYTE),
  "SFDMC" VARCHAR2(256 BYTE),
  "SFDDM" VARCHAR2(64 BYTE),
  "MDDMC" VARCHAR2(256 BYTE),
  "MDDDM" VARCHAR2(64 BYTE),
  "HDFSSJ" VARCHAR2(14 BYTE),
  "HDFSDDQH" VARCHAR2(32 BYTE),
  "HDFSDDXZ" VARCHAR2(100 BYTE),
  "HDFSDDSSSHCS" VARCHAR2(120 BYTE),
  "HDFSDDSSSHCSDM" VARCHAR2(32 BYTE),
  "HDFSDDSSGAJG" VARCHAR2(128 BYTE),
  "HDFSDDSSGAJGJGDM" VARCHAR2(32 BYTE),
  "DJZJLX" VARCHAR2(8 BYTE),
  "DJZJHM" VARCHAR2(64 BYTE),
  "DJXM" VARCHAR2(64 BYTE),
  "DJWWXM" VARCHAR2(80 BYTE),
  "DJXB" VARCHAR2(8 BYTE),
  "DJCSRQ" VARCHAR2(256 BYTE),
  "HDXGXX" CLOB,
  "DTXXTGDW" VARCHAR2(128 BYTE),
  "DTXXTGDWJGDM" VARCHAR2(32 BYTE),
  "FLAG01" VARCHAR2(4000 BYTE),
  "FLAG02" VARCHAR2(4000 BYTE),
  "FLAG03" VARCHAR2(4000 BYTE),
  "FLAG04" VARCHAR2(4000 BYTE),
  "FLAG05" VARCHAR2(4000 BYTE),
  "FLAG06" VARCHAR2(4000 BYTE),
  "FLAG07" VARCHAR2(4000 BYTE),
  "FLAG08" VARCHAR2(4000 BYTE),
  "FLAG09" VARCHAR2(4000 BYTE),
  "FLAG10" VARCHAR2(4000 BYTE),
  "FLAG11" VARCHAR2(4000 BYTE),
  "FLAG12" VARCHAR2(4000 BYTE),
  "FLAG13" VARCHAR2(4000 BYTE),
  "FLAG14" VARCHAR2(4000 BYTE),
  "FLAG15" VARCHAR2(4000 BYTE),
  "FLAG16" VARCHAR2(4000 BYTE),
  "FLAG17" VARCHAR2(4000 BYTE),
  "FLAG18" VARCHAR2(4000 BYTE),
  "FLAG19" VARCHAR2(4000 BYTE),
  "FLAG20" VARCHAR2(4000 BYTE),
  "FLAG21" VARCHAR2(4000 BYTE),
  "FLAG22" VARCHAR2(4000 BYTE),
  "FLAG23" VARCHAR2(4000 BYTE),
  "FLAG24" VARCHAR2(4000 BYTE),
  "FLAG25" VARCHAR2(4000 BYTE),
  "FLAG26" VARCHAR2(4000 BYTE),
  "FLAG27" VARCHAR2(4000 BYTE),
  "FLAG28" VARCHAR2(4000 BYTE),
  "FLAG29" VARCHAR2(4000 BYTE),
  "FLAG30" VARCHAR2(4000 BYTE),
  "FLAG31" VARCHAR2(4000 BYTE),
  "FLAG32" VARCHAR2(4000 BYTE),
  "FLAG33" VARCHAR2(4000 BYTE),
  "FLAG34" VARCHAR2(4000 BYTE),
  "FLAG35" VARCHAR2(4000 BYTE),
  "FLAG36" VARCHAR2(4000 BYTE),
  "FLAG37" VARCHAR2(4000 BYTE),
  "FLAG38" VARCHAR2(4000 BYTE),
  "FLAG39" VARCHAR2(4000 BYTE),
  "FLAG40" VARCHAR2(4000 BYTE),
  "HDXGWJ" BLOB,
  "PPGZ" VARCHAR2(1024 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."ZYLB" IS '资源类别@SYS_BDHC_ZY';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."QCZD" IS '去重字段;支持多字段组合成业务去重字段对核查结果进行去重';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HCZJLX" IS '核查证件类型@SYS_BDHC_ZJLX;证件类型根据实际需求添加，如车辆比对，建议将车辆类型考虑到证件类型中来';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HCZJHM" IS '核查证件号码;标准证件号码，方便识别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."ZZJLX" IS '主证件类型@SYS_BDHC_ZJLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."ZZJHM" IS '主证件号码;便于主体识别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HCHM" IS '核查号码;存储号码主键用于与号码进行关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HMYKZJ" IS '号码源库主键;便于输出结果与源库数据关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."ZYYKZJ" IS '资源源库主键;核查的信息在源库的主键，便于回溯倒查';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."RYKSJ" IS '入源库时间;资源入源库时间，便于分析核查时差';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HCFS" IS '核查方式@SYS_BDHC_HCFS;增量和全量';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."JD" IS '经度';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."WD" IS '纬度';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."SFDMC" IS '始发地名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."SFDDM" IS '始发地代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."MDDMC" IS '目的地名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."MDDDM" IS '目的地代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDFSSJ" IS '活动发生的时间;格式YYYYMMDDhhmmss，24小时格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDFSDDQH" IS '活动发生地点区划;采用GA/Z 02 D4001';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDFSDDXZ" IS '活动发生地点详址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDFSDDSSSHCS" IS '活动场所名称;活动发生地点所属的社会场所';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDFSDDSSSHCSDM" IS '活动场所代码;活动发生地点所属社会场所代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDFSDDSSGAJG" IS '活动辖区公安名称;活动发生地点的辖区公安机关，采用GA/Z 02 D3006';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDFSDDSSGAJGJGDM" IS '活动辖区公安代码;活动发生地点所属公安机关机构代码，采用GA/Z 02 D3000';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DJZJLX" IS '活动登记证件类型;活动发生时该人所持身份证明证件类型，采用GA/Z 02 D2008';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DJZJHM" IS '活动登记证件号码;活动发生时该人所持身份证明证件号码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DJXM" IS '活动登记中文名;活动发生时该人所持身份证明证件上的中文姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DJWWXM" IS '活动登记英文名;活动发生时该人所持身份证明证件上的英文姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DJXB" IS '活动登记性别;活动发生时该人所持身份证明证件上的性别，采用GA/Z 02 D1006';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DJCSRQ" IS '活动登记出生日期;活动发生时该人所持身份证明证件上的出生日期，采用GA/Z 02 D1007，格式：YYYYMMDD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDXGXX" IS '活动相关信息;人员活动的相关情况信息，内容为json串，会单独拆分到flag01到flag40中';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DTXXTGDW" IS '动态信息提供单位名称;提供动态信息的公安机关单位，采用GA/Z 02 D3006';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."DTXXTGDWJGDM" IS '动态信息提供单位代码;动态信息提供单位机构代码，采用GA/Z 02 D3000';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG01" IS '备用信息01';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG02" IS '备用信息02';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG03" IS '备用信息03';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG04" IS '备用信息04';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG05" IS '备用信息05';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG06" IS '备用信息06';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG07" IS '备用信息07';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG08" IS '备用信息08';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG09" IS '备用信息09';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG10" IS '备用信息10';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG11" IS '备用信息11';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG12" IS '备用信息12';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG13" IS '备用信息13';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG14" IS '备用信息14';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG15" IS '备用信息15';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG16" IS '备用信息16';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG17" IS '备用信息17';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG18" IS '备用信息18';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG19" IS '备用信息19';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG20" IS '备用信息20';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG21" IS '备用信息21';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG22" IS '备用信息22';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG23" IS '备用信息23';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG24" IS '备用信息24';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG25" IS '备用信息25';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG26" IS '备用信息26';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG27" IS '备用信息27';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG28" IS '备用信息28';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG29" IS '备用信息29';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG30" IS '备用信息30';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG31" IS '备用信息31';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG32" IS '备用信息32';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG33" IS '备用信息33';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG34" IS '备用信息34';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG35" IS '备用信息35';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG36" IS '备用信息36';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG37" IS '备用信息37';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG38" IS '备用信息38';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG39" IS '备用信息39';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."FLAG40" IS '备用信息40';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."HDXGWJ" IS '活动相关文件;所有文件类信息存储到该字段中，多个文件请进行压缩处理';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_WXJG"."PPGZ" IS '匹配规则';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_WXJG" IS '系统-比对核查-无效结果;正式环境请采用分区表，只保留指定期限内的数据即可';

-- ----------------------------
-- Table structure for SYS_BDHC_XM
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_XM";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_XM" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(256 BYTE),
  "MS" VARCHAR2(256 BYTE),
  "LB" VARCHAR2(256 BYTE),
  "DJ" VARCHAR2(32 BYTE) DEFAULT '06',
  "BDZY" VARCHAR2(4000 BYTE),
  "PCZY" VARCHAR2(4000 BYTE),
  "ZL" VARCHAR2(32 BYTE),
  "QL" VARCHAR2(32 BYTE),
  "SSDW" VARCHAR2(256 BYTE),
  "SCMB" VARCHAR2(256 BYTE),
  "BZ" VARCHAR2(4000 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."LB" IS '类别@SYS_BDHC_XMLB';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."DJ" IS '等级@SYS_COMMON_DJ;默认只比对该等级以内（设置等级到9级）的资源';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."BDZY" IS '比对资源@SYS_BDHC_ZY;特例配置';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."PCZY" IS '排除资源@SYS_BDHC_ZY;特例配置';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."ZL" IS '增量@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."QL" IS '全量@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."SSDW" IS '所属单位';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."SCMB" IS '输出目标@SYS_SJGL_SJDX;系统默认目标表默认都要存储';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_XM"."BZ" IS '备注';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_XM" IS '系统-比对核查-项目';

-- ----------------------------
-- Table structure for SYS_BDHC_ZY
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_BDHC_ZY";
CREATE TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(256 BYTE),
  "MS" VARCHAR2(256 BYTE),
  "DL" VARCHAR2(32 BYTE),
  "XL" VARCHAR2(256 BYTE),
  "DM" VARCHAR2(32 BYTE),
  "DJ" VARCHAR2(32 BYTE) DEFAULT '06',
  "SJDX" VARCHAR2(32 BYTE),
  "SJZT" VARCHAR2(32 BYTE),
  "BZ" VARCHAR2(4000 BYTE),
  "GXPL" VARCHAR2(256 BYTE),
  "HCYJ" CLOB,
  "SJZY" VARCHAR2(256 BYTE),
  "XIAOLV" VARCHAR2(256 BYTE),
  "SJL" NUMBER,
  "QYHC" VARCHAR2(8 BYTE) DEFAULT '0'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."DL" IS '大类@SYS_BDHC_ZYDL';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."XL" IS '细类@SYS_BDHC_ZYXL';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."DM" IS '代码;动态信息类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."DJ" IS '等级@SYS_COMMON_DJ;从高到低为1~10，按每三级分为高中低，一些较少使用的资源就设置为10级，10级默认不比对，只有在比对组或比对号码的比对资源中明确设置才生效，系统默认6级';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."SJDX" IS '数据对象@SYS_SJGL_SJDX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."SJZT" IS '数据载体@SYS_COMMON_SJZT';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."GXPL" IS '更新频率';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."HCYJ" IS '核查语句;采用模板形式，参数化满足增量、全量等需求场景';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."SJZY" IS '上级资源@SYS_BDHC_ZY';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."XIAOLV" IS '效率;记录每类资源历史每次查询的耗时，每天综合计算效率，给用户进行资源选择做参考，同时也为系统优化做参考';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."SJL" IS '数据量;便于摸排时优先核查数据量较小的表，然后依次缩小范围';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_BDHC_ZY"."QYHC" IS '全域慧查@SYS_COMMON_LJPD';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" IS '系统-比对核查-资源';

-- ----------------------------
-- Table structure for SYS_LOG_FWZR
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_LOG_FWZR";
CREATE TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "SJDX" VARCHAR2(32 BYTE),
  "CZIP" VARCHAR2(64 BYTE),
  "CZLX" VARCHAR2(32 BYTE),
  "URL" VARCHAR2(4000 BYTE),
  "XGCS" VARCHAR2(4000 BYTE),
  "TOKEN" VARCHAR2(32 BYTE),
  "SJJL" VARCHAR2(256 BYTE),
  "FHNR" VARCHAR2(4000 BYTE),
  "QQHS" NUMBER,
  "FHJG" VARCHAR2(8 BYTE),
  "FHDM" VARCHAR2(8 BYTE),
  "FHXX" VARCHAR2(4000 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 262144 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."CJSJ" IS '创建时间;请求时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."GXSJ" IS '更新时间;反馈时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."SJDX" IS '数据对象';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."CZIP" IS '操作ip';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."CZLX" IS '操作类型';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."URL" IS 'URL';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."XGCS" IS '相关参数';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."TOKEN" IS '权限id';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."SJJL" IS '数据记录;对应记录的主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."FHNR" IS '返回内容;请求结果的data';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."QQHS" IS '请求耗时';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."FHJG" IS '返回结果;请求结果的status';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."FHDM" IS '返回代码;请求结果的code';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_FWZR"."FHXX" IS '返回消息;请求结果的msg';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" IS '系统-日志-访问日志';

-- ----------------------------
-- Table structure for SYS_LOG_HTRZ
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_LOG_HTRZ";
CREATE TABLE "SJSJ2_DEV"."SYS_LOG_HTRZ" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "XC" VARCHAR2(512 BYTE),
  "JB" VARCHAR2(512 BYTE),
  "SCL" VARCHAR2(512 BYTE),
  "SCFF" VARCHAR2(32 BYTE),
  "SCH" VARCHAR2(8 BYTE),
  "XX" VARCHAR2(4000 BYTE),
  "SSXM" VARCHAR2(512 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 16384 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."XC" IS '线程';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."JB" IS '级别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."SCL" IS '输出类';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."SCFF" IS '输出方法';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."SCH" IS '输出行';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."XX" IS '消息';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_HTRZ"."SSXM" IS '所属项目';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_LOG_HTRZ" IS '系统-日志-后台日志';

-- ----------------------------
-- Table structure for SYS_LOG_PLCZRZ
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_LOG_PLCZRZ";
CREATE TABLE "SJSJ2_DEV"."SYS_LOG_PLCZRZ" (
  "ID" VARCHAR2(256 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(128 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "FWRZ" VARCHAR2(32 BYTE),
  "SJDX" VARCHAR2(32 BYTE),
  "CZLX" VARCHAR2(32 BYTE),
  "SJJL" VARCHAR2(256 BYTE),
  "XM" VARCHAR2(32 BYTE),
  "ZJHM" VARCHAR2(32 BYTE),
  "XGXX" CLOB,
  "FLAG01" VARCHAR2(128 BYTE),
  "FLAG02" VARCHAR2(128 BYTE),
  "FLAG03" VARCHAR2(128 BYTE),
  "FLAG04" VARCHAR2(128 BYTE),
  "FLAG05" VARCHAR2(128 BYTE),
  "FLAG06" VARCHAR2(128 BYTE),
  "FLAG07" VARCHAR2(128 BYTE),
  "FLAG08" VARCHAR2(128 BYTE),
  "FLAG09" VARCHAR2(128 BYTE),
  "FLAG10" VARCHAR2(128 BYTE),
  "FLAG11" VARCHAR2(128 BYTE),
  "FLAG12" VARCHAR2(128 BYTE),
  "FLAG13" VARCHAR2(128 BYTE),
  "FLAG14" VARCHAR2(128 BYTE),
  "FLAG15" VARCHAR2(128 BYTE),
  "FLAG16" VARCHAR2(128 BYTE),
  "FLAG17" VARCHAR2(128 BYTE),
  "FLAG18" VARCHAR2(128 BYTE),
  "FLAG19" VARCHAR2(128 BYTE),
  "FLAG20" VARCHAR2(128 BYTE),
  "FLAG21" VARCHAR2(128 BYTE),
  "FLAG22" VARCHAR2(128 BYTE),
  "FLAG23" VARCHAR2(128 BYTE),
  "FLAG24" VARCHAR2(128 BYTE),
  "FLAG25" VARCHAR2(128 BYTE),
  "FLAG26" VARCHAR2(128 BYTE),
  "FLAG27" VARCHAR2(128 BYTE),
  "FLAG28" VARCHAR2(128 BYTE),
  "FLAG29" VARCHAR2(128 BYTE),
  "FLAG30" VARCHAR2(128 BYTE),
  "FLAG31" VARCHAR2(128 BYTE),
  "FLAG32" VARCHAR2(128 BYTE),
  "FLAG33" VARCHAR2(128 BYTE),
  "FLAG34" VARCHAR2(128 BYTE),
  "FLAG35" VARCHAR2(128 BYTE),
  "FLAG36" VARCHAR2(128 BYTE),
  "FLAG37" VARCHAR2(128 BYTE),
  "FLAG38" VARCHAR2(128 BYTE),
  "FLAG39" VARCHAR2(128 BYTE),
  "FLAG40" VARCHAR2(128 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FWRZ" IS '访问日志;与访问日志关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."SJDX" IS '数据对象';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."CZLX" IS '操作类型';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."SJJL" IS '数据记录;对应记录的主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."XM" IS '姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."ZJHM" IS '证件号码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."XGXX" IS '相关信息;内容为json串，会单独拆分到flag01到flag40中';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG01" IS '备用信息01';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG02" IS '备用信息02';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG03" IS '备用信息03';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG04" IS '备用信息04';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG05" IS '备用信息05';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG06" IS '备用信息06';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG07" IS '备用信息07';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG08" IS '备用信息08';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG09" IS '备用信息09';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG10" IS '备用信息10';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG11" IS '备用信息11';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG12" IS '备用信息12';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG13" IS '备用信息13';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG14" IS '备用信息14';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG15" IS '备用信息15';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG16" IS '备用信息16';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG17" IS '备用信息17';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG18" IS '备用信息18';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG19" IS '备用信息19';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG20" IS '备用信息20';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG21" IS '备用信息21';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG22" IS '备用信息22';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG23" IS '备用信息23';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG24" IS '备用信息24';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG25" IS '备用信息25';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG26" IS '备用信息26';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG27" IS '备用信息27';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG28" IS '备用信息28';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG29" IS '备用信息29';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG30" IS '备用信息30';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG31" IS '备用信息31';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG32" IS '备用信息32';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG33" IS '备用信息33';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG34" IS '备用信息34';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG35" IS '备用信息35';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG36" IS '备用信息36';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG37" IS '备用信息37';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG38" IS '备用信息38';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG39" IS '备用信息39';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_PLCZRZ"."FLAG40" IS '备用信息40';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_LOG_PLCZRZ" IS '系统-日志-批量操作日志';

-- ----------------------------
-- Table structure for SYS_LOG_SJLZRZ
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_LOG_SJLZRZ";
CREATE TABLE "SJSJ2_DEV"."SYS_LOG_SJLZRZ" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "SJDX" VARCHAR2(32 BYTE),
  "SJZD" VARCHAR2(32 BYTE),
  "ZY" VARCHAR2(100 BYTE),
  "ZYMC" VARCHAR2(100 BYTE),
  "KSSJ" VARCHAR2(14 BYTE),
  "JSSJ" VARCHAR2(14 BYTE),
  "ZLSJC" VARCHAR2(100 BYTE),
  "JG" VARCHAR2(100 BYTE),
  "DQL" NUMBER DEFAULT 0,
  "XZL" NUMBER DEFAULT 0,
  "CFL" NUMBER DEFAULT 0,
  "WXL" NUMBER DEFAULT 0
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 16384 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."SJDX" IS '数据对象';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."SJZD" IS '数据账单';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."ZY" IS '作业';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."ZYMC" IS '作业名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."KSSJ" IS '开始时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."JSSJ" IS '结束时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."ZLSJC" IS '抽取标志';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."JG" IS '结果';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."DQL" IS '读取量';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."XZL" IS '新增量';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."CFL" IS '重复量';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJLZRZ"."WXL" IS '无效量';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_LOG_SJLZRZ" IS '系统-日志-数据流转日志';

-- ----------------------------
-- Table structure for SYS_LOG_SJSCCW
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW";
CREATE TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "SJDX" VARCHAR2(32 BYTE),
  "SJWJ" VARCHAR2(32 BYTE),
  "SJH" VARCHAR2(32 BYTE),
  "SJL" VARCHAR2(32 BYTE),
  "SJLM" VARCHAR2(128 BYTE),
  "SJZ" VARCHAR2(1024 BYTE),
  "CWXX" VARCHAR2(1024 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."SJDX" IS '数据对象';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."SJWJ" IS '数据文件';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."SJH" IS '数据行';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."SJL" IS '数据列';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."SJLM" IS '数据列名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."SJZ" IS '数据值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_LOG_SJSCCW"."CWXX" IS '错误信息';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW" IS '系统-日志-数据上传错误';

-- ----------------------------
-- Table structure for SYS_QX_APP
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_APP";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_APP" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(128 BYTE),
  "MS" VARCHAR2(4000 BYTE),
  "JP" VARCHAR2(512 BYTE),
  "QP" VARCHAR2(512 BYTE),
  "SJY" VARCHAR2(512 BYTE),
  "LB" VARCHAR2(512 BYTE),
  "BB" VARCHAR2(32 BYTE),
  "DZ" VARCHAR2(512 BYTE),
  "ZT" VARCHAR2(32 BYTE),
  "MM" VARCHAR2(256 BYTE),
  "ZDDLMS" VARCHAR2(32 BYTE),
  "FWDK" VARCHAR2(32 BYTE),
  "TZDK" VARCHAR2(32 BYTE),
  "FWQ" VARCHAR2(512 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."DM" IS '代码;代表唯一数据对象，多处使用，唯一';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."SJY" IS '数据源';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."LB" IS '类别@SYS_QX_APPLB';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."BB" IS '版本';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."DZ" IS '地址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."ZT" IS '状态@SYS_COMMON_ZT';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."MM" IS '密码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."ZDDLMS" IS '自动登陆模式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."FWDK" IS '访问端口';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."TZDK" IS '停止端口';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_APP"."FWQ" IS '服务器@SYS_QX_FWQ';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_APP" IS '系统-权限-应用';

-- ----------------------------
-- Table structure for SYS_QX_FWQ
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_FWQ";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_FWQ" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "IP" VARCHAR2(32 BYTE),
  "MS" VARCHAR2(1024 BYTE),
  "LB" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(32 BYTE),
  "LX" VARCHAR2(32 BYTE),
  "MM" VARCHAR2(256 BYTE),
  "FZR" VARCHAR2(1024 BYTE),
  "ZT" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."IP" IS 'IP';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."LB" IS '类别@SYS_QX_FWQLB';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."LX" IS '类型@SYS_QX_FWQLX;win、linux';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."MM" IS '密码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."FZR" IS '负责人';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_FWQ"."ZT" IS '状态@SYS_COMMON_ZT';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_FWQ" IS '系统-权限-服务器';

-- ----------------------------
-- Table structure for SYS_QX_JGXX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_JGXX";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_JGXX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "JGDM" VARCHAR2(32 BYTE),
  "JGMC" VARCHAR2(256 BYTE),
  "MCJP" VARCHAR2(1024 BYTE),
  "JGBM" VARCHAR2(256 BYTE),
  "JGJC" VARCHAR2(256 BYTE),
  "JCJP" VARCHAR2(128 BYTE),
  "JGLX" VARCHAR2(3 BYTE),
  "SJJG" VARCHAR2(32 BYTE),
  "JGCJ" NUMBER,
  "LXR" VARCHAR2(128 BYTE),
  "LXRDH" VARCHAR2(128 BYTE),
  "JGYX" VARCHAR2(32 BYTE),
  "JGDZ" VARCHAR2(256 BYTE),
  "JGMS" VARCHAR2(512 BYTE),
  "BZ" VARCHAR2(512 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 131072 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGDM" IS '机构代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGMC" IS '机构名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."MCJP" IS '名称简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGBM" IS '机构别名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGJC" IS '机构简称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JCJP" IS '简称简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGLX" IS '机构类型';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."SJJG" IS '上级机构';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGCJ" IS '机构层级';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."LXR" IS '联系人';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."LXRDH" IS '联系人电话';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGYX" IS '机构邮箱';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGDZ" IS '机构地址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."JGMS" IS '机构描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JGXX"."BZ" IS '备注';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_JGXX" IS '系统-权限-机构信息';

-- ----------------------------
-- Table structure for SYS_QX_JSQXGL
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "JS" VARCHAR2(32 BYTE),
  "QX" VARCHAR2(256 BYTE),
  "BZ" VARCHAR2(256 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 524288 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."JS" IS '角色';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."QX" IS '权限';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSQXGL"."BZ" IS '备注';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" IS '系统-权限-角色权限关联';

-- ----------------------------
-- Table structure for SYS_QX_JSXX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_JSXX";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_JSXX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(32 BYTE) NOT NULL,
  "DM" VARCHAR2(32 BYTE) NOT NULL,
  "MS" VARCHAR2(256 BYTE),
  "JSLX" VARCHAR2(32 BYTE),
  "SSYY" VARCHAR2(256 BYTE),
  "BZ" VARCHAR2(1024 BYTE),
  "FJS" VARCHAR2(1024 BYTE),
  "JSDJ" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."MC" IS '角色名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."DM" IS '角色代码;角色代码采用12位字符串，每两位为一级进行编码，后续权限控制会使用此编码进行权限判定';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."MS" IS '角色描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."JSLX" IS '角色类型@SYS_QX_JSLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."SSYY" IS '所属应用@SYS_QX_APP';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."FJS" IS '父角色;只能有一个父角色，编码也要以父角色编码为基础，父角色默认拥有子角色权限。';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_JSXX"."JSDJ" IS '角色等级';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_JSXX" IS '系统-权限-角色信息';

-- ----------------------------
-- Table structure for SYS_QX_QXXX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_QXXX";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_QXXX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(256 BYTE) NOT NULL,
  "DM" VARCHAR2(256 BYTE) NOT NULL,
  "MS" VARCHAR2(256 BYTE),
  "LX" VARCHAR2(32 BYTE),
  "SSYY" VARCHAR2(256 BYTE),
  "BZ" VARCHAR2(1024 BYTE),
  "FQX" VARCHAR2(256 BYTE),
  "DZLX" VARCHAR2(32 BYTE),
  "DKFS" VARCHAR2(32 BYTE),
  "DZ" VARCHAR2(256 BYTE),
  "TB" VARCHAR2(32 BYTE),
  "MCJP" VARCHAR2(256 BYTE),
  "MCQP" VARCHAR2(1024 BYTE),
  "ZCSJD" VARCHAR2(8 BYTE) DEFAULT '0',
  "SJDX" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 393216 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."DM" IS '代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."LX" IS '类型@SYS_QX_QXLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."SSYY" IS '所属应用@SYS_QX_APP';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."FQX" IS '父权限';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."DZLX" IS '地址类型@SYS_QX_QXDZLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."DKFS" IS '打开方式@SYS_QX_QXDKFS';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."DZ" IS '权限地址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."TB" IS '图标;对应文件管理的主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."MCJP" IS '名称简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."MCQP" IS '名称全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."ZCSJD" IS '支持手机端';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_QXXX"."SJDX" IS '数据对象@SYS_SJGL_SJDX';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_QXXX" IS '系统-权限-权限信息';

-- ----------------------------
-- Table structure for SYS_QX_YHJSGL
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "YH" VARCHAR2(32 BYTE),
  "JS" VARCHAR2(32 BYTE),
  "BZ" VARCHAR2(256 BYTE),
  "SHZT" VARCHAR2(32 BYTE) DEFAULT 0,
  "SHDJ" VARCHAR2(32 BYTE) DEFAULT '01'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."YH" IS '用户';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."JS" IS '角色';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."SHZT" IS '审核状态';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHJSGL"."SHDJ" IS '审核等级';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" IS '系统-权限-用户角色关联';

-- ----------------------------
-- Table structure for SYS_QX_YHXX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_QX_YHXX";
CREATE TABLE "SJSJ2_DEV"."SYS_QX_YHXX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(32 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "YHXM" VARCHAR2(32 BYTE) NOT NULL,
  "YHDM" VARCHAR2(32 BYTE),
  "YHMM" VARCHAR2(256 BYTE),
  "SFZH" VARCHAR2(18 BYTE),
  "YXQKS" VARCHAR2(64 BYTE),
  "YXQJS" VARCHAR2(64 BYTE),
  "SSJG" VARCHAR2(32 BYTE) DEFAULT '141B1AFC7E634176BDA7DB7F491A9004',
  "THLX" VARCHAR2(32 BYTE),
  "YHDJ" VARCHAR2(32 BYTE) DEFAULT '06',
  "YHMS" VARCHAR2(1024 BYTE),
  "YHYX" VARCHAR2(128 BYTE),
  "LXDH" VARCHAR2(256 BYTE),
  "LXDZ" VARCHAR2(256 BYTE),
  "MZ" VARCHAR2(32 BYTE),
  "GJ" VARCHAR2(32 BYTE),
  "XL" VARCHAR2(32 BYTE),
  "ZZMM" VARCHAR2(32 BYTE),
  "ZW" VARCHAR2(32 BYTE),
  "ZJ" VARCHAR2(32 BYTE),
  "BZ" VARCHAR2(1024 BYTE),
  "TX" VARCHAR2(32 BYTE),
  "XZIP" VARCHAR2(1024 BYTE),
  "WXYHID" VARCHAR2(32 BYTE),
  "WXYHXX" VARCHAR2(1024 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YHXM" IS '用户姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YHDM" IS '用户代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YHMM" IS '用户密码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."SFZH" IS '身份证号';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YXQKS" IS '有效期开始';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YXQJS" IS '有效期结束';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."SSJG" IS '所属机构@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."THLX" IS '用户类型@SYS_QX_YHLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YHDJ" IS '用户等级@SYS_QX_YHDJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YHMS" IS '用户描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."YHYX" IS '用户邮箱';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."LXDH" IS '联系电话';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."LXDZ" IS '联系地址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."MZ" IS '民族@SYS_COMMON_MZ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."GJ" IS '国籍@SYS_COMMON_GJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."XL" IS '学历@SYS_COMMON_XL';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."ZZMM" IS '政治面貌@SYS_COMMON_ZZMM';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."ZW" IS '职务@SYS_QX_ZW';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."ZJ" IS '职级@SYS_QX_ZJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."TX" IS '头像;对应文件管理的主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."XZIP" IS '限制IP';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."WXYHID" IS '微信用户ID';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_QX_YHXX"."WXYHXX" IS '微信用户信息json';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_QX_YHXX" IS '系统-权限-用户信息';

-- ----------------------------
-- Table structure for SYS_SJGL_BHSC
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "BHLB" VARCHAR2(32 BYTE),
  "DQZ" NUMBER DEFAULT 1,
  "DZL" NUMBER DEFAULT 1,
  "CSZ" NUMBER DEFAULT 1,
  "ZDZ" NUMBER DEFAULT 99999999,
  "DQZQ" VARCHAR2(32 BYTE),
  "CZZQ" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(256 BYTE),
  "MS" VARCHAR2(256 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."BHLB" IS '编号类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."DQZ" IS '当前值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."DZL" IS '递增量';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."CSZ" IS '初始值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."ZDZ" IS '最大值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."DQZQ" IS '当前周期';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."CZZQ" IS '重置周期';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BHSC"."MS" IS '描述';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" IS '系统-数据管理-编号生成';

-- ----------------------------
-- Table structure for SYS_SJGL_BLOB
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "NR" BLOB
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BLOB"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BLOB"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BLOB"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BLOB"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_BLOB"."NR" IS '内容';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" IS '系统-数据管理-BLOB';

-- ----------------------------
-- Table structure for SYS_SJGL_DZD
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_DZD";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(100 BYTE),
  "MC" CLOB,
  "MS" VARCHAR2(400 BYTE),
  "JP" VARCHAR2(400 BYTE),
  "QP" VARCHAR2(400 BYTE),
  "ZDLB" VARCHAR2(100 BYTE),
  "BZZD" VARCHAR2(100 BYTE),
  "SJLY" VARCHAR2(300 BYTE),
  "UPNODE" VARCHAR2(100 BYTE),
  "SJDJ" VARCHAR2(10 BYTE) DEFAULT '3'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 131072 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."PX" IS '排序;建议排序都按10、20、30的方式排序，方便修改穿插';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."DM" IS '代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."ZDLB" IS '字典类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."BZZD" IS '标准字典;用于数据标准化等场景，如性别可以有几套字典，然后关联一个标准字典,进一步通过mc关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."SJLY" IS '数据来源';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."UPNODE" IS '父节点';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_DZD"."SJDJ" IS '数据等级';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" IS '系统-数据管理-大字典';

-- ----------------------------
-- Table structure for SYS_SJGL_FILE
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_FILE";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" (
  "ID" VARCHAR2(256 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "YWDM" VARCHAR2(100 BYTE),
  "GLID" VARCHAR2(32 BYTE),
  "WJM" VARCHAR2(500 BYTE),
  "QCM" VARCHAR2(100 BYTE),
  "SJZT" VARCHAR2(10 BYTE),
  "SCLJ" VARCHAR2(1000 BYTE),
  "WJLX" VARCHAR2(10 BYTE),
  "WJLB" VARCHAR2(100 BYTE),
  "SJDJ" VARCHAR2(10 BYTE) DEFAULT '2',
  "WJDX" NUMBER
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 983040 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."YWDM" IS '业务代码;ZDRY_RYGL';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."GLID" IS '关联id;前端传';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."WJM" IS '文件名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."QCM" IS '去重码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."SJZT" IS '数据载体@SYS_SJGL_SJZT';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."SCLJ" IS '上传路径;ZDRY_RYGL/去重码.wjlx';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."WJLX" IS '文件类型';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."WJLB" IS '文件类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."SJDJ" IS '数据等级';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_FILE"."WJDX" IS '文件大小';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" IS '系统-数据管理-文件';

-- ----------------------------
-- Table structure for SYS_SJGL_GRBJ
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "BT" VARCHAR2(256 BYTE),
  "LB" VARCHAR2(256 BYTE) DEFAULT '99',
  "BQ" VARCHAR2(256 BYTE),
  "LX" VARCHAR2(256 BYTE) DEFAULT '02',
  "KJX" VARCHAR2(256 BYTE) DEFAULT '01',
  "ZT" VARCHAR2(256 BYTE) DEFAULT '01',
  "NR" CLOB,
  "JP" VARCHAR2(256 BYTE),
  "QP" VARCHAR2(1024 BYTE),
  "YDCS" NUMBER DEFAULT 0,
  "SJBJ" VARCHAR2(256 BYTE) DEFAULT NULL,
  "TB" VARCHAR2(32 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 131072 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."BT" IS '标题';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."LB" IS '大类@SYS_SJGL_BJLB';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."BQ" IS '标签';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."LX" IS '类型@SYS_SJGL_BJLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."KJX" IS '可见性@SYS_SJGL_BJKJX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."ZT" IS '状态@SYS_SJGL_BJZT';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."NR" IS '内容';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."YDCS" IS '阅读次数';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."SJBJ" IS '上级笔记@SYS_SJGL_GRBJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_GRBJ"."TB" IS '图标;对应文件管理的主键';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" IS '系统-数据管理-个人笔记';

-- ----------------------------
-- Table structure for SYS_SJGL_HTRW
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_HTRW";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_HTRW" (
  "ID" VARCHAR2(256 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "RWLB" VARCHAR2(64 BYTE),
  "RWMC" VARCHAR2(512 BYTE),
  "YKZJ" VARCHAR2(64 BYTE),
  "ZHGXSJ" VARCHAR2(64 BYTE),
  "ZXZT" VARCHAR2(64 BYTE),
  "ZLSJC" VARCHAR2(64 BYTE),
  "DS" VARCHAR2(64 BYTE),
  "GXSX" VARCHAR2(64 BYTE),
  "BZSX" VARCHAR2(64 BYTE),
  "JCPL" VARCHAR2(64 BYTE),
  "IDS" CLOB
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."RWLB" IS '任务类别@SYS_SJGL_HTRWLB';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."RWMC" IS '任务名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."YKZJ" IS '源库主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."ZHGXSJ" IS '最后更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."ZXZT" IS '执行状态@SYS_SJGL_ZXZT';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."ZLSJC" IS '增量时间戳';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."DS" IS '定时';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."GXSX" IS '更新时限';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."BZSX" IS '标志时限';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."JCPL" IS '监测频率';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_HTRW"."IDS" IS '主键集合;增量抽取时存储重合那部分数据主键，避免重复抽取';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_HTRW" IS '系统-数据管理-后台任务';

-- ----------------------------
-- Table structure for SYS_SJGL_SJDX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DXDM" VARCHAR2(256 BYTE),
  "DXMC" VARCHAR2(256 BYTE),
  "DXMS" VARCHAR2(4000 BYTE),
  "DXJP" VARCHAR2(512 BYTE),
  "DXQP" VARCHAR2(512 BYTE),
  "DXLB" VARCHAR2(512 BYTE),
  "DXLX" VARCHAR2(32 BYTE),
  "DXZY" VARCHAR2(512 BYTE),
  "DXZTLX" VARCHAR2(32 BYTE),
  "DXZT" VARCHAR2(32 BYTE) DEFAULT 'default',
  "DXGS" VARCHAR2(512 BYTE),
  "JTDX" VARCHAR2(64 BYTE),
  "ZJZD" VARCHAR2(32 BYTE),
  "QXZD" VARCHAR2(32 BYTE),
  "ZLZD" VARCHAR2(32 BYTE),
  "QCZD" VARCHAR2(32 BYTE),
  "JYZD" VARCHAR2(32 BYTE),
  "PCZD" VARCHAR2(32 BYTE),
  "YXXZD" VARCHAR2(32 BYTE),
  "FYTJXS" VARCHAR2(32 BYTE) DEFAULT '1',
  "MRPX" VARCHAR2(256 BYTE),
  "CSCX" VARCHAR2(32 BYTE) DEFAULT '1',
  "CXTJ" VARCHAR2(8 BYTE) DEFAULT '1',
  "BJXH" VARCHAR2(8 BYTE) DEFAULT '1',
  "LJQ" VARCHAR2(512 BYTE) DEFAULT '',
  "ZDDRSQL" CLOB,
  "SQLMB" CLOB,
  "ZYDJ" VARCHAR2(8 BYTE) DEFAULT '06'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 262144 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXDM" IS '对象代码;代表唯一数据对象，多处使用，唯一';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXMC" IS '对象名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXMS" IS '对象描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXJP" IS '对象简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXQP" IS '对象全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXLB" IS '对象类别@SYS_SJGL_DXLB;标准对象、临时对象、系统对象等人工分类';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXLX" IS '对象类型@SYS_SJGL_DXLX;表、视图、excel、txt等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXZY" IS '对象作用@SYS_SJGL_DXZY;增量导出、数据插入、数据更新、页面查询、页面新增、页面修改等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXZTLX" IS '对象载体类型@SYS_SJGL_DXZTLX;ORACLE、POSTGRESS、MYSQL、GREEPLAM、本地文件、FTP文件、FASTDFS文件、SOLR、ES、HIVE、HBASE等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXZT" IS '对象载体;根据对象载体类型不同，表示不同的具体载体，如具体数据库、ftp等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."DXGS" IS '对象归属;数据库的某个用户、ftp的目录等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."JTDX" IS '具体对象;数据库的表视图、文件名、文件正则等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."ZJZD" IS '主键字段;用于查询详情等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."QXZD" IS '权限字段;进行权限控制';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."ZLZD" IS '增量字段;进行增量抽取等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."QCZD" IS '去重字段;用于插入更新';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."JYZD" IS '校验字段;用于存放校验信息';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."PCZD" IS '批次字段;用于存放批次号，知道具体数据来自哪次抽取等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."YXXZD" IS '有效性字段;做逻辑删除等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."FYTJXS" IS '分页统计形式@SYS_SJGL_FYTJXS;控制分页查询数据量统计形式，如：默认形式、异步统计、默认不统计';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."MRPX" IS '默认排序;查询时的默认排序规则';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."CSCX" IS '初始查询@SYS_COMMON_LJPD;控制查询页面是否初始化查询';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."CXTJ" IS '查询条件@SYS_COMMON_LJPD;控制是否展示';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."BJXH" IS '编辑序号@SYS_COMMON_LJPD;控制是否显示编辑页面的字段序号';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."LJQ" IS '拦截器;后台扩展系统';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."ZDDRSQL" IS '字段导入SQL;用于刷新对象字段';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."SQLMB" IS 'SQL模板;用于扩展后端，基于beetl实现';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJDX"."ZYDJ" IS '资源等级@SYS_SJGL_ZYGJ;从高到低为1~10，按每三级分为高中低，一些较少使用的资源就设置为10级，10级默认不使用，需要使用时，需要特殊配置，系统默认6级';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" IS '系统-数据管理-数据对象';

-- ----------------------------
-- Table structure for SYS_SJGL_SJQC
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_SJQC";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_SJQC" (
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "ZYLB" VARCHAR2(128 BYTE),
  "QCZD" VARCHAR2(512 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 16384 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJQC"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJQC"."ZYLB" IS '资源类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJQC"."QCZD" IS '去重字段';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_SJQC" IS '系统-数据管理-数据去重;用于数据流转去重，流转的数据都插入该表，每条记录都经过该表过滤';

-- ----------------------------
-- Table structure for SYS_SJGL_SJZD
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "SJDX" VARCHAR2(32 BYTE),
  "ZDDM" VARCHAR2(32 BYTE),
  "ZDMC" VARCHAR2(512 BYTE),
  "ZDMS" VARCHAR2(1024 BYTE),
  "ZDJP" VARCHAR2(256 BYTE),
  "ZDQP" VARCHAR2(1024 BYTE),
  "ZDLX" VARCHAR2(32 BYTE),
  "ZDCD" NUMBER,
  "ZDKD" NUMBER DEFAULT 80,
  "CXMRZ" VARCHAR2(256 BYTE),
  "XZMRZ" VARCHAR2(1024 BYTE),
  "KJLX" VARCHAR2(32 BYTE) DEFAULT '$input',
  "ZDDX" VARCHAR2(32 BYTE) DEFAULT '0',
  "ZDFY" VARCHAR2(32 BYTE) DEFAULT '0',
  "YXPX" VARCHAR2(8 BYTE) DEFAULT '0',
  "LBZS" VARCHAR2(8 BYTE) DEFAULT '0',
  "CXZS" VARCHAR2(8 BYTE) DEFAULT '0',
  "XZZS" VARCHAR2(8 BYTE) DEFAULT '1',
  "BJZS" VARCHAR2(8 BYTE) DEFAULT '1',
  "XQZS" VARCHAR2(8 BYTE) DEFAULT '1',
  "CXBT" VARCHAR2(8 BYTE) DEFAULT '0',
  "BJBT" VARCHAR2(8 BYTE) DEFAULT '0',
  "YXBJ" VARCHAR2(8 BYTE) DEFAULT '1',
  "ZDZDLB" VARCHAR2(32 BYTE),
  "ZDYWLB" VARCHAR2(32 BYTE),
  "ZDTS" VARCHAR2(4000 BYTE),
  "CSSL" VARCHAR2(128 BYTE),
  "QCBH" NUMBER,
  "BZZD" VARCHAR2(32 BYTE),
  "MBZS" VARCHAR2(8 BYTE) DEFAULT '1',
  "CXMS" VARCHAR2(8 BYTE) DEFAULT '1',
  "ZYDJ" VARCHAR2(8 BYTE) DEFAULT '06'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 851968 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."SJDX" IS '数据对象';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDDM" IS '字段代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDMC" IS '字段名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDMS" IS '字段描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDJP" IS '字段简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDQP" IS '字段全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDLX" IS '字段类型';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDCD" IS '字段长度';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDKD" IS '字段宽度';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."CXMRZ" IS '查询默认值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."XZMRZ" IS '新增默认值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."KJLX" IS '控件类型@SYS_SJGL_KJLX;默认为1，1就是输入框，2是时间框，3是下拉框；';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDDX" IS '字典多选@SYS_COMMON_LJPD;字典下拉框是否支持多选';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDFY" IS '字典分页@SYS_COMMON_LJPD;字典下拉框是否分页展示';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."YXPX" IS '允许排序@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."LBZS" IS '列表展示@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."CXZS" IS '查询展示@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."XZZS" IS '新增展示@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."BJZS" IS '编辑展示@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."XQZS" IS '详情展示@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."CXBT" IS '查询必填@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."BJBT" IS '编辑必填@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."YXBJ" IS '允许编辑@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDZDLB" IS '字段字典类别@SYS_COMMON_ZDLB';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDYWLB" IS '字典业务类别@SYS_SJGL_ZDYWLB';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZDTS" IS '字段提示';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."CSSL" IS 'CSS类;将填充到class中';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."QCBH" IS '去重编号';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."BZZD" IS '标准字段';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."MBZS" IS '模板展示@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."CXMS" IS '查询模式@SYS_SJGL_SJZD_SSMS;字段的默认搜索模式，模糊、右模糊等';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZD"."ZYDJ" IS '资源等级@SYS_SJGL_ZYGJ;从高到低为1~10，按每三级分为高中低，一些较少使用的资源就设置为10级，10级默认不使用，需要使用时，需要特殊配置，系统默认6级';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" IS '系统-数据管理-数据字段';

-- ----------------------------
-- Table structure for SYS_SJGL_SJZT
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_SJZT";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_SJZT" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(128 BYTE),
  "MS" VARCHAR2(4000 BYTE),
  "JP" VARCHAR2(512 BYTE),
  "QP" VARCHAR2(512 BYTE),
  "LX" VARCHAR2(256 BYTE),
  "FWFS" VARCHAR2(256 BYTE),
  "JNDI" VARCHAR2(256 BYTE),
  "LJC" VARCHAR2(1024 BYTE),
  "YHM" VARCHAR2(256 BYTE),
  "MM" VARCHAR2(256 BYTE),
  "ZT" VARCHAR2(32 BYTE) DEFAULT '0',
  "CSYJ" VARCHAR2(256 BYTE),
  "SJKQD" VARCHAR2(256 BYTE),
  "DXGS" VARCHAR2(255 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 16384 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."DM" IS '代码;代表唯一数据对象，多处使用，唯一';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."LX" IS '类型';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."FWFS" IS '访问方式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."JNDI" IS 'JNDI名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."LJC" IS '连接串';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."YHM" IS '用户名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."MM" IS '密码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."ZT" IS '状态';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."CSYJ" IS '测试语句';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."SJKQD" IS '数据库驱动';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_SJZT"."DXGS" IS '对象归属;就是该数据库的表所属SCHEMA';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_SJZT" IS '系统-数据管理-数据载体';

-- ----------------------------
-- Table structure for SYS_SJGL_TYZD
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(100 BYTE),
  "MC" VARCHAR2(4000 BYTE),
  "MS" VARCHAR2(400 BYTE),
  "JP" VARCHAR2(400 BYTE),
  "QP" VARCHAR2(400 BYTE),
  "ZDLB" VARCHAR2(100 BYTE),
  "BZZD" VARCHAR2(100 BYTE),
  "LBSQL" VARCHAR2(4000 BYTE),
  "SJLY" VARCHAR2(300 BYTE),
  "UPNODE" VARCHAR2(100 BYTE),
  "CACHE" VARCHAR2(10 BYTE) DEFAULT '1',
  "SJDJ" VARCHAR2(8 BYTE) DEFAULT '3'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 2097152 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."PX" IS '排序;建议排序都按10、20、30的方式排序，方便修改穿插';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."DM" IS '代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."ZDLB" IS '字典类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."BZZD" IS '标准字典;用于数据标准化等场景，如性别可以有几套字典，然后关联一个标准字典,进一步通过mc关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."LBSQL" IS '类别SQL;当次SQL为空时，字典默认在此统一字典表中，有SQL则通过SQL获取字典';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."SJLY" IS '数据来源';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."UPNODE" IS '父节点';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."CACHE" IS '是否缓存';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD"."SJDJ" IS '数据等级';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" IS '系统-数据管理-统一字典';

-- ----------------------------
-- Table structure for SYS_SJGL_TYZD_DEMO
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(100 BYTE),
  "MC" VARCHAR2(4000 BYTE),
  "MS" VARCHAR2(400 BYTE),
  "JP" VARCHAR2(400 BYTE),
  "QP" VARCHAR2(400 BYTE),
  "ZDLB" VARCHAR2(100 BYTE),
  "BZZD" VARCHAR2(100 BYTE),
  "LBSQL" VARCHAR2(4000 BYTE),
  "SJLY" VARCHAR2(300 BYTE),
  "UPNODE" VARCHAR2(100 BYTE),
  "CACHE" VARCHAR2(10 BYTE) DEFAULT '1',
  "SJDJ" VARCHAR2(10 BYTE) DEFAULT '3'
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 16384 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."PX" IS '排序;建议排序都按10、20、30的方式排序，方便修改穿插';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."DM" IS '代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."ZDLB" IS '字典类别';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."BZZD" IS '标准字典;用于数据标准化等场景，如性别可以有几套字典，然后关联一个标准字典,进一步通过mc关联';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."LBSQL" IS '类别SQL;当次SQL为空时，字典默认在此统一字典表中，有SQL则通过SQL获取字典';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."SJLY" IS '数据来源';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."UPNODE" IS '父节点';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."CACHE" IS '是否缓存';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO"."SJDJ" IS '数据等级';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" IS '系统-数据管理-统一字典';

-- ----------------------------
-- Table structure for SYS_SJGL_XTCS
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS";
CREATE TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(100 BYTE),
  "MC" VARCHAR2(4000 BYTE),
  "MRZ" VARCHAR2(4000 BYTE),
  "MS" VARCHAR2(400 BYTE),
  "JP" VARCHAR2(400 BYTE),
  "QP" VARCHAR2(400 BYTE),
  "SJLY" VARCHAR2(300 BYTE),
  "UPNODE" VARCHAR2(100 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."DM" IS '代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."MRZ" IS '默认值';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."SJLY" IS '数据来源';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_SJGL_XTCS"."UPNODE" IS '父节点';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS" IS '系统-数据管理-系统参数';

-- ----------------------------
-- Table structure for SYS_TEST_USER
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_TEST_USER";
CREATE TABLE "SJSJ2_DEV"."SYS_TEST_USER" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "YHXM" VARCHAR2(32 BYTE) NOT NULL,
  "YHDM" VARCHAR2(32 BYTE) NOT NULL,
  "YHMM" VARCHAR2(64 BYTE),
  "SFZH" VARCHAR2(18 BYTE),
  "YXQKS" VARCHAR2(64 BYTE),
  "YXQJS" VARCHAR2(64 BYTE),
  "SSJG" VARCHAR2(32 BYTE),
  "THLX" VARCHAR2(2 BYTE),
  "YHDJ" VARCHAR2(2 BYTE),
  "YHMS" VARCHAR2(1024 BYTE),
  "YHYX" VARCHAR2(32 BYTE),
  "LXDH" VARCHAR2(32 BYTE),
  "LXDZ" VARCHAR2(256 BYTE),
  "MZ" VARCHAR2(2 BYTE),
  "GJ" VARCHAR2(5 BYTE),
  "XL" VARCHAR2(2 BYTE),
  "ZZMM" VARCHAR2(2 BYTE),
  "ZW" VARCHAR2(2 BYTE),
  "ZJ" VARCHAR2(2 BYTE),
  "BZ" VARCHAR2(1024 BYTE),
  "TX" VARCHAR2(32 BYTE),
  "XZIP" VARCHAR2(1024 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YHXM" IS '用户姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YHDM" IS '用户代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YHMM" IS '用户密码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."SFZH" IS '身份证号';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YXQKS" IS '有效期开始';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YXQJS" IS '有效期结束';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."SSJG" IS '所属机构@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."THLX" IS '用户类型@SYS_QX_YHLX';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YHDJ" IS '用户等级@SYS_QX_YHDJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YHMS" IS '用户描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."YHYX" IS '用户邮箱';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."LXDH" IS '联系电话';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."LXDZ" IS '联系地址';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."MZ" IS '民族@SYS_COMMON_MZ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."GJ" IS '国籍@SYS_COMMON_GJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."XL" IS '学历@SYS_COMMON_XL';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."ZZMM" IS '政治面貌@SYS_COMMON_ZZMM';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."ZW" IS '职务@SYS_QX_ZW';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."ZJ" IS '职级@SYS_QX_ZJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."BZ" IS '备注';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."TX" IS '头像;对应文件管理的主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_TEST_USER"."XZIP" IS '限制IP';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_TEST_USER" IS '系统-测试-用户';

-- ----------------------------
-- Table structure for SYS_YXJK_JKRW
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW";
CREATE TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "RWLX" VARCHAR2(32 BYTE) NOT NULL,
  "JTRW" VARCHAR2(32 BYTE) NOT NULL,
  "LXRXM" VARCHAR2(1024 BYTE),
  "LXRDM" VARCHAR2(1024 BYTE),
  "LXDWMC" VARCHAR2(256 BYTE),
  "LXDWDM" VARCHAR2(32 BYTE),
  "YLRW" VARCHAR2(512 BYTE),
  "RWZT" VARCHAR2(32 BYTE) DEFAULT '0' NOT NULL,
  "RWDJ" VARCHAR2(32 BYTE) DEFAULT '1' NOT NULL,
  "CLFK" VARCHAR2(1024 BYTE),
  "JCSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss') NOT NULL,
  "XXMB" VARCHAR2(512 BYTE),
  "YCYY" VARCHAR2(4000 BYTE),
  "RWMC" VARCHAR2(256 BYTE) NOT NULL,
  "RWLB" VARCHAR2(32 BYTE) DEFAULT '99',
  "RWPCH" VARCHAR2(64 BYTE),
  "RWDM" VARCHAR2(64 BYTE) NOT NULL,
  "RWDS" VARCHAR2(64 BYTE),
  "YCLX" VARCHAR2(64 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."PX" IS '排序;按顺序监控';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWLX" IS '任务类型@SYS_YXJK_RWLX;监控任务的类型';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."JTRW" IS '具体任务';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."LXRXM" IS '联系人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."LXRDM" IS '联系人代码@SYS_COMMON_USER;可选，多选，会收到短信和工作平台消息';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."LXDWMC" IS '联系单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."LXDWDM" IS '联系单位代码@SYS_COMMON_ORG;可选，会收到短信和工作平台消息';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."YLRW" IS '依赖任务';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWZT" IS '任务状态@SYS_COMMON_ZT;最新';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWDJ" IS '任务等级@SYS_COMMON_DJ';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."CLFK" IS '处理反馈;人工反馈处理进度，生成消息，按异常消息渠道发送消息给相关联系人';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."JCSJ" IS '监测时间;最新一次进行数据库状态监测的时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."XXMB" IS '消息模板;监控到异常时根据此模板生成预警消息';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."YCYY" IS '异常原因;监控系统生成，实际异常信息，具体问题定位';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWMC" IS '任务名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWLB" IS '任务类别;人工业务上的分类';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWPCH" IS '任务批次号';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWDM" IS '任务代码';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."RWDS" IS '任务定时;为空表示持续执行';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_JKRW"."YCLX" IS '异常类型@SYS_YXJK_YCLX';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" IS '系统-运行监控-监控任务';

-- ----------------------------
-- Table structure for SYS_YXJK_XX
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_YXJK_XX";
CREATE TABLE "SJSJ2_DEV"."SYS_YXJK_XX" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "JKRW" VARCHAR2(32 BYTE),
  "XXLX" VARCHAR2(32 BYTE),
  "YCYY" VARCHAR2(4000 BYTE),
  "XXNR" VARCHAR2(1024 BYTE),
  "XXDJ" VARCHAR2(32 BYTE),
  "YCLX" VARCHAR2(64 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."YXX" IS '有效性@SYS_COMMON_LJPD;无效的消息不发送';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."PX" IS '排序;按顺序监控';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."JKRW" IS '监控任务';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."XXLX" IS '消息类型@SYS_YXJK_XXLX;异常、恢复，跟进';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."YCYY" IS '异常原因;监控系统生成，实际异常信息，具体问题定位';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."XXNR" IS '消息内容;通过消息模板生成';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."XXDJ" IS '消息等级@SYS_COMMON_JJCD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_XX"."YCLX" IS '异常类型@SYS_YXJK_YCLX';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_YXJK_XX" IS '系统-运行监控-消息';

-- ----------------------------
-- Table structure for SYS_YXJK_ZDYSQL
-- ----------------------------
DROP TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL";
CREATE TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" (
  "ID" VARCHAR2(32 BYTE) DEFAULT sys_guid() NOT NULL,
  "CJSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "GXSJ" VARCHAR2(14 BYTE) DEFAULT to_char(sysdate,'yyyymmddhh24miss'),
  "YXX" VARCHAR2(8 BYTE) DEFAULT '1',
  "PX" NUMBER DEFAULT 99999,
  "KZXX" VARCHAR2(4000 BYTE) DEFAULT '{}',
  "CJRXM" VARCHAR2(64 BYTE),
  "CJRDM" VARCHAR2(32 BYTE),
  "CJRDWMC" VARCHAR2(256 BYTE),
  "CJRDWDM" VARCHAR2(32 BYTE),
  "DM" VARCHAR2(32 BYTE),
  "MC" VARCHAR2(128 BYTE),
  "MS" VARCHAR2(4000 BYTE),
  "JP" VARCHAR2(512 BYTE),
  "QP" VARCHAR2(512 BYTE),
  "SQL" VARCHAR2(4000 BYTE),
  "ZT" VARCHAR2(32 BYTE),
  "SJK" VARCHAR2(128 BYTE)
)
LOGGING
NOCOMPRESS
PCTFREE 10
INITRANS 1
STORAGE (
  INITIAL 65536 
  NEXT 8192 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
)
PARALLEL 1
NOCACHE
DISABLE ROW MOVEMENT
;
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."ID" IS '主键';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."CJSJ" IS '创建时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."GXSJ" IS '更新时间';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."YXX" IS '有效性@SYS_COMMON_LJPD';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."PX" IS '排序';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."KZXX" IS '扩展信息;JSON格式';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."CJRXM" IS '创建人姓名';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."CJRDM" IS '创建人代码@SYS_COMMON_USER';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."CJRDWMC" IS '创建人单位名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."CJRDWDM" IS '创建人单位代码@SYS_COMMON_ORG';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."DM" IS '代码;代表唯一数据对象，多处使用，唯一';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."MC" IS '名称';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."MS" IS '描述';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."JP" IS '简拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."QP" IS '全拼';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."SQL" IS '自定义sql';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."ZT" IS '状态@SYS_COMMON_ZT';
COMMENT ON COLUMN "SJSJ2_DEV"."SYS_YXJK_ZDYSQL"."SJK" IS '数据库@SYS_COMMON_SJZT';
COMMENT ON TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" IS '系统-运行监控-自定义sql';

-- ----------------------------
-- View structure for V_SYS_BDHC_HM
-- ----------------------------
CREATE OR REPLACE VIEW "SJSJ2_DEV"."V_SYS_BDHC_HM" AS select hm."ID",
       hm."CJSJ",
       hm."GXSJ",
       hm."YXX",
       hm."PX",
       hm."KZXX",
       hm."MC",
       hm."MS",
       hm."LB",
       hm."SSRW",
       hm."SSXM",
       hm."HCZJLX",
       hm."HCZJHM",
       hm."QCBZ",
       hm."ZZJLX",
       hm."ZZJHM",
       hm."KSSJ",
       hm."JSSJ",
       hm."BZ",
       hm."HMYKZJ",
       hm."FLAG01",
       hm."FLAG02",
       hm."FLAG03",
       hm."FLAG04",
       hm."FLAG05",
       hm."FLAG06",
       hm."FLAG07",
       hm."FLAG08",
       hm."FLAG09",
       hm."FLAG10",
       rw.cjsj     rw_cjsj,
       rw.gxsj     rw_gxsj,
       rw.yxx      rw_yxx,
       rw.px       rw_px,
       rw.kzxx     rw_kzxx,
       rw.cjrxm    rw_cjrxm,
       rw.cjrdm    rw_cjrdm,
       rw.cjrdwmc  rw_cjrdwmc,
       rw.cjrdwdm  rw_cjrdwdm,
       rw.cjrlxfs  rw_cjrlxfs,
       rw.sqsj     rw_sqsj,
       rw.mc       rw_mc,
       rw.ms       rw_ms,
       rw.ssxm     rw_ssxm,
       rw.sy       rw_sy,
       rw.bdzy     rw_bdzy,
       rw.pczy     rw_pczy,
       rw.fhzy     rw_fhzy,
       rw.jczy     rw_jczy,
       rw.bz       rw_bz,
       rw.shrxm    rw_shrxm,
       rw.shrzjhm  rw_shrzjhm,
       rw.shdw     rw_shdw,
       rw.shsj     rw_shsj
  from sys_bdhc_hm hm
 inner join sys_bdhc_rw rw
    on hm.ssrw = rw.id
/**
系统-比对核查-号码关联视图
**/;

-- ----------------------------
-- View structure for V_SYS_BDHC_JG
-- ----------------------------
CREATE OR REPLACE VIEW "SJSJ2_DEV"."V_SYS_BDHC_JG" AS select jg."ID",
       jg."CJSJ",
       jg."GXSJ",
       jg."YXX",
       jg."PX",
       jg."KZXX",
       jg."ZYLB",
       jg."QCZD",
       jg."HCZJLX",
       jg."HCZJHM",
       jg."ZZJLX",
       jg."ZZJHM",
       jg."HCHM",
       jg."HMYKZJ",
       jg."ZYYKZJ",
       jg."RYKSJ",
       jg."HCFS",
       jg."JD",
       jg."WD",
       jg."SFDMC",
       jg."SFDDM",
       jg."MDDMC",
       jg."MDDDM",
       jg."HDFSSJ",
       jg."HDFSDDQH",
       jg."HDFSDDXZ",
       jg."HDFSDDSSSHCS",
       jg."HDFSDDSSSHCSDM",
       jg."HDFSDDSSGAJG",
       jg."HDFSDDSSGAJGJGDM",
       jg."DJZJLX",
       jg."DJZJHM",
       jg."DJXM",
       jg."DJWWXM",
       jg."DJXB",
       jg."DJCSRQ",
       jg."HDXGXX",
       jg."DTXXTGDW",
       jg."DTXXTGDWJGDM",
       jg."FLAG01",
       jg."FLAG02",
       jg."FLAG03",
       jg."FLAG04",
       jg."FLAG05",
       jg."FLAG06",
       jg."FLAG07",
       jg."FLAG08",
       jg."FLAG09",
       jg."FLAG10",
       jg."FLAG11",
       jg."FLAG12",
       jg."FLAG13",
       jg."FLAG14",
       jg."FLAG15",
       jg."FLAG16",
       jg."FLAG17",
       jg."FLAG18",
       jg."FLAG19",
       jg."FLAG20",
       jg."FLAG21",
       jg."FLAG22",
       jg."FLAG23",
       jg."FLAG24",
       jg."FLAG25",
       jg."FLAG26",
       jg."FLAG27",
       jg."FLAG28",
       jg."FLAG29",
       jg."FLAG30",
       jg."FLAG31",
       jg."FLAG32",
       jg."FLAG33",
       jg."FLAG34",
       jg."FLAG35",
       jg."FLAG36",
       jg."FLAG37",
       jg."FLAG38",
       jg."FLAG39",
       jg."FLAG40",
       jg."HDXGWJ",
       jg."PPGZ",
       jg."QSRXM",
       jg."QSRDM",
       jg."QSRDWMC",
       jg."QSRDWDM",
       jg."QSSJ",
       jg."ZLZT",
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
    on hm.ssrw = rw.id
/**
系统-比对核查-比对结果关联视图
**/;

-- ----------------------------
-- View structure for V_XNDX
-- ----------------------------
CREATE OR REPLACE VIEW "SJSJ2_DEV"."V_XNDX" AS select '' id,1 repeat from dual;

-- ----------------------------
-- Function structure for DES_DE
-- ----------------------------

-- ----------------------------
-- Function structure for DES_EN
-- ----------------------------

-- ----------------------------
-- Function structure for F_XZMRZ
-- ----------------------------
CREATE OR REPLACE
FUNCTION "SJSJ2_DEV"."F_XZMRZ" AS
begin
DBMS_OUTPUT.ENABLE (buffer_size=>null);
execute immediate sql_cur into text_c1;
text_c1 := substr(text_c1, 1, 4000);
if substr(text_c1,1,1)='''' then
  text_c1 := substr(text_c1,2,length(text_c1)-2);
END IF;
RETURN TEXT_C1;
END;
/

-- ----------------------------
-- Function structure for GETDISTANCE
-- ----------------------------
CREATE OR REPLACE
FUNCTION "SJSJ2_DEV"."GETDISTANCE" AS
begin
  s := 2 *
       Asin(Sqrt(power(sin(a / 2), 2) +
                 cos(radLat1) * cos(radLat2) * power(sin(b / 2), 2)));
  s := s * earth_padius;
  s := Round(s * 10000) / 10000;
  return s;
end;
/

-- ----------------------------
-- Function structure for LONG_TO_CHAR
-- ----------------------------
CREATE OR REPLACE
FUNCTION "SJSJ2_DEV"."LONG_TO_CHAR" AS
begin
DBMS_OUTPUT.ENABLE (buffer_size=>null);
execute immediate sql_cur into text_c1;
text_c1 := substr(text_c1, 1, 4000);
RETURN TEXT_C1;
END;
/

-- ----------------------------
-- Function structure for MD5
-- ----------------------------
CREATE OR REPLACE
FUNCTION "SJSJ2_DEV"."MD5" AS
BEGIN
retval := utl_raw.cast_to_raw(DBMS_OBFUSCATION_TOOLKIT.MD5(INPUT_STRING => in_str));
--dbms_output.put_line('<'||in_str||'>??MD5:'||retval);
RETURN retval;
END;
/

-- ----------------------------
-- Function structure for RADIAN
-- ----------------------------
CREATE OR REPLACE
FUNCTION "SJSJ2_DEV"."RADIAN" AS
begin
return  d* PI/180.0;
end ;
/

-- ----------------------------
-- Primary Key structure for table JCGA_JCYG_JCXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" ADD CONSTRAINT "PK_JCGA_JCYG_YGJCXX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table JCGA_JCYG_JCXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" ADD CONSTRAINT "SYS_C0035102" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" ADD CONSTRAINT "SYS_C0036065" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" ADD CONSTRAINT "SYS_C0056949" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" ADD CONSTRAINT "SYS_C0063666" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_JCXX" ADD CONSTRAINT "SYS_C007352" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table JCGA_JCYG_SHGX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" ADD CONSTRAINT "PK_JCGA_JCYG_SHGX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table JCGA_JCYG_SHGX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" ADD CONSTRAINT "SYS_C0035105" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" ADD CONSTRAINT "SYS_C0036067" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" ADD CONSTRAINT "SYS_C0056950" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" ADD CONSTRAINT "SYS_C0063667" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."JCGA_JCYG_SHGX" ADD CONSTRAINT "SYS_C007353" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table QT_DCXT_CZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_CZ" ADD CONSTRAINT "SYS_C0035108" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_CZ" ADD CONSTRAINT "SYS_C0048641" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_CZ" ADD CONSTRAINT "SYS_C0056951" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_CZ" ADD CONSTRAINT "SYS_C0063668" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_CZ" ADD CONSTRAINT "SYS_C007354" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table QT_DCXT_DPGL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_DPGL" ADD CONSTRAINT "SYS_C0035110" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_DPGL" ADD CONSTRAINT "SYS_C0048642" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_DPGL" ADD CONSTRAINT "SYS_C0056952" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_DPGL" ADD CONSTRAINT "SYS_C0063669" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_DCXT_DPGL" ADD CONSTRAINT "SYS_C007355" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table QT_GJZQ_ZHMX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX" ADD CONSTRAINT "SYS_C0035112" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX" ADD CONSTRAINT "SYS_C0055525" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX" ADD CONSTRAINT "SYS_C0056953" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX" ADD CONSTRAINT "SYS_C0063670" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."QT_GJZQ_ZHMX" ADD CONSTRAINT "SYS_C007356" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SHRMYY_HLB_GPHSZS
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" ADD CONSTRAINT "BIN$omj818exTguoscsyDFzquA==$0" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SHRMYY_HLB_GPHSZS
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" ADD CONSTRAINT "BIN$Uj6WX7WGRvuRReUpNMfctA==$0" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" ADD CONSTRAINT "SYS_C0035114" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" ADD CONSTRAINT "SYS_C0056307" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" ADD CONSTRAINT "SYS_C0056954" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" ADD CONSTRAINT "SYS_C0063671" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_GPHSZS" ADD CONSTRAINT "SYS_C007357" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SHRMYY_HLB_HSRYXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" ADD CONSTRAINT "BIN$UMqtgsORTCuJQnWA8rW18Q==$0" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SHRMYY_HLB_HSRYXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" ADD CONSTRAINT "BIN$vu1b8HysSUKviYzBSyBfoQ==$0" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" ADD CONSTRAINT "SYS_C0035118" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" ADD CONSTRAINT "SYS_C0056308" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" ADD CONSTRAINT "SYS_C0056955" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" ADD CONSTRAINT "SYS_C0063672" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_HSRYXX" ADD CONSTRAINT "SYS_C007358" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table SHRMYY_HLB_ZLJCJL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" ADD CONSTRAINT "SYS_C0033925" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" ADD CONSTRAINT "SYS_C0035122" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" ADD CONSTRAINT "SYS_C0056309" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" ADD CONSTRAINT "SYS_C0056956" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" ADD CONSTRAINT "SYS_C0063673" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCJL" ADD CONSTRAINT "SYS_C007359" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table SHRMYY_HLB_ZLJCX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" ADD CONSTRAINT "SYS_C0033926" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" ADD CONSTRAINT "SYS_C0035125" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" ADD CONSTRAINT "SYS_C0056310" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" ADD CONSTRAINT "SYS_C0056957" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" ADD CONSTRAINT "SYS_C0063674" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCX" ADD CONSTRAINT "SYS_C007360" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table SHRMYY_HLB_ZLJCZB
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" ADD CONSTRAINT "SYS_C0033924" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" ADD CONSTRAINT "SYS_C0035128" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" ADD CONSTRAINT "SYS_C0056311" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" ADD CONSTRAINT "SYS_C0056958" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" ADD CONSTRAINT "SYS_C0063675" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_HLB_ZLJCZB" ADD CONSTRAINT "SYS_C007361" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SHRMYY_JCXX_KSXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" ADD CONSTRAINT "BIN$Qra8d2ujQyqlxEWfl9rs+Q==$0" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SHRMYY_JCXX_KSXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" ADD CONSTRAINT "BIN$3/D80VNzQt+lqUBeCzNsTg==$0" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" ADD CONSTRAINT "SYS_C0035131" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" ADD CONSTRAINT "SYS_C0056312" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" ADD CONSTRAINT "SYS_C0056959" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" ADD CONSTRAINT "SYS_C0063676" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SHRMYY_JCXX_KSXX" ADD CONSTRAINT "SYS_C007362" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_FK
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_FK" ADD CONSTRAINT "PK_SYS_BDHC_FK" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_FK
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_FK" ADD CONSTRAINT "SYS_C0035135" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_FK" ADD CONSTRAINT "SYS_C0056960" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_FK" ADD CONSTRAINT "SYS_C0059651" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_FK" ADD CONSTRAINT "SYS_C0063677" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_FK" ADD CONSTRAINT "SYS_C007363" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_GZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" ADD CONSTRAINT "PK_SYS_BDHC_GZ" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_GZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" ADD CONSTRAINT "SYS_C0035138" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" ADD CONSTRAINT "SYS_C0046807" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" ADD CONSTRAINT "SYS_C0056961" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" ADD CONSTRAINT "SYS_C0063678" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZ" ADD CONSTRAINT "SYS_C007364" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_GZZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" ADD CONSTRAINT "PK_SYS_BDHC_GZZD" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_GZZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" ADD CONSTRAINT "SYS_C0035141" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" ADD CONSTRAINT "SYS_C0046818" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" ADD CONSTRAINT "SYS_C0056962" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" ADD CONSTRAINT "SYS_C0063679" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_GZZD" ADD CONSTRAINT "SYS_C007365" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_HM
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_HM" ADD CONSTRAINT "PK_SYS_BDHC_HM" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_HM
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_HM" ADD CONSTRAINT "SYS_C0035144" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_HM" ADD CONSTRAINT "SYS_C0046837" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_HM" ADD CONSTRAINT "SYS_C0056963" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_HM" ADD CONSTRAINT "SYS_C0063680" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_HM" ADD CONSTRAINT "SYS_C007366" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_BDHC_HM
-- ----------------------------
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_HM_GXSJ"
  ON "SJSJ2_DEV"."SYS_BDHC_HM" ("GXSJ" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_HM_HCZJHM"
  ON "SJSJ2_DEV"."SYS_BDHC_HM" ("HCZJHM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_HM_HCZJLX"
  ON "SJSJ2_DEV"."SYS_BDHC_HM" ("HCZJLX" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_HM_JSSJ"
  ON "SJSJ2_DEV"."SYS_BDHC_HM" ("JSSJ" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_HM_ZZJHM"
  ON "SJSJ2_DEV"."SYS_BDHC_HM" ("ZZJHM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_HM_ZZJLX"
  ON "SJSJ2_DEV"."SYS_BDHC_HM" ("ZZJLX" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_JG
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_JG" ADD CONSTRAINT "PK_SYS_BDHC_JG" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_JG
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_JG" ADD CONSTRAINT "SYS_C0035147" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_JG" ADD CONSTRAINT "SYS_C0046773" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_JG" ADD CONSTRAINT "SYS_C0056964" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_JG" ADD CONSTRAINT "SYS_C0063681" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_JG" ADD CONSTRAINT "SYS_C007367" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_BDHC_JG
-- ----------------------------
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_JG_CJSJ"
  ON "SJSJ2_DEV"."SYS_BDHC_JG" ("CJSJ" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_JG_GXSJ"
  ON "SJSJ2_DEV"."SYS_BDHC_JG" ("GXSJ" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_JG_HCHM"
  ON "SJSJ2_DEV"."SYS_BDHC_JG" ("HCHM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE UNIQUE INDEX "SJSJ2_DEV"."IDX_SYS_BDHC_JG_QCZD"
  ON "SJSJ2_DEV"."SYS_BDHC_JG" ("QCZD" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_RW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_RW" ADD CONSTRAINT "PK_SYS_BDHC_RW" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_RW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_RW" ADD CONSTRAINT "SYS_C0035150" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_RW" ADD CONSTRAINT "SYS_C0046829" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_RW" ADD CONSTRAINT "SYS_C0056965" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_RW" ADD CONSTRAINT "SYS_C0063682" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_RW" ADD CONSTRAINT "SYS_C007368" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_WXJG
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_WXJG" ADD CONSTRAINT "PK_SYS_BDHC_WXJG" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_WXJG
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_WXJG" ADD CONSTRAINT "SYS_C0056966" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_WXJG" ADD CONSTRAINT "SYS_C0063984" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_WXJG" ADD CONSTRAINT "SYS_C007369" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_XM
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_XM" ADD CONSTRAINT "PK_SYS_BDHC_XM" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_XM
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_XM" ADD CONSTRAINT "SYS_C0035153" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_XM" ADD CONSTRAINT "SYS_C0046758" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_XM" ADD CONSTRAINT "SYS_C0056967" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_XM" ADD CONSTRAINT "SYS_C0063683" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_XM" ADD CONSTRAINT "SYS_C007370" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_BDHC_ZY
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" ADD CONSTRAINT "PK_SYS_BDHC_ZY" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_BDHC_ZY
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" ADD CONSTRAINT "SYS_C0035156" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" ADD CONSTRAINT "SYS_C0046827" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" ADD CONSTRAINT "SYS_C0056968" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" ADD CONSTRAINT "SYS_C0063684" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_BDHC_ZY" ADD CONSTRAINT "SYS_C007371" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_LOG_FWZR
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "PK_SYS_LOG_FWZR" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_LOG_FWZR
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0031580" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0031591" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0035159" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0035163" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0056969" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0057243" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0063685" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C0063893" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C007372" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_FWZR" ADD CONSTRAINT "SYS_C007717" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_LOG_HTRZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_HTRZ" ADD CONSTRAINT "PK_SYS_LOG_HTRZ" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_LOG_HTRZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_HTRZ" ADD CONSTRAINT "SYS_C0056970" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_HTRZ" ADD CONSTRAINT "SYS_C0065480" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_HTRZ" ADD CONSTRAINT "SYS_C007373" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table SYS_LOG_PLCZRZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_PLCZRZ" ADD CONSTRAINT "SYS_C0060150" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_PLCZRZ" ADD CONSTRAINT "SYS_C007374" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_LOG_SJLZRZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJLZRZ" ADD CONSTRAINT "PK_SYS_LOG_SJLZRZ" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_LOG_SJLZRZ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJLZRZ" ADD CONSTRAINT "SYS_C0056971" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJLZRZ" ADD CONSTRAINT "SYS_C0063982" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJLZRZ" ADD CONSTRAINT "SYS_C007375" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_LOG_SJSCCW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW" ADD CONSTRAINT "PK_SYS_LOG_SJSCCW" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_LOG_SJSCCW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW" ADD CONSTRAINT "SYS_C0036407" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW" ADD CONSTRAINT "SYS_C0056972" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW" ADD CONSTRAINT "SYS_C0063687" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_LOG_SJSCCW" ADD CONSTRAINT "SYS_C007376" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_QX_APP
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_APP" ADD CONSTRAINT "PK_SYS_QX_APP" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_APP
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_APP" ADD CONSTRAINT "SYS_C0031732" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_APP" ADD CONSTRAINT "SYS_C0035167" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_APP" ADD CONSTRAINT "SYS_C0056973" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_APP" ADD CONSTRAINT "SYS_C0063688" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_APP" ADD CONSTRAINT "SYS_C007377" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_QX_APP
-- ----------------------------
CREATE UNIQUE INDEX "SJSJ2_DEV"."IDX_SYS_QX_APP_DM"
  ON "SJSJ2_DEV"."SYS_QX_APP" ("DM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_QX_FWQ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_FWQ" ADD CONSTRAINT "PK_SYS_QX_FWQ" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_FWQ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_FWQ" ADD CONSTRAINT "SYS_C0032737" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_FWQ" ADD CONSTRAINT "SYS_C0035170" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_FWQ" ADD CONSTRAINT "SYS_C0056974" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_FWQ" ADD CONSTRAINT "SYS_C0063689" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_FWQ" ADD CONSTRAINT "SYS_C007378" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_QX_JGXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "PK_SYS_QX_JGXX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_JGXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0031581" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0031593" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0035173" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0035177" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0056975" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0057244" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0063690" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C0063894" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C007379" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JGXX" ADD CONSTRAINT "SYS_C007718" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_QX_JSQXGL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" ADD CONSTRAINT "PK_SYS_QX_JSQZGL" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_JSQXGL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" ADD CONSTRAINT "SYS_C0035178" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" ADD CONSTRAINT "SYS_C0035326" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" ADD CONSTRAINT "SYS_C0056976" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" ADD CONSTRAINT "SYS_C0063691" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSQXGL" ADD CONSTRAINT "SYS_C007380" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_QX_JSXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "PK_SYS_QX_JSXX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_JSXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0035181" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0035182" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0035183" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0035313" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0035314" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0035315" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0056977" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0056978" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0056979" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0063692" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0063693" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C0063694" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C007381" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C007382" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_JSXX" ADD CONSTRAINT "SYS_C007383" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_QX_QXXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "PK_SYS_QX_QXXX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_QXXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0035188" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0035189" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0035190" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0035319" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0035320" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0035321" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0056980" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0056981" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0056982" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0063695" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0063696" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C0063697" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C007384" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C007385" CHECK ("MC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_QXXX" ADD CONSTRAINT "SYS_C007386" CHECK ("DM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_QX_YHJSGL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" ADD CONSTRAINT "PK_SYS_QX_YHJSGL" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_YHJSGL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" ADD CONSTRAINT "SYS_C0035195" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" ADD CONSTRAINT "SYS_C0035324" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" ADD CONSTRAINT "SYS_C0056983" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" ADD CONSTRAINT "SYS_C0063698" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHJSGL" ADD CONSTRAINT "SYS_C007387" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_QX_YHXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "PK_SYS_QX_YHXX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_QX_YHXX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0031582" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0031595" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0035198" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0035199" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0035204" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0035317" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0056984" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0056985" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0057245" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0063699" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0063700" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C0063895" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C007388" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C007389" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_QX_YHXX" ADD CONSTRAINT "SYS_C007719" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_QX_YHXX
-- ----------------------------
CREATE UNIQUE INDEX "SJSJ2_DEV"."IDX_SYS_QX_YHXX_YHDM"
  ON "SJSJ2_DEV"."SYS_QX_YHXX" ("YHDM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_BHSC
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" ADD CONSTRAINT "PK_SYS_SJGL_BHSC" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_BHSC
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" ADD CONSTRAINT "SYS_C0035205" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" ADD CONSTRAINT "SYS_C0036265" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" ADD CONSTRAINT "SYS_C0056986" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" ADD CONSTRAINT "SYS_C0063701" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BHSC" ADD CONSTRAINT "SYS_C007390" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_SJGL_BHSC
-- ----------------------------
CREATE INDEX "SJSJ2_DEV"."SYS_SJGL_BHSC_BHLB"
  ON "SJSJ2_DEV"."SYS_SJGL_BHSC" ("BHLB" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_BLOB
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" ADD CONSTRAINT "PK_SYS_SJGL_BLOB" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_BLOB
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" ADD CONSTRAINT "SYS_C0035208" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" ADD CONSTRAINT "SYS_C0036979" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" ADD CONSTRAINT "SYS_C0056987" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" ADD CONSTRAINT "SYS_C0063702" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_BLOB" ADD CONSTRAINT "SYS_C007391" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_DZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" ADD CONSTRAINT "PK_SYS_SJGL_DZD" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_DZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" ADD CONSTRAINT "SYS_C0035211" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" ADD CONSTRAINT "SYS_C0048246" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" ADD CONSTRAINT "SYS_C0056988" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" ADD CONSTRAINT "SYS_C0063703" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_DZD" ADD CONSTRAINT "SYS_C007392" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_SJGL_DZD
-- ----------------------------
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_SJGL_YYPZ_DM"
  ON "SJSJ2_DEV"."SYS_SJGL_DZD" ("DM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_FILE
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" ADD CONSTRAINT "PK_SYS_SJGL_FILE" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_FILE
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" ADD CONSTRAINT "SYS_C0035214" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" ADD CONSTRAINT "SYS_C0035978" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" ADD CONSTRAINT "SYS_C0056989" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" ADD CONSTRAINT "SYS_C0063704" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_FILE" ADD CONSTRAINT "SYS_C007393" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_GRBJ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" ADD CONSTRAINT "PK_SYS_SJGL_GRBJ" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_GRBJ
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" ADD CONSTRAINT "SYS_C0035217" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" ADD CONSTRAINT "SYS_C0042910" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" ADD CONSTRAINT "SYS_C0056990" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" ADD CONSTRAINT "SYS_C0063705" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_GRBJ" ADD CONSTRAINT "SYS_C007394" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_HTRW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_HTRW" ADD CONSTRAINT "PK_SYS_SJGL_HTRW" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_HTRW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_HTRW" ADD CONSTRAINT "SYS_C007767" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_SJDX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "PK_SYS_SJGL_SJDX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_SJDX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0031583" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0031597" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0035220" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0035224" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0056991" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0057246" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0063706" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C0063896" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C007396" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJDX" ADD CONSTRAINT "SYS_C007720" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_SJGL_SJDX
-- ----------------------------
CREATE UNIQUE INDEX "SJSJ2_DEV"."IDX_SYS_SJGL_SJDX_DXDM"
  ON "SJSJ2_DEV"."SYS_SJGL_SJDX" ("DXDM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Indexes structure for table SYS_SJGL_SJQC
-- ----------------------------
CREATE INDEX "SJSJ2_DEV"."PK_SYS_SJGL_SJQC"
  ON "SJSJ2_DEV"."SYS_SJGL_SJQC" ("ZYLB" ASC, "QCZD" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_SJZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "PK_SYS_SJGL_SJZD" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_SJZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0031584" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0031599" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0035225" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0035229" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0056992" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0057247" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0063707" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C0063897" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C007397" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZD" ADD CONSTRAINT "SYS_C007721" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_SJZT
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZT" ADD CONSTRAINT "PK_SYS_SJGL_SJK" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_SJZT
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZT" ADD CONSTRAINT "SYS_C0056993" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZT" ADD CONSTRAINT "SYS_C0063898" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_SJZT" ADD CONSTRAINT "SYS_C007398" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_SJGL_SJZT
-- ----------------------------
CREATE UNIQUE INDEX "SJSJ2_DEV"."IDX_SYS_SJGL_SJK_DM"
  ON "SJSJ2_DEV"."SYS_SJGL_SJZT" ("DM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 65536 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_TYZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" ADD CONSTRAINT "PK_SYS_SJGL_TYZD" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_TYZD
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" ADD CONSTRAINT "SYS_C0035233" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" ADD CONSTRAINT "SYS_C0035977" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" ADD CONSTRAINT "SYS_C0056994" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" ADD CONSTRAINT "SYS_C0063708" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD" ADD CONSTRAINT "SYS_C007399" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_SJGL_TYZD
-- ----------------------------
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_SJGL_TYZD_DM"
  ON "SJSJ2_DEV"."SYS_SJGL_TYZD" ("DM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 196608 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_SJGL_TYZD_ZDLB"
  ON "SJSJ2_DEV"."SYS_SJGL_TYZD" ("ZDLB" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 262144 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_TYZD_DEMO
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" ADD CONSTRAINT "PK_SYS_SJGL_TYZD_DEMO" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_TYZD_DEMO
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" ADD CONSTRAINT "SYS_C0035541" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" ADD CONSTRAINT "SYS_C0056995" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" ADD CONSTRAINT "SYS_C0063709" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" ADD CONSTRAINT "SYS_C007400" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Indexes structure for table SYS_SJGL_TYZD_DEMO
-- ----------------------------
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_SJGL_TYZD_DEMO_DM"
  ON "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" ("DM" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 196608 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);
CREATE INDEX "SJSJ2_DEV"."IDX_SYS_SJGL_TYZD_DEMO_ZDLB"
  ON "SJSJ2_DEV"."SYS_SJGL_TYZD_DEMO" ("ZDLB" ASC)
  LOGGING
  VISIBLE
PCTFREE 10
INITRANS 2
STORAGE (
  INITIAL 262144 
  NEXT 1048576 
  MINEXTENTS 1
  MAXEXTENTS 2147483645
  FREELISTS 1
  FREELIST GROUPS 1
  BUFFER_POOL DEFAULT
);

-- ----------------------------
-- Primary Key structure for table SYS_SJGL_XTCS
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS" ADD CONSTRAINT "PK_SYS_SJGL_XTCS" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_SJGL_XTCS
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS" ADD CONSTRAINT "SYS_C0036459" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS" ADD CONSTRAINT "SYS_C0056996" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS" ADD CONSTRAINT "SYS_C0063710" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_SJGL_XTCS" ADD CONSTRAINT "SYS_C007401" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Checks structure for table SYS_TEST_USER
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0035236" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0035237" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0035238" CHECK ("YHDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0036973" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0036974" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0036975" CHECK ("YHDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0056997" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0056998" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0056999" CHECK ("YHDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0063711" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0063712" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C0063713" CHECK ("YHDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C007402" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C007403" CHECK ("YHXM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_TEST_USER" ADD CONSTRAINT "SYS_C007404" CHECK ("YHDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_YXJK_JKRW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "PK_SYS_YXJK_JKRW" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_YXJK_JKRW
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0031748" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035242" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035243" CHECK ("RWLX" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035244" CHECK ("JTRW" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035245" CHECK ("RWZT" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035246" CHECK ("RWDJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035247" CHECK ("JCSJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035248" CHECK ("RWMC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0035249" CHECK ("RWDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0041964" CHECK ("RWLX" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0041965" CHECK ("JTRW" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0041966" CHECK ("RWZT" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0041967" CHECK ("RWDJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0041968" CHECK ("JCSJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0041969" CHECK ("RWMC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0041970" CHECK ("RWDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057000" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057001" CHECK ("RWLX" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057002" CHECK ("JTRW" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057003" CHECK ("RWZT" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057004" CHECK ("RWDJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057005" CHECK ("JCSJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057006" CHECK ("RWMC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0057007" CHECK ("RWDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063714" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063715" CHECK ("RWLX" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063716" CHECK ("JTRW" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063717" CHECK ("RWZT" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063718" CHECK ("RWDJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063719" CHECK ("JCSJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063720" CHECK ("RWMC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C0063721" CHECK ("RWDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007405" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007406" CHECK ("RWLX" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007407" CHECK ("JTRW" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007408" CHECK ("RWZT" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007409" CHECK ("RWDJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007410" CHECK ("JCSJ" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007411" CHECK ("RWMC" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_JKRW" ADD CONSTRAINT "SYS_C007412" CHECK ("RWDM" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_YXJK_XX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_XX" ADD CONSTRAINT "PK_SYS_YXJK_XX" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_YXJK_XX
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_XX" ADD CONSTRAINT "SYS_C0031750" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_XX" ADD CONSTRAINT "SYS_C0035259" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_XX" ADD CONSTRAINT "SYS_C0057008" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_XX" ADD CONSTRAINT "SYS_C0063722" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_XX" ADD CONSTRAINT "SYS_C007413" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

-- ----------------------------
-- Primary Key structure for table SYS_YXJK_ZDYSQL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" ADD CONSTRAINT "PK_SYS_YXJK_ZDYSQL" PRIMARY KEY ("ID");

-- ----------------------------
-- Checks structure for table SYS_YXJK_ZDYSQL
-- ----------------------------
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" ADD CONSTRAINT "SYS_C0034312" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" ADD CONSTRAINT "SYS_C0035262" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" ADD CONSTRAINT "SYS_C0057009" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" ADD CONSTRAINT "SYS_C0063723" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;
ALTER TABLE "SJSJ2_DEV"."SYS_YXJK_ZDYSQL" ADD CONSTRAINT "SYS_C007414" CHECK ("ID" IS NOT NULL) NOT DEFERRABLE INITIALLY IMMEDIATE NORELY VALIDATE;

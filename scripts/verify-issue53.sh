#!/bin/sh
# 工单 #53 回归用例：ys 演示环境系统入口还原 + 自实现并发控制关停
# 用法: YS_DB_PWD=<ys库密码> sh scripts/verify-issue53.sh [before|after]
#   before: 针对修复前行级备份表断言"问题存在"（预期 FAIL）
#   after : 针对当前 ys 库与仓库源码断言"问题已修复"（预期 PASS）
set -u
MODE="${1:-after}"
ROOT=$(cd "$(dirname "$0")/.." && pwd)
: "${YS_DB_PWD:?请设置 ys 数据库密码环境变量 YS_DB_PWD}"

if [ "$MODE" = "before" ]; then
  DBTABLE="sjsj2_backup.sys_qx_qxxx_20261217_issue53"
else
  DBTABLE="sjsj2_dev.sys_qx_qxxx"
fi

EXTRA=$(ssh root@192.168.1.25 "MYSQL_PWD='$YS_DB_PWD' mysql -h127.0.0.1 -P3316 -uroot -N -B -e \"SELECT COUNT(*) FROM $DBTABLE WHERE lx='02' AND dm IN ('SJDS-SJSJ','SHRMYY','ZYZY')\"" 2>/dev/null | tr -d '\r')
BASE=$(ssh root@192.168.1.25 "MYSQL_PWD='$YS_DB_PWD' mysql -h127.0.0.1 -P3316 -uroot -N -B -e \"SELECT COUNT(*) FROM $DBTABLE WHERE lx='02' AND dm IN ('KFZFW','SJDS')\"" 2>/dev/null | tr -d '\r')

echo "模式=$MODE 表=$DBTABLE 多余系统数=$EXTRA 基线系统数=$BASE"

if [ "$MODE" = "before" ]; then
  if [ "${EXTRA:-0}" -ge 1 ]; then
    echo "FAIL: 修复前系统清单混入 $EXTRA 条开发/正式环境入口（问题已复现）"
    exit 1
  fi
  echo "FAIL: 备份表未复现问题，无法作为修复前基线"
  exit 1
fi

if [ "${EXTRA:-x}" != "0" ]; then echo "FAIL: 仍存在 $EXTRA 条多余系统入口"; exit 1; fi
if [ "${BASE:-x}" != "2" ]; then echo "FAIL: 基线系统数=$BASE，预期 2"; exit 1; fi
grep -q 'bfkg: false' "$ROOT/services/sjsj/src/main/resources/application.yaml" || { echo "FAIL: 并发开关未关闭"; exit 1; }
grep -q 'boolean bfkg()' "$ROOT/libs/myutils-spring-boot-starter/src/main/java/cn/trimdata/sjsj/myutils/MyHandlerInterceptor.java" || { echo "FAIL: 并发开关代码缺失"; exit 1; }
grep -A20 '补丁 20' "$ROOT/docs/deploy/mysql/db/04_patch.sql" | grep -q 'DELETE FROM sys_qx_qxxx' || { echo "FAIL: SQL 补丁未固化到单一编号文件"; exit 1; }
echo "PASS: 系统入口仅数据世界/数据大师；并发开关已关闭且代码保留；SQL 补丁已固化（行级备份可回滚）"

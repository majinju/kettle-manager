#!/bin/sh
#
# 数据大师一键幂等部署（仓库根 dist/ 为物料源）
#
#   sh deploy-oneclick.sh [ys|cloud|bundled]
#     ys      （默认）单体：sjsj + mysql 独立容器；redis/nginx 不启，nginx 复用宝塔
#     cloud   cloud：sjsj-cloud/gateway/admin + cloud-infra（mysql 用宿主 3306）
#     bundled 开源全新服务器：全部容器（mysql/redis/nginx + 应用），自包含开箱即用
#
# 幂等：可重复执行；不删除业务数据；不重启未变化的容器；缺 .env 时自动从 .env.example 生成。
# 前置：docker + docker compose v2；仓库根 dist/{web/dist,app,...} 已构建归集。
#
set -e

MODE="${1:-ys}"
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
cd "$SCRIPT_DIR"

# 仓库根：本脚本在 <root>/docs/deploy/docker
ROOT=$(cd "$SCRIPT_DIR/../../.." && pwd)
echo "[deploy] mode=$MODE root=$ROOT"

# 1) .env：缺失则从模板生成（幂等，不覆盖用户已有配置）
if [ ! -f .env ]; then
  cp .env.example .env
  echo "[deploy] .env 已由 .env.example 生成，请按需修改后重跑（本次使用默认值）"
fi

# 2) 准备物料目录（幂等 mkdir，不删数据）
mkdir -p data/sjsj/sjsj data/nginx/sjds data/nginx/conf data/nginx/logs data/mysql/conf data/mysql/data data/redis/conf

# 容器 nginx 配置（bundled 模式需要；缺失会导致挂载失败）——幂等：已存在则不覆盖
for f in nginx.conf; do
  if [ ! -f "data/nginx/conf/$f" ] && [ -f "nginx/conf/$f" ]; then
    cp "nginx/conf/$f" "data/nginx/conf/$f"
  fi
done
if [ ! -f data/redis/redis.conf ] && [ -f redis/conf/redis.conf ]; then
  cp redis/conf/redis.conf data/redis/redis.conf
fi
if [ ! -f data/mysql/conf/my.cnf ] && [ -f mysql/conf/my.cnf ]; then
  cp mysql/conf/my.cnf data/mysql/conf/my.cnf
fi

# 前端：dist/web/dist -> nginx 静态（宝塔 nginx 或容器 nginx 均读这里）
if [ -d "$ROOT/dist/web/dist" ]; then
  cp -r "$ROOT/dist/web/dist/." data/nginx/sjds/ 2>/dev/null || true
  echo "[deploy] 前端静态已同步到 data/nginx/sjds/"
else
  echo "[deploy] WARN: $ROOT/dist/web/dist 不存在，跳过前端同步（先执行前端构建+dist 归集）"
fi

# 后端配置：dist/app -> data/sjsj/sjsj（若存在）
if [ -d "$ROOT/dist/app" ]; then
  cp -r "$ROOT/dist/app/." data/sjsj/sjsj/ 2>/dev/null || true
  echo "[deploy] 后端配置/产物已同步到 data/sjsj/sjsj/"
fi

# 3) 按模式选择 profile（对应 docker-compose.yml 顶部注释）
case "$MODE" in
  ys)
    PROFILES="--profile ys-mysql"
    ;;
  cloud)
    PROFILES="--profile cloud"
    ;;
  bundled)
    PROFILES="--profile bundled --profile cloud --profile cloud-infra --profile cloud-extra"
    ;;
  *)
    echo "Usage: sh $0 [ys|cloud|bundled]" >&2
    exit 1
    ;;
esac

# 4) 一键启动（幂等：未变化容器不重建；清掉孤儿容器）
echo "[deploy] docker compose $PROFILES up -d --remove-orphans"
docker compose $PROFILES up -d --remove-orphans

# 5) 健康检查（仅 ys/bundled 检查 sjsj 8090）
PORT=$(grep -E '^SJSJ_PORT=' .env | cut -d= -f2)
PORT="${PORT:-8090}"
echo "[deploy] 等待应用启动（最多 90s）..."
i=0
while [ "$i" -lt 30 ]; do
  code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:$PORT/sjds-ht/" || true)
  if [ "$code" != "000" ] && [ "$code" != "502" ] && [ "$code" != "503" ]; then
    echo "[deploy] 健康探测 http://127.0.0.1:$PORT/sjds-ht/ -> $code"
    break
  fi
  i=$((i+1))
  sleep 3
done

echo "[deploy] 完成。容器状态："
docker compose $PROFILES ps

if [ "$MODE" = "ys" ]; then
  echo "[deploy] ys 对外走宝塔 nginx（容器 nginx 未启动）。宿主 nginx 2001 反代配置见 docker-compose.yml 顶部注释。"
  echo "[deploy] 浏览器访问：https://trimdata.cn:2001/sjds/ （sys/sys_123）"
fi

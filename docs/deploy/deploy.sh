#!/bin/sh
# ============================================================
# sjsj 服务器部署脚本（唯一服务器端脚本）
# 合并自原 docker/deploy.sh + cloudctl.sh，基于单 docker-compose.yml + profiles。
# 用法：sh deploy.sh <action> [参数]
#   oneclick [ys|my|cloud|bundled]  一键幂等部署（默认 ys；my=业务+cloud全套+宿主3306）
#   copy / build / port / base / app / rmc / del   传统分步（兼容旧用法）
#   zip                          打包部署物料为 target/sjsj.zip（本地打包，供复制到其他内网）
#   bbqh <旧版本> <新版本>         批量切换各仓库 pom 版本号
#   start [模式] / stop / restart [模式]  启停（start 同 oneclick 的 compose up）
#   status                       容器状态 + 关键端口探测
#   logs <服务名> [行数]           查看指定服务日志（-f 跟随）
#   verify                       关键端点验收
#   backup                       备份 data/ 数据目录
#   restore <备份文件>            恢复 data/ 数据目录
#   destroy                      彻底清除（停容器+删容器+删数据卷，危险）
#   prune                        清理无用镜像/构建缓存
# 说明：本脚本在服务器运行；本地构建/上传请用同目录上一级的 deploy.ps1。
# ============================================================
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
cd "$HERE"

usage() {
  echo "Usage: sh deploy.sh <action> [args]"
  echo "  oneclick [ys|my|cloud|bundled] | copy | build | port | base | app | rmc | del"
  echo "  zip | bbqh <旧版本> <新版本> | init | start [模式] | stop | restart [模式]"
  echo "  status | logs <服务名> [行数] | verify | backup | restore <文件> | destroy | prune"
  exit 1
}

# 按模式计算 compose profile 参数
profiles_of(){
  case "${1:-ys}" in
    ys)      echo "--profile ys-mysql" ;;
    # my：业务容器 + cloud 全套基础设施；数据库走宿主 3306（.env 配 MYSQL_HOST），不启容器 mysql
    my|cloud) echo "--profile cloud --profile cloud-infra --profile cloud-extra" ;;
    bundled) echo "--profile bundled --profile cloud --profile cloud-infra --profile cloud-extra" ;;
    *)       echo "ERROR: mode must be ys|my|cloud|bundled" >&2; return 1 ;;
  esac
}

# 一键幂等部署；可重复执行，不删业务数据，不重建未变化容器
oneclick(){
  MODE="${2:-ys}"
  PROFILES=$(profiles_of "$MODE") || exit 1
  echo "[deploy] mode=$MODE root=$ROOT"

  if [ ! -f .env ]; then
    cp .env.example .env
    echo "[deploy] .env 已由 .env.example 生成，请按需修改后重跑（本次使用默认值）"
  fi

  mkdir -p data/sjsj/sjsj data/nginx/sjds data/nginx/conf data/nginx/logs data/mysql/conf data/mysql/data data/redis/conf \
    data/nacos/logs data/seata/config data/seata/logs \
    data/skywalking/es-data data/kafka/kafka-data \
    data/monitor/prometheus data/monitor/grafana/provisioning data/monitor/grafana/dashboards data/monitor/grafana/data
  if [ ! -f data/nginx/conf/nginx.conf ] && [ -f nginx/conf/nginx.conf ]; then cp nginx/conf/nginx.conf data/nginx/conf/nginx.conf; fi
  if [ ! -f data/redis/redis.conf ] && [ -f redis/conf/redis.conf ]; then cp redis/conf/redis.conf data/redis/redis.conf; fi
  if [ ! -f data/mysql/conf/my.cnf ] && [ -f mysql/conf/my.cnf ]; then cp mysql/conf/my.cnf data/mysql/conf/my.cnf; fi
  if [ ! -f data/monitor/prometheus/prometheus.yml ] && [ -f monitor/prometheus/prometheus.yml ]; then cp -r monitor/prometheus/. data/monitor/prometheus/; fi
  if [ ! -d data/monitor/grafana/provisioning/datasources ] && [ -d monitor/grafana/provisioning ]; then cp -r monitor/grafana/provisioning/. data/monitor/grafana/provisioning/; fi
  if [ ! -f data/monitor/grafana/dashboards/cloud-overview.json ] && [ -d monitor/grafana/dashboards ]; then cp -r monitor/grafana/dashboards/. data/monitor/grafana/dashboards/; fi
  if [ ! -f data/seata/config/application.yml ] && [ -f seata/config/application.yml ]; then cp seata/config/application.yml data/seata/config/application.yml; fi

  # 版本化备份：覆盖产物前先备份当前 data/，校验成功后只保留最近两个版本
  if [ -d data ]; then backup || { echo "[deploy] 备份失败，中止部署以避免丢数据" >&2; exit 1; }; fi

  if [ -d "$ROOT/dist/web/dist" ]; then
    cp -r "$ROOT/dist/web/dist/." data/nginx/sjds/ 2>/dev/null || true
    echo "[deploy] 前端静态已同步到 data/nginx/sjds/"
  else
    echo "[deploy] WARN: $ROOT/dist/web/dist 不存在，跳过前端同步（先本地 deploy.ps1 pack/upload）"
  fi
  if [ -d "$ROOT/dist/app" ]; then
    cp -r "$ROOT/dist/app/." data/sjsj/sjsj/ 2>/dev/null || true
    echo "[deploy] 后端配置/产物已同步到 data/sjsj/sjsj/"
  fi

  echo "[deploy] docker compose $PROFILES up -d --remove-orphans"
  docker compose $PROFILES up -d --remove-orphans

  PORT=$(grep -E '^SJSJ_PORT=' .env 2>/dev/null | cut -d= -f2); PORT="${PORT:-8090}"
  # ys 带 /sjds-ht 上下文；my/cloud 为根路径
  case "$MODE" in
    ys) HEALTH_PATH="/sjds-ht/" ;;
    *)  HEALTH_PATH="/" ;;
  esac
  echo "[deploy] 等待应用启动（最多 90s）..."
  i=0
  while [ "$i" -lt 30 ]; do
    code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:$PORT$HEALTH_PATH" || true)
    if [ "$code" != "000" ] && [ "$code" != "502" ] && [ "$code" != "503" ]; then
      echo "[deploy] 健康探测 http://127.0.0.1:$PORT$HEALTH_PATH -> $code"; break
    fi
    i=$((i+1)); sleep 3
  done
  echo "[deploy] 完成。容器状态："; docker compose $PROFILES ps
  if [ "$MODE" = "ys" ]; then
    echo "[deploy] ys 对外走宝塔 nginx（容器 nginx 未启动）。浏览器访问：https://trimdata.cn:2001/sjds/"
  elif [ "$MODE" = "my" ]; then
    echo "[deploy] my 对外走宝塔 nginx（容器 nginx 未启动）。浏览器访问：https://trimdata.cn:2000/"
  fi
}

copy(){
  echo "begin copy nginx"; mkdir -p ./data/nginx/html/sjsj; rm -rf ./data/nginx/html/sjsj/*
  mkdir -p ./data/nginx/conf; cp -r ./nginx/qd/** ./data/nginx/html/sjsj; cp ./nginx/conf/nginx.conf ./data/nginx/conf/nginx.conf
  echo "begin copy redis"; mkdir -p ./data/redis; cp ./redis/conf/redis.conf ./data/redis/redis.conf
  echo "begin copy sjsj"; mkdir -p ./data/sjsj/sjsj; rm -rf ./data/sjsj/sjsj/*
  cp -r ./sjsj/hd/* ./data/sjsj/sjsj; mkdir -p ./data/sjsj/upload/common; rm -rf ./data/sjsj/upload/common/*
  mkdir -p ./data/upload/common; cp -r ./sjsj/upload/common/* ./data/upload/common
}

build(){ docker compose build benma666-mysql benma666-redis benma666-nginx benma666-sjsj; }
port(){ firewall-cmd --add-port=8091/tcp --permanent; firewall-cmd --add-port=8090/tcp --permanent; service firewalld restart; }
base(){ docker compose up -d benma666-mysql benma666-redis; }
app(){ docker compose up -d benma666-nginx benma666-sjsj; }
stop(){ docker compose stop; }
rmc(){ docker compose rm; }
del(){ echo "begin delete data"; rm -rf ./data; }

# 打包部署物料为 sjsj.zip（本地打包，供复制到其他内网）
zip(){
  OUT="${ROOT}/target/sjsj.zip"; mkdir -p "${ROOT}/target"
  echo "[deploy] 打包部署物料到 ${OUT}"
  (cd "$HERE" && zip -vr "${OUT}" data deploy.sh docker-compose.yml .env.example 部署手册.md sjsj mysql nginx redis 2>/dev/null) || {
    echo "[deploy] WARN: zip 命令缺失或打包出错" >&2; exit 1; }
  echo "[deploy] 完成：${OUT}"
}

# 批量切换各仓库 pom 版本号
bbqh(){
  oldV=$1; newV=$2
  [ -z "$oldV" ] || [ -z "$newV" ] && { echo "Usage: sh deploy.sh bbqh 旧版本 新版本" >&2; exit 1; }
  echo "${oldV} 切换为 ${newV}，根目录：${ROOT}"
  sed -i "s/${oldV}/${newV}/g" "$HERE/deploy.sh" ${ROOT}/my-parent/pom.xml ${ROOT}/myutils/pom.xml \
    ${ROOT}/myutils-kettle/pom.xml ${ROOT}/myutils-spring-boot-starter/pom.xml ${ROOT}/sjsj/pom.xml
}

# ---------- 运维命令（合并自 cloudctl.sh，适配单 compose） ----------
init(){
  echo "[deploy] 初始化检查"
  for d in data/mysql/conf data/mysql/data data/redis/conf data/nginx/conf data/sjsj/sjsj; do mkdir -p "$d"; done
  docker version --format '  docker  {{.Server.Version}}' || echo "  [错误] docker 不可用"
  docker compose version >/dev/null 2>&1 && echo "  compose 可用" || echo "  [错误] docker compose 不可用"
  echo "[deploy] 需首次人工执行的初始化 SQL："
  find "$HERE" -name '*.sql' -maxdepth 4 2>/dev/null | sed 's/^/  - /'
  echo "[deploy] 完成后执行：sh deploy.sh oneclick ys"
}
start(){ p=$(profiles_of "${2:-ys}") || exit 1; echo "[deploy] start($2)"; docker compose $p up -d --remove-orphans; }
restart(){ p=$(profiles_of "${2:-ys}") || exit 1; echo "[deploy] restart($2)"; docker compose $p restart; }
status(){
  echo "===== 容器状态 ====="; docker compose ps -a 2>/dev/null || docker ps -a
  echo; echo "===== 关键端口探测 ====="
  local_pairs="8090:SJSJ 8848:Nacos 8858:Sentinel 9200:ES 5601:Kibana 11800:SW-OAP 8080:SW-UI 9092:Kafka 8095:KafkaUI 9090:Prometheus 3002:Grafana 3316:MySQL"
  for p in $local_pairs; do port="${p%%:*}"; name="${p##*:}"
    printf "%-14s %s\n" "$name" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "http://127.0.0.1:$port/" 2>/dev/null || echo '-')"
  done
}
logs(){ svc="${2:-benma666-sjsj}"; lines="${3:-200}"; echo "[deploy] logs $svc (tail $lines)"; docker compose logs --tail "$lines" "$svc"; }
verify(){
  echo "===== 关键端点验收 ====="
  local_pairs="8090:/sjds-ht/:SJSJ 8848:/nacos/:Nacos 8858/:Sentinel 12800/:SW-OAP 9090/-/Prometheus 3002/login:Grafana"
  for p in $local_pairs; do port="${p%%:*}"; rest="${p#*:}"; path="${rest%%:*}"; name="${rest##*:}"
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "http://127.0.0.1:$port$path" 2>/dev/null || echo 'ERR')
    printf "%-12s %s\n" "$name" "$code"
  done
  echo "===== 容器内中文字体验收（作业图/转换图中文方块防线） ====="
  local font_name="${SJSJ_IMAGE_FONT:-Noto Sans SC}"
  local svc="benma666-sjsj"
  if docker ps --format '{{.Names}}' | grep -q "^${svc}$"; then
    if docker exec "$svc" sh -c "fc-list 2>/dev/null | grep -qi '$font_name'"; then
      echo "[OK] 容器 $svc 已安装中文字体：$font_name"
    else
      echo "[FAIL] 容器 $svc 缺少中文字体：$font_name，作业图中文将变方块" >&2
      VERIFY_FONT_FAIL=1
    fi
  else
    echo "[SKIP] 容器 $svc 未运行，跳过字体检查"
  fi
}
# 版本化备份：统一目录 /data/backup/sjsj/<版本>/，版本自动递增，校验成功后只保留上一次成功版本。
BACKUP_ROOT="${BACKUP_ROOT:-/data/backup/sjsj}"
backup(){
  mkdir -p "$BACKUP_ROOT"
  # 版本号自动递增：取现有最大整数版本 +1（无则 1）
  local ver=0 d
  for d in "$BACKUP_ROOT"/*/; do
    [ -d "$d" ] || continue
    local n=$(basename "$d")
    case "$n" in ''|*[!0-9]*) continue ;; esac
    [ "$n" -gt "$ver" ] && ver="$n"
  done
  ver=$((ver+1))
  local dir="$BACKUP_ROOT/$ver"; mkdir -p "$dir"
  local out="$dir/data.tar.gz"
  echo "[deploy] 备份 data/ 到版本 $dir"
  if tar czf "$out" -C "$HERE" data 2>/dev/null && tar tzf "$out" >/dev/null 2>&1; then
    echo "$ver" > "$BACKUP_ROOT/.latest"
    echo "[deploy] 备份完成并校验通过：版本 $ver"
    # 只保留上一次成功版本：删除除最新与上一次外的更早版本
    local keep1=$ver keep2=$((ver-1)) v
    for d in "$BACKUP_ROOT"/*/; do
      [ -d "$d" ] || continue
      v=$(basename "$d")
      case "$v" in ''|*[!0-9]*) continue ;; esac
      if [ "$v" -lt "$keep2" ]; then
        rm -rf "$d" && echo "[deploy] 删除更早版本 $v"
      fi
    done
  else
    echo "[deploy] 备份失败或校验不通过，保留现场：$out" >&2
    rm -rf "$dir"
    return 1
  fi
}
restore(){
  local src="$2"
  if [ -z "$src" ]; then
    src="$BACKUP_ROOT/$(cat "$BACKUP_ROOT/.latest" 2>/dev/null)/data.tar.gz"
  fi
  [ -f "$src" ] || { echo "Usage: sh deploy.sh restore [备份文件，默认最近成功版本]" >&2; exit 1; }
  # 恢复前校验归档完整性，避免用损坏备份覆盖
  tar tzf "$src" >/dev/null 2>&1 || { echo "[deploy] 备份校验失败：$src" >&2; exit 1; }
  echo "[deploy] 恢复前会停止容器，确认从 $src 恢复 data/"
  docker compose down 2>/dev/null || true
  tar xzf "$src" -C "$HERE" && echo "[deploy] 恢复完成，请执行 sh deploy.sh oneclick ys 重启"
}
destroy(){
  echo "[deploy] destroy 会删除全部容器和数据卷（data/ 目录需手动 rm），危险！"
  docker compose down -v --remove-orphans 2>/dev/null || docker compose --profile bundled --profile cloud --profile cloud-infra --profile cloud-extra down -v --remove-orphans 2>/dev/null || true
  echo "[deploy] 容器与卷已删除；如需删除数据目录：rm -rf $HERE/data"
}
prune(){ echo "[deploy] 清理无用镜像/构建缓存"; docker image prune -f; docker builder prune -f; }

case "$1" in
  oneclick) oneclick "$@" ;;
  copy) copy ;; build) build ;; port) port ;; base) base ;; app) app ;;
  stop) stop ;; rmc) rmc ;; del) del ;;
  zip) zip ;; bbqh) bbqh "$2" "$3" ;;
  init) init ;; start) start "$@" ;; restart) restart "$@" ;; status) status ;;
  logs) logs "$@" ;; verify) verify; [ "${VERIFY_FONT_FAIL:-0}" = "1" ] && exit 1 ;; backup) backup ;; restore) restore "$@" ;;
  destroy) destroy ;; prune) prune ;;
  *) usage ;;
esac

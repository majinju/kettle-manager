#!/usr/bin/env bash
# ============================================================
# sjsj Cloud 统一管理脚本（服务器端）
#
# 完整生命周期（生 -> 用 -> 死）：
#   ./cloudctl.sh init                    初始化：建目录、建网络、检查环境、列出待执行 SQL
#   ./cloudctl.sh start  [组件|all]       启动（按依赖顺序）
#   ./cloudctl.sh stop   [组件|all]       停止容器（保留数据）
#   ./cloudctl.sh restart[组件|all]       重启
#   ./cloudctl.sh status                  容器状态 + 端口探测
#   ./cloudctl.sh logs   <组件> [行数]    查看日志
#   ./cloudctl.sh build  [组件|all]       重新构建镜像（不启动）
#   ./cloudctl.sh deploy [组件|all]       构建并强制重建容器
#   ./cloudctl.sh verify                  关键端点验收
#   ./cloudctl.sh backup [组件|all]       备份各组件数据目录
#   ./cloudctl.sh restore <组件> <文件>   恢复备份
#   ./cloudctl.sh destroy[组件|all]       彻底清除：停容器 + 删容器 + 删数据卷
#   ./cloudctl.sh prune                   清理无用镜像/构建缓存
#
# 组件名：skywalking infra admin app gateway monitor seata kafka web
# 说明：destroy 会删数据，仅用于「搭建-验证-清理」的临时环境
# ============================================================
set -uo pipefail

BASE=/data/cloud
NET=sjsj-cloud-net
BACKUP=$BASE/backup

# 组件名 -> 目录映射（新增组件只需在这里加一行）
dir_of() {
  case "$1" in
    skywalking) echo "$BASE/skywalking" ;;
    infra)      echo "$BASE/infra" ;;
    admin)      echo "$BASE/admin" ;;
    app)        echo "$BASE/app" ;;
    gateway)    echo "$BASE/gateway" ;;
    monitor)    echo "$BASE/monitor" ;;
    seata)      echo "$BASE/seata" ;;
    kafka)      echo "$BASE/kafka" ;;
    web)        echo "$BASE/web" ;;
    *)          echo "" ;;
  esac
}

# 启动顺序：先存储/注册中心，再 TC(seata)，再业务(app 的 TM/RM 依赖 seata)，最后周边
# 注意：seata 必须排在 app 之前——app 启动时会按 tx-service-group 从 seata-naming-server 发现 TC，
#       若此时 seata 未注册，客户端会每 10s 刷 "no available service endpoint found in cluster 'default'"。
START_ORDER="skywalking infra seata admin app gateway monitor kafka web"
# 停止顺序：与启动相反（app 先停，seata 后停，避免 app 运行中 TC 已下线）
STOP_ORDER="web kafka monitor gateway app admin seata infra skywalking"
ALL="$START_ORDER"

run_compose() {
  local dir="$1"; shift
  if [ ! -f "$dir/docker-compose.yml" ]; then
    echo "[跳过] $dir 下没有 docker-compose.yml（组件可能尚未部署）"
    return 0
  fi
  ( cd "$dir" && docker compose "$@" )
}

cmd_init() {
  echo "===== 初始化 /data/cloud ====="
  for c in $ALL; do mkdir -p "$(dir_of "$c")"; done
  mkdir -p "$BACKUP"
  echo "[1/4] 目录已就绪：$(echo $ALL | tr ' ' ',')"

  if docker network inspect "$NET" >/dev/null 2>&1; then
    echo "[2/4] 网络 $NET 已存在"
  else
    docker network create "$NET" && echo "[2/4] 已创建网络 $NET"
  fi

  echo "[3/4] 环境检查："
  docker version --format '  docker  {{.Server.Version}}' || echo "  [错误] docker 不可用"
  docker compose version >/dev/null 2>&1 && echo "  compose 可用" || echo "  [错误] docker compose 不可用"

  echo "[4/4] 需要人工执行的初始化 SQL（首次搭建时）："
  find "$BASE" -name '*.sql' -maxdepth 4 2>/dev/null | sed 's/^/  - /'
  echo "  说明：Nacos / Seata 的建库建表脚本只需执行一次，重复执行前请确认。"
  echo
  echo "初始化完成，接着执行：./cloudctl.sh start all"
}

cmd_status() {
  echo "===== 容器状态 ====="
  docker ps -a --format '{{.Names}}\t{{.Status}}\t{{.Ports}}' \
    | grep -E 'nacos|sentinel|sjsj|skywalking|prometheus|grafana|seata|kafka|web' || true
  echo
  echo "===== 端口探测 ====="
  local pairs="8080:SkyWalkingUI 8848:Nacos 8858:Sentinel 8092:SBA 9000:Gateway 5601:Kibana 9090:Prometheus 3002:Grafana 7091:SeataConsole 8095:KafkaUI 8096:Frontend 8193:App"
  for p in $pairs; do
    local port="${p%%:*}" name="${p##*:}"
    printf "%-16s %s\n" "$name" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "http://127.0.0.1:$port/" || echo 'ERR')"
  done
}

# 等待 seata-server(TC) 就绪：service-port 监听后再留几秒给 Nacos 注册生效。
# app 的 TM/RM 启动时会从 Nacos 按 tx-service-group 发现 TC，未就绪会每 10s 刷
# "no available service endpoint found in cluster 'default'"，故必须先于 app 就绪。
wait_seata_ready() {
  local host=127.0.0.1 port=8093 i=0 max=60
  echo ">>> 等待 seata-server 就绪（Nacos 注册），最多 ${max}s ..."
  while [ "$i" -lt "$max" ]; do
    if (echo >"/dev/tcp/$host/$port") >/dev/null 2>&1; then
      sleep 5
      echo "    seata-server 已就绪"
      return 0
    fi
    i=$((i+2)); sleep 2
  done
  echo "    [警告] seata-server ${max}s 内未就绪，app 可能出现 endpoint 报错" >&2
  return 0
}

cmd_start() {
  local target="${1:-all}"
  for c in $START_ORDER; do
    if [ "$target" = "all" ] || [ "$target" = "$c" ]; then
      echo ">>> 启动 $c"
      run_compose "$(dir_of "$c")" up -d
      # seata 启动后立即等它就绪，确保排在后面的 app 能发现 TC
      if [ "$c" = "seata" ]; then
        wait_seata_ready
      fi
    fi
  done
}

cmd_stop() {
  local target="${1:-all}"
  for c in $STOP_ORDER; do
    if [ "$target" = "all" ] || [ "$target" = "$c" ]; then
      echo ">>> 停止 $c"
      run_compose "$(dir_of "$c")" down
    fi
  done
}

cmd_restart() {
  local target="${1:-all}"
  for c in $START_ORDER; do
    if [ "$target" = "all" ] || [ "$target" = "$c" ]; then
      echo ">>> 重启 $c"
      run_compose "$(dir_of "$c")" restart
    fi
  done
}

cmd_build() {
  local target="${1:-all}"
  for c in $ALL; do
    if [ "$target" = "all" ] || [ "$target" = "$c" ]; then
      echo ">>> 构建 $c"
      run_compose "$(dir_of "$c")" build
    fi
  done
}

# 目标列表匹配：支持 all / 单组件 / 逗号分隔多组件（如 app,web）
contains_target() {
  [ "$1" = "all" ] && return 0
  echo " $(echo "$1" | tr ',' ' ') " | grep -q " $2 "
}

cmd_deploy() {
  local target="${1:-all}"
  for c in $START_ORDER; do
    if contains_target "$target" "$c"; then
      echo ">>> 构建并重建 $c"
      run_compose "$(dir_of "$c")" up -d --build --force-recreate
    fi
  done
}

cmd_logs() {
  local c="${1:-}"; local lines="${2:-100}"
  if [ -z "$c" ]; then echo "用法: cloudctl.sh logs <组件> [行数]"; exit 1; fi
  run_compose "$(dir_of "$c")" logs --tail "$lines" -f
}

cmd_destroy() {
  local target="${1:-all}"
  echo "!! 即将停止并删除以下组件的数据卷：$target"
  for c in $STOP_ORDER; do
    if contains_target "$target" "$c"; then
      echo ">>> 销毁 $c"
      run_compose "$(dir_of "$c")" down -v --remove-orphans
    fi
  done
  echo "销毁完成。数据目录仍保留在 $BASE/<组件>/ 下，如需彻底删除请手工 rm -rf。"
}

cmd_backup() {
  local target="${1:-all}"
  mkdir -p "$BACKUP"
  local ts; ts=$(date +%Y%m%d-%H%M%S)
  for c in $ALL; do
    if contains_target "$target" "$c"; then
      local dir; dir=$(dir_of "$c")
      [ -d "$dir" ] || continue
      local out="$BACKUP/${c}-${ts}.tar.gz"
      echo ">>> 备份 $c"
      tar -czf "$out" --exclude='*.tar.gz' -C "$dir" . 2>/dev/null && echo "    $out"
    fi
  done
}

cmd_restore() {
  local c="${1:-}"; local file="${2:-}"
  if [ -z "$c" ] || [ -z "$file" ]; then echo "用法: cloudctl.sh restore <组件> <备份文件>"; exit 1; fi
  [ -f "$file" ] || { echo "备份文件不存在：$file"; exit 1; }
  echo ">>> 恢复 $c <- $file"
  run_compose "$(dir_of "$c")" down
  tar -xzf "$file" -C "$(dir_of "$c")"
  run_compose "$(dir_of "$c")" up -d
}

cmd_prune() {
  echo ">>> 清理未使用的镜像与构建缓存"
  docker image prune -f
  docker builder prune -f
}

cmd_verify() {
  echo "===== 关键端点验收 ====="
  check() { printf "%-28s %s\n" "$1" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$2" || echo ERR)"; }
  check "Nacos 控制台"          "http://127.0.0.1:8848/nacos/"
  check "Sentinel"              "http://127.0.0.1:8858/"
  check "SkyWalking UI"         "http://127.0.0.1:8080/"
  check "Kibana"                "http://127.0.0.1:5601/"
  check "监控中心"              "http://127.0.0.1:8092/"
  check "网关转发(401=正常)"    "http://127.0.0.1:9000/sjsj-ht/"
  check "业务服务 actuator"     "http://127.0.0.1:8193/sjsj-ht/actuator/health"
  check "Kafka 演示"            "http://127.0.0.1:8193/sjsj-ht/demo/kafka/topics"
  check "Seata 演示"            "http://127.0.0.1:8193/sjsj-ht/demo/seata/accounts"
  check "Prometheus"            "http://127.0.0.1:9090/"
  check "Grafana"               "http://127.0.0.1:3002/"
  check "Seata 控制台"          "http://127.0.0.1:7091/"
  check "Kafka-UI"              "http://127.0.0.1:8095/"
  check "前端"                  "http://127.0.0.1:8096/"
  echo
  echo "===== Prometheus 抓取目标 ====="
  curl -s "http://127.0.0.1:9090/api/v1/query?query=up" | head -c 800 || echo "Prometheus 未就绪"
  echo
}

case "${1:-status}" in
  init)    cmd_init ;;
  status)  cmd_status ;;
  start)   cmd_start "${2:-all}" ;;
  stop)    cmd_stop "${2:-all}" ;;
  restart) cmd_restart "${2:-all}" ;;
  build)   cmd_build "${2:-all}" ;;
  deploy)  cmd_deploy "${2:-all}" ;;
  logs)    cmd_logs "${2:-}" "${3:-100}" ;;
  verify)  cmd_verify ;;
  backup)  cmd_backup "${2:-all}" ;;
  restore) cmd_restore "${2:-}" "${3:-}" ;;
  destroy) cmd_destroy "${2:-all}" ;;
  prune)   cmd_prune ;;
  *) echo "未知动作：$1"; sed -n '2,20p' "$0"; exit 1 ;;
esac

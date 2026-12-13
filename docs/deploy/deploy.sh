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

# 运行模式（oneclick/start/restart 的第一个参数），驱动 compose 文件与端点选择
MODE="${2:-ys}"

# 按模式计算 compose profile 参数
profiles_of(){
  case "${1:-ys}" in
    ys)      echo "--profile ys-mysql" ;;
    # my 业务应用走 docker-compose-my.yml（无 profile）；cloud 组件由 ensure_cloud() 单独编排
    my)      echo "" ;;
    cloud)   echo "--profile cloud --profile cloud-infra --profile cloud-extra" ;;
    bundled) echo "--profile bundled --profile cloud --profile cloud-infra --profile cloud-extra" ;;
    *)       echo "ERROR: mode must be ys|my|cloud|bundled" >&2; return 1 ;;
  esac
}

# 按模式选择 compose 文件：my 用独立编排（避免与 ys 的容器名/8090/3316 冲突）
COMPOSE_F=docker-compose.yml
compose_file_of(){
  case "${1:-ys}" in
    my) echo "docker-compose-my.yml" ;;
    *)  echo "docker-compose.yml" ;;
  esac
}
# 统一的 compose 调用入口（所有 docker compose ... 都经此，保证 my 模式选对文件）
dc(){ docker compose -f "$(compose_file_of "$MODE")" "$@"; }

# cloud 组件统一走主 compose + .env.cloud-my（与业务应用 docker-compose-my.yml 分离编排）
CLOUD_ENV="${CLOUD_ENV:-.env.cloud-my}"
dcc(){ docker compose --env-file "$CLOUD_ENV" -f docker-compose.yml "$@"; }
CLOUD_PROFILES="--profile cloud --profile cloud-infra --profile cloud-extra"

# ============================================================
# ensure_cloud()：my/cloud 基础设施就绪（全部幂等，固化所有曾手工排查的修复）
# 覆盖本次部署踩过的坑：
#   1) ES/Grafana 挂载目录属主不对 -> chown（ES uid1000 / Grafana uid472）
#   2) sentinel 官方镜像 docker.io 拉不到 -> 用可达镜像源并 tag
#   3) seata 2.0 配置：去掉 SEATA_CONFIG_NAME 等旧环境变量（已在 compose 固化），
#      保证 data/seata/config/application.yml 存在
#   4) ES 首次启动须带 ELASTIC_PASSWORD 初始化 elastic 用户（compose 固化）；
#      kibana_system 密码须与 KIBANA_PASSWORD 一致
#   5) ES 单节点必须副本 0 + 关 geoip 下载 + OAP armeria 超时（compose 固化）；
#      残留 sw_* 索引会导致 OAP "already exists" 启动失败，重建前清理
#   6) my 业务库须有 undo_log 表（Seata AT 模式，见 04_patch.sql 补丁11）
# ============================================================
ensure_cloud(){
  local es="benma666-my-skywalking-es" oap="benma666-my-skywalking-oap"
  local es_pwd="${ES_PASSWORD:-Sjsj@2026es}" kb_pwd="${ES_KIBANA_PASSWORD:-Sjsj@2026kb}"
  # 1) 目录属主
  mkdir -p data/skywalking/es-data data/monitor/grafana/data data/monitor/grafana/dashboards
  chown -R 1000:1000 data/skywalking/es-data 2>/dev/null || true
  chown -R 472:472 data/monitor/grafana/data data/monitor/grafana/dashboards 2>/dev/null || true
  # 1b) 中文字体随物料安装到 my 应用容器（作业图中文渲染 + 服务端字形自检依赖）。
  #     镜像本应内置（dockerfile COPY fonts/），但历史 my 容器未重建时缺字体，
  #     这里幂等补装并配置 benma666.km.image-font-name=Noto Sans SC。
  local font_src="sjsj/fonts/NotoSansSC-Regular.ttf"
  if [ -f "$font_src" ] && docker ps --format '{{.Names}}' | grep -q '^benma666-sjsj-my$'; then
    docker exec benma666-sjsj-my mkdir -p /usr/share/fonts/truetype/noto 2>/dev/null || true
    if ! docker exec benma666-sjsj-my sh -c "fc-list 2>/dev/null | grep -qi 'Noto Sans SC'"; then
      docker cp "$font_src" benma666-sjsj-my:/usr/share/fonts/truetype/noto/NotoSansSC-Regular.ttf 2>/dev/null || true
      docker exec benma666-sjsj-my sh -c "fc-cache -f >/dev/null 2>&1" || true
      echo "[deploy] my 应用容器已补装 Noto Sans SC 中文字体"
    fi
  fi
  # 2) sentinel 镜像：官方源拉不到时用镜像源（仅当本地无镜像时）
  if ! docker image inspect bladex/sentinel-dashboard:1.8.6 >/dev/null 2>&1; then
    echo "[deploy] sentinel 镜像缺失，尝试镜像源拉取"
    for src in docker.1ms.run/bladex/sentinel-dashboard:1.8.6 docker.m.daocloud.io/bladex/sentinel-dashboard:1.8.6; do
      if timeout 120 docker pull "$src" >/dev/null 2>&1; then
        docker tag "$src" bladex/sentinel-dashboard:1.8.6 && break
      fi
    done
  fi
  # 3) seata 配置就位
  if [ ! -f data/seata/config/application.yml ] && [ -f seata/config/application.yml ]; then
    cp seata/config/application.yml data/seata/config/application.yml
  fi
  # 4/5) 分阶段启动：先起不含 ES 下游的基础设施，等 ES healthy 后再起下游，
  #      避免 OAP/kibana/gateway 在 ES red 恢复期抢跑导致启动失败
  #      （2026-12-13 统一 compose 重建时踩过：下游抢跑 Exited，须按此顺序）
  dcc $CLOUD_PROFILES up -d --remove-orphans \
    nacos sentinel seata-server elasticsearch kafka kafka-ui prometheus grafana
  local i st
  for i in $(seq 1 30); do
    st=$(curl -s --max-time 8 -u "elastic:$es_pwd" http://127.0.0.1:9200/_cluster/health 2>/dev/null | grep -o '"status":"[a-z]*"' | head -1 | cut -d'"' -f4)
    [ "$st" = "green" ] || [ "$st" = "yellow" ] && break
    sleep 10
  done
  echo "[deploy] ES 状态：${st:-unknown}；ES 就绪后起下游 OAP/kibana/gateway/app/admin"
  # ES green/yellow 后再起依赖 ES/Nacos 的下游服务
  dcc $CLOUD_PROFILES up -d skywalking-oap skywalking-ui kibana sjsj-app gateway admin 2>/dev/null || \
    dcc $CLOUD_PROFILES up -d skywalking-oap skywalking-ui kibana gateway admin 2>/dev/null || true
  # kibana_system 密码同步（幂等）
  curl -s -u "elastic:$es_pwd" -X POST "http://127.0.0.1:9200/_security/user/kibana_system/_password" \
    -H 'Content-Type: application/json' -d "{\"password\":\"$kb_pwd\"}" -o /dev/null 2>/dev/null || true
  # OAP 残留索引清理（仅当上次异常退出有残留时）：健康检查非 200 且容器存在
  if docker ps -a --format '{{.Names}}' | grep -q "^$oap$"; then
    if [ "$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:12800/internal/l7check)" != "200" ]; then
      echo "[deploy] OAP 未就绪，清理残留 sw_* 索引后重启（监控数据可丢弃）"
      dcc stop skywalking-oap >/dev/null 2>&1 || true
      curl -s -u "elastic:$es_pwd" -X DELETE "http://127.0.0.1:9200/sw_*" -o /dev/null 2>/dev/null || true
      curl -s -u "elastic:$es_pwd" -X DELETE "http://127.0.0.1:9200/_index_template/sw_*" -o /dev/null 2>/dev/null || true
      sleep 3
      dcc up -d --force-recreate skywalking-oap >/dev/null 2>&1 || true
    fi
  fi
  # 6) undo_log 表（Seata AT 模式）
  local dbhost="${MYSQL_HOST:-192.168.1.25}" dbport="${MYSQL_DB_PORT:-3306}" dbpwd="${MYSQL_PASSWORD:-password}"
  mysql -h"$dbhost" -P"$dbport" -uroot -p"$dbpwd" "${MYSQL_DB:-sjsj2_zs}" -e \
    "CREATE TABLE IF NOT EXISTS undo_log(branch_id BIGINT NOT NULL,xid VARCHAR(128) NOT NULL,context VARCHAR(128) NOT NULL,rollback_info LONGBLOB NOT NULL,log_status INT NOT NULL,log_created DATETIME(6) NOT NULL,log_modified DATETIME(6) NOT NULL,UNIQUE KEY ux_undo_log(xid,branch_id)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4" \
    >/dev/null 2>&1 || echo "[deploy] WARN: undo_log 建表失败（可能 mysql 客户端不在本机，需在 DB 侧执行 04_patch.sql 补丁11）"
  # gateway/admin（独立 compose，依赖外部网络 sjsj-cloud-net）
  docker network inspect sjsj-cloud-net >/dev/null 2>&1 || docker network create sjsj-cloud-net >/dev/null 2>&1
  [ -f gateway/docker-compose.yml ] && (cd gateway && docker compose up -d 2>/dev/null) || true
  [ -f admin/docker-compose.yml ] && (cd admin && docker compose up -d 2>/dev/null) || true
  # my 业务应用切 mysql,cloud：给 docker-compose-my.yml 注入 cloud 环境变量（幂等，仅 my 模式）
  if [ "${MODE:-}" = "my" ] && [ -f docker-compose-my.yml ]; then
    if ! grep -q 'SPRING_PROFILES_ACTIVE=mysql,cloud' docker-compose-my.yml; then
      echo "[deploy] 给 my 业务应用注入 mysql,cloud profile 配置"
      python3 - <<'PYEOF' 2>/dev/null || echo "[deploy] WARN: 注入失败，请手工给 benma666-sjsj-my 配置 SPRING_PROFILES_ACTIVE=mysql,cloud"
p="docker-compose-my.yml"
s=open(p,encoding="utf-8").read()
old='''  benma666-sjsj-my:
    container_name: benma666-sjsj-my
    image: benma666-sjsj-my
    build:
      context: ./sjsj
    ports:
      - "8190:8090"
    restart: unless-stopped'''
new=old+'''
    environment:
      - TZ=Asia/Shanghai
      - SPRING_PROFILES_ACTIVE=mysql,cloud
      - NACOS_ADDR=192.168.1.25:8848
      - SENTINEL_DASHBOARD=192.168.1.25:8858
      - SW_AGENT_NAME=sjsj
      - SW_AGENT_COLLECTOR_BACKEND_SERVICES=192.168.1.25:11800'''
if old in s:
    open(p,"w",encoding="utf-8").write(s.replace(old,new))
else:
    print("PATTERN_NOT_FOUND")
PYEOF
    fi
  fi
  echo "[deploy] cloud 基础设施就绪"
}

# 一键幂等部署；可重复执行，不删业务数据，不重建未变化容器
oneclick(){
  MODE="${2:-ys}"
  PROFILES=$(profiles_of "$MODE") || exit 1
  echo "[deploy] mode=$MODE root=$ROOT"

  if [ ! -f .env ]; then
    if [ -f .env.example ]; then
      cp .env.example .env
      echo "[deploy] .env 已由 .env.example 生成，请按需修改后重跑（本次使用默认值）"
    else
      # my 独立目录可能没有 .env.example（配置已固化在 data-my），不因缺此文件中止部署
      echo "[deploy] WARN: 未找到 .env/.env.example，沿用 compose 与 data-my 中的固化配置"
    fi
  fi

  # my 用独立 data-my/ 目录与 docker-compose-my.yml；其他模式用 data/
  DATA_DIR=data; [ "$MODE" = "my" ] && DATA_DIR=data-my
  mkdir -p "$DATA_DIR/sjsj/sjsj" "$DATA_DIR/nginx/sjds" "$DATA_DIR/nginx/conf" "$DATA_DIR/nginx/logs" "$DATA_DIR/mysql/conf" "$DATA_DIR/mysql/data" "$DATA_DIR/redis/conf" \
    "$DATA_DIR/nacos/logs" "$DATA_DIR/seata/config" "$DATA_DIR/seata/logs" \
    "$DATA_DIR/skywalking/es-data" "$DATA_DIR/kafka/kafka-data" \
    "$DATA_DIR/monitor/prometheus" "$DATA_DIR/monitor/grafana/provisioning" "$DATA_DIR/monitor/grafana/dashboards" "$DATA_DIR/monitor/grafana/data"
  if [ ! -f "$DATA_DIR/nginx/conf/nginx.conf" ] && [ -f nginx/conf/nginx.conf ]; then cp nginx/conf/nginx.conf "$DATA_DIR/nginx/conf/nginx.conf"; fi
  if [ ! -f "$DATA_DIR/redis/redis.conf" ] && [ -f redis/conf/redis.conf ]; then cp redis/conf/redis.conf "$DATA_DIR/redis/redis.conf"; fi
  if [ ! -f "$DATA_DIR/mysql/conf/my.cnf" ] && [ -f mysql/conf/my.cnf ]; then cp mysql/conf/my.cnf "$DATA_DIR/mysql/conf/my.cnf"; fi
  if [ ! -f "$DATA_DIR/monitor/prometheus/prometheus.yml" ] && [ -f monitor/prometheus/prometheus.yml ]; then cp -r monitor/prometheus/. "$DATA_DIR/monitor/prometheus/"; fi
  if [ ! -d "$DATA_DIR/monitor/grafana/provisioning/datasources" ] && [ -d monitor/grafana/provisioning ]; then cp -r monitor/grafana/provisioning/. "$DATA_DIR/monitor/grafana/provisioning/"; fi
  if [ ! -f "$DATA_DIR/monitor/grafana/dashboards/cloud-overview.json" ] && [ -d monitor/grafana/dashboards ]; then cp -r monitor/grafana/dashboards/. "$DATA_DIR/monitor/grafana/dashboards/"; fi
  if [ ! -f "$DATA_DIR/seata/config/application.yml" ] && [ -f seata/config/application.yml ]; then cp seata/config/application.yml "$DATA_DIR/seata/config/application.yml"; fi

  # 版本化备份：覆盖产物前先备份当前 data 目录，校验成功后只保留最近两个版本
  if [ -d "$DATA_DIR" ]; then BACKUP_DIR="$DATA_DIR" backup || { echo "[deploy] 备份失败，中止部署以避免丢数据" >&2; exit 1; }; fi

  # 物料来源：deploy.ps1 上传的 $HERE/web/dist 与 $HERE/app（兼容本机 $ROOT/dist）
  WEB_SRC="$HERE/web/dist"; APP_SRC="$HERE/app"
  [ ! -d "$WEB_SRC" ] && [ -d "$ROOT/dist/web/dist" ] && WEB_SRC="$ROOT/dist/web/dist"
  [ ! -d "$APP_SRC" ] && [ -d "$ROOT/dist/app" ] && APP_SRC="$ROOT/dist/app"
  if [ -d "$WEB_SRC" ]; then
    cp -r "$WEB_SRC/." "$DATA_DIR/nginx/sjds/" 2>/dev/null || true
    echo "[deploy] 前端静态已同步：$WEB_SRC -> $DATA_DIR/nginx/sjds/"
  else
    echo "[deploy] WARN: 未找到前端物料（$WEB_SRC），跳过同步"
  fi
  # 记录同步前产物指纹（jar + lib），用于判断是否需要重建容器（幂等：无变化则不重启）
  APP_DEST="$DATA_DIR/sjsj/sjsj"
  fp_before="none"; [ -f "$APP_DEST/sjsj.jar" ] && fp_before=$(md5sum "$APP_DEST/sjsj.jar" 2>/dev/null | cut -d' ' -f1)
  if [ -d "$APP_SRC" ]; then
    if [ "$MODE" = "my" ]; then
      # my 的 application*.yaml 走外部挂载且已按宿主 3306 固化，禁止用源码配置覆盖
      # （源码 application-mysql.yaml 指向 sjsj2_dev，覆盖会导致连错库）。
      for f in "$APP_SRC"/*; do
        b=$(basename "$f")
        case "$b" in application*.yaml|application*.yml|Dockerfile|docker-compose.yml) continue ;; esac
        cp -r "$f" "$APP_DEST/" 2>/dev/null || true
      done
      echo "[deploy] 后端产物已同步（跳过 application*.yaml，保护 my 外部固化配置）：$APP_SRC -> $APP_DEST/"
    else
      cp -r "$APP_SRC/." "$APP_DEST/" 2>/dev/null || true
      echo "[deploy] 后端配置/产物已同步：$APP_SRC -> $APP_DEST/"
    fi
  else
    echo "[deploy] WARN: 未找到后端物料（$APP_SRC），跳过同步"
  fi
  fp_after="none"; [ -f "$APP_DEST/sjsj.jar" ] && fp_after=$(md5sum "$APP_DEST/sjsj.jar" 2>/dev/null | cut -d' ' -f1)
  NEED_RESTART=0; [ "$fp_before" != "$fp_after" ] && NEED_RESTART=1

  # my/cloud 模式：先就绪 cloud 全套基础设施（幂等），再起业务应用
  if [ "$MODE" = "my" ] || [ "$MODE" = "cloud" ] || [ "$MODE" = "bundled" ]; then
    ensure_cloud
  fi

  echo "[deploy] $(compose_file_of "$MODE") $PROFILES up -d --remove-orphans"
  dc up -d --remove-orphans
  # 产物变化时强制重建应用容器，使新 jar 真正被 JVM 加载（幂等：第二次指纹不变则不重建）
  if [ "$NEED_RESTART" = "1" ]; then
    echo "[deploy] 检测到产物指纹变化（$fp_before -> $fp_after），重建应用容器"
    dc up -d --force-recreate --no-deps benma666-sjsj 2>/dev/null || dc up -d --force-recreate --no-deps benma666-sjsj-my
  else
    echo "[deploy] 产物指纹未变（$fp_after），跳过容器重建（幂等）"
  fi

  # 中文字体：镜像重建后注入到运行容器并 fc-cache，保证作业图中文不乱码/verify 通过（幂等）。
  if [ "$MODE" = "my" ] && [ -d "$APP_SRC/fonts" ]; then
    if docker ps --format '{{.Names}}' | grep -q '^benma666-sjsj-my$'; then
      docker exec benma666-sjsj-my mkdir -p /usr/share/fonts/truetype/noto 2>/dev/null || true
      docker cp "$APP_SRC/fonts/." benma666-sjsj-my:/usr/share/fonts/truetype/noto/ 2>/dev/null || true
      docker exec benma666-sjsj-my sh -c 'fc-cache -f >/dev/null 2>&1' || true
      echo "[deploy] 已向 my 容器注入中文字体并执行 fc-cache"
    fi
  fi

  # 端口/上下文按模式：my 为宿主 8190 + /sjds-ht；其余取 .env 的 SJSJ_PORT
  case "$MODE" in
    my) PORT=8190; HEALTH_PATH="/sjds-ht/" ;;
    *)  PORT=$(grep -E '^SJSJ_PORT=' .env 2>/dev/null | cut -d= -f2); PORT="${PORT:-8090}"; HEALTH_PATH="/sjds-ht/" ;;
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
  echo "[deploy] 完成。容器状态："; dc ps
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
start(){ MODE="${2:-ys}"; p=$(profiles_of "$MODE") || exit 1; echo "[deploy] start($MODE)"; dc up -d --remove-orphans; }
restart(){ MODE="${2:-ys}"; p=$(profiles_of "$MODE") || exit 1; echo "[deploy] restart($MODE)"; dc restart; }
status(){
  echo "===== 容器状态 ====="; dc ps -a 2>/dev/null || docker ps -a
  echo; echo "===== 关键端口探测 ====="
  if [ "$MODE" = "my" ]; then
    local_pairs="8190:SJSJ-my 8191:Nginx-my 6489:Redis-my 3416:MySQL-old"
  else
    local_pairs="8090:SJSJ 8848:Nacos 8858:Sentinel 9200:ES 5601:Kibana 11800:SW-OAP 8080:SW-UI 9092:Kafka 8095:KafkaUI 9090:Prometheus 3002:Grafana 3316:MySQL"
  fi
  for p in $local_pairs; do port="${p%%:*}"; name="${p##*:}"
    printf "%-14s %s\n" "$name" "$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "http://127.0.0.1:$port/" 2>/dev/null || echo '-')"
  done
}
logs(){ svc="${2:-benma666-sjsj}"; lines="${3:-200}"; echo "[deploy] logs $svc (tail $lines)"; dc logs --tail "$lines" "$svc"; }
verify(){
  echo "===== 关键端点验收 ====="
  if [ "$MODE" = "my" ]; then
    local_pairs="8190:/sjds-ht/:SJSJ-my 8191/:Nginx-my"
  else
    local_pairs="8090:/sjds-ht/:SJSJ 8848:/nacos/:Nacos 8858/:Sentinel 12800/:SW-OAP 9090/-/Prometheus 3002/login:Grafana"
  fi
  for p in $local_pairs; do port="${p%%:*}"; rest="${p#*:}"; path="${rest%%:*}"; name="${rest##*:}"
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "http://127.0.0.1:$port$path" 2>/dev/null || echo 'ERR')
    printf "%-12s %s\n" "$name" "$code"
  done
  echo "===== 容器内中文字体验收（作业图/转换图中文方块防线） ====="
  local font_name="${SJSJ_IMAGE_FONT:-Noto Sans SC}"
  local svc="benma666-sjsj"; [ "$MODE" = "my" ] && svc="benma666-sjsj-my"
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
# 版本化备份：按环境独立根目录 /data/backup/sjds-my/<版本>/ 与 /data/backup/sjds-ys/<版本>/，
# 版本直接位于环境根下（不再拆两级），版本自动递增，校验成功后只保留上一次成功版本。
# my/ys 是两套独立环境，备份各自独立；MODE=cloud/bundled 归到 sjds-my（正式线）。
case "${MODE:-}" in
  ys)  DEFAULT_BACKUP_ROOT=/data/backup/sjds-ys ;;
  *)   DEFAULT_BACKUP_ROOT=/data/backup/sjds-my ;;
esac
BACKUP_ROOT="${BACKUP_ROOT:-$DEFAULT_BACKUP_ROOT}"
backup(){
  # 独立调用 backup 时按 MODE 选数据目录（my=data-my、ys=data）；oneclick 可显式传 BACKUP_DIR 覆盖
  local default_src="data"; [ "${MODE:-}" = "my" ] && default_src="data-my"
  local src="${BACKUP_DIR:-$default_src}"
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
  echo "[deploy] 备份 $src/ 到版本 $dir"
  # 排除正在写入的运行日志（debug/trace/warn 等）：日志文件持续变化会导致 tar 返回非零
  # 且日志无备份价值；ES/Kafka 数据目录一并排除（可由组件自身恢复，3.8G→关键配置/数据）。
  if tar czf "$out" -C "$HERE" --exclude="$src/sjsj/logs" --exclude="$src/skywalking/es-data" \
       --exclude="$src/kafka/kafka-data" "$src" 2>/dev/null && tar tzf "$out" >/dev/null 2>&1; then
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
  logs) logs "$@" ;; verify) verify; if [ "${VERIFY_FONT_FAIL:-0}" = "1" ]; then exit 1; else exit 0; fi ;; backup) backup ;; restore) restore "$@" ;;
  destroy) destroy ;; prune) prune ;;
  *) usage ;;
esac

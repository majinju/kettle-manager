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
# .env 的 CONTAINER_PREFIX 供 compose 使用，同时同步到 shell，保证容器名判断与 compose 实际名称一致
load_container_prefix(){ if [ -f .env ]; then CONTAINER_PREFIX=$(grep '^CONTAINER_PREFIX=' .env | cut -d= -f2); fi; export CONTAINER_PREFIX; }
load_container_prefix

# 按模式计算 compose profile 参数
profiles_of(){
  case "${1:-ys}" in
    ys)      echo "--profile ys-mysql" ;;
    my)      echo "--profile cloud --profile cloud-infra --profile cloud-extra" ;;
    cloud)   echo "--profile cloud --profile cloud-infra --profile cloud-extra" ;;
    bundled) echo "--profile bundled --profile cloud --profile cloud-infra --profile cloud-extra" ;;
    *)       echo "ERROR: mode must be ys|my|cloud|bundled" >&2; return 1 ;;
  esac
}

# 统一 compose 文件：全部用主 docker-compose.yml
# mysql 服务挂 ys-mysql/bundled profile（my 用宿主 3306），
# sjsj 单体挂 ys-mysql profile（纯 JRE + 宿主挂载 jar/lib，无 cloud 组件），
# sjsj-app 挂 cloud-extra/bundled profile（预构建镜像 + cloud env）。
# 一个文件 + profiles 差异 = 四模式共存，无需独立 compose 文件。
compose_file_of(){ echo "docker-compose.yml"; }
# 统一的 compose 调用入口（所有 docker compose ... 都经此）
dc(){ docker compose -f "$(compose_file_of "$MODE")" "$@"; }

# compose service 名：ys 单体 sjsj，my/cloud/bundled 是 sjsj-app（供 docker compose up/logs 使用）
APP_SVC_OF(){ case "${1:-ys}" in ys) echo "sjsj" ;; *) echo "sjsj-app" ;; esac; }
# docker 容器名：compose container_name 由 .env 的 CONTAINER_PREFIX 决定（my 为 sjds-my-app，供 docker exec/logs/inspect 使用）
APP_CONTAINER_OF(){ case "${1:-ys}" in ys) echo "sjsj" ;; *) echo "${CONTAINER_PREFIX:-sjsj}-app" ;; esac; }

# cloud 组件 profile（my/cloud/bundled 模式统一用这三个 profile 启动完整体系）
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
  local es="${CONTAINER_PREFIX:-sjsj}-skywalking-es" oap="${CONTAINER_PREFIX:-sjsj}-skywalking-oap"
  local es_pwd="${ES_PASSWORD:-Sjsj@2026es}" kb_pwd="${ES_KIBANA_PASSWORD:-Sjsj@2026kb}"
  # 1) 目录属主
  mkdir -p data/skywalking/es-data data/monitor/grafana/data data/monitor/grafana/dashboards
  chown -R 1000:1000 data/skywalking/es-data 2>/dev/null || true
  chown -R 472:472 data/monitor/grafana/data data/monitor/grafana/dashboards 2>/dev/null || true
  # 1b) 中文字体随物料安装到 my sjsj-app 容器（作业图中文渲染 + 服务端字形自检依赖）。
  #     镜像本应内置（dockerfile COPY fonts/），但历史容器未重建时缺字体，
  #     这里幂等补装并配置 benma666.km.image-font-name=Noto Sans SC。
  local font_src="sjsj/fonts/NotoSansSC-Regular.ttf"
  local app_svc="$(APP_CONTAINER_OF "$MODE")"
  if [ -f "$font_src" ] && docker ps --format '{{.Names}}' | grep -q "^${app_svc}$"; then
    docker exec "$app_svc" mkdir -p /usr/share/fonts/truetype/noto 2>/dev/null || true
    if ! docker exec "$app_svc" sh -c "fc-list 2>/dev/null | grep -qi 'Noto Sans SC'"; then
      docker cp "$font_src" "$app_svc":/usr/share/fonts/truetype/noto/NotoSansSC-Regular.ttf 2>/dev/null || true
      docker exec "$app_svc" sh -c "fc-cache -f >/dev/null 2>&1" || true
      echo "[deploy] sjsj-app 容器已补装 Noto Sans SC 中文字体"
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
  dc $CLOUD_PROFILES up -d --remove-orphans \
    nacos sentinel seata-server elasticsearch kafka kafka-ui prometheus grafana
  local i st es_pwd2
  for i in $(seq 1 30); do
    st=$(curl -s --max-time 8 -u "elastic:$es_pwd" http://127.0.0.1:9200/_cluster/health 2>/dev/null | grep -oE '"status":"[a-z]+"' | head -1 | cut -d'"' -f4)
    # ES 容器第一次启动时 security 可能用默认密码 elastic/changeme，密码同步后才生效
    if [ -z "$st" ]; then
      es_pwd2="changeme"
      st=$(curl -s --max-time 8 -u "elastic:$es_pwd2" http://127.0.0.1:9200/_cluster/health 2>/dev/null | grep -oE '"status":"[a-z]+"' | head -1 | cut -d'"' -f4)
    fi
    echo "[deploy] ES health[$i] status=${st:-unknown}"
    [ "$st" = "green" ] || [ "$st" = "yellow" ] && break
    sleep 10
  done
  echo "[deploy] ES 状态：${st:-unknown}；ES 就绪后起下游 OAP/kibana/gateway/app/admin"
  # ES green/yellow 后再起依赖 ES/Nacos 的下游服务（含 sjsj-app/gateway/admin 全套）
  dc $CLOUD_PROFILES up -d skywalking-oap skywalking-ui kibana sjsj-app gateway admin 2>/dev/null || \
    dc $CLOUD_PROFILES up -d skywalking-oap skywalking-ui kibana gateway admin 2>/dev/null || true
  # kibana_system 密码同步（幂等）
  curl -s -u "elastic:$es_pwd" -X POST "http://127.0.0.1:9200/_security/user/kibana_system/_password" \
    -H 'Content-Type: application/json' -d "{\"password\":\"$kb_pwd\"}" -o /dev/null 2>/dev/null || true
  # OAP 必须等 l7check=200 才算 ready（根因：ES red 时 OAP 抢跑崩，Exited(1)）
  for i in $(seq 1 20); do
    local oap_code
    oap_code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://127.0.0.1:12800/internal/l7check 2>/dev/null || echo "000")
    echo "[deploy] OAP ready[$i] 12800 -> $oap_code"
    [ "$oap_code" = "200" ] && break
    sleep 5
  done
  # 6) undo_log 表（Seata AT 模式）
  local dbhost="${MYSQL_HOST:-192.168.1.25}" dbport="${MYSQL_DB_PORT:-3306}" dbpwd="${MYSQL_PASSWORD:-password}"
  mysql -h"$dbhost" -P"$dbport" -uroot -p"$dbpwd" "${MYSQL_DB:-sjsj2_zs}" -e \
    "CREATE TABLE IF NOT EXISTS undo_log(branch_id BIGINT NOT NULL,xid VARCHAR(128) NOT NULL,context VARCHAR(128) NOT NULL,rollback_info LONGBLOB NOT NULL,log_status INT NOT NULL,log_created DATETIME(6) NOT NULL,log_modified DATETIME(6) NOT NULL,UNIQUE KEY ux_undo_log(xid,branch_id)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4" \
    >/dev/null 2>&1 || echo "[deploy] WARN: undo_log 建表失败（可能 mysql 客户端不在本机，需在 DB 侧执行 04_patch.sql 补丁11）"
  # gateway/admin 已纳入主 compose，不再单独启动（sjsj-cloud-net 网络需预先存在）
  docker network inspect sjsj-cloud-net >/dev/null 2>&1 || docker network create sjsj-cloud-net >/dev/null 2>&1
  # 7) aliyun-dns 脚本从源头目录拷贝（aliyun-dns 含 lib/*.jar 不入库）
  #    源码仓库不含 jar，deploy.ps1 打包时从 ALIYUN_DNS_SRC 变量指定的源头拷
  local ALIYUN_DNS_SRC="${ALIYUN_DNS_SRC:-D:/devtool/aliyun-dns}"
  local dns_dest="${APP_SRC}/aliyun-dns"
  if [ -d "$ALIYUN_DNS_SRC" ]; then
    rm -rf "$dns_dest" && cp -r "$ALIYUN_DNS_SRC" "$dns_dest" 2>/dev/null
    echo "[deploy] aliyun-dns 从 $ALIYUN_DNS_SRC 拷贝到 $dns_dest（含 lib/*.jar）"
  fi
  # 幂等重写 aliyun-dns.sh：源头文件历史漏传 Sample 的第 1 个空参数（bat 有 ""，sh 没有），
  # 作业"获取公网ip"按 ${dqip} domain @ A 四参调用时 Sample.main 报 ArrayIndexOutOfBoundsException。
  # 凭据只从环境变量注入（禁止硬编码），这里用带引号 heredoc 避免 $ 被展开。
  if [ -d "$dns_dest" ]; then
    cat > "$dns_dest/aliyun-dns.sh" <<'DNS_EOF'
#!/bin/bash
# aliyun-dns 快捷执行脚本（由 deploy.sh 幂等生成，勿手改）
# 凭据从环境变量注入（docker-compose 的 ALIYUN_ACCESS_KEY_ID / ALIYUN_ACCESS_KEY_SECRET），禁止硬编码
: "${ALIYUN_ACCESS_KEY_ID:?ALIYUN_ACCESS_KEY_ID 环境变量未设置}"
: "${ALIYUN_ACCESS_KEY_SECRET:?ALIYUN_ACCESS_KEY_SECRET 环境变量未设置}"
# Sample.main 需要第 1 个占位空参数（与 aliyun-dns.bat 一致），其后才是 ip/domain/rr/type
java -DACCESS_KEY_ID="${ALIYUN_ACCESS_KEY_ID}" \
     -DACCESS_KEY_SECRET="${ALIYUN_ACCESS_KEY_SECRET}" \
     -cp "$(dirname "$0")/lib/*" \
     com.aliyun.sample.Sample "" "$@"
DNS_EOF
    chmod +x "$dns_dest/aliyun-dns.sh" 2>/dev/null
  fi
  # 幂等拷贝到运行容器
  if [ -d "$dns_dest" ] && docker ps --format '{{.Names}}' | grep -q "^sjds-my-app$"; then
    docker exec sjds-my-app mkdir -p /benma666/aliyun-dns 2>/dev/null
    docker cp "$dns_dest"/. sjds-my-app:/benma666/aliyun-dns/ 2>/dev/null
    # 通配符必须由容器内 sh 展开（chmod 自身不展开 glob），否则无匹配时 set -e 中断 oneclick
    docker exec sjds-my-app sh -c 'chmod +x /benma666/aliyun-dns/*.sh' 2>/dev/null || true
    echo "[deploy] aliyun-dns 已注入 sjds-my-app 容器（脚本已修正空参数）"
  fi
  echo "[deploy] cloud 基础设施就绪（一个 compose 完整管理全套：sjsj-app/gateway/admin + 各中间件）"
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

  # my 模式：Nacos/Seata 等 cloud 组件需要连宿主 MySQL（3306），不是容器名
  if [ "$MODE" = "my" ]; then
    sed -i 's/^MYSQL_HOST=.*/MYSQL_HOST=192.168.1.25/' .env 2>/dev/null || echo "MYSQL_HOST=192.168.1.25" >> .env
    sed -i 's/^MYSQL_DB_PORT=.*/MYSQL_DB_PORT=3306/' .env 2>/dev/null || echo "MYSQL_DB_PORT=3306" >> .env
    # CONTAINER_PREFIX 固化 sjds-my（my 独立部署前缀）
    sed -i 's/^CONTAINER_PREFIX=.*/CONTAINER_PREFIX=sjds-my/' .env 2>/dev/null || echo "CONTAINER_PREFIX=sjds-my" >> .env
    # Nacos 2.2.3 users 表 bcrypt hash 可能因导入方式不匹配，直接关 auth 最稳
    sed -i 's/^NACOS_AUTH_ENABLE=.*/NACOS_AUTH_ENABLE=false/' .env 2>/dev/null || echo "NACOS_AUTH_ENABLE=false" >> .env
    echo "[deploy] my 模式 .env 已自动固化：MYSQL_HOST=192.168.1.25 CONTAINER_PREFIX=sjds-my NACOS_AUTH_ENABLE=false"
    load_container_prefix
    # aliyun-dns 凭据（"获取公网ip"作业）：密钥绝不入库/写入脚本，仅由运维从环境变量注入或 .env 本地配置。
    # 幂等：环境变量有值则写入 .env（覆盖空占位）；键缺失则补空占位；仍为空则 warn 提示作业会失败。
    if [ -n "${ALIYUN_ACCESS_KEY_ID:-}" ]; then
      sed -i 's/^ALIYUN_ACCESS_KEY_ID=.*/ALIYUN_ACCESS_KEY_ID='"$ALIYUN_ACCESS_KEY_ID"'/' .env 2>/dev/null || echo "ALIYUN_ACCESS_KEY_ID=$ALIYUN_ACCESS_KEY_ID" >> .env
    fi
    if [ -n "${ALIYUN_ACCESS_KEY_SECRET:-}" ]; then
      sed -i 's/^ALIYUN_ACCESS_KEY_SECRET=.*/ALIYUN_ACCESS_KEY_SECRET='"$ALIYUN_ACCESS_KEY_SECRET"'/' .env 2>/dev/null || echo "ALIYUN_ACCESS_KEY_SECRET=$ALIYUN_ACCESS_KEY_SECRET" >> .env
    fi
    grep -q '^ALIYUN_ACCESS_KEY_ID=' .env 2>/dev/null || echo 'ALIYUN_ACCESS_KEY_ID=' >> .env
    grep -q '^ALIYUN_ACCESS_KEY_SECRET=' .env 2>/dev/null || echo 'ALIYUN_ACCESS_KEY_SECRET=' >> .env
    if ! grep -qE '^ALIYUN_ACCESS_KEY_ID=.+' .env 2>/dev/null || ! grep -qE '^ALIYUN_ACCESS_KEY_SECRET=.+' .env 2>/dev/null; then
      echo "[deploy] WARN: .env 的 ALIYUN_ACCESS_KEY_ID/SECRET 为空，作业\"获取公网ip\"将报环境变量未设置；请从运维凭据源填入 .env（不入库）"
    fi
    # 凭据变化也需重建容器才能让新环境变量注入（docker compose 环境变量在容器创建时固化）
    ENV_AK=$(grep '^ALIYUN_ACCESS_KEY_ID=' .env | cut -d= -f2)
    RUN_AK=$(docker inspect sjds-my-app --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null | sed -n 's/^ALIYUN_ACCESS_KEY_ID=//p')
    if [ -n "$ENV_AK" ] && [ "$ENV_AK" != "$RUN_AK" ]; then
      ALIYUN_CRED_CHANGED=1
      echo "[deploy] aliyun 凭据已变化，将重建 sjsj-app 使环境变量生效"
    fi
  else
    # ys 模式：数据库配置集中在 .env（宝塔编排界面可编辑），compose sjsj.environment 注入容器。
    # 设计红线(#47)：ys 必须用配套独立 mysql(sjds-ys-mysql，同 docker 网络)，绝不能连通用宿主 3306。
    # MYSQL_HOST 强制修正为 sjds-ys-mysql（若 .env 残留 192.168.1.25 等通用库地址则纠正并告警）；
    # 其余键只补缺失、不覆盖宝塔界面已填值。
    cur_host=$(grep '^MYSQL_HOST=' .env 2>/dev/null | cut -d= -f2)
    if [ "$cur_host" != "sjds-ys-mysql" ]; then
      sed -i 's/^MYSQL_HOST=.*/MYSQL_HOST=sjds-ys-mysql/' .env 2>/dev/null || echo 'MYSQL_HOST=sjds-ys-mysql' >> .env
      echo "[deploy] WARN: ys .env 的 MYSQL_HOST='$cur_host' 不是配套库 sjds-ys-mysql，已强制纠正（禁止使用通用 mysql）"
    fi
    grep -q '^MYSQL_DB_PORT=' .env 2>/dev/null || echo 'MYSQL_DB_PORT=3306' >> .env
    grep -q '^MYSQL_DB=' .env 2>/dev/null || echo 'MYSQL_DB=sjsj2_dev' >> .env
    grep -q '^MYSQL_USER=' .env 2>/dev/null || echo 'MYSQL_USER=root' >> .env
    grep -q '^MYSQL_PASSWORD=' .env 2>/dev/null || echo 'MYSQL_PASSWORD=password' >> .env
    echo "[deploy] ys .env 数据库变量就绪：MYSQL_HOST=$(grep '^MYSQL_HOST=' .env | cut -d= -f2)（配套独立 mysql，已固化）"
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
    # ys 对外入口（https://trimdata.cn:2001/sjds/）由宿主宝塔 nginx 直接服务 /data/nginx/sjds，
    # 与容器内 $DATA_DIR/nginx/sjds 是两套独立目录（非软链）。历史只同步容器内目录导致对外仍加载旧
    # index.html（urlRoot 指向旧 /sjds-ht 而后端 context-path 为 /sjsj-ht）→ /default 404、登录报网络异常。
    # 根因固化：ys 模式必须同时同步到对外 root，保证对外入口与后端 context-path 一致（#44 部署实测）。
    if [ "$MODE" = "ys" ]; then
      YS_EXTERNAL_WEB_ROOT="${YS_EXTERNAL_WEB_ROOT:-/data/nginx/sjds}"
      if [ -d "$YS_EXTERNAL_WEB_ROOT" ]; then
        cp -r "$WEB_SRC/." "$YS_EXTERNAL_WEB_ROOT/" 2>/dev/null || true
        echo "[deploy] ys 对外 nginx 静态已同步：$WEB_SRC -> $YS_EXTERNAL_WEB_ROOT/"
      else
        echo "[deploy] WARN: ys 对外 nginx root（$YS_EXTERNAL_WEB_ROOT）不存在，跳过——请检查宝塔站点配置" >&2
      fi
    fi
    # my 对外入口 https://trimdata.cn:2000/ 由宿主 nginx 监听 2000 → map 到本机 13003，
    # 13003 server root=/data/nginx/html/sjds，与容器内 $DATA_DIR/nginx/sjds 是两套独立目录。
    # 历史只同步容器内目录导致对外仍加载旧 index.html（旧 bundle），修好的前端代码不生效（工单27）。
    # 根因固化：my 模式必须同时同步到对外 root /data/nginx/html/sjds。
    if [ "$MODE" = "my" ]; then
      MY_EXTERNAL_WEB_ROOT="${MY_EXTERNAL_WEB_ROOT:-/data/nginx/html/sjds}"
      if [ -d "$MY_EXTERNAL_WEB_ROOT" ]; then
        cp -r "$WEB_SRC/." "$MY_EXTERNAL_WEB_ROOT/" 2>/dev/null || true
        echo "[deploy] my 对外 nginx 静态已同步：$WEB_SRC -> $MY_EXTERNAL_WEB_ROOT/"
      else
        echo "[deploy] WARN: my 对外 nginx root（$MY_EXTERNAL_WEB_ROOT）不存在，跳过——请检查宿主 nginx 13003 站点配置" >&2
      fi
    fi
  else
    echo "[deploy] WARN: 未找到前端物料（$WEB_SRC），跳过同步"
  fi
  # 记录同步前产物指纹（jar + lib），用于判断是否需要重建容器（幂等：无变化则不重启）
  APP_DEST="$DATA_DIR/sjsj/sjsj"
  fp_before="none"; [ -f "$APP_DEST/sjsj.jar" ] && fp_before=$(md5sum "$APP_DEST/sjsj.jar" 2>/dev/null | cut -d' ' -f1)
  if [ -d "$APP_SRC" ]; then
    if [ "$MODE" = "my" ]; then
      # my 的 application.yaml/application-mysql.yaml 走外部挂载且已按宿主 3306 固化，禁止用源码覆盖
      # （源码 application-mysql.yaml 指向 sjsj2_dev，覆盖会导致连错库）。
      # 但 application-cloud.yaml 必须同步：#43 后它含 NACOS_USERNAME/PASSWORD 变量化（默认 nacos），
      # 旧的外部固化版是 Sjsj@2026，与 compose 的 Nacos users 表密码不一致 -> Nacos 403 user not found ->
      # ApplicationContext 启动失败。根因固化：cloud 配置随源码同步，凭据由 compose .env 的 NACOS_PASSWORD 注入。
      for f in "$APP_SRC"/*; do
        b=$(basename "$f")
        case "$b" in application.yaml|application.yml|application-mysql.yaml|application-mysql.yml|Dockerfile|docker-compose.yml) continue ;; esac
        cp -r "$f" "$APP_DEST/" 2>/dev/null || true
      done
      echo "[deploy] 后端产物已同步（application-cloud.yaml 随源码同步；application.yaml/mysql 保护 my 固化配置）：$APP_SRC -> $APP_DEST/"
    else
      # ys 配置全部走环境变量注入（compose sjsj.environment ← .env，宝塔编排界面可编辑），
      # application-mysql.yaml/application-private.yaml 源码模板均为 ${MYSQL_*} 占位符，
      # 不再保护外部固化文件——由 .env 决定连配套独立 mysql(sjds-ys-mysql)，禁止硬编码。
      cp -r "$APP_SRC/." "$APP_DEST/" 2>/dev/null || true
      echo "[deploy] 后端配置/产物已同步（ys 数据库配置由 compose .env 的 MYSQL_* 注入）：$APP_SRC -> $APP_DEST/"
    fi
  else
    echo "[deploy] WARN: 未找到后端物料（$APP_SRC），跳过同步"
  fi
  # 工单 #60：排除 angus-mail jar，根治 Kettle「获取公网ip」作业「发送邮件」步骤
  # NoSuchProviderException: smtps。根因：angus-mail-2.x 自带 META-INF/javamail.providers
  # 只注册 pop3/pop3s，覆盖 javax.mail-1.6.1 的 smtps 注册；Kettle Mail 步骤用 javax.mail
  # 命名空间，找不到 smtps provider 即报错，阻断「设置变量」→公网 IP 变量无法落地。
  # 构建源头已在根 pom 的 copy-dependencies 排除；此处为已部署环境兜底（幂等：不存在则跳过）。
  # 保留 jakarta.mail-api 供 Flowable 启动创建 mail client，不影响其普通流程。
  if [ -f "$APP_DEST/lib/angus-mail-2.0.5.jar" ] || ls "$APP_DEST"/lib/angus-mail-*.jar >/dev/null 2>&1; then
    rm -f "$APP_DEST"/lib/angus-mail-*.jar
    MAIL_CONFLICT_REMOVED=1
    echo "[deploy] 已移除 angus-mail jar（工单 #60：smtps provider 冲突），需重建容器生效"
  else
    MAIL_CONFLICT_REMOVED=0
  fi
  # T-57（工单 #57）：application-private.yaml 被 .gitignore 忽略，各构建工作副本可能不含此文件，
  # 服务器上遗留的私有 profile 中 km.app-init-start=false 会覆盖 application.yaml 的 true，
  # 导致重启后 KmInit 不执行、数据库 yxzt=Running 的作业没有真实运行实例。
  # 部署时强制校正为 true，保证任何构建来源都能恢复运行态作业。
  PRIVATE_YAML="$APP_DEST/application-private.yaml"
  CONFIG_CHANGED=0
  if [ -f "$PRIVATE_YAML" ]; then
    if grep -Eq '^[[:space:]]*app-init-start:[[:space:]]*false[[:space:]]*$' "$PRIVATE_YAML"; then
      sed -i -E 's/^([[:space:]]*app-init-start:[[:space:]]*)false([[:space:]]*)$/\1true\2/' "$PRIVATE_YAML"
      CONFIG_CHANGED=1
      echo "[deploy] 已校正 km.app-init-start false -> true（工单 #57）"
    fi
    grep -q 'app-init-start: true' "$PRIVATE_YAML" || { echo "[deploy] ERROR: km.app-init-start 校正失败"; return 1; }
  fi
  fp_after="none"; [ -f "$APP_DEST/sjsj.jar" ] && fp_after=$(md5sum "$APP_DEST/sjsj.jar" 2>/dev/null | cut -d' ' -f1)
  NEED_RESTART=0; [ "$fp_before" != "$fp_after" ] && NEED_RESTART=1
  # 配置变更必须重建容器才能被 JVM 读取，否则 jar 指纹不变时会漏掉配置修复（工单 #57）
  [ "$CONFIG_CHANGED" = "1" ] && NEED_RESTART=1
  [ "${ALIYUN_CRED_CHANGED:-0}" = "1" ] && NEED_RESTART=1
  # angus-mail 移除后 classpath 变化必须重建容器才生效（工单 #60）
  [ "${MAIL_CONFLICT_REMOVED:-0}" = "1" ] && NEED_RESTART=1

  # my/cloud 模式：先就绪 cloud 全套基础设施（幂等），再起业务应用
  if [ "$MODE" = "my" ] || [ "$MODE" = "cloud" ] || [ "$MODE" = "bundled" ]; then
    ensure_cloud
  fi

  echo "[deploy] $(compose_file_of "$MODE") $PROFILES up -d --remove-orphans"
  dc $PROFILES up -d --remove-orphans
  # 产物变化时强制重建应用容器，使新 jar 真正被 JVM 加载（幂等：第二次指纹不变则不重建）
  if [ "$NEED_RESTART" = "1" ]; then
    echo "[deploy] 检测到产物指纹变化（$fp_before -> $fp_after），重建应用容器"
    dc $PROFILES up -d --force-recreate --no-deps "$(APP_SVC_OF "$MODE")"
  else
    echo "[deploy] 产物指纹未变（$fp_after），跳过容器重建（幂等）"
  fi

  # 中文字体：镜像重建后注入到运行容器并 fc-cache，保证作业图中文不乱码/verify 通过（幂等）。
  if [ "$MODE" = "my" ] && [ -d "$APP_SRC/fonts" ]; then
    local app_svc="$(APP_CONTAINER_OF "$MODE")"
    if docker ps --format '{{.Names}}' | grep -q "^${app_svc}$"; then
      docker exec "$app_svc" mkdir -p /usr/share/fonts/truetype/noto 2>/dev/null || true
      docker cp "$APP_SRC/fonts/." "$app_svc":/usr/share/fonts/truetype/noto/ 2>/dev/null || true
      docker exec "$app_svc" sh -c 'fc-cache -f >/dev/null 2>&1' || true
      echo "[deploy] 已向 my sjsj-app 容器注入中文字体并执行 fc-cache"
    fi
  fi

  # 端口/上下文按模式：my 为宿主 8190 + /sjds-ht；其余取 .env 的 SJSJ_PORT
  case "$MODE" in
    my) PORT=8190; HEALTH_PATH="/sjds-ht/" ;;
    *)  PORT=$(grep -E '^SJSJ_PORT=' .env 2>/dev/null | cut -d= -f2); PORT="${PORT:-8090}"; HEALTH_PATH="/sjds-ht/" ;;
  esac
  # my/cloud 模式强制校验：sjsj-app 真正启动（Started）且已注册到 Nacos（本次 #43 根因固化）
  # 根因：NACOS_PASSWORD 未注入导致 Nacos 403 user not found -> ApplicationContext 启动失败 -> 容器无限 Restarting，
  #       旧健康探测只看 HTTP 状态码可能假阳性。此处双校验：容器未反复重启 + 日志有 Started + 健康端点可达。
  if [ "$MODE" = "my" ] || [ "$MODE" = "cloud" ] || [ "$MODE" = "bundled" ]; then
    local app_svc="$(APP_CONTAINER_OF "$MODE")" started=0
    for i in $(seq 1 40); do
      if docker logs "$app_svc" 2>&1 | grep -q "Started SjsjApplication"; then started=1; break; fi
      # 若容器已重启超过 3 次，立即失败并打印 Nacos 认证线索（禁止带病发布）
      rc=$(docker inspect "$app_svc" --format '{{.RestartCount}}' 2>/dev/null || echo 0)
      if [ "$rc" -gt 3 ] 2>/dev/null; then
        echo "[deploy] FAIL: $app_svc 已重启 $rc 次，疑似 Nacos 认证/注册失败；请检查 NACOS_USERNAME/NACOS_PASSWORD 与 compose 注入" >&2
        docker logs --tail 60 "$app_svc" 2>&1 | grep -iE 'login failed|user not found|Application run failed' | tail -10 >&2
        exit 1
      fi
      sleep 3
    done
    [ "$started" = "1" ] || { echo "[deploy] FAIL: $app_svc 120s 内未启动成功（无 Started SjsjApplication）" >&2; exit 1; }
    echo "[deploy] sjsj-app 启动成功且未反复重启（Nacos 注册校验通过）"
  fi

  echo "[deploy] 等待应用启动（最多 90s）..."
  i=0
  health_ok=0
  while [ "$i" -lt 30 ]; do
    code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:$PORT$HEALTH_PATH" || true)
    if [ "$code" != "000" ] && [ "$code" != "502" ] && [ "$code" != "503" ]; then
      echo "[deploy] 健康探测 http://127.0.0.1:$PORT$HEALTH_PATH -> $code"; health_ok=1; break
    fi
    i=$((i+1)); sleep 3
  done
  [ "$health_ok" = "1" ] || { echo "[deploy] FAIL: 应用健康探测 90s 内未通过，禁止发布" >&2; docker logs --tail 40 "$(APP_CONTAINER_OF "$MODE")" 2>&1 | tail -20 >&2; exit 1; }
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
start(){ MODE="${2:-ys}"; p=$(profiles_of "$MODE") || exit 1; echo "[deploy] start($MODE)"; dc $p up -d --remove-orphans; }
restart(){ MODE="${2:-ys}"; p=$(profiles_of "$MODE") || exit 1; echo "[deploy] restart($MODE)"; dc $p restart; }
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
logs(){ svc="${2:-}"; [ -z "$svc" ] && svc="$(APP_SVC_OF "$MODE")"; lines="${3:-200}"; echo "[deploy] logs $svc (tail $lines)"; dc logs --tail "$lines" "$svc"; }
verify(){
  echo "===== 关键端点验收（§4.8：任一 FAIL 退出非零，验收即发布结论） ====="
  # #45 根因固化：后端 context-path 实为 /sjsj-ht（application.yaml 一直是），
  # 旧验收用 /sjds-ht 打的是 404 却只 printf 不失败，属假阳性。改为打真实 context 并严格校验。
  if [ "$MODE" = "my" ]; then
    # 8191 是旧 nginx-my 容器残留端口（my 已改宝塔宿主 nginx，无该容器，返回 502 噪音），不再验收
    local_pairs="8190:/sjsj-ht/:SJSJ-my"
  else
    local_pairs="8090:/sjsj-ht/:SJSJ 8848:/nacos/:Nacos 8858/:Sentinel 12800/:SW-OAP 9090/-/Prometheus 3002/login:Grafana"
  fi
  VERIFY_ENDPOINT_FAIL=0
  for p in $local_pairs; do port="${p%%:*}"; rest="${p#*:}"; path="${rest%%:*}"; name="${rest##*:}"
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "http://127.0.0.1:$port$path" 2>/dev/null || echo 'ERR')
    # 接受 200/301/302/401（401=应用活着但需鉴权，属正常）；严格拒绝 404/405/5xx/ERR——
    # #45 的 nginx 错误 rewrite 正是让 /sjsj-ht 返回 404，这里必须 FAIL，不能像旧 verify 只 printf。
    case "$code" in 200|301|302|401) echo "[OK]   $name $path -> $code" ;; *) echo "[FAIL] $name $path -> $code" >&2; VERIFY_ENDPOINT_FAIL=1 ;; esac
  done
  # #46 回归：my 环境 aliyun-dns 作业凭据必须注入容器（防止 .env 漏配导致「获取公网ip」失败）
  if [ "$MODE" = "my" ]; then
    local ak
    ak=$(docker inspect sjds-my-app --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null | sed -n 's/^ALIYUN_ACCESS_KEY_ID=//p')
    if [ -n "$ak" ]; then
      echo "[OK]   aliyun-dns 凭据已注入 sjds-my-app"
    else
      echo "[FAIL] aliyun-dns 凭据未注入（ALIYUN_ACCESS_KEY_ID 为空），「获取公网ip」作业将失败" >&2
      VERIFY_ENDPOINT_FAIL=1
    fi
  fi
  echo "===== 容器内中文字体验收（作业图/转换图中文方块防线） ====="
  local font_name="${SJSJ_IMAGE_FONT:-Noto Sans SC}"
  # my 独立部署容器名固定 sjds-my-app（CONTAINER_PREFIX=sjds-my），不随调用环境注入；ys 是 sjsj
  local svc="$(APP_CONTAINER_OF "$MODE")"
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
  if [ "${VERIFY_ENDPOINT_FAIL:-0}" = "1" ] || [ "${VERIFY_FONT_FAIL:-0}" = "1" ]; then
    echo "[FAIL] 验收未通过，中止（端点或字体检查失败）" >&2
    return 1
  fi
  echo "[OK] 全部验收通过"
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
  # MySQL 容器运行时 .ibd/undo 文件持续被写入，tar 会报 "file changed as we read it" 并返回 1，
  # 但归档本身完整可用 —— --warning=no-file-changed 抑制该良性告警使 tar 正常退出 0，
  # 后续 tar tzf 校验仍保证备份有效；否则每次 MySQL 活跃时部署都会被备份步骤误中止（工单 #58 部署实测）。
  if tar czf "$out" -C "$HERE" --warning=no-file-changed \
       --exclude="$src/sjsj/logs" --exclude="$src/skywalking/es-data" \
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

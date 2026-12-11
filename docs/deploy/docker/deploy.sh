#!/bin/sh
set -e

# 使用说明，用来提示输入参数
usage() {
	echo "Usage: sh deploy.sh [oneclick [ys|cloud|bundled] | copy|zip|build|port|base|app|stop|rmc|del | bbqh 旧版本 新版本]"
	echo "  oneclick 一键幂等部署（ys 默认 / cloud / bundled），仓库根 dist/ 为物料源"
	echo "  zip      打包部署物料为 target/sjsj.zip，供复制到其他内网服务器部署（原 dev.sh 功能）"
	echo "  bbqh     批量切换各仓库 pom 版本号（原 dev.sh 功能）"
	exit 1
}

# 一键幂等部署：合并自原 deploy-oneclick.sh。可重复执行；不删业务数据；不重建未变化容器。
oneclick(){
  MODE="${2:-ys}"
  SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
  cd "$SCRIPT_DIR"
  ROOT=$(cd "$SCRIPT_DIR/../../.." && pwd)
  echo "[deploy] mode=$MODE root=$ROOT"

  # .env 缺失则从模板生成（幂等，不覆盖用户已有配置）
  if [ ! -f .env ]; then
    cp .env.example .env
    echo "[deploy] .env 已由 .env.example 生成，请按需修改后重跑（本次使用默认值）"
  fi

  # 物料目录（幂等 mkdir，不删数据）——含 cloud 体系服务的数据/配置目录
  mkdir -p data/sjsj/sjsj data/nginx/sjds data/nginx/conf data/nginx/logs data/mysql/conf data/mysql/data data/redis/conf \
    data/nacos/logs data/seata/config data/seata/logs \
    data/skywalking/es-data data/kafka/kafka-data \
    data/monitor/prometheus data/monitor/grafana/provisioning data/monitor/grafana/dashboards data/monitor/grafana/data
  # 容器 nginx 配置（bundled 需要；已存在则不覆盖）
  if [ ! -f data/nginx/conf/nginx.conf ] && [ -f nginx/conf/nginx.conf ]; then
    cp nginx/conf/nginx.conf data/nginx/conf/nginx.conf
  fi
  if [ ! -f data/redis/redis.conf ] && [ -f redis/conf/redis.conf ]; then
    cp redis/conf/redis.conf data/redis/redis.conf
  fi
  if [ ! -f data/mysql/conf/my.cnf ] && [ -f mysql/conf/my.cnf ]; then
    cp mysql/conf/my.cnf data/mysql/conf/my.cnf
  fi
  # cloud 体系配置模板（幂等，已存在不覆盖）
  if [ ! -f data/monitor/prometheus/prometheus.yml ] && [ -f monitor/prometheus/prometheus.yml ]; then
    cp -r monitor/prometheus/. data/monitor/prometheus/
  fi
  if [ ! -d data/monitor/grafana/provisioning/datasources ] && [ -d monitor/grafana/provisioning ]; then
    cp -r monitor/grafana/provisioning/. data/monitor/grafana/provisioning/
  fi
  if [ ! -f data/monitor/grafana/dashboards/cloud-overview.json ] && [ -d monitor/grafana/dashboards ]; then
    cp -r monitor/grafana/dashboards/. data/monitor/grafana/dashboards/
  fi
  if [ ! -f data/seata/config/application.yml ] && [ -f seata/config/application.yml ]; then
    cp seata/config/application.yml data/seata/config/application.yml
  fi

  # 前端：dist/web/dist -> nginx 静态
  if [ -d "$ROOT/dist/web/dist" ]; then
    cp -r "$ROOT/dist/web/dist/." data/nginx/sjds/ 2>/dev/null || true
    echo "[deploy] 前端静态已同步到 data/nginx/sjds/"
  else
    echo "[deploy] WARN: $ROOT/dist/web/dist 不存在，跳过前端同步（先执行前端构建+dist 归集）"
  fi
  # 后端配置/产物：dist/app -> data/sjsj/sjsj
  if [ -d "$ROOT/dist/app" ]; then
    cp -r "$ROOT/dist/app/." data/sjsj/sjsj/ 2>/dev/null || true
    echo "[deploy] 后端配置/产物已同步到 data/sjsj/sjsj/"
  fi

  # 按模式选择 profile（对应 docker-compose.yml 顶部注释）
  case "$MODE" in
    ys)      PROFILES="--profile ys-mysql" ;;
    cloud)   PROFILES="--profile cloud" ;;
    bundled) PROFILES="--profile bundled --profile cloud --profile cloud-infra --profile cloud-extra" ;;
    *)       echo "Usage: sh deploy.sh oneclick [ys|cloud|bundled]" >&2; exit 1 ;;
  esac

  echo "[deploy] docker compose $PROFILES up -d --remove-orphans"
  docker compose $PROFILES up -d --remove-orphans

  # 健康检查（ys/bundled 检查 sjsj 8090）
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
}
# 拷贝文件
copy(){
  echo "begin copy nginx "
  mkdir -p ./data/nginx/html/sjsj
  rm -rf ./data/nginx/html/sjsj/*
  mkdir -p ./data/nginx/conf
  cp -r ./nginx/qd/** ./data/nginx/html/sjsj
  cp ./nginx/conf/nginx.conf ./data/nginx/conf/nginx.conf

  echo "begin copy redis "
  mkdir -p ./data/redis
  cp ./redis/conf/redis.conf ./data/redis/redis.conf

  echo "begin copy sjsj "
  mkdir -p ./data/sjsj/sjsj
  rm -rf ./data/sjsj/sjsj/*
  cp -r ./sjsj/hd/* ./data/sjsj/sjsj
  mkdir -p ./data/sjsj/upload/common
  rm -rf ./data/sjsj/upload/common/*
  mkdir -p ./data/upload/common
  cp -r ./sjsj/upload/common/* ./data/upload/common
}

# 全部构建，存在的会重构
build(){
	docker-compose build benma666-mysql benma666-redis benma666-nginx benma666-sjsj
}

# 开启所需端口
port(){
	firewall-cmd --add-port=8091/tcp --permanent
	firewall-cmd --add-port=8090/tcp --permanent
	service firewalld restart
}

# 启动基础环境（必须）
base(){
	docker-compose up -d benma666-mysql benma666-redis
}

# 启动程序模块（必须）
app(){
	docker-compose up -d benma666-nginx benma666-sjsj
}

# 关闭所有环境/模块
stop(){
	docker-compose stop
}

# 删除所有环境/模块
rmc(){
	docker-compose rm
}

# 删除数据，容器之前的数据会被删除
del(){
	# 删除复制的文件。
  echo "begin delete data "
  # 数据世界的脚本
  rm -rf ./data
}

# 打包部署目录为 sjsj.zip，供复制到其他内网服务器部署（合并自原 dev.sh 的 zip）
zip(){
  ROOT=$(cd "$(dirname "$0")/../../.." && pwd)
  OUT="${ROOT}/target/sjsj.zip"
  mkdir -p "${ROOT}/target"
  echo "[deploy] 打包部署物料到 ${OUT}"
  (cd "$(dirname "$0")" && zip -vr "${OUT}" data deploy.sh docker-compose.yml .env.example 部署手册.md sjsj dockerfile mysql nginx redis 2>/dev/null) || {
    echo "[deploy] WARN: zip 命令缺失或打包出错，请确认 zip 已安装" >&2
    exit 1
  }
  echo "[deploy] 完成：${OUT}"
}

# 批量切换各仓库 pom 版本号（合并自原 dev.sh）
bbqh(){
  oldV=$1
  newV=$2
  if [ -z "$oldV" ] || [ -z "$newV" ]; then
    echo "Usage: sh deploy.sh bbqh 旧版本 新版本" >&2
    exit 1
  fi
  wkDir=$(pwd)/../../..
  echo "${oldV} 切换为 ${newV}，根目录：${wkDir}"
  sed -i "s/${oldV}/${newV}/g" deploy.sh ${wkDir}/my-parent/pom.xml ${wkDir}/myutils/pom.xml \
    ${wkDir}/myutils-kettle/pom.xml ${wkDir}/myutils-spring-boot-starter/pom.xml ${wkDir}/sjsj/pom.xml
}

# 根据输入参数，选择执行对应方法，不输入则执行使用说明
case "$1" in
"oneclick")
	oneclick "$@" # $2=ys|cloud|bundled，见 oneclick 内 MODE
;;
"copy")
	copy
;;
"build")
	build
;;
"port")
	port
;;
"base")
	base
;;
"app")
	app
;;
"stop")
	stop
;;
"rmc")
	rmc
;;
"del")
	del
;;
"bbqh")
	bbqh $2 $3
;;
"zip")
	zip
;;
*)
	usage
;;
esac

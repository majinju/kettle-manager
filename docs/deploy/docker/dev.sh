#!/bin/sh

# 复制项目的文件到对应docker路径，便于一键生成镜像。
usage() {
	echo "Usage: sh 执行脚本.sh [copy|zip|del|bbqh]"
	exit 1
}

# 拷贝文件
copy(){
  del
  echo "begin copy db "
  mkdir -p ./mysql/db/oracle
  # 数据世界的脚本
  # 说明：原 sjsj2_dev.sql 在 mysql/ 下并不存在，真实的全量初始化脚本为 oracle/SJSJ2_DEV.sql
  cp ../../knowledge/db/oracle/SJSJ2_DEV.sql ./mysql/db
  # 升级脚本
  cp ../../knowledge/db/mysql/upscript.sql ./mysql/db
  # 删除测试穿透调用，正式环境会出问题
  sed  -i "/INSERT INTO \`sys_znjh_ctdy\`/d"  ./mysql/db/SJSJ2_DEV.sql

  echo "begin copy qd "
  mkdir -p ./nginx/qd
  cp -r ../../../sjsj-vue3-ts/dist/** ./nginx/qd

  echo "begin copy hd "
  mkdir -p ./sjsj/hd
  cp -r ../dist-scripts/** ./sjsj/hd
  cp ../../target/sjsj-0.2.5-SNAPSHOT.jar ./sjsj/hd/sjsj.jar
  cp ../../src/main/resources/application.yaml ./sjsj/hd/application.yaml
  cp ./sjsj/conf/* ./sjsj/hd
  mkdir -p ./sjsj/upload/common
  cp -r ../../../../benma666/upload/common/** ./sjsj/upload/common
}

# 打包部署文件
zip(){
  command zip -vr ../../target/sjsj.zip ./mysql ./nginx ./redis ./sjsj deploy.sh docker-compose.yml 部署手册.md
}

# 删除基础信息，升级一般需要全量替换的文件
del(){
	# 删除复制的文件。
  echo "begin delete db "
  # 数据世界的脚本
  rm -rf ./mysql/db

  echo "begin delete qd "
  rm -rf ./nginx/qd

  echo "begin delete hd "
  rm -rf ./sjsj/hd
  rm -rf ./sjsj/upload
}
# 版本切换
bbqh(){
  oldV=$1
  newV=$2
  wkDir=`pwd`/../../..
  echo "${oldV}切换为${newV}，根目录：${wkDir}"
  sed -i "s/${oldV}/${newV}/g" dev.sh ${wkDir}/my-parent/pom.xml ${wkDir}/myutils/pom.xml \
    ${wkDir}/myutils-kettle/pom.xml ${wkDir}/myutils-spring-boot-starter/pom.xml ${wkDir}/sjsj/pom.xml #\
    #${wkDir}/pentaho-kettle/core/pom.xml ${wkDir}/pentaho-kettle/engine/pom.xml ${wkDir}/pentaho-kettle/ui/pom.xml
}


# 根据输入参数，选择执行对应方法，不输入则执行使用说明
case "$1" in
"copy")
	copy
;;
"zip")
	zip
;;
"del")
	del
;;
"bbqh")
	bbqh $2 $3
;;
*)
	usage
;;
esac

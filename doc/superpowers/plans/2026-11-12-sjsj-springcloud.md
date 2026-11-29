# sjsj Spring Cloud 化改造实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把 sjsj 生态落地到 192.168.1.25：nacos/sentinel 容器化，sjsj-admin 容器化，sjsj 支持 cloud profile（nacos 注册/配置 + sentinel + Feign），并新建独立网关项目 sjsj-gateway 转发 `lb://sjsj`。

**Architecture:** 共享 Docker 网络 `sjsj-cloud-net` 承载 nacos、sentinel、gateway、sjsj(cloud 实例)、admin；nacos 用 25 上 MySQL 持久化；sjsj 的云组件依赖进 pom 但默认 disabled，只有 `cloud` profile 才注册/接配置中心/接 sentinel；网关是独立 Spring Boot WebFlux 项目，不引入 myutils。

**Tech Stack:** Spring Boot 2.7.12、Spring Cloud 2021.0.8、Spring Cloud Alibaba 2021.0.5.0、Nacos 2.2.3、Sentinel Dashboard 1.8.6、Docker 24 + compose v2、JDK21（sjsj/gateway）、JDK8（admin）。

**设计文档:** `doc/superpowers/specs/2026-11-12-sjsj-springcloud-design.md`

---

## 前置事实（执行时直接用）

- 服务器 `ssh root@192.168.1.25` 免密；远端命令用单引号包裹，避免 PowerShell 解析 `$`。
- 25 上 MySQL：容器 `mysql`，端口 3306，root/ma1990。
- 已占用端口：80/443/8080/8090/8091/8190/8191/3306/3416/6379/8888/1880/3000/11800/12800。
- SkyWalking：`/opt/skywalking`（compose + es-data + agent），UI 8080，OAP 11800/12800。
- 本地 JDK：`D:\devtool\jdk21_win64`、`D:\devtool\jdk8_win64`；Maven：`D:\devtool\apache-maven-3.8.6\bin\mvn.cmd`；本地仓库 `F:/repository`。
- 构建类命令必须 `dangerouslyDisableSandbox: true`（写 F:/repository 与工作空间外路径）。
- 现有 sjsj 部署在 `/data/sjds-ys`（容器 benma666-sjsj，宿主 8090），本计划不改动它。
- 文中 `<nacos密码>` 指 Task 3 里修改后的 nacos 控制台密码；未修改时为 `nacos`。部署环境变量与本地启动参数都用它。

---

## Phase A：服务器目录与基础设施

### Task 1: 统一 /data 目录并迁移 SkyWalking

**Files:**
- 服务器：`/opt/skywalking` → `/data/skywalking`

- [ ] **Step 1: 记录迁移前状态**

Run: `ssh root@192.168.1.25 'du -sh /opt/skywalking; docker ps --filter name=skywalking --format "{{.Names}}"'`
Expected: 输出目录大小与 skywalking-es/skywalking-oap/skywalking-ui 三个容器。

- [ ] **Step 2: 停止 SkyWalking**

Run: `ssh root@192.168.1.25 'cd /opt/skywalking && docker compose down'`
Expected: 三个容器 Removed。

- [ ] **Step 3: 迁移目录**

Run: `ssh root@192.168.1.25 'mv /opt/skywalking /data/skywalking && ls -l /data/skywalking'`
Expected: 列出 `docker-compose.yml`、`es-data`、`skywalking-agent`。

- [ ] **Step 4: 启动并验证数据保留**

Run: `ssh root@192.168.1.25 'cd /data/skywalking && docker compose up -d'`
再验证：
- `ssh root@192.168.1.25 'docker ps --filter name=skywalking --format "{{.Names}} {{.Status}}"'` → 三个 Up
- `ssh root@192.168.1.25 'curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:8080'` → 200
- `ssh root@192.168.1.25 'curl -s http://127.0.0.1:9200/_cat/indices | grep sw_'` → 有 sw_ 索引

### Task 2: 共享网络 + nacos 数据库

- [ ] **Step 1: 创建共享网络**

Run: `ssh root@192.168.1.25 'docker network inspect sjsj-cloud-net >/dev/null 2>&1 || docker network create sjsj-cloud-net; docker network ls | grep sjsj-cloud-net'`
Expected: `sjsj-cloud-net bridge local`

- [ ] **Step 2: 准备 nacos schema**

Run: `ssh root@192.168.1.25 'mkdir -p /data/sjsj-cloud/nacos && docker run --rm --entrypoint cat nacos/nacos-server:v2.2.3 /home/nacos/conf/mysql-schema.sql > /data/sjsj-cloud/nacos/mysql-schema.sql && wc -l /data/sjsj-cloud/nacos/mysql-schema.sql'`
Expected: 行数 > 50（说明拿到了建表脚本）。

- [ ] **Step 3: 建库并导入**

Run: `ssh root@192.168.1.25 'docker exec -i mysql sh -c "mysql -uroot -pma1990 -e \"create database if not exists nacos_config default charset utf8mb4;\"" && docker exec -i mysql sh -c "mysql -uroot -pma1990 nacos_config" < /data/sjsj-cloud/nacos/mysql-schema.sql && docker exec mysql sh -c "mysql -uroot -pma1990 -N -e \"select count(*) from information_schema.tables where table_schema=\\\"nacos_config\\\";\""'`
Expected: 输出表数量（nacos 2.2.3 约 12 张）。

### Task 3: nacos + sentinel compose

**Files:**
- Create: `doc/docker/cloud/docker-compose.yml`（本仓库）
- 服务器：`/data/sjsj-cloud/docker-compose.yml`

- [ ] **Step 1: 写本地 compose 文件**

内容（完整）：

```yaml
name: sjsj-cloud
services:
  nacos:
    image: nacos/nacos-server:v2.2.3
    container_name: nacos
    restart: unless-stopped
    environment:
      - MODE=standalone
      - SPRING_DATASOURCE_PLATFORM=mysql
      - MYSQL_SERVICE_HOST=192.168.1.25
      - MYSQL_SERVICE_PORT=3306
      - MYSQL_SERVICE_DB_NAME=nacos_config
      - MYSQL_SERVICE_USER=root
      - MYSQL_SERVICE_PASSWORD=ma1990
      - MYSQL_SERVICE_DB_PARAM=characterEncoding=utf8&connectTimeout=1000&socketTimeout=3000&autoReconnect=true&useUnicode=true&useSSL=false&serverTimezone=Asia/Shanghai&allowPublicKeyRetrieval=true
      - JVM_XMS=512m
      - JVM_XMX=512m
      - NACOS_AUTH_ENABLE=true
      - NACOS_AUTH_TOKEN=SecretKey012345678901234567890123456789012345678901234567890123456789
      - NACOS_AUTH_IDENTITY_KEY=serverIdentity
      - NACOS_AUTH_IDENTITY_VALUE=security
      - TZ=Asia/Shanghai
    ports:
      - "8848:8848"
      - "9848:9848"
      - "9849:9849"
    volumes:
      - ./nacos/logs:/home/nacos/logs
      - /etc/localtime:/etc/localtime:ro
    networks:
      - sjsj-cloud-net

  sentinel:
    image: bladex/sentinel-dashboard:1.8.6
    container_name: sentinel
    restart: unless-stopped
    environment:
      - TZ=Asia/Shanghai
      - JAVA_OPTS=-Xms256m -Xmx256m -Dserver.port=8858 -Dcsp.sentinel.dashboard.server=localhost:8858 -Dproject.name=sentinel-dashboard -Dcsp.sentinel.api.port=8719
    ports:
      - "8858:8858"
      - "8719:8719"
    networks:
      - sjsj-cloud-net

networks:
  sjsj-cloud-net:
    external: true
```

- [ ] **Step 2: 同步到服务器并启动**

Run:
```
scp F:\workspace\sjsj\doc\docker\cloud\docker-compose.yml root@192.168.1.25:/data/sjsj-cloud/docker-compose.yml
ssh root@192.168.1.25 'cd /data/sjsj-cloud && docker compose up -d'
```
Expected: nacos、sentinel 镜像拉取成功后容器 Up。

- [ ] **Step 3: 验证 nacos**

Run: `ssh root@192.168.1.25 'curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8848/nacos/; docker exec mysql sh -c "mysql -uroot -pma1990 -N -e \"select count(*) from nacos_config.config_info;\""'`
Expected: HTTP 200（控制台页面）；config_info 可查询（0 或若干行）。
浏览器访问 `http://192.168.1.25:8848/nacos`，用 nacos/nacos 登录成功后改密码为强密码并记录。

- [ ] **Step 4: 验证 sentinel**

Run: `ssh root@192.168.1.25 'curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8858/; docker logs --tail 20 sentinel 2>&1 | tail -5'`
Expected: HTTP 200；日志无异常。浏览器 `http://192.168.1.25:8858` 用 sentinel/sentinel 登录。

- [ ] **Step 5: 验证 nacos 持久化**

Run:
```
ssh root@192.168.1.25 'cd /data/sjsj-cloud && docker compose restart nacos && sleep 30 && curl -s -X POST "http://127.0.0.1:8848/nacos/v1/auth/login" -d "username=nacos&password=<改后的密码>"'
```
Expected: 返回包含 accessToken 的 JSON；说明 MySQL 存储生效（容器重启后账号数据仍在）。

### Task 4: sjsj-admin Docker 化

**Files:**
- Create: `F:\workspace\sjsj-admin\Dockerfile`
- Create: `F:\workspace\sjsj-admin\docker-compose.yml`
- 服务器：`/data/sjsj-admin/{Dockerfile, sjsj-admin.jar, docker-compose.yml}`

- [ ] **Step 1: 写 Dockerfile**

```dockerfile
FROM eclipse-temurin:8-jre
LABEL maintainer="jingma"
ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8
WORKDIR /app
COPY sjsj-admin.jar app.jar
EXPOSE 8091
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
```

- [ ] **Step 2: 写 compose**

```yaml
name: sjsj-admin
services:
  sjsj-admin:
    container_name: sjsj-admin
    image: sjsj-admin:0.2.6
    build:
      context: .
      dockerfile: Dockerfile
    ports:
      - "8092:8091"
    restart: unless-stopped
    environment:
      - TZ=Asia/Shanghai
    networks:
      - sjsj-cloud-net

networks:
  sjsj-cloud-net:
    external: true
```

- [ ] **Step 3: 构建 jar（JDK8）**

Run（PowerShell，cwd `F:\workspace\sjsj-admin`，需 dangerouslyDisableSandbox）：
```
$env:JAVA_HOME='D:\devtool\jdk8_win64'; & 'D:\devtool\apache-maven-3.8.6\bin\mvn.cmd' clean package "-Dmaven.test.skip=true"
```
Expected: `BUILD SUCCESS`，生成 `target\sjsj-admin-0.2.6-SNAPSHOT.jar`。

- [ ] **Step 4: 同步并部署**

Run:
```
ssh root@192.168.1.25 'mkdir -p /data/sjsj-admin'
scp F:\workspace\sjsj-admin\Dockerfile F:\workspace\sjsj-admin\docker-compose.yml root@192.168.1.25:/data/sjsj-admin/
scp F:\workspace\sjsj-admin\target\sjsj-admin-0.2.6-SNAPSHOT.jar root@192.168.1.25:/data/sjsj-admin/sjsj-admin.jar
ssh root@192.168.1.25 'cd /data/sjsj-admin && docker compose up -d --build'
```
Expected: 镜像构建成功，容器 Up。

- [ ] **Step 5: 验证**

Run: `ssh root@192.168.1.25 'curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8092/; docker logs --tail 10 sjsj-admin'`
Expected: HTTP 302（跳登录页）；日志显示 `Started SjsjAdminApplication`。
浏览器 `http://192.168.1.25:8092` 用 admin/admin123 登录成功。

---

## Phase B：sjsj 云化改造（master 分支）

### Task 5: 父工程版本升级

**Files:**
- Modify: `F:\workspace\my-parent\pom.xml:27-28`

- [ ] **Step 1: 修改版本属性**

```xml
<spring-cloud.version>2021.0.8</spring-cloud.version>
<spring-cloud-alibaba.version>2021.0.5.0</spring-cloud-alibaba.version>
```

- [ ] **Step 2: 安装父工程**

Run（dangerouslyDisableSandbox）：
```
$env:JAVA_HOME='D:\devtool\jdk21_win64'; & 'D:\devtool\apache-maven-3.8.6\bin\mvn.cmd' -f F:\workspace\my-parent\pom.xml install "-Dmaven.test.skip=true"
```
Expected: `BUILD SUCCESS`；若 2021.0.8 / 2021.0.5.0 拉取失败，改用父工程原有 2021.0.5 / 2021.0.4.0 并记录版本差异。

### Task 6: sjsj 增加 cloud 依赖

**Files:**
- Modify: `f:\workspace\sjsj\pom.xml`（`</dependencies>` 前追加）

- [ ] **Step 1: 追加依赖**

```xml
		<!-- SpringCloud Alibaba Nacos 注册发现 -->
		<dependency>
			<groupId>com.alibaba.cloud</groupId>
			<artifactId>spring-cloud-starter-alibaba-nacos-discovery</artifactId>
		</dependency>
		<!-- SpringCloud Alibaba Nacos 配置中心 -->
		<dependency>
			<groupId>com.alibaba.cloud</groupId>
			<artifactId>spring-cloud-starter-alibaba-nacos-config</artifactId>
		</dependency>
		<!-- SpringCloud Alibaba Sentinel -->
		<dependency>
			<groupId>com.alibaba.cloud</groupId>
			<artifactId>spring-cloud-starter-alibaba-sentinel</artifactId>
		</dependency>
		<!-- OpenFeign -->
		<dependency>
			<groupId>org.springframework.cloud</groupId>
			<artifactId>spring-cloud-starter-openfeign</artifactId>
		</dependency>
		<!-- Feign 负载均衡 -->
		<dependency>
			<groupId>org.springframework.cloud</groupId>
			<artifactId>spring-cloud-starter-loadbalancer</artifactId>
		</dependency>
```

- [ ] **Step 2: 编译验证**

Run（dangerouslyDisableSandbox）：
```
$env:JAVA_HOME='D:\devtool\jdk21_win64'; & 'D:\devtool\apache-maven-3.8.6\bin\mvn.cmd' -f F:\workspace\sjsj\pom.xml clean install "-Dmaven.test.skip=true" "-Djavadoc.skip=true"
```
Expected: `BUILD SUCCESS`。

### Task 7: 默认关闭 + cloud profile 配置

**Files:**
- Modify: `f:\workspace\sjsj\src\main\resources\application.yaml`
- Create: `f:\workspace\sjsj\src\main\resources\application-cloud.yaml`

- [ ] **Step 1: application.yaml 增加默认关闭配置**

在 `spring:` 下（`profiles:` 之前）追加：

```yaml
  cloud:
    nacos:
      discovery:
        enabled: false
      config:
        enabled: false
    sentinel:
      enabled: false
```

- [ ] **Step 2: 新建 application-cloud.yaml**

```yaml
spring:
  config:
    import: optional:nacos:sjsj-cloud.yaml
  cloud:
    nacos:
      discovery:
        enabled: true
        server-addr: ${NACOS_ADDR:192.168.1.25:8848}
        username: ${NACOS_USERNAME:nacos}
        password: ${NACOS_PASSWORD:nacos}
        service: sjsj
        group: DEFAULT_GROUP
      config:
        enabled: true
        server-addr: ${NACOS_ADDR:192.168.1.25:8848}
        username: ${NACOS_USERNAME:nacos}
        password: ${NACOS_PASSWORD:nacos}
        file-extension: yaml
        group: DEFAULT_GROUP
    sentinel:
      enabled: true
      eager: true
      transport:
        dashboard: ${SENTINEL_DASHBOARD:192.168.1.25:8858}
        port: 18719
  boot:
    admin:
      client:
        enabled: true
        url: ${SBA_URL:http://192.168.1.25:8092}
        instance:
          service-base-url: ${SBA_INSTANCE_URL:http://127.0.0.1:${server.port}}
```

- [ ] **Step 3: 独立模式启动验证（不连 nacos）**

Run（cwd `f:\workspace\sjsj`，dangerouslyDisableSandbox）：
```
$env:JAVA_HOME='D:\devtool\jdk21_win64'; & 'D:\devtool\apache-maven-3.8.6\bin\mvn.cmd' clean package "-Dmaven.test.skip=true"
$env:JAVA_HOME='D:\devtool\jdk21_win64'; java -cp "target/classes;target/ext-lib/*" cn.trimdata.sjsj.SjsjApplication --server.port=18090
```
Expected: 启动日志**不出现** nacos 注册/配置相关连接；`curl -s -o /dev/null -w "%{http_code}" http://127.0.0.1:18090/sjsj-ht/default` 返回 200 或 302。
注意：这里用 `package` 而不是 `install`，因为 `install` 的 antrun 会把 `target/ext-lib` 移到 `doc/dist/lib`，导致本地 -cp 启动找不到依赖。

### Task 8: Feign 示例（cloud profile）

**Files:**
- Create: `f:\workspace\sjsj\src\main\java\cn\benma666\sjsj\cloud\CloudFeignConfig.java`
- Create: `f:\workspace\sjsj\src\main\java\cn\benma666\sjsj\cloud\GatewayFeignClient.java`
- Create: `f:\workspace\sjsj\src\main\java\cn\benma666\sjsj\cloud\FeignDemoController.java`

- [ ] **Step 1: CloudFeignConfig**

```java
package cn.trimdata.sjsj.cloud;

import org.springframework.cloud.openfeign.EnableFeignClients;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;

/**
 * 仅 cloud profile 启用 Feign 客户端扫描，独立运行模式不加载。
 */
@Configuration
@Profile("cloud")
@EnableFeignClients(basePackages = "cn.trimdata.sjsj.cloud")
public class CloudFeignConfig {
}
```

- [ ] **Step 2: GatewayFeignClient**

```java
package cn.trimdata.sjsj.cloud;

import org.springframework.cloud.openfeign.FeignClient;
import org.springframework.web.bind.annotation.GetMapping;

@FeignClient(name = "sjsj-gateway", path = "/gw")
public interface GatewayFeignClient {

    @GetMapping("/ping")
    String ping();
}
```

- [ ] **Step 3: FeignDemoController**

```java
package cn.trimdata.sjsj.cloud;

import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.annotation.Resource;

@RestController
@RequestMapping("/custom/feign")
@Profile("cloud")
public class FeignDemoController {

    @Resource
    private GatewayFeignClient gatewayFeignClient;

    @GetMapping("/ping")
    public String ping() {
        return gatewayFeignClient.ping();
    }
}
```

- [ ] **Step 4: 编译验证**

Run: 同 Task 6 Step 2。
Expected: `BUILD SUCCESS`。

### Task 9: cloud 模式本地验证

- [ ] **Step 1: 启动 cloud profile**

Run（cwd `f:\workspace\sjsj`，dangerouslyDisableSandbox）：
```
$env:JAVA_HOME='D:\devtool\jdk21_win64'; java -cp "target/classes;target/ext-lib/*" cn.trimdata.sjsj.SjsjApplication --server.port=18090 --spring.profiles.active=mysql,cloud
```
Expected: 日志出现 `nacos registry, ... register finished`；启动成功。

- [ ] **Step 2: 验证注册**

Run:
```
ssh root@192.168.1.25 'TOKEN=$(curl -s -X POST "http://127.0.0.1:8848/nacos/v1/auth/login" -d "username=nacos&password=<密码>" | sed "s/.*accessToken\":\"\([^\"]*\)\".*/\1/"); curl -s "http://127.0.0.1:8848/nacos/v1/ns/service/list?pageNo=1&pageSize=20&accessToken=$TOKEN"'
```
Expected: 返回 JSON 中包含 `sjsj`。

- [ ] **Step 3: 验证 sentinel 应用可见**

浏览器打开 `http://192.168.1.25:8858`，左侧应用列表出现 `sjsj`。
说明：sentinel 客户端与 dashboard 通信端口 18719，本机直连场景无需额外配置。

- [ ] **Step 4: 验证 nacos 配置覆盖**

在 nacos 控制台新建配置：Data ID `sjsj-cloud.yaml`，Group `DEFAULT_GROUP`，格式 YAML，内容：
```yaml
benma666:
  debug: false
test:
  nacos:
    override: hello-from-nacos
```
重启 sjsj（同 Step 1），验证：
`curl -s -u jingma:jingma "http://127.0.0.1:18090/sjsj-ht/actuator/env/test.nacos.override"`
Expected: 返回 `hello-from-nacos`，且 `benma666.debug` 为 false。
若 `spring.config.import` 未生效（env 中查不到），回退方案：把 `spring.config.import` 移到 `application.yaml` 并加 `spring.cloud.nacos.config.enabled: ${NACOS_CONFIG_ENABLED:false}`，cloud profile 中置 true，然后重复本步验证。

### Task 10: sjsj 镜像部署到 25（cloud 实例）

**Files:**
- 服务器：`/data/sjsj/{Dockerfile, docker-compose.yml, skywalking-agent/, sjsj/}`

- [ ] **Step 1: 构建产物**

Run（cwd `f:\workspace\sjsj`，dangerouslyDisableSandbox）：
```
$env:JAVA_HOME='D:\devtool\jdk21_win64'; & 'D:\devtool\apache-maven-3.8.6\bin\mvn.cmd' clean install "-Dmaven.test.skip=true" "-Djavadoc.skip=true"
Get-ChildItem target\sjsj-*.jar; Get-ChildItem doc\dist\lib | Measure-Object | Select-Object Count
```
Expected: 存在 `target\sjsj-0.3.0-SNAPSHOT.jar`；`doc\dist\lib` 有依赖 jar。

- [ ] **Step 2: 调整 dockerfile 的配置加载方式**

`doc/docker/sjsj/dockerfile` 原文用 `--spring.config.location=application.yaml`，只认单个文件，`application-cloud.yaml` 不会被加载。改为目录附加位置（完整文件）：

```dockerfile
# 基础镜像（项目基于 JDK21 编译，需使用 21 运行时）
FROM eclipse-temurin:21-jre
LABEL maintainer="jingma"

ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8

VOLUME /benma666
WORKDIR /benma666/sjsj

# SkyWalking Java Agent（无侵入接入，随镜像分发）
COPY skywalking-agent /opt/skywalking-agent
ENV SW_AGENT_NAME=sjsj \
    SW_AGENT_COLLECTOR_BACKEND_SERVICES=192.168.1.25:11800

ENTRYPOINT ["java", "-javaagent:/opt/skywalking-agent/skywalking-agent.jar", "-cp", "sjsj.jar:lib/*", "cn.trimdata.sjsj.SjsjApplication", "--spring.config.additional-location=./"]
```

- [ ] **Step 3: 组装部署目录并上传**

Run:
```
ssh root@192.168.1.25 'mkdir -p /data/sjsj/sjsj'
scp F:\workspace\sjsj\doc\docker\sjsj\dockerfile root@192.168.1.25:/data/sjsj/Dockerfile
scp -r F:\workspace\sjsj\doc\docker\sjsj\skywalking-agent root@192.168.1.25:/data/sjsj/
scp F:\workspace\sjsj\target\sjsj-0.3.0-SNAPSHOT.jar root@192.168.1.25:/data/sjsj/sjsj/sjsj.jar
scp -r F:\workspace\sjsj\doc\dist\lib root@192.168.1.25:/data/sjsj/sjsj/
scp F:\workspace\sjsj\src\main\resources\application*.yaml root@192.168.1.25:/data/sjsj/sjsj/
```
Expected: 上传完成。

- [ ] **Step 4: 写部署 compose**

`/data/sjsj/docker-compose.yml`：
```yaml
name: sjsj-cloud-app
services:
  sjsj-cloud:
    container_name: sjsj-cloud
    image: benma666-sjsj:cloud
    build:
      context: .
      dockerfile: Dockerfile
    ports:
      - "8193:8090"
    restart: unless-stopped
    environment:
      - TZ=Asia/Shanghai
      - SPRING_PROFILES_ACTIVE=mysql,cloud
      - NACOS_ADDR=192.168.1.25:8848
      - NACOS_USERNAME=nacos
      - NACOS_PASSWORD=<nacos密码>
      - SENTINEL_DASHBOARD=192.168.1.25:8858
      - SBA_URL=http://sjsj-admin:8091
      - SBA_INSTANCE_URL=http://sjsj-cloud:8090
      - SW_AGENT_NAME=sjsj-cloud
      - SW_AGENT_COLLECTOR_BACKEND_SERVICES=192.168.1.25:11800
    volumes:
      - /etc/localtime:/etc/localtime:ro
      - ./sjsj:/benma666/sjsj
    networks:
      - sjsj-cloud-net

networks:
  sjsj-cloud-net:
    external: true
```
写到本地 `f:\workspace\sjsj\doc\docker\sjsj\docker-compose-cloud.yml` 后 scp 到 `/data/sjsj/docker-compose.yml`。

- [ ] **Step 5: 启动并验证**

Run: `ssh root@192.168.1.25 'cd /data/sjsj && docker compose up -d --build && sleep 40 && curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:8193/sjsj-ht/default'`
Expected: 200/302；`docker logs --tail 30 sjsj-cloud` 显示 Started、nacos 注册成功。

- [ ] **Step 6: 验证 admin 纳管**

浏览器 `http://192.168.1.25:8092` 应用列表出现 `sjsj-cloud` 实例，状态 UP。

---

## Phase C：独立网关项目 sjsj-gateway

### Task 11: 工程骨架

**Files:**
- Create: `F:\workspace\sjsj-gateway\pom.xml`
- Create: `F:\workspace\sjsj-gateway\src\main\java\cn\benma666\gateway\SjsjGatewayApplication.java`
- Create: `F:\workspace\sjsj-gateway\src\main\resources\application.yaml`
- Create: `F:\workspace\sjsj-gateway\src\main\java\cn\benma666\gateway\PingController.java`

- [ ] **Step 1: pom.xml**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 https://maven.apache.org/xsd/maven-4.0.0.xsd">
    <modelVersion>4.0.0</modelVersion>
    <parent>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-parent</artifactId>
        <version>2.7.12</version>
        <relativePath/>
    </parent>
    <groupId>cn.trimdata</groupId>
    <artifactId>sjsj-gateway</artifactId>
    <version>0.1.0-SNAPSHOT</version>
    <name>sjsj-gateway</name>
    <description>数据世界网关</description>
    <properties>
        <java.version>21</java.version>
        <spring-cloud.version>2021.0.8</spring-cloud.version>
        <spring-cloud-alibaba.version>2021.0.5.0</spring-cloud-alibaba.version>
    </properties>
    <dependencyManagement>
        <dependencies>
            <dependency>
                <groupId>org.springframework.cloud</groupId>
                <artifactId>spring-cloud-dependencies</artifactId>
                <version>${spring-cloud.version}</version>
                <type>pom</type>
                <scope>import</scope>
            </dependency>
            <dependency>
                <groupId>com.alibaba.cloud</groupId>
                <artifactId>spring-cloud-alibaba-dependencies</artifactId>
                <version>${spring-cloud-alibaba.version}</version>
                <type>pom</type>
                <scope>import</scope>
            </dependency>
        </dependencies>
    </dependencyManagement>
    <dependencies>
        <dependency>
            <groupId>org.springframework.cloud</groupId>
            <artifactId>spring-cloud-starter-gateway</artifactId>
        </dependency>
        <dependency>
            <groupId>com.alibaba.cloud</groupId>
            <artifactId>spring-cloud-starter-alibaba-nacos-discovery</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.cloud</groupId>
            <artifactId>spring-cloud-starter-loadbalancer</artifactId>
        </dependency>
        <dependency>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-starter-actuator</artifactId>
        </dependency>
    </dependencies>
    <build>
        <plugins>
            <plugin>
                <groupId>org.springframework.boot</groupId>
                <artifactId>spring-boot-maven-plugin</artifactId>
            </plugin>
        </plugins>
    </build>
</project>
```

- [ ] **Step 2: 启动类**

```java
package cn.trimdata.gateway;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.cloud.client.discovery.EnableDiscoveryClient;

@SpringBootApplication
@EnableDiscoveryClient
public class SjsjGatewayApplication {

    public static void main(String[] args) {
        SpringApplication.run(SjsjGatewayApplication.class, args);
    }
}
```

- [ ] **Step 3: application.yaml**

```yaml
server:
  port: ${SERVER_PORT:9000}

spring:
  application:
    name: sjsj-gateway
  cloud:
    nacos:
      discovery:
        server-addr: ${NACOS_ADDR:192.168.1.25:8848}
        username: ${NACOS_USERNAME:nacos}
        password: ${NACOS_PASSWORD:nacos}
    gateway:
      routes:
        - id: sjsj
          uri: lb://sjsj
          predicates:
            - Path=/sjsj-ht/**

management:
  endpoints:
    web:
      exposure:
        include: health,info,gateway
  endpoint:
    health:
      show-details: always
```

- [ ] **Step 4: PingController**

```java
package cn.trimdata.gateway;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.HashMap;
import java.util.Map;

@RestController
@RequestMapping("/gw")
public class PingController {

    @Value("${spring.application.name}")
    private String appName;

    @GetMapping("/ping")
    public Map<String, Object> ping() {
        Map<String, Object> result = new HashMap<>();
        result.put("app", appName);
        result.put("time", System.currentTimeMillis());
        return result;
    }
}
```

- [ ] **Step 5: 编译**

Run（dangerouslyDisableSandbox）：
```
$env:JAVA_HOME='D:\devtool\jdk21_win64'; & 'D:\devtool\apache-maven-3.8.6\bin\mvn.cmd' -f F:\workspace\sjsj-gateway\pom.xml clean package "-Dmaven.test.skip=true"
```
Expected: `BUILD SUCCESS`，生成 `target\sjsj-gateway-0.1.0-SNAPSHOT.jar`。

### Task 12: 本地验证网关（9000）

- [ ] **Step 1: 启动**

Run: `java -jar F:\workspace\sjsj-gateway\target\sjsj-gateway-0.1.0-SNAPSHOT.jar --NACOS_PASSWORD=<密码>`
Expected: 日志注册到 nacos 成功，端口 9000 启动。

- [ ] **Step 2: 验证 ping 与路由**

Run:
```
curl -s http://127.0.0.1:9000/gw/ping
curl -s -o /dev/null -w "%{http_code}\n" http://127.0.0.1:9000/sjsj-ht/default
```
Expected: ping 返回 `{"app":"sjsj-gateway",...}`；转发请求返回 200/302（说明拿到了 `lb://sjsj` 实例）。此时 sjsj 需以 cloud profile 在 18090 运行。

### Task 13: 网关 Docker 化部署（9000）

**Files:**
- Create: `F:\workspace\sjsj-gateway\Dockerfile`
- Create: `F:\workspace\sjsj-gateway\docker-compose.yml`
- 服务器：`/data/sjsj-gateway/{Dockerfile, sjsj-gateway.jar, docker-compose.yml}`

- [ ] **Step 1: Dockerfile**

```dockerfile
FROM eclipse-temurin:21-jre
LABEL maintainer="jingma"
ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8
WORKDIR /app
COPY sjsj-gateway.jar app.jar
EXPOSE 9000
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
```

- [ ] **Step 2: compose**

```yaml
name: sjsj-gateway
services:
  sjsj-gateway:
    container_name: sjsj-gateway
    image: sjsj-gateway:0.1.0
    build:
      context: .
      dockerfile: Dockerfile
    ports:
      - "9000:9000"
    restart: unless-stopped
    environment:
      - TZ=Asia/Shanghai
      - NACOS_ADDR=192.168.1.25:8848
      - NACOS_USERNAME=nacos
      - NACOS_PASSWORD=<nacos密码>
    networks:
      - sjsj-cloud-net

networks:
  sjsj-cloud-net:
    external: true
```

- [ ] **Step 3: 上传并启动**

Run:
```
ssh root@192.168.1.25 'mkdir -p /data/sjsj-gateway'
scp F:\workspace\sjsj-gateway\Dockerfile F:\workspace\sjsj-gateway\docker-compose.yml root@192.168.1.25:/data/sjsj-gateway/
scp F:\workspace\sjsj-gateway\target\sjsj-gateway-0.1.0-SNAPSHOT.jar root@192.168.1.25:/data/sjsj-gateway/sjsj-gateway.jar
ssh root@192.168.1.25 'cd /data/sjsj-gateway && docker compose up -d --build'
```
Expected: 容器 Up。

- [ ] **Step 4: 验证**

Run:
```
ssh root@192.168.1.25 'curl -s http://127.0.0.1:9000/gw/ping; curl -s -o /dev/null -w "\n%{http_code}\n" http://127.0.0.1:9000/sjsj-ht/default'
```
Expected: ping JSON 正常；`/sjsj-ht/default` 返回 200/302。

### Task 14: 端到端验收

- [ ] **Step 1: 网关 → sjsj**

Run: `curl -s -o /dev/null -w "%{http_code}" http://192.168.1.25:9000/sjsj-ht/default`
Expected: 200/302。

- [ ] **Step 2: Feign → gateway**

Run: `curl -s -u jingma:jingma http://192.168.1.25:8193/sjsj-ht/custom/feign/ping`
Expected: 返回 gateway 的 ping JSON（含 `sjsj-gateway` 与时间戳）。
若返回 401/403，说明 `/custom/**` 需要授权：改用已登录会话 Cookie 或临时放开该路径，并在验证后复原。

- [ ] **Step 3: nacos 配置覆盖在容器环境生效**

修改 nacos `sjsj-cloud.yaml` 中 `test.nacos.override` 的值，重启 sjsj-cloud 容器后：
`curl -s -u jingma:jingma http://192.168.1.25:8193/sjsj-ht/actuator/env/test.nacos.override`
Expected: 返回新值。

- [ ] **Step 4: sentinel 与 skywalking 复核**

- sentinel 控制台应用列表包含 `sjsj`、`sjsj-gateway`。
- skywalking UI（8080）能看到 `sjsj-cloud` 与 `sjsj-gateway` 服务名。

---

## Phase D：收尾

### Task 15: 文档与提交

**Files:**
- Modify: `f:\workspace\sjsj\doc\docker\部署手册.md`

- [ ] **Step 1: 补充部署说明**

记录：目录规划（/data/*）、端口、nacos 账号与配置初始化方式、sjsj 独立/cloud 两种启动方式、网关地址、回滚方式（compose down + 旧目录恢复）。

- [ ] **Step 2: 提交（需用户确认后执行）**

涉及仓库：sjsj（doc/docker/cloud、cloud profile、Feign 示例）、sjsj-admin（Dockerfile/compose）、sjsj-gateway（新项目，必要时 `git init`）。
未经用户确认不执行 commit。

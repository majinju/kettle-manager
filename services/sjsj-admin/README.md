# sjsj-admin（数据世界监控中心）

Spring Boot Admin Server，作为 sjsj 微服务体系的应用监控与管理控制台。

## 1. 背景

单体时代看一个应用的运行状态，登录服务器看日志、`jps`、`top` 就够了。拆成微服务后，实例数量增多且会动态扩缩容，需要集中查看每个实例的健康状况、JVM 指标、日志级别、线程栈。

Spring Boot Admin 把各服务 `actuator` 端点聚合为一个 Web 控制台，解决"实例多、排查要一台台登"的问题。

## 2. 作用

- 应用墙：所有接入实例的在线状态、健康状态、版本
- 实例详情：健康明细（DB/Redis/磁盘）、JVM 内存与线程、HTTP 映射、环境变量、配置项
- 在线运维：动态调整日志级别、查看/下载线程栈与堆快照（受端点暴露控制）
- 事件通知：实例上线/下线/状态变化（可扩展邮件、钉钉）

**不负责**指标存储与趋势告警——那部分由 Prometheus + Grafana 承担，详见 `../sjsj/doc/cloud/07-prometheus-grafana.md`。

## 3. 技术栈

| 项 | 版本 |
|---|---|
| Spring Boot | 2.7.12 |
| Spring Boot Admin Server | 2.7.10 |
| JDK | 1.8 |
| 端口 | 8091（容器内），宿主机映射 8092 |

## 4. 本地运行

```bash
# JDK8
mvn clean package  -DskipTests
java -jar target/sjsj-admin-0.2.6-SNAPSHOT.jar
```

访问 `http://localhost:8091`，账号 `admin/admin123`。

配置文件 `src/main/resources/application.yml`：

```yaml
server:
  port: 8091
spring:
  application:
    name: 数据世界监控中心
  security:
    user:
      name: admin
      password: admin123
      roles: admin
  boot:
    admin:
      ui:
        title: 数据世界监控中心

management:
  endpoints:
    web:
      exposure:
        include: "*"
  endpoint:
    health:
      show-details: always
```

> `check-template-location: false` 是为了关闭 thymeleaf 模板目录校验（本项目不使用邮件模板）。

## 5. Docker 部署

`Dockerfile`：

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

`docker-compose.yml`：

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
      - "8092:8091"          # 宿主机 8091 已被其他系统占用
    restart: unless-stopped
    environment:
      - TZ=Asia/Shanghai
    networks:
      - sjsj-cloud-net       # 与业务服务同网络，才能反查 actuator

networks:
  sjsj-cloud-net:
    external: true
```

部署步骤：

```bash
# 1. 打包
mvn clean package  -DskipTests

# 2. 同步到服务器
ssh root@192.168.1.25 'mkdir -p /data/cloud/admin'
scp Dockerfile docker-compose.yml root@192.168.1.25:/data/cloud/admin/
scp target/sjsj-admin-0.2.6-SNAPSHOT.jar root@192.168.1.25:/data/cloud/admin/sjsj-admin.jar

# 3. 构建启动
ssh root@192.168.1.25 'cd /data/cloud/admin && docker compose up -d --build'
```

## 6. 业务服务如何接入

业务侧（sjsj）`application.yaml`：

```yaml
spring:
  boot:
    admin:
      client:
        enabled: true
        url: http://192.168.1.25:8092     # SBA Server 地址
        username: admin                    # 对应 SBA 的登录账号
        password: admin123
        instance:
          service-base-url: http://192.168.1.24:${server.port}
          metadata:
            user.name: jingma              # SBA 反查本应用 actuator 用的账号
            user.password: jingma
```

依赖：

```xml
<dependency>
    <groupId>de.codecentric</groupId>
    <artifactId>spring-boot-admin-starter-client</artifactId>
    <version>2.7.10</version>
</dependency>
```

Cloud 模式下用环境变量覆盖为容器内地址（`/data/cloud/app/docker-compose.yml`）：

```yaml
environment:
  - SBA_URL=http://sjsj-admin:8091
  - SBA_INSTANCE_URL=http://sjsj-cloud:8090
```

## 7. 测试与验证

```bash
# 302 = 跳登录页，服务正常
curl -s -o /dev/null -w "%{http_code}\n" http://192.168.1.25:8092

# 登录后接口（Basic 认证）
curl -s -u admin:admin123 http://192.168.1.25:8092/instances | head -c 300
```

控制台验证：
1. 应用墙出现 `sjsj`，状态 `UP`
2. 点击进入 → 「日志配置」把某个包改成 DEBUG，观察业务日志变化（验证管理能力）
3. 「JVM」页能看到堆内存曲线（SBA 自带当前值视图）

## 8. 注意事项

1. **版本必须与 Spring Boot 对齐**：SBA 2.7.x ↔ Boot 2.7.x；SBA 3.x 只支持 Boot 3。
2. **反查地址**：`service-base-url` 必须是 SBA 容器可达地址，单机调试可以用 `127.0.0.1`，容器部署必须用容器名。
3. **账号三处一致**：SBA 登录账号、客户端 `client.username/password`、`metadata.user.name/password`。
4. **端点暴露**：业务服务要开放 `health,info,env,loggers,threaddump` 等端点，否则详情页显示不支持。
5. **安全**：SBA 能看环境变量（含数据库密码）和改日志级别，禁止公网暴露，必须改默认密码。
6. **与 Prometheus 的分工**：SBA 看"此刻状态"，Grafana 看"历史趋势"，不要指望 SBA 做告警面板。

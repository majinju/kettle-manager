# 10 Spring Boot Admin：应用监控中心

## 1. 它解决什么问题

微服务有 N 个实例，每个实例都有 `/actuator` 端点。要回答"哪些实例活着、健康状态如何、日志级别是什么、能在线改日志级别吗、堆栈/线程什么样"，一个个 curl 太低效。Spring Boot Admin（SBA）把这些 actuator 端点聚合成一个 Web 控制台。

SBA 是**监控与管理**，不是指标存储：

| 能力 | SBA | Prometheus + Grafana |
|---|---|---|
| 实例列表 / 健康状态 | ✅ 实时 | ❌ |
| 在线改日志级别、看环境变量、看线程栈 | ✅ | ❌ |
| 指标趋势、历史曲线、告警 | ❌（只看当前值） | ✅ |
| 数据留存 | ❌ | ✅ |

## 2. 原理

```
业务服务（SBA Client）──注册──▶ SBA Server（sjsj-admin）
                                      │
                                      └── 通过 actuator 端点拉取数据、下发管理操作
```

两种接入方式：

- **客户端主动注册**：业务服务引 `spring-boot-admin-starter-client`，配置 `spring.boot.admin.client.url`。
- **服务端主动发现**：SBA Server 接 Nacos/Consul 服务发现，自动发现带 actuator 的服务。

本项目用**客户端注册**（简单、可控），业务服务 `application.yaml`：

```yaml
spring:
  boot:
    admin:
      client:
        enabled: true
        url: http://192.168.1.25:8092
        username: admin            # 对应 SBA Server 的登录账号
        password: admin123
        instance:
          service-base-url: http://192.168.1.24:${server.port}
          metadata:
            user.name: jingma      # SBA 访问本应用 actuator 用的账号
            user.password: jingma
```

`metadata.user.name/password` 这一对很关键：SBA Server 要去访问业务服务的 `/actuator/*`，而业务服务有 Spring Security，必须告诉它用哪个账号。

## 3. 本项目实现（sjsj-admin）

结构极简：

```
sjsj-admin/
├── src/main/java/cn/trimdata/admin/
│   ├── SjsjAdminApplication.java    # @EnableAdminServer
│   └── SecurityConfig.java          # 控制台登录
├── src/main/resources/application.yml
├── Dockerfile
└── docker-compose.yml
```

依赖：

```xml
<dependency>
    <groupId>de.codecentric</groupId>
    <artifactId>spring-boot-admin-starter-server</artifactId>
    <version>2.7.10</version>
</dependency>
<dependency>
    <groupId>org.springframework.boot</groupId>
    <artifactId>spring-boot-starter-security</artifactId>
</dependency>
```

配置：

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
```

> SBA 2.7 对应 Spring Boot 2.7。**版本必须匹配**，SBA 3.x 只支持 Boot 3。

## 4. 部署

```bash
# 1. 打包（JDK8）
$env:JAVA_HOME='D:\devtool\jdk8_win64'
mvn clean package -DskipTests

# 2. 同步
scp target/sjsj-admin-0.2.6-SNAPSHOT.jar root@192.168.1.25:/data/cloud/admin/sjsj-admin.jar
scp Dockerfile docker-compose.yml root@192.168.1.25:/data/cloud/admin/

# 3. 构建并启动
ssh root@192.168.1.25 'cd /data/cloud/admin && docker compose up -d --build'
```

compose 关键点：`8092:8091`（宿主机 8092，避开被占用的 8091），加入 `sjsj-cloud-net`。

## 5. 验证

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://192.168.1.25:8092   # 302 跳登录页
```

浏览器 `http://192.168.1.25:8092`，`admin/admin123` 登录后：
- 「应用墙」能看到 `sjsj`（cloud 实例），状态 UP
- 点进去可以看：健康明细、环境变量、日志配置（可在线改级别）、线程栈、堆内存、JVM 指标、HTTP 映射

## 6. 注意事项

1. **版本对应**：SBA 2.7.x ↔ Boot 2.7.x；SBA 3.x ↔ Boot 3.x。错配会启动失败或页面空白。
2. **账号三处要一致**：SBA Server 的 `spring.security.user`、客户端 `client.username/password`、客户端 `metadata.user.name/password`（后者是 SBA 反查业务 actuator 的账号）。
3. **actuator 端点要暴露**：业务服务需要 `management.endpoints.web.exposure.include` 包含 `health,info,env,loggers,threaddump,heapdump` 等，否则 SBA 页面显示 "not supported"。
4. **容器内地址**：`service-base-url` 必须填 **SBA 容器能访问到的地址**（本环境 `http://sjsj-cloud:8090`），填 `127.0.0.1` 会导致 SBA 显示离线。
5. **不要把 SBA 暴露到公网**：它能改日志级别、看环境变量（含密码），必须加认证并限制来源 IP。
6. **`heapdump` 会占用大量内存与磁盘**，生产建议关闭。

### 6.1 典型故障：监控中心只显示「基本信息」页

**现象**：实例在线，但进去只有 Details，没有 Metrics / Environment / Loggers 等标签。

**原因**：真实生效的 `management.endpoints.web.exposure.include` 被更"具体"的配置覆盖了。
本项目的实际坑：`application-cloud.yaml` 里也写了一份 `include: health,info,prometheus`，
cloud profile 优先级更高，把 `application.yaml` 里的完整列表覆盖成了 3 个端点。

**排查**：

```bash
# 直接看应用到底暴露了哪些端点（少了就说明配置被覆盖）
curl -s -u jingma:jingma http://127.0.0.1:8193/sjsj-ht/actuator | python3 -m json.tool
# 监控中心视角的端点数（sjsj 正常应为 14 个，网关 4 个）
curl -s -H "Accept: application/json" -u admin:admin123 http://127.0.0.1:8092/instances
```

**修复原则**：端点暴露只在 `application.yaml` 维护一份；profile 文件只补充"开关"类配置（如
`management.endpoint.prometheus.enabled`），不要再写 `exposure.include`。

### 6.2 网关如何接入

网关（WebFlux）同样引 `spring-boot-admin-starter-client` 并配置 `spring.boot.admin.client`，
`instance.service-base-url` 用 `http://sjsj-gateway:9000`（同网络容器名）。
网关暴露 `health,info,gateway,prometheus` 四个端点，接入后可在监控中心看到 4 个标签页。

## 7. 面试常问

1. SBA 和 Prometheus 的区别？——SBA 是"当前状态 + 在线运维"，Prometheus 是"时间序列 + 趋势告警"；两者互补。
2. SBA 怎么发现服务？——客户端注册（`spring-boot-admin-starter-client`）或服务端从注册中心发现。
3. SBA 能做什么运维动作？——改日志级别、触发 shutdown（需开端点）、下载 heapdump、看线程栈与环境配置。

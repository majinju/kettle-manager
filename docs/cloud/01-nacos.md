# 01 Nacos：注册中心 + 配置中心

## 1. 它解决什么问题

微服务拆开后有两个立刻出现的问题：

1. **我的服务在哪？** 服务实例的 IP 会变（容器重建就换 IP）、数量会变（扩容），调用方不能把地址写死在配置里。
2. **几十个服务的配置怎么管？** 数据库密码、开关、限流阈值散落在几十个 `application.yml` 里，改一次要重新打包重启。

Nacos 就是这两件事的答案：**注册中心**（服务目录）+ **配置中心**（集中配置，支持动态刷新）。

## 2. 原理（必须先建立的心智模型）

### 2.1 服务注册与发现

```
sjsj 启动 ──(1) 注册: 服务名 sjsj, IP 172.24.0.5, 端口 8090)──▶ Nacos
          ◀─(2) 心跳: 每 5s 一次，15s 没心跳标记不健康，30s 摘除 ──
网关请求 lb://sjsj
          ──(3) 拉取实例列表（本地缓存 + 订阅推送）──▶ Nacos
          ──(4) 负载均衡选一个实例发起 HTTP 调用
```

关键点：

- 注册的是 **`spring.application.name` + IP + port**，调用方只用服务名。
- 默认是**临时实例（ephemeral=true）**，靠客户端心跳保活；进程死了心跳停，实例自动摘除。这是 AP 模型（可用性优先）。
- 永久实例（ephemeral=false）由服务端主动探活，是 CP 模型（一致性优先），一般用于数据库这类不能"自动消失"的资源。
- Nacos 2.x 客户端还额外用 **gRPC 9848 端口**（`8848+1000`）做长连接，所以开放端口必须 8848/9848/9849 一起放行，只开 8848 会出现"控制台能看到实例，但客户端连不上"。

### 2.2 配置中心

- 定位一个配置用三元组：**namespace（环境隔离）+ group（分组）+ dataId（文件名）**。
- 本环境用：namespace 空（public）、group `DEFAULT_GROUP`、dataId `sjsj-cloud.yaml`。
- `file-extension: yaml` 决定 dataId 后缀，dataId 必须写成 `服务名.yaml` 才能被 `spring.config.import` 自动匹配。
- **优先级**：Nacos 配置 > 本地 `application-cloud.yaml` > 本地 `application.yaml`。所以线上临时改参数不用重新打包。
- 动态刷新：`@RefreshScope` 标注的 Bean 在配置变更后重建；`@ConfigurationProperties` 默认支持刷新。

## 3. 本项目怎么配的

`sjsj/src/main/resources/application-cloud.yaml`：

```yaml
spring:
  application:
    name: sjsj                     # 注册名、sentinel 应用名、监控实例名都用它
  config:
    import: optional:nacos:sjsj-cloud.yaml   # optional: 拉不到配置也不启动失败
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
```

两个容易困惑的点：

1. `application.yaml` 里的 `spring.application.name` 是中文"数据世界"，cloud profile 里改成了 `sjsj`——**注册名必须是英文**，中文服务名在网关 `lb://`、Sentinel 资源命名、Prometheus label 上都会出问题。
2. 云组件在默认 profile 里是 `enabled: false`，只有激活 `cloud` profile 才连接 Nacos。这样单体模式仍然可以完全离线运行。

## 4. 部署（服务器 /data/cloud/infra）

```yaml
nacos:
  image: nacos/nacos-server:v2.2.3
  environment:
    - MODE=standalone
    - SPRING_DATASOURCE_PLATFORM=mysql          # 用 MySQL 持久化，重启不丢配置
    - MYSQL_SERVICE_HOST=192.168.1.25
    - MYSQL_SERVICE_DB_NAME=nacos_config
    - NACOS_AUTH_ENABLE=true                    # 开鉴权，避免裸奔
    - NACOS_AUTH_TOKEN=<至少 32 字节的 base64 字符串>
    - NACOS_AUTH_IDENTITY_KEY=serverIdentity
    - NACOS_AUTH_IDENTITY_VALUE=security
  ports: ["8848:8848", "9848:9848", "9849:9849"]
```

首次部署步骤：

```bash
# 1. 建库 + 导入官方 schema
docker run --rm --entrypoint cat nacos/nacos-server:v2.2.3 /home/nacos/conf/mysql-schema.sql > mysql-schema.sql
docker exec -i mysql sh -c "mysql -uroot -pma1990 -e 'create database if not exists nacos_config default charset utf8mb4'"
docker exec -i mysql sh -c "mysql -uroot -pma1990 nacos_config" < mysql-schema.sql

# 2. 启动
cd /data/cloud/infra && docker compose up -d

# 3. 登录控制台改密码（默认 nacos/nacos）
#    http://192.168.1.25:8848/nacos
```

为什么用 MySQL 存储：Nacos standalone 默认用内嵌 Derby，容器一重建配置全丢。生产环境必须用外部存储（MySQL），并配集群。

## 5. 验证

```bash
# 服务列表（需要先登录拿 token，因为开了鉴权）
TOKEN=$(curl -s -X POST "http://127.0.0.1:8848/nacos/v1/auth/login" \
  -d "username=nacos&password=Sjsj@2026" | sed -n 's/.*"accessToken":"\([^"]*\)".*/\1/p')
curl -s "http://127.0.0.1:8848/nacos/v1/ns/instance/list?serviceName=sjsj&accessToken=$TOKEN"

# 配置是否读到
curl -s "http://127.0.0.1:8848/nacos/v1/cs/configs?dataId=sjsj-cloud.yaml&group=DEFAULT_GROUP&accessToken=$TOKEN"
```

控制台检查点：
- 「服务管理 → 服务列表」能看到 `sjsj`、`sjsj-gateway`、`seata-server`，健康实例数 ≥ 1。
- 「配置管理 → 配置列表」有 `sjsj-cloud.yaml`，点「编辑」改一个参数并发布，重启业务服务后生效（未开自动刷新时）。

实测结论：在 `sjsj-cloud.yaml` 里写 `test.nacos.override: hello-from-nacos`，业务侧读到的值被覆盖，说明配置中心生效。

## 6. 常见问题

| 现象 | 原因 | 处理 |
|---|---|---|
| 控制台有实例，客户端连不上 | 只放了 8848，gRPC 9848 没通 | 放行 9848/9849 |
| 启动报 `user not found!` | 开了鉴权但客户端没配用户名密码 | 配 `spring.cloud.nacos.*.username/password` |
| 重启后配置丢失 | 用了内嵌 Derby | 切 MySQL 存储 |
| 配置改了不生效 | 只改了 Nacos，没重启且没开自动刷新 | 重启，或加 `@RefreshScope` / `spring.cloud.nacos.config.refresh-enabled=true` |
| `dataId` 匹配不上 | 文件名或后缀不对 | 必须 `服务名.yaml` 且与 `file-extension` 一致 |

## 7. 面试常问

1. Nacos 和 Eureka 的区别？——Eureka 只有注册发现且已停止维护；Nacos 同时做配置中心，支持 AP/CP 切换（临时/永久实例），2.x 用 gRPC 长连接推送，实时性更好。
2. Nacos 和 Consul 的区别？——Consul 强一致（Raft）+ 多数据中心，适合 CP 场景；Nacos 更贴合 Spring Cloud Alibaba 生态，配置管理更方便。
3. 服务下线为什么有延迟？——心跳超时（15s 不健康 / 30s 摘除），所以优雅下线要先主动注销再停机。
4. 配置中心的配置如何保证安全？——鉴权（NACOS_AUTH_ENABLE）+ 命名空间隔离 + 敏感项用加密或环境变量注入。
5. 推还是拉？——客户端启动全量拉取 + 订阅，服务端变更时通过长连接**推送**，客户端本地有缓存（Nacos 挂了短期仍能工作）。

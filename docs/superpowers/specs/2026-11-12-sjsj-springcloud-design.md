# sjsj Spring Cloud 化改造设计方案

- 日期：2026-11-12
- 涉及工程：sjsj（master）、sjsj-gateway（新建独立项目）、sjsj-admin（独立项目）
- 目标服务器：192.168.1.25（openEuler，Docker 24.0.7，15G 内存）

## 1. 目标与边界

1. sjsj-admin、nacos、sentinel、gateway 全部 Docker 化并部署到 192.168.1.25。
2. sjsj 集成 nacos（注册 + 配置）与 sentinel，支持 nacos 配置覆盖本地 yaml。
3. 网关独立成项目 sjsj-gateway，sjsj 作为子服务注册到 nacos，由网关按 `lb://sjsj` 转发。
4. sjsj 保持现有"独立运行"模式，默认启动不连接任何云组件。
5. 不做的事情：不改 myutils 的 HttpUtil、统一代理（tydlzd）、智能交换逻辑；不把网关代码放进 sjsj 仓库；不建 gateway 分支。

### 1.1 关键技术约束

Spring Cloud Gateway 基于 WebFlux，与 sjsj 当前的 spring-boot-starter-web（Servlet）不能共存于同一进程，因此网关必须独立工程。sjsj 里的云组件依赖全部"进 pom 但默认关闭"，用 `cloud` profile 开启；Feign 客户端也仅在 cloud profile 下装配。

## 2. 工程形态

| 工程 | 位置 | 职责 |
|---|---|---|
| sjsj | F:\workspace\sjsj | 业务服务；新增 cloud profile 与 Feign 示例；docker 部署配置调整 |
| sjsj-gateway | F:\workspace\sjsj-gateway | 新建独立 Maven 项目（风格对齐 sjsj-admin）：网关路由、nacos 注册发现、/gw/ping 演示接口、Dockerfile/compose |
| sjsj-admin | F:\workspace\sjsj-admin | 新增 Dockerfile/compose |

sjsj-gateway 不引入 myutils（MVC 框架，与 WebFlux 冲突），仅保留与 sjsj 一致的构建版本体系。

## 3. 服务器目录与端口规划

### 3.1 目录（统一 /data）

| 目录 | 内容 |
|---|---|
| /data/skywalking | 由 /opt/skywalking 迁移（docker-compose.yml、es-data、skywalking-agent），迁移后历史链路数据保留 |
| /data/sjsj-cloud/nacos | nacos 部署目录（compose、logs、conf 挂载） |
| /data/sjsj-cloud/sentinel | sentinel dashboard 部署目录 |
| /data/sjsj-admin | 监控中心部署目录（jar + compose） |
| /data/sjsj | cloud 形态业务服务实例（sjsj.jar、lib、application.yaml），与现有 /data/sjds-ys 部署互不影响 |

### 3.2 端口

| 组件 | 端口 | 说明 |
|---|---|---|
| nacos | 8848/9848/9849 | 2.x 需 9848/9849（gRPC），不开 7848 |
| sentinel-dashboard | 8858 | 控制台 |
| sjsj-gateway | 9000 | 网关入口 |
| sjsj-admin | 8092 | 8091 已被 nginx 占用 |
| sjsj（cloud 实例） | 宿主 8193 → 容器 8090 | 现有 8190 实例保留不动 |

已占用不可用：80/443/8080/8090/8091/8190/8191/3306/3416/6379/8888/1880/3000/11800/12800。

### 3.3 容器网络

创建共享 bridge 网络 `sjsj-cloud-net`，nacos、sentinel、sjsj-gateway、sjsj（cloud 实例）、sjsj-admin 全部加入。原因：nacos 注册的是容器 IP，网关与业务服务不在同一网络时 `lb://sjsj` 无法访问；外部访问仍通过映射端口。

## 4. 基础设施部署

### 4.1 Nacos

- 镜像：nacos/nacos-server:v2.2.3，单机模式（MODE=standalone）。
- 存储：复用 25 上 MySQL 8（容器 mysql，端口 3306，root/ma1990）；新建数据库 `nacos_config`，导入 nacos 2.2.3 官方 mysql-schema.sql。
- 环境：TZ=Asia/Shanghai、JVM_XMS/JVM_XMX 各 512m、restart unless-stopped。
- 首次启动后修改 nacos/nacos 默认密码（记录到部署说明，不写入仓库明文密码）。
- 验收：`/nacos` 控制台可登录；`/nacos/v1/console/health/readiness` 正常；MySQL 中 nacos 表有数据。

### 4.2 Sentinel Dashboard

- 镜像：sentinel-dashboard 1.8.6（优先 bladex/sentinel-dashboard:1.8.6，拉取失败则换可用镜像源）。
- 环境：TZ=Asia/Shanghai、JVM 参数 -Xms256m -Xmx256m；账号 sentinel/sentinel。
- 验收：`http://192.168.1.25:8858` 可登录。

### 4.3 SkyWalking 迁移

- 停容器 → `mv /opt/skywalking /data/skywalking` → 在 /data/skywalking 重新 `docker compose up -d` → 验证 UI（8080）可访问、迁移前链路数据仍可查询。
- 迁移后 /opt 下不留副本；项目内 doc/docker/sjsj/skywalking-agent 不变。

## 5. sjsj 改造（master 分支）

### 5.1 依赖（pom）

- `spring-cloud-starter-alibaba-nacos-discovery`
- `spring-cloud-starter-alibaba-nacos-config`
- `spring-cloud-starter-alibaba-sentinel`
- `spring-cloud-starter-openfeign`
- `spring-cloud-starter-loadbalancer`（SCA 2021.0.5.0 下 Feign 负载均衡必需）
- 版本：Spring Cloud 2021.0.8 + Spring Cloud Alibaba 2021.0.5.0，与 Boot 2.7.12 兼容；版本号放父工程 dependencyManagement（父工程 my-parent 可改）。

### 5.2 默认配置（application.yaml）

显式关闭，保证独立运行不连 nacos：

```yaml
spring:
  cloud:
    nacos:
      discovery:
        enabled: false
      config:
        enabled: false
    sentinel:
      enabled: false
```

### 5.3 cloud profile（application-cloud.yaml）

```yaml
spring:
  config:
    import: optional:nacos:sjsj-cloud.yaml
  cloud:
    nacos:
      discovery:
        enabled: true
        server-addr: ${NACOS_ADDR:192.168.1.25:8848}
        service: sjsj
      config:
        enabled: true
        server-addr: ${NACOS_ADDR:192.168.1.25:8848}
        file-extension: yaml
    sentinel:
      enabled: true
      transport:
        dashboard: ${SENTINEL_DASHBOARD:192.168.1.25:8858}
        # 客户端与 dashboard 通信端口，容器部署时需可达
        port: 18719
```

- `spring.application.name` 保持"数据世界"不动，nacos 注册名通过 `spring.cloud.nacos.discovery.service: sjsj` 指定，避免中文服务名。
- nacos 配置 dataId 固定为 `sjsj-cloud.yaml`（group DEFAULT_GROUP），用 `spring.config.import` 实现覆盖本地 yaml。
- 若 `spring.config.import` 在 profile 文件内不生效，回退方案：改为 `optional:nacos:` + `spring.cloud.nacos.config.enabled` 开关控制，最终以实测为准（不改变外部行为）。
- sentinel 客户端通信端口固定 18719，docker compose 中显式暴露，避免容器内随机端口无法被 dashboard 拉取。

### 5.4 Feign 示例

- `FeignDemoClient`：`@FeignClient(name = "sjsj-gateway", path = "/gw")`，方法 `GET /ping`。
- `FeignDemoController`：`/custom/feign/ping`，返回 Feign 调用结果。
- 仅在 cloud profile 装配（`@Profile("cloud")` 或 `@ConditionalOnProperty`），默认模式不加载。

### 5.5 独立运行兼容验证

不带 profile 启动，确认：不出现 nacos 连接日志、服务正常提供 `/sjsj-ht/default`、actuator 正常。

## 6. sjsj-gateway（新建独立项目）

- 结构：pom.xml、SjsjGatewayApplication、路由配置、/gw/ping 控制器、application.yaml（默认连接 nacos，地址与端口通过环境变量覆盖）。
- 依赖：spring-cloud-starter-gateway、nacos-discovery、loadbalancer（不引入 web starter）。
- 路由：`/sjsj-ht/**` → `lb://sjsj`，保留前缀（不 StripPrefix）。
- /gw/ping：返回服务名与时间戳，供 sjsj 的 Feign 验证。
- Dockerfile：eclipse-temurin:21-jre（与 sjsj 的 JDK21 保持一致），TZ=Asia/Shanghai，暴露 9000。
- compose：部署目录 /data/sjsj-gateway，映射 9000。

## 7. sjsj-admin Docker 化

- Dockerfile：`eclipse-temurin:8-jre`，WORKDIR、TZ=Asia/Shanghai、`java -jar sjsj-admin.jar`。
- 端口：容器 8091 → 宿主 8092。
- sjsj 侧 `spring.boot.admin.client.url` 指向 `http://192.168.1.25:8092`（cloud/部署环境用环境变量覆盖，不硬编码到默认 yaml）。
- 验收：admin 登录 admin/admin123；sjsj 实例出现在监控中心且指标正常。

## 8. 验收清单

1. nacos 控制台可登录、健康检查通过、MySQL 持久化正常。
2. sentinel 控制台可登录。
3. SkyWalking 迁移到 /data 后 UI 正常，历史数据仍在。
4. sjsj-admin 容器可登录，纳管 sjsj。
5. sjsj 本地默认 profile 启动无 nacos 连接、业务接口正常。
6. sjsj 以 cloud profile 启动：nacos 服务列表出现 sjsj；sentinel 出现应用；nacos 中修改参数后覆盖本地 yaml 生效。
7. 网关 9000 可访问 `http://192.168.1.25:9000/sjsj-ht/default`。
8. sjsj `/custom/feign/ping` 经 Feign 调通网关 /gw/ping。

## 9. 风险与对策

| 风险 | 对策 |
|---|---|
| sentinel 镜像拉取失败 | 换镜像源或本地构建 dashboard jar 镜像 |
| nacos 配置覆盖不生效 | 按 5.3 回退方案切换到开关式 import，实测确定 |
| 容器内 sentinel 端口不可达 | 固定 18719 并在 compose 暴露 |
| 迁移 skywalking 导致历史数据丢失 | 迁移前 `docker compose down`，整体移动目录（含 es-data），不重建数据 |
| sjsj 镜像构建依赖本地仓库 | 构建在能访问 F:/repository 依赖源的环境执行，Dockerfile 仅拷贝产物 |
| 内存不足 | nacos/sentinel 限制 JVM 内存，skywalking ES 已是 1g |

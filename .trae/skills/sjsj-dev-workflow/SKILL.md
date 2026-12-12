---
name: sjsj-dev-workflow
description: 说明 sjsj Spring Cloud 工作空间各项目的位置与作用，以及构建、测试、部署到 192.168.1.25 的固定流程。当用户提到这些项目的改动位置、构建、打包、测试、部署、重启、验收时使用。不用于无关的第三方项目。
---

# sjsj 工作空间开发流程

所有命令在 `f:\workspace\sjsj` 下执行；PowerShell 环境。

## 1. 项目地图

| 项目 | 路径 | 作用 | 说明 |
|---|---|---|---|
| `my-parent` | `f:\workspace\my-parent` | 父 POM：版本属性、dependencyManagement、插件配置 | 不含业务代码；改版本号只在这里改 |
| `myutils` | `f:\workspace\myutils` | 纯 Java 工具库（无 Spring 依赖） | 工具类、低代码引擎 `ljq`/`sjdx`、`cn.trimdata.json` 等 |
| `myutils-spring-boot-starter` | `f:\workspace\myutils-spring-boot-starter` | Spring 能力聚合：Web、Security、Redis、Actuator、SBA Client、Nacos、Sentinel、OpenFeign、LoadBalancer、Prometheus、Kafka、Seata | 新增框架依赖只加在这里 |
| `sjsj` | `f:\workspace\sjsj` | 业务服务模板（cloud 形态） | 只依赖 starter；demo 代码在 `src/main/java/cn/trimdata/sjsj/demo/` |
| `sjsj-gateway` | `f:\workspace\sjsj-gateway` | Spring Cloud Gateway 网关 | 路由 `lb://sjsj`，网关层 Sentinel 限流 |
| `sjsj-admin` | `f:\workspace\sjsj-admin` | Spring Boot Admin 监控中心 | **用 JDK8 构建**，其余项目用 JDK21 |
| `sjsj-vue3-ts` | `f:\workspace\sjsj-vue3-ts` | Vue3 + TS 前端 | pnpm 构建，Nginx 部署 |
| 定制开源项目 | `f:\workspace\other\fastjson`、`f:\workspace\beetlsql`、`f:\workspace\druid`、`f:\workspace\xxl-job` | 定制/重打包的开源库源码 | **不要用官方包替换**，见第 7 节 |

依赖方向：`sjsj` → `starter` → `myutils` → `my-parent`。

## 2. 改动应该放哪里

| 需求 | 落点 |
|---|---|
| 新增/升级一个框架或云组件依赖 | 版本属性 + dependencyManagement 加到 `my-parent`，依赖加到 `myutils-spring-boot-starter` |
| 通用工具方法 | `myutils`（不要引入 Spring 依赖） |
| 业务接口、低代码配置 | `sjsj` |
| 路由、网关过滤器、网关限流 | `sjsj-gateway` |
| 页面、组件、前端构建 | `sjsj-vue3-ts` |
| 服务端口、context-path、数据源 | `sjsj/src/main/resources/application*.yaml` |

`sjsj/pom.xml` 正常情况下只有 `myutils-spring-boot-starter` + `spring-boot-starter-test` 两个依赖，出现第三个就说明分层被破坏了。

## 3. 构建

本机固定路径：

```
JDK21  = D:\devtool\jdk21_win64
JDK8   = D:\devtool\jdk8_win64
Maven  = D:\devtool\apache-maven-3.8.6\bin\mvn.cmd
本地仓库 = F:\repository
```

按依赖顺序构建（改了下层就必须重装下层，否则上层用的是仓库里的旧包）：

```powershell
# 1. 父 POM
mvn -B -q '-Dmaven.repo.local=F:\repository' -DskipTests install   # cwd: f:\workspace\my-parent
# 2. 工具库
mvn -B -q '-Dmaven.repo.local=F:\repository' -DskipTests install   # cwd: f:\workspace\myutils
# 3. starter
mvn -B -q '-Dmaven.repo.local=F:\repository' -DskipTests install   # cwd: f:\workspace\myutils-spring-boot-starter
# 4. 业务服务
mvn -B -q '-Dmaven.repo.local=F:\repository' -DskipTests package   # cwd: f:\workspace\sjsj
```

要点：

- PowerShell 下 `-Dmaven.repo.local=F:\repository` **必须加引号**，否则被拆成 `-Dmaven` + `.repo.local=F`。
- 统一 `-DskipTests`（跳过执行但仍编译测试代码）；不要用 `-Dmaven.test.skip=true`。
- `sjsj-admin` 用 JDK8 构建：`$env:JAVA_HOME='D:\devtool\jdk8_win64'`。
- 前端：`pnpm install` → `pnpm build`（产物 `dist/`）。不要手工改 `pnpm-lock.yaml`，也不要恢复 `package-lock.json`。
- `maven-dependency-plugin` 的 `copy-dependencies` 不覆盖已有文件，怀疑依赖没换掉时先删 `target/ext-lib`。

## 4. 测试

| 层次 | 位置 | 命令 |
|---|---|---|
| 单元测试（JUnit5 + Mockito） | `myutils/src/test/java` | `mvn -B test`（cwd: `f:\workspace\myutils`） |
| 集成测试（Testcontainers，无 Docker 自动跳过） | `MySqlContainerTest` | 同上；需要本机 Docker |
| 业务服务上下文 | `sjsj/src/test/.../SjsjApplicationTests` | `mvn -B test`（cwd: `f:\workspace\sjsj`） |
| 编译校验（最快） | 全部 | `mvn -B -q -DskipTests compile` |
| 前端 | `sjsj-vue3-ts` | `pnpm build` 通过即视为构建校验 |

提交前最低要求：`myutils` + `starter` + `sjsj` 三个项目都能 `clean package -DskipTests` 通过。
真实联调（Nacos/Kafka/Seata/网关）只能部署到 192.168.1.25 验证，本地不搭全套中间件。

## 5. 部署到 192.168.1.25

本地脚本 `f:\workspace\sjsj\doc\deploy\cloudctl.ps1`：构建 → 归集到 `dist/` → scp 上传 → 调远端 `cloudctl.sh`。
默认 `-Server 192.168.1.25 -User root -RemoteRoot /data/cloud`，SSH 需可免密或手动输密码。

```powershell
cd f:\workspace\sjsj\doc\deploy

.\cloudctl.ps1 -Action stage                      # 只归集，人工看 dist 内容
.\cloudctl.ps1 -Action pack                       # 构建 + 归集 + 打 tar.gz（内网离线）
.\cloudctl.ps1 -Action upload                      # 构建 + 上传，不改运行状态
.\cloudctl.ps1 -Action deploy -Target app          # 构建 + 上传 + 重建 app 容器
.\cloudctl.ps1 -Action deploy -Target all          # 全量重建
.\cloudctl.ps1 -Action status                      # 远端容器与端口
.\cloudctl.ps1 -Action verify                      # 远端关键端点验收
.\cloudctl.ps1 -Action logs -Target app            # 看日志（配合远端脚本）
.\cloudctl.ps1 -Action restart -Target gateway     # 重启单个组件
.\cloudctl.ps1 -Action destroy -Target app,web     # 停容器 + 删容器/卷
```

- `-Target` 取值：`app,gateway,admin,web`（逗号分隔），`all` 表示全部。
- `-SkipBuild` 用现有产物；`-SkipWeb` 不处理前端。
- 只改了配置：`-Action deploy -Target app` 即可（`/benma666` 是目录挂载，重启容器即生效）。
- 流程图与目录结构见 `doc/cloud/README.md`；脚本头注释里也有 `dist/` 的结构说明。

服务器侧：`/data/cloud`，`bash /data/cloud/cloudctl.sh {init|status|start|stop|restart|build|deploy|logs|verify|backup|restore|destroy|prune}`。

## 6. 验收（部署后必做）

| 项 | 命令 | 期望 |
|---|---|---|
| Nacos 注册 | `curl -s -X POST "http://192.168.1.25:8848/nacos/v1/auth/login" -d "username=nacos&password=Sjsj@2026"` | 返回 accessToken |
| 网关转发 | `curl -s -o /dev/null -w "%{http_code}" http://192.168.1.25:9000/sjsj-ht/` | 401（安全拦截生效=已转发到业务） |
| 业务直连健康 | `curl -s -u jingma:jingma http://192.168.1.25:8193/sjsj-ht/actuator/health` | `UP` |
| 指标 | `curl -s -o /dev/null -w "%{http_code}" -u jingma:jingma http://192.168.1.25:8193/sjsj-ht/actuator/prometheus` | 200 |
| 前端 | `curl -s -o /dev/null -w "%{http_code}" http://192.168.1.25:8096/` | 200 |
| 链路 | `curl -s -u elastic:Sjsj@2026es "http://192.168.1.25:9200/_cat/indices"` | 有 `sw_` 索引 |
| Seata | `curl -s -o /dev/null -w "%{http_code}" http://192.168.1.25:7091/` | 200 |
| Kafka | `docker exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list` | 列出 topic |

端口对照（宿主机）：Nacos 8848、Sentinel 8858、网关 9000、业务 8193（容器 8090，context `/sjsj-ht`）、admin 8092、前端 8096、SkyWalking 8080/11800、ES 9200、Kibana 5601、Prometheus 9090、Grafana 3002、Seata 8093/7091、Kafka 9092、Kafka-UI 8095。

## 7. 定制依赖红线

- `fastjson` 统一用官方 `com.alibaba.fastjson2:fastjson2:2.0.66`；禁止再引入 fastjson 1.x / `1.2.83_noneautotype`。
- `druid` 用官方 `com.alibaba:druid` + Boot 4 starter，不再使用定制包。
- `beetlsql`、`xxl-job` 为定制 fork，坐标分别是 `cn.trimdata:beetlsql:3.41.0-RELEASE`、`cn.trimdata:xxl-job-core:3.4.0`。
- 排查同名类冲突：`mvn -B '-Dmaven.repo.local=F:\repository' dependency:tree | Select-String 'fastjson|druid'`，确保每个包只有一个坐标。

## 8. 已知坑

1. `docker compose up -d` 显示 Running 但没生效 → 用 `--force-recreate`（`cloudctl.sh deploy` 已带）。
2. sjsj 是瘦 jar，新增依赖后 `lib/` 必须一起更新，否则 `NoClassDefFoundError`。
3. actuator、Prometheus 路径都要带 context-path `/sjsj-ht`。
4. 前端 `vite.config.ts` 不要按包名手写 `manualChunks`，会造成 chunk 循环依赖白屏。
5. 容器间通信必须都在 `sjsj-cloud-net`，漏加网络会出现网关 503、Prometheus target down。
6. `target/ext-lib` 里的旧 jar 不会自动覆盖，打包前清理。

## 9. 文档索引

`f:\workspace\sjsj\doc\cloud\`：`README.md`（总览与部署）、`01-nacos` ~ `12-demo-kafka-seata`（分册）、`11-tech-stack-comparison.md`（技术栈与升级评估）。
`f:\workspace\sjsj\doc\deploy\`：`cloudctl.ps1`（本地）、`cloudctl.sh`（服务器）。

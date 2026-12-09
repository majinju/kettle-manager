# 第一轮① sjds-ys 部署步骤与回滚方案

> 适用范围：将 kettle 分支（536bc88f + 78ca91b6，BUILD SUCCESS）部署到服务器 /data/sjds-ys 对外演示环境。
> 环境事实：Boot2 单体（thin jar + lib 目录 classpath），Docker 容器 benma666-sjsj，MySQL 3316（benma666-mysql 容器），宝塔 nginx 对外。
> ⚠️ 本文档执行会**重启 sjsj 服务**，服务中断；执行时机以 team-lead 获得用户确认后为准。
> ⚠️ 带【待核对】标记的项需要 SSH 可达后以只读命令确认实际状态，执行时按实际值替换。

## 一、物料清单（已就绪，本地）

| 物料 | 路径 | 说明 |
|---|---|---|
| 部署包 | `D:/workspace/libs-build/deploy-round1/libs-round1.tar.gz` | 221,270,304 字节（约 211MB），内含 lib/（404 个依赖 jar，239MB）+ sjds-0.4.0-SNAPSHOT.jar（71,473 字节） |
| 应用 jar | 包内 `sjds-0.4.0-SNAPSHOT.jar` | thin jar，来自 kettle 分支 78ca91b6 构建 |
| 依赖 lib | 包内 `lib/` | mvn dependency:copy-dependencies（runtime scope，含 compile）全量提取自本地 ~/.m2，对应 kettle 分支依赖树 |

关键版本差异（相对服务器现有 lib）：myutils 系 0.2.6-SNAPSHOT → **0.4.0-SNAPSHOT**、kettle 系 0.2.5/8.3.0.0-371 → **8.3.0.0-0.3.0-SNAPSHOT**（fork sb2 源码构建），因此 **lib 必须全量替换**，不允许新旧混放。

服务器现有 lib 对比（新增/升级/删除清单）：【待核对——需 SSH 只读 `ls /data/sjds-ys/data/sjsj/sjsj/lib` 与本地 lib 文件名集合做差集；网络恢复后由 team-lead 或工程师补齐此清单附于本节末尾】

## 二、部署前置检查（全部只读，不落任何写操作）

```bash
# 1. 服务器可达性与负载
ssh root@192.168.1.25 "uptime; df -h /data; free -g"
# 2. 容器现状（记下当前镜像/重启策略，供回滚参考）
docker ps -a --format '{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' | grep -E 'sjsj|mysql'
# 3. 现有部署目录结构确认
ls -la /data/sjds-ys/data/sjsj/sjsj/          # 预期含 lib/、sjds-*.jar、application-private.yaml
ls /data/sjds-ys/data/sjsj/sjsj/lib | wc -l   # 现有 jar 数量
# 4. 现有 lib 备份基线清单（回滚对照用）
md5sum /data/sjds-ys/data/sjsj/sjsj/lib/*.jar > /tmp/lib-old.md5
```

## 三、配置适配核对（只读）

### 3.1 应用配置
- 仓库内 `application.yaml`：`spring.profiles.active: mysql`，`include: private, xxljob`；`application-cloud.yaml` 默认不激活（单体模式离线运行，无需 Nacos/Kafka）。
- **数据源实际配置在 `application-private.yaml`（.gitignore 第 36 行，不入库，只存在于服务器部署目录）**【待核对：`cat /data/sjds-ys/data/sjsj/sjsj/application-private.yaml`】。核对项：
  1. `benma666.datasource.url` 指向的主库（预期 jdbc:mysql://127.0.0.1:3316/sjsj2_zs 或容器内 mysql:3306/…，以实际为准）与账号密码（与容器环境变量一致）。
  2. `benma666.datasource.kettle_default`（kettle 资源库数据源）是否已配置：ljc/yhm/mm/lx=mysql、kzxx-obj.kettleConfig（kuser/kpass）。**新构建依赖 kettle_default 连接 kettle 资源库表（R_ 前缀），缺失则 kettle 演示链不可用。**
  3. 若 private.yaml 中密码含 `@` 等特殊字符，确认 yaml 引号写法正确。

### 3.2 数据库核对（MySQL 3316，容器 benma666-mysql）【待核对】
```bash
# 容器与账号（账号密码从容器环境变量读取，只读）
docker inspect benma666-mysql --format '{{range .Config.Env}}{{println .}}{{end}}' | grep -i mysql
# 库存在性
docker exec benma666-mysql mysql -uroot -p<MM> -e "show databases;" | grep -E 'sjsj2_zs|kettle'
# kettle_default 资源库表是否存在（连入库后查 R_ 表）
docker exec benma666-mysql mysql -uroot -p<MM> -e "select count(*) from information_schema.tables where table_schema='kettle_default' and table_name like 'R_%';"
```
预期结论分支：
- sjsj2_zs 存在 + kettle_default 存在且 R_ 表齐全 → 无需数据库操作。
- kettle_default 缺失 → 按 3.3 导入（**不执行，等确认**）。

### 3.3 kettle_default 缺失时的导入方案（方案，不执行）
优先级与原则：kettle 资源库表结构是 kettle 8.3 系固定 DDL，数据是作业/转换定义。从"与演示环境最近似"的源导出。
```bash
# 步骤1：确认源。候选：3306(mysql 容器)/3416(旧单体) 中哪个库有 kettle_default 且 R_ 表非空
docker exec mysql mysql -uroot -pma1990 -e "select table_schema, count(*) from information_schema.tables where table_name like 'R_%' group by table_schema;"
docker exec benma666-mysql mysql -uroot -p<MM> -e "同上"   # 3416 若由 benma666-mysql 托管按实际容器名替换
# 步骤2：仅 dump kettle_default 单库（结构与数据，单事务、含建库语句）
docker exec mysql mysqldump -uroot -pma1990 --databases kettle_default --single-transaction --routines=false --triggers=false > /tmp/kettle_default.sql
# 步骤3：导入 3316（导入前再次确认目标库不存在同名库，避免覆盖）
docker exec -i benma666-mysql mysql -uroot -p<MM> < /tmp/kettle_default.sql
# 步骤4：核对 R_ 表数量与源一致；kuser/kpass 对齐 private.yaml 的 kettleConfig
```
注意：若源资源库是旧 kettle 版本建的表结构，8.3.0.0-0.3.0-SNAPSHOT（fork 0.3.0 线）首次连接会按需补列/升级，导入后以应用启动日志的 kettle 初始化输出为准。

## 四、部署步骤（需要用户确认时机后执行）

```bash
# S0 上传物料
scp D:/workspace/libs-build/deploy-round1/libs-round1.tar.gz root@192.168.1.25:/tmp/deploy-round1/
ssh root@192.168.1.25 "mkdir -p /tmp/deploy-round1 && tar xzf /tmp/deploy-round1/libs-round1.tar.gz -C /tmp/deploy-round1 && ls /tmp/deploy-round1/lib | wc -l"   # 预期 404

# S1 备份（替换前必须完成，回滚生命线）
ssh root@192.168.1.25 "mkdir -p /data/sjds-ys/backup && tar czf /data/sjds-ys/backup/sjsj-lib-jar-$(date +%Y%m%d%H%M).tar.gz -C /data/sjds-ys/data/sjsj/sjsj lib sjds-0.4.0-SNAPSHOT.jar application-private.yaml && tar tzf /data/sjds-ys/backup/sjsj-lib-jar-*.tar.gz | wc -l"
# 预期条目数 ≈ 现有lib数+jar+private.yaml；备份校验失败立即中止，不进入替换

# S2 停容器（替换 lib 期间服务下线）
ssh root@192.168.1.25 "docker stop benma666-sjsj"

# S3 替换（原 lib 改名保留一份即时回滚副本，再全量替换）
ssh root@192.168.1.25 "cd /data/sjds-ys/data/sjsj/sjsj && mv lib lib.pre-round1 && mv sjds-0.4.0-SNAPSHOT.jar sjds-0.4.0-SNAPSHOT.jar.pre-round1 && cp -r /tmp/deploy-round1/lib ./lib && cp /tmp/deploy-round1/sjds-0.4.0-SNAPSHOT.jar ./ && ls lib | wc -l"   # 预期 404

# S4 配置适配：按 3.1 核对结果调整 application-private.yaml（kettle_default 数据源补齐/修正），改前 cp 一份 .bak

# S5 启动
ssh root@192.168.1.25 "docker start benma666-sjsj && sleep 5 && docker logs --tail 50 benma666-sjsj"

# S6 验证（见第五节清单）

# S7 清理（验证通过 24h 后）：删除 lib.pre-round1 与 /tmp/deploy-round1
```

## 五、验证清单（全部通过才算部署成功）

1. **启动无依赖冲突**：`docker logs benma666-sjsj 2>&1 | grep -iE 'NoClassDefFoundError|NoSuchMethodError|AbstractMethodError|ClassNotFound|LinkageError'` 零命中；Spring Boot 启动横幅 + `Started SjdsApplication`（或实际启动类）出现。
2. **登录**：浏览器/HTTP 登录演示环境账号成功，菜单正常加载。
3. **kettle 演示链**（核心新能力）：资源库连接（kettle_default）→ 作业列表加载 → 启动一个演示作业 → 实时日志滚动可见 → 停止作业成功。
4. **基础 CRUD 回归**：任一数据对象列表查询/翻页正常（确认 0.4.0-SNAPSHOT myutils 无回归）。
5. **宝塔 nginx 对外访问**：外网域名/端口访问正常（nginx 反代到 sjsj 端口不受容器重启影响，若 nginx 配置指向容器 IP 需确认；预期为端口映射不受影响）。

## 六、回滚方案（验证失败时）

```bash
# R1 停容器
docker stop benma666-sjsj
# R2 还原备份（tar 解包覆盖回原文件；lib.pre-round1 兜底双保险）
cd /data/sjds-ys/data/sjsj/sjsj
rm -rf lib sjds-0.4.0-SNAPSHOT.jar
mv lib.pre-round1 lib && mv sjds-0.4.0-SNAPSHOT.jar.pre-round1 sjds-0.4.0-SNAPSHOT.jar
# 若 S4 改过 private.yaml：cp application-private.yaml.bak application-private.yaml
# R3 起容器并验证
docker start benma666-sjsj && docker logs --tail 50 benma666-sjsj
# R4 如回滚后仍异常：用备份 tar 整体解包覆盖后重启
tar xzf /data/sjds-ys/backup/sjsj-lib-jar-<时间戳>.tar.gz -C /data/sjds-ys/data/sjsj/sjsj && docker restart benma666-sjsj
# R5 数据库：本次部署不写库（kettle_default 导入属独立决策项），回滚无需还原数据库；若已导入 kettle_default，回滚时保留不影响旧版（旧版不连接该库）
```

## 七、服务中断时长预估

| 阶段 | 耗时预估 |
|---|---|
| 上传 211MB 物料（内网 scp） | 1–3 分钟（可预先完成，不计入中断） |
| 备份 tar | <1 分钟（lib 约 200–300MB 视现网而定） |
| S2 停容器 → S3 替换 lib/jar（拷贝 239MB） | 2–3 分钟 |
| S4 配置核对调整 | 0–2 分钟（若 private.yaml 已就绪则为 0） |
| S5 启动 + 首次验证 | 1–3 分钟（Boot2 单体冷启动 + kettle 初始化） |
| **服务下线合计** | **约 5–8 分钟**（不含 kettle_default 导入；若需导入另加 1–2 分钟，可提前离线完成不计入） |

## 八、待核对项汇总（SSH 恢复后补齐本文档）

1. 服务器现有 lib 与本地 404 jar 的差异清单（新增/升级/删除三列表）。
2. application-private.yaml 实际内容（数据源/kettle_default 现状）。
3. 3316 中 sjsj2_zs / kettle_default 存在性与账号密码（容器环境变量）。
4. 现有部署目录结构与 jar 文件名（是否与本地同名 sjds-0.4.0-SNAPSHOT.jar）。

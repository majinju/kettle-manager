# 08 Seata：分布式事务

## 1. 它解决什么问题

单体里一个 `@Transactional` 就能保证"扣库存 + 扣余额"一起成功或一起失败。拆成微服务后，两个库在两个服务里，本地事务管不到对方：

```
订单服务 ──扣款──▶ 账户服务（库 A，已提交）
        └─扣库存─▶ 库存服务（库 B，失败）  → 库 A 的钱已经扣了，数据不一致
```

Seata 的目标：让跨服务、跨库的一组操作表现为一个**全局事务**——要么全成功，要么全回滚。

## 2. 三个角色

| 角色 | 说明 | 在本项目中 |
|---|---|---|
| TC（Transaction Coordinator） | 事务协调器，维护全局事务/分支事务状态 | seata-server（8093 / 7091） |
| TM（Transaction Manager） | 事务管理器，开全局事务、提交/回滚 | 发起方业务服务 |
| RM（Resource Manager） | 资源管理器，管理分支事务、生成 undo_log | 每个参与方业务服务 |

## 3. AT 模式原理（最常用，业务零侵入）

1. TM 向 TC 申请全局事务，拿到 **XID**。
2. XID 通过 RPC header 传给下游服务。
3. 每个 RM 执行业务 SQL 时，Seata 代理数据源：
   - 执行前查**前镜像**（before image）
   - 执行业务 SQL
   - 查**后镜像**（after image）
   - 把前后镜像写入 `undo_log` 表，向 TC 注册分支事务
   - **本地事务直接提交**（这是 AT 与 2PC 最大的区别：不锁到全局提交）
4. 所有分支成功 → TC 通知提交，异步删除 undo_log。
5. 有分支失败 → TC 通知回滚，RM 用 undo_log 的**后镜像比对当前数据**，如果没人改过就反向补偿（用前镜像回写）；如果被别人改过，需要人工处理（脏写校验）。

关键理解：AT 是"**先提交，后补偿**"，靠全局锁（`lock_table`）防止其他全局事务修改同一行，因此性能比 XA 好，但**不是强一致**，是最终一致。

## 4. 本项目部署（/data/cloud/seata）

### 4.1 数据库准备

```bash
# 1. TC 端库：seata（全局事务/分支/锁表）
docker exec -i mysql sh -c "mysql -uroot -pma1990" < doc/docker/seata/sql/seata-server.sql

# 2. 每个参与全局事务的业务库：undo_log
docker exec -i mysql sh -c "mysql -uroot -pma1990 sjsj2_dev" < doc/docker/seata/sql/undo_log.sql
```

### 4.2 TC 配置（`doc/docker/seata/config/application.yml`）

```yaml
server:
  port: 8091                    # Netty-HTTP 与 TM/RM 共用
spring:
  main:
    web-application-type: none  # TC 以非 Servlet Web 模式运行

seata:
  registry:
    type: seata                 # 2.4 起用 Seata 原生 naming-server（控制台也在此服务）
    seata:
      server-addr: seata-naming-server:8081
      namespace: public
      cluster: default
      username: jingma
      password: Sjsj@2026Seata
  store:
    mode: db                    # 事务状态存 MySQL（生产必须，file 模式重启丢状态）
    db:
      url: jdbc:mysql://192.168.1.25:3306/seata?useSSL=false&serverTimezone=Asia/Shanghai
      user: root
      password: ma1990
  server:
    service-port: 8091          # 客户端连接端口（宿主机映射 8093）
```

### 4.3 compose

```yaml
seata-naming-server:
  image: apache/seata-naming-server:2.5.0
  ports:
    - "8081:8081"     # 控制台
  volumes:
    - ./naming-config/application.yml:/seata-naming-server/resources/application.yml:ro

seata-server:
  image: apache/seata-server:2.5.0
  depends_on: [seata-naming-server]
  volumes:
    - ./config/application.yml:/seata-server/resources/application.yml:ro
    # 2.5.0 镜像不含 JDBC 驱动：jar 必须直接放在 /seata-server/libs/ 下
    - ./jdbc/mysql-connector-j-8.0.33.jar:/seata-server/libs/mysql-connector-j-8.0.33.jar:ro
  ports:
    - "8093:8091"     # TM/RM 与 Netty-HTTP 共用端口
```

> 控制台：`http://192.168.1.25:8081/`，账号 `jingma` / `Sjsj@2026Seata`（见 `naming-config/application.yml`）。
> 2.5.0 官方 Docker 镜像已内置前端静态资源；官网二进制 zip 漏打 `console-fe` 是另一问题。
> TC 启动后需用 OpenAPI 建立事务组映射：
> `POST /naming/v1/addGroup?namespace=public&clusterName=default&vGroup=sjsj_tx_group`。
> 2.5.0 的 `vgroup_table` 见 `doc/docker/seata/sql/seata-server.sql`。

### 4.4 客户端接入（业务服务）

pom：

```xml
<dependency>
    <groupId>com.alibaba.cloud</groupId>
    <artifactId>spring-cloud-starter-alibaba-seata</artifactId>
</dependency>
```

`application-cloud.yaml`：

```yaml
seata:
  enabled: true
  application-id: ${spring.application.name}
  tx-service-group: sjsj_tx_group        # 事务分组名
  registry:
    type: nacos
    nacos:
      server-addr: 192.168.1.25:8848
      username: nacos
      password: Sjsj@2026
      group: SEATA_GROUP
      application: seata-server
  service:
    vgroup-mapping:
      sjsj_tx_group: default             # 分组 -> TC 集群名（与服务端 cluster 一致）
```

业务代码（样例，按需接入，不影响现有单体逻辑）：

```java
@Service
public class OrderService {

    @Resource private AccountClient accountClient;
    @Resource private StockClient stockClient;

    /**
     * 只要有一个分支抛异常，全局回滚。
     * rollbackFor 要写 Exception，默认只回滚 RuntimeException。
     */
    @GlobalTransactional(name = "create-order", rollbackFor = Exception.class)
    public void createOrder(String userId, String skuId, int count) {
        stockClient.deduct(skuId, count);     // 分支 1
        accountClient.debit(userId, 100);     // 分支 2
        // 本地库写订单（同一全局事务中的分支 3）
    }
}
```

## 5. 验证

```bash
# 1. TC 启动成功（日志关键行）
docker logs seata-server 2>&1 | grep -E "Server started|use session store mode|use lock store mode"
# 期望：Server started, service listen port: 8091 / session store mode: db / lock store mode: db

# 2. 控制台
curl -s -o /dev/null -w "%{http_code}\n" http://192.168.1.25:8081/   # 200，浏览器登录后看 TransactionInfo

# 3. TC 是否注册到 naming-server
AUTH=$(curl -s -X POST http://127.0.0.1:8081/api/v1/auth/login -H 'Content-Type: application/json' \
  -d '{"username":"jingma","password":"Sjsj@2026Seata"}' | sed -E 's/.*"data":"([^"]+)".*/\1/')
curl -s -H "Authorization: $AUTH" http://127.0.0.1:8081/naming/v1/namespace
# 期望：{"public":{"clusters":["default"],"vgroups":["sjsj_tx_group"]}}

# 4. 发起一次会失败的全局事务后，检查数据是否回滚
docker exec mysql mysql -uroot -pma1990 -N -e "select count(*) from seata.global_table; select count(*) from sjsj2_dev.undo_log;"
```

正常情况下 `undo_log` 会在事务结束后清空（提交或回滚完成）。

## 6. 注意事项

1. **每个业务库都必须建 `undo_log`**，否则分支注册时报错、全局事务无法回滚。
2. **主键**：AT 模式依赖主键定位行，没有主键的表无法生成行锁和镜像。
3. **不要用 AT 处理跨库大事务**，长事务会长时间持有全局锁，容易 `lock retry` 超时。
4. **脏写校验**：回滚时如果发现后镜像与当前数据不一致，Seata 会抛 `BranchRollbackFailed`，需要人工介入——这正说明"最终一致"不是万能。
5. **`tx-service-group` 与 `vgroup-mapping`** 必须与服务端 `cluster` 对应（默认 `default`），否则客户端报 `no available server to connect`。
6. **`store.mode=file`** 只适合本地调试，重启丢失未完成事务状态，生产必须 `db`（或 redis）。
7. **Seata 只能保证它管理的事务**：绕过 Seata 数据源（比如直接用别的连接池）执行的 SQL 不受保护。

## 7. 面试常问

1. AT、TCC、SAGA、XA 的区别？——AT 是自动补偿（业务无侵入，需 undo_log）；TCC 需业务实现 Try/Confirm/Cancel（侵入大、性能好）；SAGA 是长事务+补偿；XA 是数据库层两阶段提交（强一致但阻塞）。
2. AT 模式怎么保证隔离性？——全局锁（`lock_table`）+ 本地提交后写 undo_log；默认读未提交，可通过 `@GlobalLock` 或 select for update 提升。
3. Seata 的全局锁和数据库行锁区别？——全局锁由 TC 维护，跨库跨服务，防止不同全局事务并发改同一行；数据库行锁只在单个本地事务内有效。
4. TC 挂了怎么办？——集群部署 TC + 事务状态持久化到 DB，重启后继续处理未完成事务。


## 1. 为什么演示接口放在业务项目里

之前单独建过 `sjsj-demo` 服务，问题很明显：

- 一个模板项目验证不了自己的能力，等于没验证；
- 多一个服务就多一套部署、注册、监控、端口，维护成本翻倍；
- 演示代码一旦离开业务项目，就会长期不同步。

现在 Kafka / Seata 演示直接写在 `sjsj` 中，`@Profile("cloud")` 控制，单体模式不加载、不连外网。

- 代码位置：`src/main/java/cn/trimdata/sjsj/demo/mq`、`.../demo/seata`
- 访问入口：`http://192.168.1.25:8193/sjsj-ht/demo/**`（直连），或经网关 `http://192.168.1.25:9000/sjsj-ht/demo/**`
- Kafka / Seata 依赖由 `myutils-spring-boot-starter` 统一提供，`sjsj` 的 pom 不再单独声明
- **页面操作入口**：系统菜单「辅助工具 → 云能力Demo」（Kafka / Seata / Cloud / Netty 均可在页面上操作，Netty 详见 [13-netty.md](./13-netty.md)）

## 2. 提供的接口

| 接口 | 作用 |
|---|---|
| `GET /sjsj-ht/demo/kafka/send?msg=xxx` | 向 topic `sjsj-cloud-demo` 发送一条消息 |
| `GET /sjsj-ht/demo/kafka/messages` | 查看本实例已消费到的最近 20 条消息 |
| `GET /sjsj-ht/demo/kafka/topics` | 查看 topic / group 配置与 UI 地址 |
| `GET /sjsj-ht/demo/seata/accounts` | 查看演示账户余额 |
| `GET /sjsj-ht/demo/seata/transfer?fail=false` | 全局事务：A-10、B+10，提交 |
| `GET /sjsj-ht/demo/seata/transfer?fail=true` | 全局事务：A-10 后抛异常，回滚（余额不变） |
| `GET /sjsj-ht/demo/seata/hold?seconds=40` | 保持一个全局事务 40 秒不提交，用于观察"进行中"的事务 |

## 3. 验证步骤（全部在宿主机执行）

### 3.1 Kafka

```bash
# 1. 发消息
curl -s "http://127.0.0.1:8193/sjsj-ht/demo/kafka/send?msg=hello-kafka"

# 2. 看消费结果（接口返回 count 与消息列表）
curl -s http://127.0.0.1:8193/sjsj-ht/demo/kafka/messages

# 3. Kafka-UI 查看（topic / 消息 / 消费组 lag）
#    浏览器打开 http://192.168.1.25:8095 → Topics → sjsj-cloud-demo
```

期望：发送后 `count` 增加；Kafka-UI 中 `sjsj-cloud-demo` 有消息，消费组 `sjsj-cloud-demo-group` 的 lag 回落到 0。

### 3.2 Seata

```bash
# 初始余额：A=1000 B=1000
curl -s http://127.0.0.1:8193/sjsj-ht/demo/seata/accounts

# 提交：A=990 B=1010
curl -s "http://127.0.0.1:8193/sjsj-ht/demo/seata/transfer?fail=false"

# 回滚：返回 500，但余额仍是 990/1010（说明 A 的扣减被撤销）
curl -s -o /dev/null -w "%{http_code}\n" "http://127.0.0.1:8193/sjsj-ht/demo/seata/transfer?fail=true"
curl -s http://127.0.0.1:8193/sjsj-ht/demo/seata/accounts

# 事务结束后 undo_log 应为 0 行
docker exec mysql mysql -uroot -pma1990 -N -e "select count(*) from sjsj2_dev.undo_log"
```

观察点：

- 应用日志关键字：`Begin new global transaction` / `branch register success` / `PhaseTwo_Rollbacked`
- Seata 2.5.0 控制台在 `http://192.168.1.25:8081/`（jingma / Sjsj@2026Seata），TransactionInfo 列表可看到 `demo-transfer`
- `seata.global_table` / `seata.branch_table` 在事务期间有记录，结束后清理
- `sjsj2_dev.undo_log` 在事务执行期间有前后镜像，结束后清空
- 想慢慢看控制台：`curl -s "http://127.0.0.1:8193/sjsj-ht/demo/seata/hold?seconds=40"`，40 秒内刷新控制台

## 4. 关键配置

`sjsj` 中与演示相关的配置（`application.yaml` + `application-cloud.yaml`）：

```yaml
# application.yaml：默认关闭，保证单体可离线启动
seata:
  enabled: ${SEATA_ENABLED:false}
  application-id: ${spring.application.name}

# application-cloud.yaml：cloud 环境开启
spring:
  kafka:
    bootstrap-servers: ${KAFKA_SERVERS:192.168.1.25:9092}
seata:
  enabled: true
  tx-service-group: sjsj_tx_group
  service:
    vgroup-mapping:
      sjsj_tx_group: default
  registry:
    type: nacos
    nacos:
      application: seata-server
      group: SEATA_GROUP
```

## 5. 踩坑记录

| 现象 | 原因 | 处理 |
|---|---|---|
| `Client not connected, current status:STARTING` | seata 1.7.0 传递 nacos-client 2.2.0，服务端是 2.2.3 | 在 `my-parent` 的 dependencyManagement 中强制 `nacos-client:2.2.3` |
| Seata 控制台看不到 seata-server | 服务端注册在 `SEATA_GROUP` 分组 | Nacos 控制台切换到 `SEATA_GROUP` 查看 |
| `Unknown column 'status' in 'field list'` | Seata 1.7 的 `lock_table` 需要 `status` 列 | 建表 SQL 补 `status TINYINT NULL` 与索引 |
| 容器内连不上 `192.168.1.25:9092` | 容器网络内要用服务名 | compose 里设置 `KAFKA_SERVERS=kafka:9092` |
| `@GlobalTransactional` 不生效 | 同类内部方法调用不走代理 | 演示接口直接暴露为 Controller 方法，外部调用 |

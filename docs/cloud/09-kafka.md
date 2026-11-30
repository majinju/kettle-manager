# 09 Kafka：消息队列

## 1. 在 Cloud 体系里它解决什么问题

- **异步解耦**：下单后要发短信、加积分、写日志，不必同步等待，全部丢给消息队列。
- **削峰填谷**：瞬时流量先堆在队列，消费端按自身能力消费。
- **事件驱动**：服务之间通过"事件"通信，A 不需要知道 B 的地址（比 Feign 更松的耦合）。

和 Feign 的分工：**Feign 是同步调用（要等结果），Kafka 是异步消息（不等结果）**。

## 2. 核心概念

| 概念 | 说明 |
|---|---|
| Topic | 逻辑上的消息分类，如 `sjsj-cloud-demo` |
| Partition | 分区，Topic 的水平切分，**分区内有序**，是并行度的上限 |
| Offset | 消息在分区内的位置编号，消费者靠它记录消费进度 |
| Producer | 生产者，按 key 哈希或轮询选择分区 |
| Consumer Group | 消费组，**同组内一个分区只会被一个消费者消费**（实现负载均衡） |
| Replica | 副本，leader/follower，保证高可用 |
| KRaft | Kafka 2.8+ 的去 Zookeeper 模式，用 controller 节点管理元数据 |

必须建立的直觉：

- **顺序性只在分区内保证**。要保证同一订单的消息有序，就把订单号作为 key，让同一订单落同一分区。
- **消费组是横向扩展的单位**。消费者数量超过分区数时，多出来的消费者会空闲。
- **至少一次（at-least-once）是默认语义**，业务要自己做幂等。

## 3. 本环境部署（/data/cloud/kafka）

采用 **KRaft 单节点**（不再需要 Zookeeper），镜像 `apache/kafka:3.7.2`。

```yaml
kafka:
  image: apache/kafka:3.7.2
  environment:
    - CLUSTER_ID=MkU3OEVBNTcwNTJENDM2Qk
    - KAFKA_NODE_ID=1
    - KAFKA_PROCESS_ROLES=broker,controller
    - KAFKA_CONTROLLER_QUORUM_VOTERS=1@kafka:9093
    - KAFKA_LISTENERS=PLAINTEXT://:9092,CONTROLLER://:9093,EXTERNAL://:9094
    # 容器内部用 kafka:9092；宿主机/局域网用 192.168.1.25:9092
    - KAFKA_ADVERTISED_LISTENERS=PLAINTEXT://kafka:9092,EXTERNAL://192.168.1.25:9092
    - KAFKA_LISTENER_SECURITY_PROTOCOL_MAP=CONTROLLER:PLAINTEXT,PLAINTEXT:PLAINTEXT,EXTERNAL:PLAINTEXT
    - KAFKA_CONTROLLER_LISTENER_NAMES=CONTROLLER
    - KAFKA_INTER_BROKER_LISTENER_NAME=PLAINTEXT
    # 单节点必须为 1，否则内部 topic 创建失败
    - KAFKA_OFFSETS_TOPIC_REPLICATION_FACTOR=1
    - KAFKA_TRANSACTION_STATE_LOG_REPLICATION_FACTOR=1
    - KAFKA_TRANSACTION_STATE_LOG_MIN_ISR=1
    - KAFKA_NUM_PARTITIONS=3
  ports:
    - "9092:9094"
```

Kafka-UI：`http://192.168.1.25:8095`，可视化查看 topic、消息、消费组 lag。

**两个地址的区别（最容易踩的坑）**：
- 容器内应用连 `kafka:9092`
- 宿主机 / Windows 上的客户端连 `192.168.1.25:9092`（即 EXTERNAL 监听器）
- 如果 advertised 只写 `localhost:9092`，局域网客户端会连上一个不存在的地址。

## 4. 验证与常用命令

```bash
# 查看 topic
docker exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 --list

# 创建 topic（3 分区 1 副本）
docker exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 \
  --create --topic sjsj-cloud-demo --partitions 3 --replication-factor 1

# 生产消息
echo "hello-kafka" | docker exec -i kafka /opt/kafka/bin/kafka-console-producer.sh \
  --bootstrap-server localhost:9092 --topic sjsj-cloud-demo

# 消费消息
docker exec kafka /opt/kafka/bin/kafka-console-consumer.sh \
  --bootstrap-server localhost:9092 --topic sjsj-cloud-demo --from-beginning --max-messages 1

# 查看消费组与堆积
docker exec kafka /opt/kafka/bin/kafka-consumer-groups.sh \
  --bootstrap-server localhost:9092 --describe --group sjsj-group

# 查看分区与 leader
docker exec kafka /opt/kafka/bin/kafka-topics.sh --bootstrap-server localhost:9092 \
  --describe --topic sjsj-cloud-demo
```

实测结果：`sjsj-cloud-demo` 创建成功，写入 `hello-kafka` 后能消费到 1 条消息，Kafka-UI 返回 200。

## 5. Spring Boot 接入样例

### 5.1 依赖与配置

```xml
<dependency>
    <groupId>org.springframework.kafka</groupId>
    <artifactId>spring-kafka</artifactId>
</dependency>
```

```yaml
spring:
  kafka:
    bootstrap-servers: 192.168.1.25:9092      # 容器内改成 kafka:9092
    producer:
      key-serializer: org.apache.kafka.common.serialization.StringSerializer
      value-serializer: org.apache.kafka.common.serialization.StringSerializer
      acks: all                                # 所有 ISR 确认，最安全
      retries: 3
    consumer:
      group-id: sjsj-group
      auto-offset-reset: earliest               # 新组从头消费
      key-deserializer: org.apache.kafka.common.serialization.StringDeserializer
      value-deserializer: org.apache.kafka.common.serialization.StringDeserializer
      enable-auto-commit: false                 # 手动提交，避免丢消息
    listener:
      ack-mode: manual_immediate
```

### 5.2 生产者

```java
@Service
public class DemoProducer {

    @Resource private KafkaTemplate<String, String> kafkaTemplate;

    /** key 用业务主键，保证同一业务的数据落同一分区（有序） */
    public void send(String orderId, String message) {
        kafkaTemplate.send("sjsj-cloud-demo", orderId, message)
                .whenComplete((r, e) -> {
                    if (e != null) {
                        // 失败重试 / 落库补偿
                    }
                });
    }
}
```

### 5.3 消费者（幂等 + 手动提交）

```java
@Component
public class DemoConsumer {

    @KafkaListener(topics = "sjsj-cloud-demo", groupId = "sjsj-group")
    public void onMessage(ConsumerRecord<String, String> record, Acknowledgment ack) {
        try {
            // 1. 幂等：用 record.key() + offset 或业务唯一键去重
            // 2. 处理业务
            ack.acknowledge();          // 3. 处理成功再提交
        } catch (Exception e) {
            // 不提交，依赖重试 / 死信队列
        }
    }
}
```

> 消费端跑在容器里时，`bootstrap-servers` 必须用 `kafka:9092`（容器内地址），否则会连到宿主机映射端口再被 advertised 地址误导。

## 6. 注意事项

1. **单节点必须 `replication.factor=1`**，否则 `__consumer_offsets` 创建失败，消费组不可用。
2. **`advertised.listeners` 必须是客户端可达的地址**，这是"能连上但一直 timeout"的头号原因。
3. **消费组 rebalance**：消费者上下线会触发分区重新分配，期间消费暂停；用 `CooperativeStickyAssignor` 可减少影响。
4. **消息重复不可避免**：默认至少一次投递，业务必须幂等（唯一索引、状态机、去重表）。
5. **顺序**：需要严格顺序时用单分区或按 key 分区，不要多分区还指望全局有序。
6. **堆积监控**：consumer group 的 `lag` 是最重要的指标，突增说明消费能力不足。
7. **不要用 Kafka 做大文件传输**：单条消息建议 < 1MB（默认上限约 1MB），大文件走对象存储 + 消息只传路径。
8. **磁盘**：`KAFKA_LOG_RETENTION_HOURS` 控制保留时长，本环境 72 小时。

## 7. 面试常问

1. Kafka 为什么快？——顺序写磁盘 + 页缓存 + 零拷贝（sendfile）+ 批量压缩 + 分区并行。
2. 怎么保证不丢消息？——生产端 `acks=all` + 重试；broker 端 `replication.factor>=2` + `min.insync.replicas>=2`；消费端处理完再提交 offset。
3. 怎么保证不重复消费？——做不到，只能幂等：唯一键去重、状态机、去重表。
4. 和 RabbitMQ 的区别？——Kafka 吞吐高、持久化日志式、适合大数据与流处理；RabbitMQ 路由灵活、延迟低、适合业务消息。
5. KRaft 相比 Zookeeper 的好处？——架构简化、元数据管理更快（controller 内嵌）、支持更大规模分区。

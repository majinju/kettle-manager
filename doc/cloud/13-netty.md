# 13-Netty：高性能网络通信框架

> 面向读者：会 Java / Spring Boot，但没系统写过网络通信程序的同学。
> 目标：读完之后能说清 netty 解决什么问题、核心组件怎么协作、本项目的 demo 怎么跑，
> 以及面试中关于 netty 的高频考点怎么答。

## 1. Netty 解决什么问题

JDK 原生 NIO（`java.nio`）能做高性能网络编程，但直接用它要面对：

- Selector 空轮询 bug（JDK epoll 的著名坑，需要自己规避）；
- ByteBuffer 难用（读写指针公用一个 position，要 flip()，容量固定）；
- 回调代码散乱、难维护（没有统一的事件流水线）；
- 粘包/半包、心跳、重连等"每个项目都要重复造的轮子"。

Netty 对这些逐个给出解法，本质上是一个**基于 NIO 的异步事件驱动网络框架**：

| 痛点 | Netty 解法 |
|---|---|
| JDK NIO 复杂易错 | EventLoop + Channel + Pipeline 三层抽象 |
| ByteBuffer 难用 | ByteBuf（读写指针分离、池化、引用计数） |
| 粘包/半包 | 内置拆包器（LineBasedFrameDecoder / LengthFieldBasedFrameDecoder / MqttDecoder…） |
| 空轮询 bug | 内部规避 + 自动降级 |
| 心跳检测 | IdleStateHandler 空闲检测 |
| 线程模型 | Reactor 模型标准化，业务线程与 IO 线程边界清晰 |

一句话：**凡是需要长期持有 TCP 连接、高并发、低延迟通信的场景，都是 netty 的主场**——
RPC 框架（Dubbo、gRPC-java）、消息队列（RocketMQ、Kafka client）、网关（Spring Cloud Gateway 底层 reactor-netty）、
Redis/Elasticsearch 客户端、IoT 接入（EMQX、本项目的轻量 MQTT Broker demo）……几乎无处不在。

## 2. 核心组件（面试必考）

```
              ┌────────────────────────────────────────────┐
  端口请求 ──▶│ Boss EventLoopGroup（1个线程，只管 accept）  │
              └───────────────┬────────────────────────────┘
                              │ 新连接注册到 worker
              ┌───────────────▼────────────────────────────┐
              │ Worker EventLoopGroup（N个线程，管读写）     │
              │  ┌── Channel（一个连接）──┐                 │
              │  │ Pipeline（处理器链）： │                 │
              │  │ MqttDecoder → Encoder │                 │
              │  │   → 业务Handler       │                 │
              │  └───────────────────────┘                 │
              └────────────────────────────────────────────┘
```

- **Channel**：一条网络连接的抽象（NioServerSocketChannel / NioSocketChannel），所有 IO 操作都是异步的，返回 ChannelFuture。
- **EventLoop / EventLoopGroup**：事件循环线程。一个 EventLoop 绑定一个 Selector、服务多个 Channel；
  **一个 Channel 一生只属于一个 EventLoop**——这就是为什么业务线程里直接调 `channel.writeAndFlush()` 是线程安全的
  （netty 内部把写操作调度到该 channel 绑定的 EventLoop 执行）。
- **ChannelPipeline / ChannelHandler**：处理器责任链。入站消息从头到尾，出站消息从尾到头；
  `ChannelInitializer` 只负责建链时往 pipeline 里塞处理器。
- **ByteBuf**：netty 的字节容器。读写指针分离（readerIndex/writerIndex，不再 flip）；
  **池化**（PooledByteBufAllocator，堆外内存+jemalloc 思路）减少 GC；
  **引用计数**（retain/release，计数归零回收），漏 release 就是内存泄漏，netty 内置泄漏检测（-Dio.netty.leakDetection.level）。
- **编解码器**：decoder 是入站（字节→对象），encoder 是出站（对象→字节）。本项目 MQTT demo 直接用了官方的
  `MqttDecoder` / `MqttEncoder`。

### Reactor 线程模型（面试最高频）

| 模型 | 结构 | 特点 |
|---|---|---|
| 单线程 Reactor | 1 个线程 accept+读写+业务 | Redis 6 之前就是这个思路；业务慢会阻塞一切 |
| 多线程 Reactor | 1 个 accept 线程 + N 个 IO 线程，业务扔线程池 | **netty 默认形态**：bossGroup(1) + workerGroup(N) |
| 主从 Reactor | accept 用一组、读写用一组 | netty 的 boss/worker 就是这个；本项目 demo 里 `bossGroup(1) + workerGroup` |

## 3. TCP 粘包/半包（面试高频）

TCP 是字节流协议，没有消息边界：发送方两次 write 可能被接收方一次 read 读到（粘包），
一次 write 也可能被拆成多次 read（半包，尤其消息大于 MSS/缓冲区时）。

常见解决方案（对应 netty 内置解码器）：

| 方案 | 解码器 | 适用 |
|---|---|---|
| 固定长度 | FixedLengthFrameDecoder | 报文等长，少用 |
| 分隔符 | DelimiterBasedFrameDecoder / LineBasedFrameDecoder | 文本协议（本 demo echo 用按行） |
| 长度字段 | LengthFieldBasedFrameDecoder | 二进制协议主力（五段式参数是经典考题） |
| 自定义解码 | 继承 ByteToMessageDecoder / ReplayingDecoder | 私有协议（MqttDecoder 就是这么实现的） |

## 4. 心跳与空闲检测

长连接必须解决"对方是不是已经悄悄挂了"：TCP keepalive 太粗（默认 2 小时），
应用层心跳是标配。netty 的 `IdleStateHandler` 定时检查读/写/读写空闲，超时触发 `IdleStateEvent`：

- 服务端：读空闲（READER_IDLE）超过 3 个心跳周期 → 关闭连接；
- 客户端：写空闲（WRITER_IDLE）到点 → 发 PING；
- MQTT 协议内置 keepalive（CONNECT 报文里协商），broker 超时未收到任何报文即断开——
  本项目 MiniMqttBroker demo 中 PINGREQ→PINGRESP 就是这个机制的最小实现。

## 5. 本项目的 Netty Demo

代码位置：`src/main/java/cn/trimdata/sjsj/demo/netty/`（`@Profile("cloud")`，单体模式不加载）：

| 类 | 说明 |
|---|---|
| `NettyEchoServer` | TCP 广播服务端：客户端连上后任意一行文本广播给所有在线客户端（IM 群聊/设备上报的最小骨架），pipeline：`LineBasedFrameDecoder → StringDecoder → StringEncoder → 广播Handler` |
| `MiniMqttBroker` | 基于 `netty-codec-mqtt` 的轻量 MQTT Broker（QoS 0）：完整处理 CONNECT/SUBSCRIBE/PUBLISH/PINGREQ/DISCONNECT，支持 `+`/`#` 主题通配 |
| `MiniMqttClient` | 极简 MQTT 客户端：①内置接收端长连接订阅 `#`，②一次性短连接发布（CONNECT→CONNACK→PUBLISH→DISCONNECT） |
| `NettyDemoController` | 把以上能力暴露为 HTTP 接口，供「辅助工具→云能力Demo」页面操作 |

### 操作步骤（页面方式，推荐）

登录系统 → 辅助工具 → 云能力Demo → Netty-MQTT 页签：

1. 点「启动(含内置接收端)」：broker 监听 18883，内置客户端经 `127.0.0.1:18883` 以真实 MQTT 协议连接并订阅 `#`；
2. 输入主题/内容，点「Broker发布」或「客户端短连接发布」；
3. 点「消息列表」：能看到 broker 路由日志 + 接收端经 TCP loopback 收到的消息——
   **发布→路由→订阅接收全程走真实 MQTT 报文，不是内存直调**；
4. Netty-TCP 页签同理可启停广播服务端、HTTP 推送消息。

### 操作步骤（curl 方式）

```bash
# 直连（8193）或经网关（9000）均可
curl "http://192.168.1.25:9000/sjsj-ht/demo/netty/mqtt/start?port=18883"
curl "http://192.168.1.25:9000/sjsj-ht/demo/netty/mqtt/publish?topic=sjsj/demo&msg=hello"
curl "http://192.168.1.25:9000/sjsj-ht/demo/netty/mqtt/messages"
curl "http://192.168.1.25:9000/sjsj-ht/demo/netty/mqtt/stop"
curl "http://192.168.1.25:9000/sjsj-ht/demo/netty/echo/start"
curl "http://192.168.1.25:9000/sjsj-ht/demo/netty/echo/send?msg=hi"
```

> 端口说明：18881/18883 在应用容器内监听，容器未映射端口时外部客户端（mosquitto_sub、telnet）
> 无法直连，页面闭环（页面→HTTP→broker→内置客户端 loopback 接收）不受影响；
> 需要外部客户端接入时给 sjsj-cloud 容器追加端口映射即可。

### 依赖

`io.netty:netty-codec-mqtt`（版本由 spring-boot BOM 管理，与 seata 传递引入的 netty 4.1.x 对齐），
已在 sjsj pom 中声明。netty 核心无需额外引入。

## 6. 常见应用场景（哪些系统在用 netty）

| 场景 | 典型实现 |
|---|---|
| RPC 框架通信 | Dubbo（默认 netty transport）、gRPC-java |
| 消息队列 | RocketMQ remoting、Kafka client 的网络层 |
| 网关/代理 | Spring Cloud Gateway（reactor-netty）、Zuul 2 |
| 即时通讯 | IM 长连接网关、推送服务 |
| IoT 设备接入 | EMQX（MQTT broker）、私有 TCP 协议网关 |
| 大数据/存储 | Elasticsearch 传输层、Spark RPC |
| 游戏/行情 | 长连接低延迟推送 |

**选型口径**：请求-响应型业务用 HTTP/Spring MVC 即可，不要为了"高性能"上 netty；
当需要**长连接 + 服务端主动推送 + 高并发连接数**（万级以上）时才是 netty 的战场。

## 7. 面试重点速查

**Q1：netty 的线程模型？**
主从 Reactor 多线程模型：bossGroup 负责 accept，workerGroup 负责读写；一个 Channel 绑定一个 EventLoop，
其生命周期内所有 IO 事件都在同一个线程串行处理（无锁化）。业务逻辑耗时时应扔到业务线程池，
不要阻塞 EventLoop（阻塞会导致同 EventLoop 上所有 Channel 卡死，经典事故题）。

**Q2：什么是粘包/半包？怎么解决？**
TCP 字节流无消息边界。四种方案：定长、分隔符、长度字段（LengthFieldBasedFrameDecoder）、
自定义解码。netty 在解码器层统一解决，业务 handler 拿到的永远是完整消息。

**Q3：ByteBuf 相比 ByteBuffer 的优势？**
读写指针分离（无需 flip）；池化减少 GC；引用计数管理堆外内存生命周期；
支持堆内/堆外/复合缓冲。注意 release() 与泄漏检测。

**Q4：netty 零拷贝指什么？**
多层含义：①堆外内存 DirectBuffer，避免 JVM 堆与内核缓冲区之间的拷贝；
②CompositeByteBuf 聚合多个 Buffer 不做内存拷贝；③`Unpooled.wrappedBuffer()` 包装不复制；
④`FileRegion` 封装 `FileChannel.transferTo()`（操作系统 sendfile 系统调用）。

**Q5：EventLoop 和 Channel 的关系？**
N 个 Channel 注册到一个 EventLoop；一个 EventLoop 一个线程 + 一个 Selector；
Channel 的一生只属于一个 EventLoop，因此 handler 里不加锁也能保证单 channel 事件串行。

**Q6：netty 怎么解决 JDK 空轮询 bug？**
epoll select 队列为空却返回的 bug，netty 计数检测（512 次阈值），命中后重建 Selector。

**Q7：长连接的心跳方案？**
IdleStateHandler 空闲检测 + 应用层 PING/PONG；客户端写空闲发心跳，服务端读空闲超时踢连接。
比 TCP keepalive 可控。MQTT/Sentinel/Seata 等协议都自带心跳。

**Q8：写数据 writeAndFlush 的线程安全性？**
任意线程调用都安全：netty 把写操作包装成任务丢进该 channel 的 EventLoop 队列执行。
这也是本项目 echo demo 里"HTTP 线程直接向所有客户端推送"的原理。

**Q9：netty 和 Spring WebFlux / Spring MVC 的关系？**
Spring MVC 基于 Servlet（Tomcat/Jetty，BIO/NIO 容器线程池模型）；
WebFlux 底层 reactor-netty（netty + Reactor 响应式流），事件驱动少量线程扛高并发 IO 密集场景。
Spring Cloud Gateway 必须是 WebFlux。

**Q10：如何实现一个自定义协议服务端？**
①定协议（魔数/版本/长度/指令/负载，长度字段解决粘包）；②编解码器（ByteToMessageDecoder +
MessageToByteEncoder）；③pipeline 编排：拆帧→解码→心跳→业务分发；④连接管理（ChannelManager +
IdleStateHandler 清理）；⑤graceful shutdown（shutdownGracefully）。本项目的 MiniMqttBroker 就是
按这个套路用官方 mqtt 编解码器实现的，可作为自己写协议服务端的模板。

## 8. 相关文档

- Kafka / Seata demo：`doc/cloud/09-kafka.md`、`doc/cloud/08-seata.md`、`doc/cloud/12-demo-kafka-seata.md`
- 前端操作页：系统菜单「辅助工具 → 云能力Demo」
- 代码：`src/main/java/cn/trimdata/sjsj/demo/netty/`

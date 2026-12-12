package cn.trimdata.sjsj.demo.netty;

import io.netty.bootstrap.Bootstrap;
import io.netty.channel.Channel;
import io.netty.channel.ChannelHandlerContext;
import io.netty.channel.ChannelInitializer;
import io.netty.channel.ChannelOption;
import io.netty.channel.EventLoopGroup;
import io.netty.channel.SimpleChannelInboundHandler;
import io.netty.channel.nio.NioEventLoopGroup;
import io.netty.channel.socket.SocketChannel;
import io.netty.channel.socket.nio.NioSocketChannel;
import io.netty.handler.codec.mqtt.MqttConnectMessage;
import io.netty.handler.codec.mqtt.MqttConnectPayload;
import io.netty.handler.codec.mqtt.MqttConnectVariableHeader;
import io.netty.handler.codec.mqtt.MqttDecoder;
import io.netty.handler.codec.mqtt.MqttEncoder;
import io.netty.handler.codec.mqtt.MqttFixedHeader;
import io.netty.handler.codec.mqtt.MqttMessage;
import io.netty.handler.codec.mqtt.MqttMessageType;
import io.netty.handler.codec.mqtt.MqttMessageIdVariableHeader;
import io.netty.handler.codec.mqtt.MqttPublishMessage;
import io.netty.handler.codec.mqtt.MqttPublishVariableHeader;
import io.netty.handler.codec.mqtt.MqttQoS;
import io.netty.handler.codec.mqtt.MqttSubscribeMessage;
import io.netty.handler.codec.mqtt.MqttSubscribePayload;
import io.netty.handler.codec.mqtt.MqttTopicSubscription;
import io.netty.util.CharsetUtil;

import java.nio.charset.StandardCharsets;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.function.BiConsumer;

/**
 * 基于 netty 的极简 MQTT 客户端（demo 级，仅 QoS 0）：
 * - 作为 broker 的「内置接收端」订阅 `#`，把 broker 路由出来的每条消息回传给调用方；
 *   由此形成完整闭环：页面发布 → broker 路由 → TCP loopback → 客户端收到 → 页面展示，
 *   全程走真实 MQTT 协议（连接、订阅确认、发布），而不是内存直调。
 * - 也提供一次性 publish 能力，演示「连接-发布-断开」的短连接模式。
 */
public class MiniMqttClient {

    private EventLoopGroup group;
    private volatile Channel channel;

    public boolean isConnected() {
        return channel != null && channel.isActive();
    }

    /**
     * 建立长连接并订阅指定主题（demo 用 # 通配全部）。
     * @param onMessage 收到消息回调：(topic, payload)
     */
    public synchronized void connect(String host, int port, String clientId, String topic,
                                     BiConsumer<String, String> onMessage) {
        if (isConnected()) {
            return;
        }
        // 客户端启动类是 Bootstrap（区别于服务端的 ServerBootstrap）：只需要一个线程组，
        // 没有 boss/worker 之分，连接的读写全在这一个组里处理
        group = new NioEventLoopGroup(1);
        Bootstrap b = new Bootstrap()
                .group(group)
                // 客户端通道类型：NioSocketChannel 对应 JDK NIO 的 SocketChannel
                .channel(NioSocketChannel.class)
                // TCP 连接超时：三次握手超过 5 秒即失败，避免无限等待
                .option(ChannelOption.CONNECT_TIMEOUT_MILLIS, 5000)
                .handler(new ChannelInitializer<SocketChannel>() {
                    @Override
                    protected void initChannel(SocketChannel ch) {
                        // 与 broker 端完全相同的编解码器组合：两边说同一种「MQTT 语言」
                        ch.pipeline().addLast(new MqttDecoder(256 * 1024))
                                .addLast(MqttEncoder.INSTANCE)
                                .addLast(new MqttClientHandler(topic, onMessage));
                    }
                });
        // connect 异步发起 TCP 连接，syncUninterruptibly() 等到三次握手完成才返回
        channel = b.connect(host, port).syncUninterruptibly().channel();
    }

    /**
     * 发送 PINGREQ 心跳报文（覆盖 broker 的 PINGREQ/PINGRESP 分支，考点 Q7 协议自带心跳）。
     * 真实客户端会按 keepalive 周期自动发；demo 由页面按钮手动触发一次。
     * @return false=未连接；true=已发出，broker 的 PINGRESP 通过 onMessage 回调展示
     */
    public boolean ping() {
        if (!isConnected()) {
            return false;
        }
        // PINGREQ 是 MQTT 里最简单的报文：只有 2 字节固定头（类型 0xC0 + 剩余长度 0）
        channel.writeAndFlush(new MqttMessage(new MqttFixedHeader(
                MqttMessageType.PINGREQ, false, MqttQoS.AT_MOST_ONCE, false, 0)));
        return true;
    }

    public synchronized void disconnect() {
        if (channel != null) {
            channel.close().syncUninterruptibly();
            channel = null;
        }
        if (group != null) {
            group.shutdownGracefully();
            group = null;
        }
    }

    /**
     * 短连接一次性发布：CONNECT → CONNACK → PUBLISH → DISCONNECT。
     * 真实生产一般使用长连接 + 连接池/复用（如 Paho、HiveMQ client）。
     */
    public static Map<String, Object> publishOnce(String host, int port, String clientId,
                                                  String topic, String payload) {
        long start = System.currentTimeMillis();
        EventLoopGroup group = new NioEventLoopGroup(1);
        try {
            Bootstrap b = new Bootstrap()
                    .group(group)
                    .channel(NioSocketChannel.class)
                    .option(ChannelOption.CONNECT_TIMEOUT_MILLIS, 5000)
                    .handler(new ChannelInitializer<SocketChannel>() {
                        @Override
                        protected void initChannel(SocketChannel ch) {
                            ch.pipeline().addLast(new MqttDecoder(256 * 1024))
                                    .addLast(MqttEncoder.INSTANCE)
                                    .addLast(new OneShotPublishHandler(topic, payload));
                        }
                    });
            Channel ch = b.connect(host, port).syncUninterruptibly().channel();
            // closeFuture 在连接关闭时完成；阻塞等它 = 等「发布 → 断开」整个流程跑完
            ch.closeFuture().syncUninterruptibly();
        } finally {
            group.shutdownGracefully();
        }
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("topic", topic);
        result.put("payload", payload);
        result.put("costMs", System.currentTimeMillis() - start);
        result.put("tip", "已通过真实 MQTT 协议发布，稍后刷新消息列表查看 broker 与接收端记录");
        return result;
    }

    /**
     * 订阅型处理器：CONNECT → 订阅 → 接收消息回调。
     * 客户端侧状态机（与服务端是镜像关系）：
     * channelActive（TCP 通了）→ 发 CONNECT；收到 CONNACK → 发 SUBSCRIBE；
     * 之后 broker 路由的 PUBLISH 不断到达 → 触发 onMessage 回调。
     * 注意回调是在 netty EventLoop 线程上执行的，回调里更新的共享集合
     * 必须线程安全（如 Controller 里的 synchronizedList）。
     */
    private static class MqttClientHandler extends SimpleChannelInboundHandler<MqttMessage> {
        private final String topic;
        private final BiConsumer<String, String> onMessage;

        MqttClientHandler(String topic, BiConsumer<String, String> onMessage) {
            this.topic = topic;
            this.onMessage = onMessage;
        }

        @Override
        public void channelActive(ChannelHandlerContext ctx) {
            // 连接建立即发送 CONNECT 报文（MQTT 4.0，cleanSession，心跳 60s）。
            //
            // 【MqttFixedHeader 5 个参数】所有 MQTT 报文共有的固定头（MQTT 二进制协议第一段）：
            //   1 messageType      报文类型，共 14 种（CONNECT/CONNACK/SUBSCRIBE/SUBACK/
            //                      PUBLISH/PUBACK/PINGREQ/DISCONNECT…），见 MqttMessageType 枚举
            //   2 isDup            重发标志：仅 QoS1/2 的 PUBLISH 重发时为 true，其余恒 false
            //   3 qos              报文自身 QoS 三档（考点：QoS 语义）
            //                      AT_MOST_ONCE(0)=最多一次，发完不确认，可能丢
            //                      AT_LEAST_ONCE(1)=至少一次，PUBACK 确认，可能重
            //                      EXACTLY_ONCE(2)=恰好一次，四次握手，最贵
            //   4 isRetain         保留标志：true 时 broker 存住这条消息，新订阅者连上立即收到
            //   5 remainingLength  剩余长度字节数，MqttEncoder 编码时自动计算，手动传 0 即可
            //
            // 【MqttConnectVariableHeader 9 个参数】可变头（协商本次连接的行为）：
            //   "MQTT"  协议名；  4  协议级别（4=MQTT 3.1.1，3=MQTT 3.1）
            //   false   userNameFlag   payload 是否带用户名
            //   false   passwordFlag   payload 是否带密码
            //   false   willFlag       是否带遗嘱（客户端异常断线时 broker 替它发的最后一条消息）
            //   0       willQos        遗嘱的 QoS（willFlag=false 时无意义）
            //   false   willRetain     遗嘱是否为保留消息
            //   true    cleanSession   不恢复上次断线时的会话（订阅/未确认消息不保留）
            //   60      keepAlive      心跳间隔秒：超过 1.5 倍该时间没发任何报文，broker 判定
            //                          掉线断开（考点 Q7「协议自带心跳」，对应 broker 的 PINGREQ 分支）
            ctx.writeAndFlush(new MqttConnectMessage(
                    new MqttFixedHeader(MqttMessageType.CONNECT, false, MqttQoS.AT_MOST_ONCE, false, 0),
                    new MqttConnectVariableHeader("MQTT", 4, false, false, false, 0, false, true, 60),
                    // 【MqttConnectPayload 5 个参数】载荷：clientId、willTopic、willMessage、
                    // userName、password。willFlag=false → will 两项传空串占位；
                    // userNameFlag/passwordFlag=false → 后两项也传空串。
                    // 注意：netty 4.1.92 的 MqttConnectPayload 构造器对 willMessage 无条件 getBytes，
                    // 传 null 会 NPE 导致连接建立即断开，will 相关字段必须传空串
                    new MqttConnectPayload("sjsj-mqtt-recorder", "", "", "", "")));
        }

        @Override
        protected void channelRead0(ChannelHandlerContext ctx, MqttMessage msg) {
            // MqttDecoder 已把 TCP 字节流解码成协议对象，这里按报文类型走客户端状态机；
            // 客户端与 broker 是镜像状态机：客户端等 CONNACK，broker 等 CONNECT。
            switch (msg.fixedHeader().messageType()) {
                case CONNACK:
                    // CONNACK = 固定头 + MqttConnAckVariableHeader（返回码, sessionPresent）：
                    //   返回码 0x00=接受连接，0x01~0x05=各种拒绝（协议版本不支持、clientId 违规等）；
                    //   sessionPresent=true 表示 broker 保留了上次断线时的会话（仅 cleanSession=false）
                    // 收到连接确认后立即订阅：
                    ctx.writeAndFlush(new MqttSubscribeMessage(
                            // 协议规定 SUBSCRIBE 报文自身必须 QoS1（无论订阅的 QoS 是几）
                            new MqttFixedHeader(MqttMessageType.SUBSCRIBE, false, MqttQoS.AT_LEAST_ONCE, false, 0),
                            // 报文 ID：QoS>0 的报文才有，用于请求/响应配对（SUBSCRIBE 的 1 ↔ SUBACK 回同 ID）
                            MqttMessageIdVariableHeader.from(1),
                            // 载荷：订阅列表，一次可订阅多个主题，每个主题单独指定期望 QoS
                            new MqttSubscribePayload(Collections.singletonList(
                                    new MqttTopicSubscription(topic, MqttQoS.AT_MOST_ONCE)))));
                    break;
                case PUBLISH: {
                    // broker 路由出来的消息：variableHeader 带主题名，content() 是 ByteBuf 载荷
                    MqttPublishMessage pm = (MqttPublishMessage) msg;
                    String payload = pm.content().toString(CharsetUtil.UTF_8);
                    onMessage.accept(pm.variableHeader().topicName(), payload);
                    break;
                }
                case PINGRESP:
                    // 心跳应答：页面「心跳测试」按钮触发 PINGREQ 后，这里能观测到 broker 的 PONG
                    onMessage.accept("sys/ping", "PONG（broker 心跳应答，PINGREQ/PINGRESP 闭环完成）");
                    break;
                default:
                    // SUBACK 等其余报文 demo 不关心，静默忽略
                    break;
            }
        }

        @Override
        public void exceptionCaught(ChannelHandlerContext ctx, Throwable cause) {
            cause.printStackTrace();
            ctx.close();
        }
    }

    /** 一次性发布处理器：CONNACK 后发布再断开（页面入口 /mqtt/publishOnce 可完整测试） */
    private static class OneShotPublishHandler extends SimpleChannelInboundHandler<MqttMessage> {
        private final String topic;
        private final String payload;

        OneShotPublishHandler(String topic, String payload) {
            this.topic = topic;
            this.payload = payload;
        }

        // channelActive 在 TCP 三次握手完成时触发（此刻还没发 MQTT 层的 CONNECT），
        // 协议层握手从这里开始
        @Override
        public void channelActive(ChannelHandlerContext ctx) {
            ctx.writeAndFlush(new MqttConnectMessage(
                    new MqttFixedHeader(MqttMessageType.CONNECT, false, MqttQoS.AT_MOST_ONCE, false, 0),
                    new MqttConnectVariableHeader("MQTT", 4, false, false, false, 0, false, true, 60),
                    new MqttConnectPayload("sjsj-mqtt-publisher", "", "", "", "")));
        }

        @Override
        protected void channelRead0(ChannelHandlerContext ctx, MqttMessage msg) {
            if (msg.fixedHeader().messageType() == MqttMessageType.CONNACK) {
                // 收到 CONNACK 后发布。PUBLISH 报文 = 固定头 + MqttPublishVariableHeader(主题, 报文ID)
                // + ByteBuf 载荷；QoS0 没有确认机制，报文 ID 填 0 即可。
                // Unpooled.wrappedBuffer() 把 byte[] 包装成 ByteBuf 且不复制内存 —— 考点 Q4 零拷贝
                // 第③种含义；broker 端 route() 的 retainedDuplicate() 是同一考点的另一种用法。
                ctx.writeAndFlush(new MqttPublishMessage(
                        new MqttFixedHeader(MqttMessageType.PUBLISH, false, MqttQoS.AT_MOST_ONCE, false, 0),
                        new MqttPublishVariableHeader(topic, 0),
                        io.netty.buffer.Unpooled.wrappedBuffer(payload.getBytes(StandardCharsets.UTF_8))))
                        .addListener(f -> {
                            // writeAndFlush 返回 ChannelFuture，addListener 注册写完成回调 ——
                            // netty「全异步」的典型写法（同步写法对应 .sync() 阻塞）。
                            // 发布完成后发 DISCONNECT 报文并关闭连接
                            ctx.writeAndFlush(new MqttMessage(new MqttFixedHeader(
                                    MqttMessageType.DISCONNECT, false, MqttQoS.AT_MOST_ONCE, false, 0)));
                            ctx.close();
                        });
            }
        }

        @Override
        public void exceptionCaught(ChannelHandlerContext ctx, Throwable cause) {
            ctx.close();
        }
    }
}

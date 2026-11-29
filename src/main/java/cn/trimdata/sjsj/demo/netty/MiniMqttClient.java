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
import io.netty.handler.codec.mqtt.MqttConnAckMessage;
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
        group = new NioEventLoopGroup(1);
        Bootstrap b = new Bootstrap()
                .group(group)
                .channel(NioSocketChannel.class)
                .option(ChannelOption.CONNECT_TIMEOUT_MILLIS, 5000)
                .handler(new ChannelInitializer<SocketChannel>() {
                    @Override
                    protected void initChannel(SocketChannel ch) {
                        ch.pipeline().addLast(new MqttDecoder(256 * 1024))
                                .addLast(MqttEncoder.INSTANCE)
                                .addLast(new MqttClientHandler(topic, onMessage));
                    }
                });
        channel = b.connect(host, port).syncUninterruptibly().channel();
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

    /** 订阅型处理器：CONNECT → 订阅 → 接收消息回调 */
    private static class MqttClientHandler extends SimpleChannelInboundHandler<MqttMessage> {
        private final String topic;
        private final BiConsumer<String, String> onMessage;

        MqttClientHandler(String topic, BiConsumer<String, String> onMessage) {
            this.topic = topic;
            this.onMessage = onMessage;
        }

        @Override
        public void channelActive(ChannelHandlerContext ctx) {
            // 连接建立即发送 CONNECT 报文（MQTT 4.0，cleanSession，心跳 60s）
            ctx.writeAndFlush(new MqttConnectMessage(
                    new MqttFixedHeader(MqttMessageType.CONNECT, false, MqttQoS.AT_MOST_ONCE, false, 0),
                    new MqttConnectVariableHeader("MQTT", 4, false, false, false, 0, false, true, 60),
                    // 注意：netty 4.1.92 的 MqttConnectPayload 构造器对 willMessage 无条件 getBytes，
                    // 传 null 会 NPE 导致连接建立即断开，will 相关字段必须传空串
                    new MqttConnectPayload("sjsj-mqtt-recorder", "", "", "", "")));
        }

        @Override
        protected void channelRead0(ChannelHandlerContext ctx, MqttMessage msg) {
            switch (msg.fixedHeader().messageType()) {
                case CONNACK:
                    // 收到连接确认后立即订阅
                    ctx.writeAndFlush(new MqttSubscribeMessage(
                            new MqttFixedHeader(MqttMessageType.SUBSCRIBE, false, MqttQoS.AT_LEAST_ONCE, false, 0),
                            MqttMessageIdVariableHeader.from(1),
                            new MqttSubscribePayload(Collections.singletonList(
                                    new MqttTopicSubscription(topic, MqttQoS.AT_MOST_ONCE)))));
                    break;
                case PUBLISH: {
                    MqttPublishMessage pm = (MqttPublishMessage) msg;
                    String payload = pm.content().toString(CharsetUtil.UTF_8);
                    onMessage.accept(pm.variableHeader().topicName(), payload);
                    break;
                }
                default:
                    break;
            }
        }

        @Override
        public void exceptionCaught(ChannelHandlerContext ctx, Throwable cause) {
            cause.printStackTrace();
            ctx.close();
        }
    }

    /** 一次性发布处理器：CONNACK 后发布再断开 */
    private static class OneShotPublishHandler extends SimpleChannelInboundHandler<MqttMessage> {
        private final String topic;
        private final String payload;

        OneShotPublishHandler(String topic, String payload) {
            this.topic = topic;
            this.payload = payload;
        }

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
                ctx.writeAndFlush(new MqttPublishMessage(
                        new MqttFixedHeader(MqttMessageType.PUBLISH, false, MqttQoS.AT_MOST_ONCE, false, 0),
                        new MqttPublishVariableHeader(topic, 0),
                        io.netty.buffer.Unpooled.wrappedBuffer(payload.getBytes(StandardCharsets.UTF_8))))
                        .addListener(f -> {
                            // 发布完成后断开：DISCONNECT 报文 + 关闭连接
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

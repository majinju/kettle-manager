package cn.benma666.sjsj.demo.netty;

import io.netty.bootstrap.ServerBootstrap;
import io.netty.buffer.ByteBuf;
import io.netty.buffer.Unpooled;
import io.netty.channel.Channel;
import io.netty.channel.ChannelHandlerContext;
import io.netty.channel.ChannelInitializer;
import io.netty.channel.EventLoopGroup;
import io.netty.channel.SimpleChannelInboundHandler;
import io.netty.channel.nio.NioEventLoopGroup;
import io.netty.channel.socket.SocketChannel;
import io.netty.channel.socket.nio.NioServerSocketChannel;
import io.netty.handler.codec.mqtt.MqttConnAckMessage;
import io.netty.handler.codec.mqtt.MqttConnAckVariableHeader;
import io.netty.handler.codec.mqtt.MqttConnectMessage;
import io.netty.handler.codec.mqtt.MqttConnectReturnCode;
import io.netty.handler.codec.mqtt.MqttDecoder;
import io.netty.handler.codec.mqtt.MqttEncoder;
import io.netty.handler.codec.mqtt.MqttFixedHeader;
import io.netty.handler.codec.mqtt.MqttMessage;
import io.netty.handler.codec.mqtt.MqttMessageType;
import io.netty.handler.codec.mqtt.MqttMessageIdVariableHeader;
import io.netty.handler.codec.mqtt.MqttPublishMessage;
import io.netty.handler.codec.mqtt.MqttPublishVariableHeader;
import io.netty.handler.codec.mqtt.MqttQoS;
import io.netty.handler.codec.mqtt.MqttSubAckMessage;
import io.netty.handler.codec.mqtt.MqttSubAckPayload;
import io.netty.handler.codec.mqtt.MqttSubscribeMessage;
import io.netty.handler.codec.mqtt.MqttSubscribePayload;
import io.netty.handler.codec.mqtt.MqttTopicSubscription;
import io.netty.util.CharsetUtil;

import java.nio.charset.StandardCharsets;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArraySet;

/**
 * 基于 netty codec-mqtt 实现的轻量 MQTT Broker（demo 级，仅支持 QoS 0）：
 * - 完整处理 MQTT 协议握手：CONNECT→CONNACK、SUBSCRIBE→SUBACK、PUBLISH、PINGREQ→PINGRESP、DISCONNECT；
 * - 支持主题通配符订阅：`+` 单层、`#` 多层；
 * - 消息路由：客户端 PUBLISH 到来的消息转发给所有匹配订阅者（含内置接收客户端）；
 * - 内存环形列表记录最近收发的消息，供 demo 页面展示。
 *
 * 这类「自定义协议 TCP 服务端」的骨架可直接平移到：私有 TCP 协议网关、
 * IoT 设备接入（EMQX 的最小实现）、实时行情通道等场景。
 */
public class MiniMqttBroker {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("HH:mm:ss");

    /** 内置接收客户端订阅的通配主题 */
    public static final String RECORDER_TOPIC = "#";

    private static volatile MiniMqttBroker instance;

    private EventLoopGroup bossGroup;
    private EventLoopGroup workerGroup;
    private volatile Channel serverChannel;
    private int port;

    /** 订阅表：订阅模式(pattern) -> 订阅该模式的客户端连接 */
    private final Map<String, CopyOnWriteArraySet<Channel>> subscriptions = new ConcurrentHashMap<>();
    /** 最近经过 broker 的消息（发布/接收记录），仅内存保存，重启清空 */
    private final List<Map<String, Object>> messages = Collections.synchronizedList(new ArrayList<>());

    public static MiniMqttBroker getInstance() {
        if (instance == null) {
            synchronized (MiniMqttBroker.class) {
                if (instance == null) {
                    instance = new MiniMqttBroker();
                }
            }
        }
        return instance;
    }

    public synchronized Map<String, Object> start(int port) throws InterruptedException {
        Map<String, Object> result = new LinkedHashMap<>();
        if (isRunning()) {
            result.put("status", "already-running");
            result.put("port", this.port);
            return result;
        }
        bossGroup = new NioEventLoopGroup(1);
        workerGroup = new NioEventLoopGroup();
        ServerBootstrap b = new ServerBootstrap()
                .group(bossGroup, workerGroup)
                .channel(NioServerSocketChannel.class)
                .childOption(io.netty.channel.ChannelOption.SO_KEEPALIVE, true)
                .childHandler(new ChannelInitializer<SocketChannel>() {
                    @Override
                    protected void initChannel(SocketChannel ch) {
                        // netty 官方 mqtt 编解码器：MqttDecoder 负责 MQTT 二进制协议解码，
                        // MqttEncoder 负责编码，业务 handler 直接面对协议对象
                        ch.pipeline().addLast(new MqttDecoder(256 * 1024))
                                .addLast(MqttEncoder.INSTANCE)
                                .addLast(new MqttBrokerHandler());
                    }
                });
        serverChannel = b.bind(port).sync().channel();
        this.port = port;
        log("[broker] MQTT 服务端已启动，端口 " + port);
        result.put("status", "started");
        result.put("port", port);
        result.put("tip", "可用任意 MQTT 客户端（mosquitto_sub 等）连接 " + port
                + " 端口测试，页面内置接收客户端已订阅 # 主题");
        return result;
    }

    public synchronized Map<String, Object> stop() {
        Map<String, Object> result = new LinkedHashMap<>();
        if (!isRunning()) {
            result.put("status", "not-running");
            return result;
        }
        serverChannel.close().syncUninterruptibly();
        for (CopyOnWriteArraySet<Channel> set : subscriptions.values()) {
            for (Channel ch : set) {
                ch.close().syncUninterruptibly();
            }
        }
        subscriptions.clear();
        bossGroup.shutdownGracefully();
        workerGroup.shutdownGracefully();
        bossGroup = null;
        workerGroup = null;
        serverChannel = null;
        log("[broker] MQTT 服务端已停止");
        result.put("status", "stopped");
        return result;
    }

    public boolean isRunning() {
        return serverChannel != null && serverChannel.isActive();
    }

    public int getPort() {
        return port;
    }

    public int getSubscriptionCount() {
        int count = 0;
        for (CopyOnWriteArraySet<Channel> set : subscriptions.values()) {
            count += set.size();
        }
        return count;
    }

    /** broker 内部发布的消息：路由给所有匹配订阅者 */
    public void publish(String topic, String payload) {
        log("[publish] " + topic + " : " + payload);
        route(topic, payload);
    }

    /** 把消息转发给所有匹配订阅模式的客户端（真实 MQTT 路由） */
    private void route(String topic, String payload) {
        ByteBuf content = Unpooled.wrappedBuffer(payload.getBytes(StandardCharsets.UTF_8));
        for (Map.Entry<String, CopyOnWriteArraySet<Channel>> entry : subscriptions.entrySet()) {
            if (!topicMatch(entry.getKey(), topic)) {
                continue;
            }
            for (Channel ch : entry.getValue()) {
                if (ch.isActive()) {
                    ch.writeAndFlush(new MqttPublishMessage(
                            new MqttFixedHeader(MqttMessageType.PUBLISH, false, MqttQoS.AT_MOST_ONCE, false, 0),
                            new MqttPublishVariableHeader(topic, 0), content.retainedDuplicate()));
                }
            }
        }
    }

    public List<Map<String, Object>> getMessages() {
        synchronized (messages) {
            return new ArrayList<>(messages);
        }
    }

    private void log(String text) {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("time", LocalDateTime.now().format(FMT));
        item.put("text", text);
        messages.add(item);
        while (messages.size() > 50) {
            messages.remove(0);
        }
    }

    /**
     * MQTT 主题匹配：支持 `+`（单层通配）与 `#`（多层通配）。
     * 例如模式 a/+/c 匹配 a/b/c；模式 a/# 匹配 a/b/c、a/b、a。
     */
    public static boolean topicMatch(String pattern, String topic) {
        String[] ps = pattern.split("/", -1);
        String[] ts = topic.split("/", -1);
        for (int i = 0; i < ps.length; i++) {
            if ("#".equals(ps[i])) {
                return true;
            }
            if (i >= ts.length) {
                return false;
            }
            if ("+".equals(ps[i])) {
                continue;
            }
            if (!ps[i].equals(ts[i])) {
                return false;
            }
        }
        return ps.length == ts.length;
    }

    /** MQTT 协议处理器：只处理 QoS 0，握手与心跳实现保持最小可用 */
    private class MqttBrokerHandler extends SimpleChannelInboundHandler<MqttMessage> {

        @Override
        protected void channelRead0(ChannelHandlerContext ctx, MqttMessage msg) {
            MqttMessageType type = msg.fixedHeader().messageType();
            switch (type) {
                case CONNECT:
                    // 回 CONNACK 接受连接；生产级实现还需校验 clientId、鉴权、会话保持等
                    ctx.writeAndFlush(new MqttConnAckMessage(
                            new MqttFixedHeader(MqttMessageType.CONNACK, false, MqttQoS.AT_MOST_ONCE, false, 0),
                            new MqttConnAckVariableHeader(MqttConnectReturnCode.CONNECTION_ACCEPTED, false)));
                    break;
                case SUBSCRIBE: {
                    MqttSubscribeMessage sm = (MqttSubscribeMessage) msg;
                    List<Integer> granted = new ArrayList<>();
                    for (MqttTopicSubscription ts : sm.payload().topicSubscriptions()) {
                        subscriptions.computeIfAbsent(ts.topicName(),
                                k -> new CopyOnWriteArraySet<>()).add(ctx.channel());
                        granted.add(MqttQoS.AT_MOST_ONCE.value());
                        log("[subscribe] " + ctx.channel().remoteAddress() + " 订阅 " + ts.topicName());
                    }
                    ctx.writeAndFlush(new MqttSubAckMessage(
                            new MqttFixedHeader(MqttMessageType.SUBACK, false, MqttQoS.AT_MOST_ONCE, false, 0),
                            sm.variableHeader(), new MqttSubAckPayload(granted)));
                    break;
                }
                case PUBLISH: {
                    MqttPublishMessage pm = (MqttPublishMessage) msg;
                    String topic = pm.variableHeader().topicName();
                    String payload = pm.content().toString(CharsetUtil.UTF_8);
                    publish(topic, payload);
                    break;
                }
                case PINGREQ:
                    // 心跳：必须回 PINGRESP，否则客户端会判定连接断开
                    ctx.writeAndFlush(new MqttMessage(
                            new MqttFixedHeader(MqttMessageType.PINGRESP, false, MqttQoS.AT_MOST_ONCE, false, 0)));
                    break;
                case DISCONNECT:
                    ctx.close();
                    break;
                default:
                    // PUBACK/UNSUBSCRIBE 等 QoS1/2 与取消订阅消息 demo 不处理
                    break;
            }
        }

        @Override
        public void channelInactive(ChannelHandlerContext ctx) {
            for (CopyOnWriteArraySet<Channel> set : subscriptions.values()) {
                set.remove(ctx.channel());
            }
            log("[连接] " + ctx.channel().remoteAddress() + " 断开");
        }

        @Override
        public void exceptionCaught(ChannelHandlerContext ctx, Throwable cause) {
            log("[异常] " + ctx.channel().remoteAddress() + " : " + cause.getMessage());
            ctx.close();
        }
    }
}

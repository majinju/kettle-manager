package cn.trimdata.sjsj.demo.netty;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.context.annotation.Profile;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Netty 演示（cloud profile 生效）：把「TCP 广播服务端」与「轻量 MQTT Broker」
 * 的生命周期管理和操作全部暴露为 HTTP 接口，供前端「云能力Demo」页面操作。
 *
 * 1) TCP 广播服务端（echo）：
 *    GET /sjsj-ht/demo/netty/echo/start?port=18881  启动
 *    GET /sjsj-ht/demo/netty/echo/stop              停止
 *    GET /sjsj-ht/demo/netty/echo/send?msg=xxx      HTTP 触发向所有在线 TCP 客户端推送
 *    GET /sjsj-ht/demo/netty/echo/messages          最近消息列表
 * 2) 轻量 MQTT Broker：
 *    GET /sjsj-ht/demo/netty/mqtt/start?port=18883  启动 broker + 内置订阅客户端(#)
 *    GET /sjsj-ht/demo/netty/mqtt/stop              停止
 *    GET /sjsj-ht/demo/netty/mqtt/publish?topic=a/b&msg=hello
 *                                                   broker 内部发布（路由给所有订阅者）
 *    GET /sjsj-ht/demo/netty/mqtt/publishOnce?topic=a/b&msg=hello
 *                                                   以真实 MQTT 客户端短连接发布一次
 *    GET /sjsj-ht/demo/netty/mqtt/messages          broker 日志 + 内置客户端收到的消息
 *
 * 注意：18881/18883 端口在应用容器内监听，容器未做端口映射时外部无法直连，
 * 但「页面发布 → broker 路由 → 内置客户端 TCP loopback 接收」的闭环在容器内完成，
 * demo 页面即可完整演示；如需外部 mosquitto_sub 等客户端接入，给容器加端口映射即可。
 */
@RestController
@RequestMapping("/demo/netty")
@Profile("cloud")
public class NettyDemoController {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("HH:mm:ss");

    /** 内置 MQTT 接收客户端（订阅 #，接收 broker 路由出来的消息） */
    private MiniMqttClient recorder;

    /** 内置接收客户端收到的消息，仅内存保存，重启清空 */
    private final List<Map<String, Object>> mqttReceived = Collections.synchronizedList(new ArrayList<>());

    // ==================== 状态 ====================

    @GetMapping("/status")
    public Map<String, Object> status() {
        Map<String, Object> result = new LinkedHashMap<>();
        NettyEchoServer echo = NettyEchoServer.getInstance();
        MiniMqttBroker broker = MiniMqttBroker.getInstance();
        Map<String, Object> echoInfo = new LinkedHashMap<>();
        echoInfo.put("running", echo.isRunning());
        echoInfo.put("clients", echo.getClientCount());
        result.put("echo", echoInfo);
        Map<String, Object> mqttInfo = new LinkedHashMap<>();
        mqttInfo.put("running", broker.isRunning());
        mqttInfo.put("subscriptions", broker.getSubscriptionCount());
        mqttInfo.put("recorderConnected", recorder != null && recorder.isConnected());
        result.put("mqtt", mqttInfo);
        return result;
    }

    // ==================== TCP 广播服务端 ====================

    @GetMapping("/echo/start")
    public Map<String, Object> echoStart(@RequestParam(defaultValue = "18881") int port)
            throws InterruptedException {
        return NettyEchoServer.getInstance().start(port);
    }

    @GetMapping("/echo/stop")
    public Map<String, Object> echoStop() {
        return NettyEchoServer.getInstance().stop();
    }

    @GetMapping("/echo/send")
    public Map<String, Object> echoSend(@RequestParam(defaultValue = "hello-netty") String msg) {
        Map<String, Object> result = new LinkedHashMap<>();
        if (!NettyEchoServer.getInstance().isRunning()) {
            result.put("error", "echo 服务端未启动，请先调用 /demo/netty/echo/start");
            return result;
        }
        result.put("pushed", NettyEchoServer.getInstance().send(msg));
        result.put("msg", msg);
        return result;
    }

    @GetMapping("/echo/messages")
    public Map<String, Object> echoMessages() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("running", NettyEchoServer.getInstance().isRunning());
        result.put("clients", NettyEchoServer.getInstance().getClientCount());
        result.put("messages", NettyEchoServer.getInstance().getMessages());
        return result;
    }

    // ==================== 轻量 MQTT Broker ====================

    @GetMapping("/mqtt/start")
    public Map<String, Object> mqttStart(@RequestParam(defaultValue = "18883") int port)
            throws InterruptedException {
        Map<String, Object> result = MiniMqttBroker.getInstance().start(port);
        if (!"started".equals(result.get("status"))) {
            return result;
        }
        // 启动内置接收客户端：真实 MQTT 协议连接 broker 并订阅 #，形成收发闭环
        recorder = new MiniMqttClient();
        recorder.connect("127.0.0.1", port, "sjsj-mqtt-recorder", MiniMqttBroker.RECORDER_TOPIC,
                (topic, payload) -> {
                    Map<String, Object> item = new LinkedHashMap<>();
                    item.put("time", LocalDateTime.now().format(FMT));
                    item.put("source", "recorder(127.0.0.1 TCP)");
                    item.put("topic", topic);
                    item.put("payload", payload);
                    mqttReceived.add(item);
                    while (mqttReceived.size() > 50) {
                        mqttReceived.remove(0);
                    }
                });
        result.put("recorder", "已通过真实 MQTT 协议连接 127.0.0.1:" + port + " 并订阅 #");
        return result;
    }

    @GetMapping("/mqtt/stop")
    public Map<String, Object> mqttStop() {
        if (recorder != null) {
            recorder.disconnect();
            recorder = null;
        }
        return MiniMqttBroker.getInstance().stop();
    }

    /** broker 内部发布：路由给所有匹配订阅者（内置接收客户端会通过 TCP 收到） */
    @GetMapping("/mqtt/publish")
    public Map<String, Object> mqttPublish(
            @RequestParam(defaultValue = "sjsj/demo") String topic,
            @RequestParam(defaultValue = "hello-mqtt") String msg) {
        Map<String, Object> result = new LinkedHashMap<>();
        if (!MiniMqttBroker.getInstance().isRunning()) {
            result.put("error", "MQTT broker 未启动，请先调用 /demo/netty/mqtt/start");
            return result;
        }
        MiniMqttBroker.getInstance().publish(topic, msg);
        result.put("topic", topic);
        result.put("payload", msg);
        result.put("tip", "已发布，刷新 messages 查看内置客户端（TCP loopback）接收结果");
        return result;
    }

    /** 真实 MQTT 客户端短连接发布：CONNECT→CONNACK→PUBLISH→DISCONNECT */
    @GetMapping("/mqtt/publishOnce")
    public Map<String, Object> mqttPublishOnce(
            @RequestParam(defaultValue = "sjsj/demo") String topic,
            @RequestParam(defaultValue = "hello-mqtt") String msg) {
        Map<String, Object> result = new LinkedHashMap<>();
        if (!MiniMqttBroker.getInstance().isRunning()) {
            result.put("error", "MQTT broker 未启动，请先调用 /demo/netty/mqtt/start");
            return result;
        }
        result.putAll(MiniMqttClient.publishOnce("127.0.0.1",
                MiniMqttBroker.getInstance().getPort(), "sjsj-mqtt-publisher", topic, msg));
        return result;
    }

    @GetMapping("/mqtt/messages")
    public Map<String, Object> mqttMessages() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("running", MiniMqttBroker.getInstance().isRunning());
        result.put("brokerLog", MiniMqttBroker.getInstance().getMessages());
        synchronized (mqttReceived) {
            result.put("recorderReceived", new ArrayList<>(mqttReceived));
        }
        return result;
    }
}

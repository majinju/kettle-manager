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
 *    GET /sjsj-ht/demo/netty/echo/simulate?scene=say|oversize
 *                                                   内置模拟 TCP 客户端（loopback 覆盖下线/异常路径）
 *    GET /sjsj-ht/demo/netty/echo/messages          最近消息列表
 * 2) 轻量 MQTT Broker：
 *    GET /sjsj-ht/demo/netty/mqtt/start?port=18883  启动 broker + 内置订阅客户端(#)
 *    GET /sjsj-ht/demo/netty/mqtt/stop              停止
 *    GET /sjsj-ht/demo/netty/mqtt/publish?topic=a/b&msg=hello
 *                                                   broker 内部发布（路由给所有订阅者）
 *    GET /sjsj-ht/demo/netty/mqtt/publishOnce?topic=a/b&msg=hello
 *                                                   以真实 MQTT 客户端短连接发布一次
 *    GET /sjsj-ht/demo/netty/mqtt/ping             内置接收端发 PINGREQ 心跳（观察 PINGRESP）
 *    GET /sjsj-ht/demo/netty/mqtt/messages          broker 日志 + 内置客户端收到的消息
 *
 * 注意：18881/18883 端口在应用容器内监听，容器未做端口映射时外部无法直连，
 * 但「页面发布 → broker 路由 → 内置客户端 TCP loopback 接收」的闭环在容器内完成，
 * demo 页面即可完整演示；如需外部 mosquitto_sub 等客户端接入，给容器加端口映射即可。
 *
 * 端口未映射到容器外，页面通过 /echo/simulate、/mqtt/ping 在应用内以 loopback
 * 模拟外部客户端，即可覆盖全部代码路径；注释里的「考点 Qx」编号对应
 * doc/cloud/13-netty.md 第 7 节面试速查。
 */
@RestController
@RequestMapping("/demo/netty")
// 只在 cloud profile 下注册为 Bean：这些演示接口不暴露给生产环境
@Profile("cloud")
public class NettyDemoController {

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("HH:mm:ss");

    /**
     * 内置 MQTT 接收客户端（订阅 #，接收 broker 路由出来的消息）。
     * 它的 onMessage 回调运行在 netty EventLoop 线程上（不是 tomcat HTTP 线程），
     * 所以接收列表必须线程安全 —— 这是「HTTP 线程 / netty 线程」两个世界共享数据的典型场景。
     */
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

    /**
     * 内置模拟 TCP 客户端：应用内部对 127.0.0.1:port 发起真实 loopback 连接，
     * 替代 telnet（容器端口未映射时页面也能覆盖全部服务端路径）：
     * - scene=say      连上→发一行→收广播→主动断开
     *                  覆盖 channelActive / channelRead0 / 广播转发 / channelInactive
     * - scene=oversize 发一行 5000 字节（>4096 拆帧上限）触发 TooLongFrameException，
     *                  覆盖 exceptionCaught 兜底（服务端关闭连接）
     * 全过程异步滚动到 messages 列表，页面轮询可见。
     */
    @GetMapping("/echo/simulate")
    public Map<String, Object> echoSimulate(@RequestParam(defaultValue = "say") String scene) {
        Map<String, Object> result = new LinkedHashMap<>();
        if (!NettyEchoServer.getInstance().isRunning()) {
            result.put("error", "echo 服务端未启动，请先调用 /demo/netty/echo/start");
            return result;
        }
        return NettyEchoServer.getInstance().simulateClient(scene);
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
        // 启动内置接收客户端：真实 MQTT 协议连接 broker 并订阅 #，形成收发闭环。
        // 下面这个 lambda 就是 onMessage 回调：它由 netty EventLoop 线程在 TCP 收到
        // 消息时触发，而不是这里的 HTTP 请求线程 —— 两个线程世界在此交汇，
        // 所以 mqttReceived 必须是线程安全集合。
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

    /**
     * 心跳测试：内置接收端发 PINGREQ，broker 回 PINGRESP（考点 Q7 协议自带心跳）。
     * 演示真实客户端的保活机制；PINGRESP 在 messages 的 sys/ping 主题下展示。
     */
    @GetMapping("/mqtt/ping")
    public Map<String, Object> mqttPing() {
        Map<String, Object> result = new LinkedHashMap<>();
        if (recorder == null || !recorder.isConnected()) {
            result.put("error", "内置 MQTT 接收端未连接，请先启动 MQTT");
            return result;
        }
        result.put("pingreq", recorder.ping());
        result.put("tip", "已发送 PINGREQ，刷新消息列表可看到 broker 回的 PINGRESP（sys/ping）");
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

package cn.trimdata.sjsj.demo.mq;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import jakarta.annotation.Resource;

import org.springframework.context.annotation.Profile;
import org.springframework.kafka.annotation.KafkaListener;
import org.springframework.kafka.core.KafkaTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Kafka 演示（cloud profile 生效，走本服务的 /sjsj-ht 上下文）： 1) GET
 * /sjsj-ht/demo/kafka/send?msg=xxx 发送一条消息 2) GET /sjsj-ht/demo/kafka/messages
 * 查看本实例已消费到的消息（内存保留最近 20 条） 3) GET /sjsj-ht/demo/kafka/topics 查看 topic / group
 * 配置
 *
 * 通过网关访问时把 /sjsj-ht 换成网关地址即可，例如
 * http://192.168.1.25:9000/sjsj-ht/demo/kafka/send?msg=hello
 */
@RestController
@RequestMapping("/demo/kafka")
@Profile("cloud")
public class KafkaDemoController {

    /** 演示 topic，Kafka 默认允许自动创建 */
    public static final String TOPIC = "sjsj-cloud-demo";

    /** 消费组：同组内一个分区只会被一个消费者消费 */
    public static final String GROUP_ID = "sjsj-cloud-demo-group";

    private static final DateTimeFormatter FMT = DateTimeFormatter.ofPattern("HH:mm:ss");

    @Resource
    private KafkaTemplate<String, String> kafkaTemplate;

    /** 最近消费到的消息，仅内存保存，重启即清空（演示用） */
    private final List<Map<String, Object>> received = Collections.synchronizedList(new ArrayList<>());

    /**
     * 生产者只认 topic，不认消费组：
     * - 发送时用 topic + key（key 决定落哪个分区），消息进入 topic 后与消费组无关；
     * - 消费组是「消费者侧」的概念，由 @KafkaListener 的 groupId 声明，
     *   同一个 topic 可以被任意多个消费组各消费一遍（广播）；
     * - 同一消费组内，一条消息只会被组内一个实例消费（负载均衡）。
     * 所以 send() 里看不到 groupId 是正确的，groupId 只出现在下面的 onMessage() 上。
     */
    @GetMapping("/send")
    public Map<String, Object> send(@RequestParam(defaultValue = "hello-kafka") String msg) {
        // key 用时间戳便于分散到不同分区；生产上应使用业务主键保证同一业务落同一分区
        String key = String.valueOf(System.currentTimeMillis());
        kafkaTemplate.send(TOPIC, key, msg);
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("topic", TOPIC);
        result.put("key", key);
        result.put("msg", msg);
        result.put("tip", "消息已异步发送，稍后访问 /sjsj-ht/demo/kafka/messages 查看消费结果");
        return result;
    }

    @GetMapping("/messages")
    public Map<String, Object> messages() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("topic", TOPIC);
        result.put("count", received.size());
        result.put("messages", new ArrayList<>(received));
        return result;
    }

    @GetMapping("/topics")
    public Map<String, Object> topics() {
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("topic", TOPIC);
        result.put("groupId", GROUP_ID);
        result.put("kafkaUi", "http://192.168.1.25:8095 （可查看 topic、消息、消费组 lag）");
        return result;
    }

    /**
     * 消费监听：与生产者在同一实例，便于一键验证「发出去 → 消费到」。
     * groupId 决定消费位点（offset）的归属：
     * - 换一个 groupId 会从 earliest 重新消费一遍历史消息；
     * - 同一个 groupId 扩容实例会自动做分区再均衡。
     */
    @KafkaListener(topics = TOPIC, groupId = GROUP_ID)
    public void onMessage(String message) {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("time", LocalDateTime.now().format(FMT));
        item.put("payload", message);
        received.add(item);
        // 只保留最近 20 条，避免内存无限增长
        while (received.size() > 20) {
            received.remove(0);
        }
    }
}

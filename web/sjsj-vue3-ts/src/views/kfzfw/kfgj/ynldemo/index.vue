<template>
  <div class="page-warp">
    <div class="page-title">
      <el-icon>
        <SetUp />
      </el-icon>
      云能力Demo测试
      <el-button size="small" style="margin-left: 12px" :icon="Refresh" @click="loadStatus">
        刷新状态
      </el-button>
      <el-button size="small" style="margin-left: 8px" @click="goHome">返回首页</el-button>
    </div>
    <div class="page-header">
      <el-descriptions size="small" :column="3" border>
        <el-descriptions-item label="TCP广播服务端">
          <el-tag :type="status.echoRunning ? 'success' : 'info'" size="small">
            {{ status.echoRunning ? '运行中(' + status.echoClients + '客户端)' : '未启动' }}
          </el-tag>
        </el-descriptions-item>
        <el-descriptions-item label="MQTT Broker">
          <el-tag :type="status.mqttRunning ? 'success' : 'info'" size="small">
            {{ status.mqttRunning
              ? '运行中(' + status.mqttSubs + '订阅,' + (status.mqttRecorder ? '接收端已连' : '接收端未连') + ')'
              : '未启动' }}
          </el-tag>
        </el-descriptions-item>
        <el-descriptions-item label="说明">
          Kafka / Seata / Cloud 依赖 cloud profile 与云环境（Nacos/Kafka/Seata），
          本页面调用
          <b>/sjsj-ht/demo/**</b>
          演示接口
        </el-descriptions-item>
      </el-descriptions>
    </div>
    <div class="page-main">
      <el-tabs v-model="activeTab" type="border-card">
        <!-- Kafka -->
        <el-tab-pane label="Kafka" name="kafka">
          <el-form inline>
            <el-form-item label="消息内容">
              <el-input v-model="kafka.msg" placeholder="hello-kafka" style="width: 320px" clearable />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="call('/demo/kafka/send', 'kafka', { msg: kafka.msg || 'hello-kafka' })">
                发送消息
              </el-button>
              <el-button @click="call('/demo/kafka/messages', 'kafka')">查看消费结果</el-button>
              <el-button @click="call('/demo/kafka/topics', 'kafka')">Topic信息</el-button>
            </el-form-item>
          </el-form>
          <result-box :text="results.kafka" />
        </el-tab-pane>

        <!-- Seata -->
        <el-tab-pane label="Seata" name="seata">
          <el-form inline>
            <el-form-item label="转账演示">
              <el-switch v-model="seata.fail" active-text="触发回滚" inactive-text="正常转账" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="call('/demo/seata/transfer', 'seata', { fail: seata.fail })">
                执行转账
              </el-button>
            </el-form-item>
            <el-form-item label="持有事务">
              <el-input-number v-model="seata.seconds" :min="1" :max="120" style="width: 120px" />
              <span style="margin: 0 8px">秒</span>
              <el-button @click="call('/demo/seata/hold', 'seata', { seconds: seata.seconds })">
                开启长事务
              </el-button>
            </el-form-item>
          </el-form>
          <result-box :text="results.seata" />
        </el-tab-pane>

        <!-- Cloud -->
        <el-tab-pane label="Cloud" name="cloud">
          <el-form inline>
            <el-form-item>
              <el-button type="primary" @click="call('/custom/feign/ping', 'cloud')">
                OpenFeign 调用网关 /gw/ping
              </el-button>
            </el-form-item>
          </el-form>
          <result-box :text="results.cloud" />
        </el-tab-pane>

        <!-- Netty TCP -->
        <el-tab-pane label="Netty-TCP" name="echo">
          <el-form inline>
            <el-form-item label="端口">
              <el-input-number v-model="echo.port" :min="1024" :max="65535" style="width: 130px" />
            </el-form-item>
            <el-form-item>
              <el-button type="success" @click="call('/demo/netty/echo/start', 'echo', { port: echo.port })">
                启动
              </el-button>
              <el-button type="danger" @click="call('/demo/netty/echo/stop', 'echo')">停止</el-button>
              <el-button @click="call('/demo/netty/echo/messages', 'echo')">消息列表</el-button>
            </el-form-item>
            <el-form-item label="HTTP推送">
              <el-input v-model="echo.msg" placeholder="hello-netty" style="width: 260px" clearable />
              <el-button
                type="primary"
                style="margin-left: 8px"
                @click="call('/demo/netty/echo/send', 'echo', { msg: echo.msg || 'hello-netty' })"
              >
                推送到所有TCP客户端
              </el-button>
            </el-form-item>
            <el-form-item label="模拟客户端">
              <el-button @click="call('/demo/netty/echo/simulate', 'echo', { scene: 'say' })">
                正常收发(含下线)
              </el-button>
              <el-button type="warning" plain @click="call('/demo/netty/echo/simulate', 'echo', { scene: 'oversize' })">
                超长行触发拆帧异常
              </el-button>
            </el-form-item>
          </el-form>
          <div class="tip">
            容器端口未映射时，用「模拟客户端」按钮在应用内发起 loopback 真实 TCP 连接：
            正常收发覆盖 上线→广播→下线 全链路；超长行(5000字节 &gt; 4096上限)触发
            LineBasedFrameDecoder 拆帧异常，观察服务端 exceptionCaught 兜底。
            执行后点「消息列表」看全过程。
          </div>
          <result-box :text="results.echo" />
        </el-tab-pane>

        <!-- Netty MQTT -->
        <el-tab-pane label="Netty-MQTT" name="mqtt">
          <el-form inline>
            <el-form-item label="端口">
              <el-input-number v-model="mqtt.port" :min="1024" :max="65535" style="width: 130px" />
            </el-form-item>
            <el-form-item>
              <el-button type="success" @click="mqttStart">启动(含内置接收端)</el-button>
              <el-button type="danger" @click="call('/demo/netty/mqtt/stop', 'mqtt')">停止</el-button>
              <el-button @click="call('/demo/netty/mqtt/messages', 'mqtt')">消息列表</el-button>
            </el-form-item>
            <el-form-item label="主题">
              <el-input v-model="mqtt.topic" placeholder="sjsj/demo" style="width: 180px" clearable />
            </el-form-item>
            <el-form-item label="内容">
              <el-input v-model="mqtt.msg" placeholder="hello-mqtt" style="width: 220px" clearable />
            </el-form-item>
            <el-form-item>
              <el-button
                type="primary"
                @click="call('/demo/netty/mqtt/publish', 'mqtt', { topic: mqtt.topic || 'sjsj/demo', msg: mqtt.msg || 'hello-mqtt' })"
              >
                Broker发布
              </el-button>
              <el-button
                type="primary"
                plain
                @click="call('/demo/netty/mqtt/publishOnce', 'mqtt', { topic: mqtt.topic || 'sjsj/demo', msg: mqtt.msg || 'hello-mqtt' })"
              >
                客户端短连接发布
              </el-button>
              <el-button plain @click="call('/demo/netty/mqtt/ping', 'mqtt')">心跳测试(PINGREQ)</el-button>
            </el-form-item>
          </el-form>
          <div class="tip">
            基于 netty codec-mqtt 实现的轻量 Broker（QoS 0，支持 <code>+</code>/<code>#</code> 通配）。
            启动时内置一个真实 MQTT 客户端订阅 <code>#</code>，发布后可在「消息列表」看到
            broker 路由记录与接收端经 TCP loopback 收到的消息，全程真实 MQTT 协议。
            「心跳测试」发 PINGREQ 观察 broker 回 PINGRESP（sys/ping 主题）；
            「短连接发布」覆盖 CONNECT→CONNACK→PUBLISH→DISCONNECT 全流程。
          </div>
          <result-box :text="results.mqtt" />
        </el-tab-pane>

        <!-- Flowable 完整工作台（工单 #29） -->
        <el-tab-pane label="Flowable" name="flowable">
          <FlowableWorkspace />
          <el-collapse style="margin-top: 12px">
            <el-collapse-item title="引擎基础演示接口（原 5 步调用，仅 cloud profile 生效）" name="legacy">
              <el-form inline>
                <el-form-item>
                  <el-button type="primary" @click="call('/demo/flowable/deploy', 'flowable')">
                    部署流程模型
                  </el-button>
                  <el-button type="success" @click="call('/demo/flowable/start', 'flowable')">
                    启动实例
                  </el-button>
                  <el-button @click="call('/demo/flowable/tasks', 'flowable')">查询任务</el-button>
                  <el-button @click="call('/demo/flowable/complete', 'flowable')">完成任务</el-button>
                  <el-button @click="call('/demo/flowable/status', 'flowable')">状态</el-button>
                </el-form-item>
              </el-form>
              <result-box :text="results.flowable" />
            </el-collapse-item>
          </el-collapse>
        </el-tab-pane>
      </el-tabs>
    </div>
  </div>
</template>

<script lang="ts" setup>
import { reactive, ref, onMounted, onBeforeUnmount, defineComponent, h } from "vue";
import { useRouter } from "vue-router";
import { Refresh, SetUp } from "@element-plus/icons-vue";
import axios from "@/axios";
import FlowableWorkspace from "./flowable/FlowableWorkspace.vue";

// 简单结果展示组件：等宽字体 + 自动滚动
const ResultBox = defineComponent({
  props: { text: { type: String, default: "" } },
  setup(props) {
    return () =>
      h("pre", {
        class: "demo-result",
        innerHTML: props.text || "点击上方按钮执行操作，结果展示在这里",
      });
  },
});

const router = useRouter();
function goHome() {
  router.push("/");
}

const activeTab = ref("kafka");
const status = reactive({
  echoRunning: false,
  echoClients: 0,
  mqttRunning: false,
  mqttSubs: 0,
  mqttRecorder: false,
});
const kafka = reactive({ msg: "" });
const seata = reactive({ fail: false, seconds: 30 });
const echo = reactive({ port: 18881, msg: "" });
const mqtt = reactive({ port: 18883, topic: "sjsj/demo", msg: "hello-mqtt" });
const results = reactive<Record<string, string>>({
  kafka: "",
  seata: "",
  cloud: "",
  echo: "",
  mqtt: "",
  flowable: "",
});

let statusTimer: any = null;

function fmt(data: any) {
  try {
    return JSON.stringify(data, null, 2);
  } catch (e) {
    return String(data);
  }
}

async function call(url: string, tab: string, params?: Record<string, any>) {
  try {
    const config: any = { params: params };
    const res = await axios.rawGet(url, config);
    results[tab] = fmt(res);
    loadStatus();
  } catch (err: any) {
    // axios 错误直接 stringify 会丢信息（得到 {}），展开关键字段展示
    const info: any = {
      message: err && err.message,
      status: err && err.response && err.response.status,
      data: err && err.response && err.response.data,
    };
    results[tab] = "请求失败：" + fmt(info);
  }
}

async function mqttStart() {
  try {
    const res = await axios.rawGet("/demo/netty/mqtt/start", {
      params: { port: mqtt.port },
      timeout: 30000,
    });
    results.mqtt = fmt(res);
    loadStatus();
  } catch (err: any) {
    results.mqtt = "请求失败：" + fmt(err);
  }
}

async function loadStatus() {
  try {
    const res: any = await axios.rawGet("/demo/netty/status", { tloading: false });
    status.echoRunning = res.echo && res.echo.running;
    status.echoClients = res.echo ? res.echo.clients : 0;
    status.mqttRunning = res.mqtt && res.mqtt.running;
    status.mqttSubs = res.mqtt ? res.mqtt.subscriptions : 0;
    status.mqttRecorder = res.mqtt && res.mqtt.recorderConnected;
  } catch (err) {
    // 状态获取失败不打扰用户
  }
}

onMounted(() => {
  loadStatus();
  // 每 10 秒自动刷新服务端运行状态
  statusTimer = setInterval(loadStatus, 10000);
});

onBeforeUnmount(() => {
  if (statusTimer) {
    clearInterval(statusTimer);
  }
});
</script>

<style lang="scss" scoped>
.page-warp {
  height: 100%;
  display: flex;
  flex-direction: column;
  padding: 8px;
}
.page-title {
  display: flex;
  align-items: center;
  font-size: 16px;
  font-weight: bold;
  padding: 6px 0;
}
.page-header {
  padding: 6px 0;
}
.page-main {
  flex: 1;
  overflow: auto;
}
.tip {
  font-size: 12px;
  color: #909399;
  margin: 4px 0 8px 2px;
  code {
    background: #f5f7fa;
    padding: 0 4px;
    border-radius: 3px;
  }
}
:deep(.demo-result) {
  background: #f5f7fa;
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  padding: 10px;
  font-size: 12px;
  line-height: 1.6;
  max-height: 45vh;
  overflow: auto;
  white-space: pre-wrap;
  word-break: break-all;
  margin: 0;
}
</style>

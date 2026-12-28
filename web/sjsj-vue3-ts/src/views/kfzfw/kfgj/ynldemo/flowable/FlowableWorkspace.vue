<template>
  <div class="flw-workspace">
    <el-tabs v-model="tab" type="border-card">
      <!-- ========== 业务发起 ========== -->
      <el-tab-pane label="业务发起" name="biz">
        <div class="flw-biz-layout">
          <div class="flw-biz-list">
            <div class="flw-section-title">已注册业务（可扩展）</div>
            <div
              v-for="b in bizTypes"
              :key="b.key"
              class="flw-biz-card"
              :class="{ active: selectedBiz === b.key }"
              @click="selectBiz(b.key)"
            >
              <div class="flw-biz-name">{{ b.name }}</div>
              <div class="flw-biz-desc">{{ b.description }}</div>
            </div>
          </div>
          <div class="flw-biz-form">
            <div class="flw-section-title">
              {{ currentBiz ? currentBiz.name : '请选择业务' }}
              <el-button v-if="selectedBiz" size="small" type="primary" plain @click="submitStart">
                发起流程
              </el-button>
            </div>
            <el-form v-if="currentBiz" label-width="150px" size="small" class="flw-form">
              <el-form-item v-for="f in currentBiz.fields" :key="f.name" :label="f.label">
                <!-- 销假关联请假实例：从已结束请假单中选择 -->
                <el-select
                  v-if="f.name === 'leaveProcessInstanceId'"
                  v-model="formData[f.name]"
                  filterable
                  clearable
                  placeholder="选择已完成的请假流程实例"
                  style="width: 100%"
                >
                  <el-option
                    v-for="p in finishedLeaves"
                    :key="p.processInstanceId"
                    :label="p.processInstanceId"
                    :value="p.processInstanceId"
                  />
                </el-select>
                <el-input-number
                  v-else-if="f.type === 'number'"
                  v-model="formData[f.name]"
                  :min="0"
                  :max="365"
                />
                <el-switch v-else-if="f.type === 'boolean'" v-model="formData[f.name]" />
                <el-input
                  v-else-if="f.type === 'textarea'"
                  v-model="formData[f.name]"
                  type="textarea"
                  :rows="2"
                  :placeholder="f.label"
                />
                <el-input
                  v-else
                  v-model="formData[f.name]"
                  :placeholder="f.type === 'users' || f.type === 'userList' ? '多个办理人用逗号分隔' : f.label"
                />
                <div v-if="f.type === 'users' || f.type === 'userList'" class="flw-field-hint">
                  {{ f.type === 'users' ? '或签：任一候选人办理即通过' : '并签：列表中全部人员办理完成才继续' }}
                </div>
              </el-form-item>
            </el-form>
            <div v-if="activeInstanceId" class="flw-diagram-box">
              <div class="flw-section-title">
                实例流程图（当前节点绿色高亮） · {{ activeInstanceId }}
                <el-button size="small" text @click="refreshDiagram">刷新</el-button>
              </div>
              <div class="flw-svg-wrap" v-html="diagramHtml"></div>
            </div>
          </div>
        </div>
      </el-tab-pane>

      <!-- ========== 待办与审批 ========== -->
      <el-tab-pane label="待办与审批" name="tasks">
        <el-form inline size="small">
          <el-form-item label="办理人/候选人">
            <el-input v-model="taskFilter.candidate" placeholder="留空查全部，如 sys / zhangsan / hr1" style="width: 280px" />
          </el-form-item>
          <el-form-item label="流程实例">
            <el-input v-model="taskFilter.processInstanceId" placeholder="可选" style="width: 240px" />
          </el-form-item>
          <el-form-item>
            <el-button type="primary" @click="loadTasks">查询待办</el-button>
          </el-form-item>
        </el-form>
        <el-table :data="tasks" size="small" border style="width: 100%">
          <el-table-column prop="taskName" label="节点名称" min-width="150" />
          <el-table-column prop="processInstanceId" label="流程实例" min-width="200" />
          <el-table-column prop="assignee" label="办理人" width="110" />
          <el-table-column label="候选人 / 加签人" min-width="160">
            <template #default="{ row }">{{ (row.candidateUsers || []).join(', ') || '-' }}</template>
          </el-table-column>
          <el-table-column prop="createTime" label="创建时间" width="170" />
          <el-table-column label="操作" width="260" fixed="right">
            <template #default="{ row }">
              <el-button type="success" link @click="openComplete(row, 'approve')">通过</el-button>
              <el-button type="danger" link @click="openComplete(row, 'reject')">驳回</el-button>
              <el-button type="warning" link @click="openAddSign(row)">加签</el-button>
              <el-button link @click="openReturn(row)">退回</el-button>
              <el-button link @click="showDiagram(row.processInstanceId)">流程图</el-button>
            </template>
          </el-table-column>
        </el-table>
        <div v-if="activeInstanceId" class="flw-diagram-box">
          <div class="flw-section-title">实例流程图 · {{ activeInstanceId }}</div>
          <div class="flw-svg-wrap" v-html="diagramHtml"></div>
        </div>
      </el-tab-pane>

      <!-- ========== 可视化流程设计器 ========== -->
      <el-tab-pane label="流程可视化设计" name="designer">
        <el-form inline size="small">
          <el-form-item label="流程模型">
            <el-select v-model="designerKey" filterable style="width: 240px" @change="loadDesignerModel">
              <el-option v-for="m in models" :key="m.key" :label="`${m.name} (${m.key})`" :value="m.key" />
            </el-select>
          </el-form-item>
          <el-form-item>
            <el-button @click="loadDesignerModel">加载模型</el-button>
            <el-button type="primary" @click="saveDesignerModel">保存模型</el-button>
            <el-button type="success" @click="deployDesignerModel">部署上线</el-button>
            <el-button @click="newBlankModel">新建空白</el-button>
          </el-form-item>
          <el-form-item label="另存为新 key">
            <el-input v-model="cloneKey" placeholder="如 myApprovalProcess" style="width: 180px" />
            <el-button style="margin-left: 6px" @click="cloneModel">复制为新业务</el-button>
          </el-form-item>
        </el-form>
        <div class="flw-designer-bar">
          拖拽左侧节点到画布，选中节点可修改名称 / 办理人（flowable:assignee、flowable:candidateUsers），
          连线可调整流转路径；保存写入 ACT_RE_MODEL，部署即生成新版本流程定义。
        </div>
        <div class="flw-designer-layout">
          <div ref="bpmnCanvas" class="flw-bpmn-canvas"></div>
          <div class="flw-xml-panel">
            <div class="flw-section-title">
              BPMN XML
              <el-button size="small" text @click="applyXml">应用XML到画布</el-button>
            </div>
            <el-input v-model="designerXml" type="textarea" :rows="22" class="flw-xml-input" />
          </div>
        </div>
      </el-tab-pane>

      <!-- ========== 场景学习 ========== -->
      <el-tab-pane label="场景学习" name="guide">
        <el-alert type="success" :closable="false" show-icon
          title="一个流程覆盖 或签 / 并签 / 加签 / 退回，可直接发起并在「待办与审批」中逐步操作" />
        <el-row :gutter="12" class="flw-guide-row">
          <el-col :span="6">
            <el-card shadow="hover" size="small">
              <template #header>1. 或签（任一通过）</template>
              <p>节点 <code>scenarioOrSign</code> 配置 <code>flowable:candidateUsers="${orUsers}"</code>，
                u1/u2 任一办理即流转。</p>
            </el-card>
          </el-col>
          <el-col :span="6">
            <el-card shadow="hover" size="small">
              <template #header>2. 并签（全部通过）</template>
              <p>节点 <code>scenarioAllSign</code> 使用多实例
                <code>flowable:collection="${andUsers}"</code>，条件
                <code>nrOfCompletedInstances &gt;= nrOfInstances</code>。</p>
            </el-card>
          </el-col>
          <el-col :span="6">
            <el-card shadow="hover" size="small">
              <template #header>3. 动态加签</template>
              <p>调用 <code>/tasks/add-sign</code> 追加 candidate/participant 身份链接，
                运行时扩展办理人，无需改流程定义。</p>
            </el-card>
          </el-col>
          <el-col :span="6">
            <el-card shadow="hover" size="small">
              <template #header>4. 退回</template>
              <p>调用 <code>/tasks/return</code> 走 ChangeActivityStateBuilder 回退执行流；
                场景流程另配驳回回路，两种实现可对照学习。</p>
            </el-card>
          </el-col>
        </el-row>
        <el-button type="primary" @click="launchScenario">一键发起场景全覆盖演示</el-button>
      </el-tab-pane>

      <!-- ========== 历史与实例 ========== -->
      <el-tab-pane label="历史与实例" name="history">
        <el-radio-group v-model="instanceFinished" size="small" @change="loadInstances">
          <el-radio-button :label="false">运行中实例</el-radio-button>
          <el-radio-button :label="true">已结束实例</el-radio-button>
        </el-radio-group>
        <el-table :data="instances" size="small" border style="width: 100%; margin-top: 8px">
          <el-table-column prop="processInstanceId" label="实例ID" min-width="220" />
          <el-table-column prop="key" label="流程Key" min-width="160" />
          <el-table-column prop="startTime" label="开始时间" width="170" />
          <el-table-column prop="endTime" label="结束时间" width="170" />
          <el-table-column label="操作" width="140">
            <template #default="{ row }">
              <el-button link type="primary" @click="showDiagram(row.processInstanceId)">查看流程图</el-button>
            </template>
          </el-table-column>
        </el-table>
        <div v-if="activeInstanceId" class="flw-diagram-box">
          <div class="flw-section-title">实例流程图 · {{ activeInstanceId }}</div>
          <div class="flw-svg-wrap" v-html="diagramHtml"></div>
        </div>
      </el-tab-pane>
    </el-tabs>

    <!-- 办理弹窗 -->
    <el-dialog v-model="completeDialog.visible" :title="completeDialog.action === 'approve' ? '通过任务' : '驳回任务'" width="460px">
      <el-form label-width="90px" size="small">
        <el-form-item label="办理人">
          <el-input v-model="completeDialog.assignee" placeholder="或签任务填写本人账号，如 lisi" />
        </el-form-item>
        <el-form-item label="审批意见">
          <el-input v-model="completeDialog.comment" type="textarea" :rows="3" placeholder="填写意见" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="completeDialog.visible = false">取消</el-button>
        <el-button type="primary" @click="submitComplete">确认办理</el-button>
      </template>
    </el-dialog>

    <!-- 加签弹窗 -->
    <el-dialog v-model="addSignDialog.visible" title="动态加签" width="460px">
      <el-form label-width="90px" size="small">
        <el-form-item label="加签人员">
          <el-input v-model="addSignDialog.users" placeholder="多个人员用逗号分隔，如 viceManager,auditor" />
        </el-form-item>
        <el-form-item label="说明">
          <el-input v-model="addSignDialog.comment" placeholder="加签原因" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="addSignDialog.visible = false">取消</el-button>
        <el-button type="primary" @click="submitAddSign">确认加签</el-button>
      </template>
    </el-dialog>

    <!-- 退回弹窗 -->
    <el-dialog v-model="returnDialog.visible" title="退回节点" width="460px">
      <el-form label-width="90px" size="small">
        <el-form-item label="目标节点">
          <el-input v-model="returnDialog.targetActivityId" placeholder="留空退回首个用户任务，如 submitLeave" />
        </el-form-item>
        <el-form-item label="退回原因">
          <el-input v-model="returnDialog.comment" type="textarea" :rows="2" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="returnDialog.visible = false">取消</el-button>
        <el-button type="primary" @click="submitReturn">确认退回</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script lang="ts" setup>
import { computed, reactive, ref, onMounted, nextTick, watch } from 'vue';
import axios from '@/axios';
import { ElMessage } from 'element-plus';

const BASE = '/demo/flowable/workspace';
const tab = ref('biz');

// ========== 公共 ==========
async function get(path: string) {
  const res: any = await axios.rawGet(BASE + path);
  if (res && res.status === false) throw new Error(res.msg || '请求失败');
  return res ? res.data : null;
}
async function post(path: string, body: any) {
  const res: any = await axios.rawPost(BASE + path, body);
  if (res && res.status === false) throw new Error(res.msg || '请求失败');
  return res ? res.data : null;
}
function err(e: any) {
  ElMessage.error('操作失败：' + (e?.message || String(e)));
}
function splitUsers(s: any): string[] {
  if (Array.isArray(s)) return s;
  return String(s || '').split(/[,，;；]/).map(x => x.trim()).filter(Boolean);
}

// ========== 业务发起 ==========
const bizTypes = ref<any[]>([]);
const models = ref<any[]>([]);
const selectedBiz = ref('');
const formData = reactive<Record<string, any>>({});
const finishedLeaves = ref<any[]>([]);
const activeInstanceId = ref('');
const diagramHtml = ref('');
const diagramTick = ref(0);

const currentBiz = computed(() => bizTypes.value.find(b => b.key === selectedBiz.value));

function selectBiz(key: string) {
  selectedBiz.value = key;
  Object.keys(formData).forEach(k => delete formData[k]);
  const biz = currentBiz.value;
  if (biz) {
    for (const f of biz.fields) {
      if (f.type === 'number') formData[f.name] = Number(f.defaultValue || 1);
      else if (f.type === 'boolean') formData[f.name] = f.defaultValue === 'true';
      else formData[f.name] = f.defaultValue ?? '';
    }
  }
}
async function loadMeta() {
  try {
    bizTypes.value = (await get('/biz-types')) || [];
    models.value = (await get('/models')) || [];
    finishedLeaves.value = (await get('/instances?key=leaveProcess&finished=true&limit=50')) || [];
    if (!selectedBiz.value && bizTypes.value.length) selectBiz(bizTypes.value[0].key);
  } catch (e) { err(e); }
}
async function submitStart() {
  try {
    const data = await post('/instances/start', {
      processKey: selectedBiz.value,
      variables: { ...formData }
    });
    activeInstanceId.value = data.processInstanceId;
    ElMessage.success('流程发起成功，当前待办：' + (data.tasks || []).map((t: any) => t.taskName).join('、'));
    await Promise.all([loadTasks(), loadInstances(), refreshDiagram()]);
  } catch (e) { err(e); }
}
async function showDiagram(pid: string) {
  activeInstanceId.value = pid;
  await refreshDiagram();
}
async function refreshDiagram() {
  if (!activeInstanceId.value) return;
  diagramTick.value++;
  try {
    const res: any = await axios.rawGet(`${BASE}/instances/${activeInstanceId.value}/diagram?t=${diagramTick.value}`, {
      responseType: 'text'
    });
    diagramHtml.value = typeof res === 'string' ? res : String(res);
  } catch (e) { err(e); }
}
watch(tab, async v => {
  if (v === 'tasks') await loadTasks();
  if (v === 'history') await loadInstances();
  if (v === 'designer') await initDesigner();
});

// ========== 待办与审批 ==========
const tasks = ref<any[]>([]);
const taskFilter = reactive({ candidate: '', processInstanceId: '' });
const completeDialog = reactive({ visible: false, taskId: '', action: 'approve', assignee: '', comment: '' });
const addSignDialog = reactive({ visible: false, taskId: '', users: '', comment: '' });
const returnDialog = reactive({ visible: false, taskId: '', targetActivityId: '', comment: '' });

async function loadTasks() {
  try {
    const q = new URLSearchParams();
    if (taskFilter.candidate) q.set('candidate', taskFilter.candidate);
    if (taskFilter.processInstanceId) q.set('processInstanceId', taskFilter.processInstanceId);
    tasks.value = (await get('/tasks?' + q.toString())) || [];
  } catch (e) { err(e); }
}
function openComplete(row: any, action: string) {
  completeDialog.visible = true;
  completeDialog.taskId = row.taskId;
  completeDialog.action = action;
  completeDialog.assignee = row.assignee || '';
  completeDialog.comment = '';
}
async function submitComplete() {
  try {
    const r = await post('/tasks/complete', {
      taskId: completeDialog.taskId,
      action: completeDialog.action,
      assignee: completeDialog.assignee,
      comment: completeDialog.comment
    });
    completeDialog.visible = false;
    ElMessage.success(r.ended ? '任务已办结，流程实例结束' : '任务已办理，已流转到下一节点');
    if (r.processInstanceId) activeInstanceId.value = r.processInstanceId;
    await Promise.all([loadTasks(), loadInstances(), refreshDiagram(), loadMeta()]);
  } catch (e) { err(e); }
}
function openAddSign(row: any) {
  addSignDialog.visible = true;
  addSignDialog.taskId = row.taskId;
  addSignDialog.users = '';
  addSignDialog.comment = '';
}
async function submitAddSign() {
  try {
    await post('/tasks/add-sign', {
      taskId: addSignDialog.taskId,
      userIds: splitUsers(addSignDialog.users),
      comment: addSignDialog.comment
    });
    addSignDialog.visible = false;
    ElMessage.success('加签成功');
    await loadTasks();
  } catch (e) { err(e); }
}
function openReturn(row: any) {
  returnDialog.visible = true;
  returnDialog.taskId = row.taskId;
  returnDialog.targetActivityId = '';
  returnDialog.comment = '';
}
async function submitReturn() {
  try {
    const r = await post('/tasks/return', {
      taskId: returnDialog.taskId,
      targetActivityId: returnDialog.targetActivityId,
      comment: returnDialog.comment
    });
    returnDialog.visible = false;
    ElMessage.success('已退回至节点：' + r.returnedTo);
    await loadTasks();
  } catch (e) { err(e); }
}

// ========== 可视化设计器 ==========
const bpmnCanvas = ref<HTMLElement | null>(null);
const designerKey = ref('leaveProcess');
const designerXml = ref('');
const cloneKey = ref('');
let modeler: any = null;

const BLANK_XML = `<?xml version="1.0" encoding="UTF-8"?>
<definitions xmlns="http://www.omg.org/spec/BPMN/20100524/MODEL"
             xmlns:flowable="http://flowable.org/bpmn"
             xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
             xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
             xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
             targetNamespace="http://trimdata.cn/flowable/demo">
  <process id="blankProcess" name="新建审批流程" isExecutable="true">
    <startEvent id="start" name="开始" />
    <sequenceFlow id="f1" sourceRef="start" targetRef="approve" />
    <userTask id="approve" name="部门审批" flowable:candidateUsers="zhangsan,lisi" />
    <sequenceFlow id="f2" sourceRef="approve" targetRef="end" />
    <endEvent id="end" name="结束" />
  </process>
  <bpmndi:BPMNDiagram id="BPMNDiagram_1">
    <bpmndi:BPMNPlane id="BPMNPlane_1" bpmnElement="blankProcess">
      <bpmndi:BPMNShape id="di_start" bpmnElement="start"><dc:Bounds x="120" y="150" width="40" height="40" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="di_approve" bpmnElement="approve"><dc:Bounds x="240" y="135" width="110" height="70" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="di_end" bpmnElement="end"><dc:Bounds x="430" y="150" width="40" height="40" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="di_f1" bpmnElement="f1"><di:waypoint x="160" y="170" /><di:waypoint x="240" y="170" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="di_f2" bpmnElement="f2"><di:waypoint x="350" y="170" /><di:waypoint x="430" y="170" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</definitions>`;

async function initDesigner() {
  await nextTick();
  if (!bpmnCanvas.value) return;
  try {
    if (!modeler) {
      const { default: Modeler } = await import('bpmn-js/lib/Modeler');
      await import('bpmn-js/dist/assets/diagram-js.css');
      await import('bpmn-js/dist/assets/bpmn-font/css/bpmn.css');
      modeler = new Modeler({ container: bpmnCanvas.value });
    }
    await loadDesignerModel();
  } catch (e) { err(e); }
}
async function loadDesignerModel() {
  try {
    const data = await get('/model/xml?key=' + encodeURIComponent(designerKey.value));
    designerXml.value = data.bpmnXml;
    if (modeler) await modeler.importXML(designerXml.value);
  } catch (e) { err(e); }
}
async function newBlankModel() {
  designerKey.value = '';
  designerXml.value = BLANK_XML;
  if (modeler) await modeler.importXML(BLANK_XML);
}
async function syncXmlFromCanvas() {
  if (modeler) {
    const { xml } = await modeler.saveXML({ format: true });
    designerXml.value = xml;
  }
  return designerXml.value;
}
async function applyXml() {
  if (modeler) await modeler.importXML(designerXml.value);
  ElMessage.success('已应用 XML 到画布');
}
async function saveDesignerModel() {
  try {
    const xml = await syncXmlFromCanvas();
    const match = xml.match(/<process\s+[^>]*id="([^"]+)"/);
    const key = designerKey.value || (match ? match[1] : '');
    if (!key) throw new Error('请先设置流程 key（process id）');
    const r = await post('/model/save', { key, name: key, bpmnXml: xml });
    designerKey.value = r.key;
    ElMessage.success('模型已保存：' + r.key);
    await loadMeta();
  } catch (e) { err(e); }
}
async function deployDesignerModel() {
  try {
    const xml = await syncXmlFromCanvas();
    const match = xml.match(/<process\s+[^>]*id="([^"]+)"/);
    const key = designerKey.value || (match ? match[1] : '');
    const r = await post('/model/deploy', { key, name: key, bpmnXml: xml });
    ElMessage.success(`部署成功：${r.key} v${r.version}`);
    await loadMeta();
  } catch (e) { err(e); }
}
async function cloneModel() {
  try {
    const xml = await syncXmlFromCanvas();
    if (!cloneKey.value) throw new Error('请输入新流程 key');
    await post('/model/save', { key: cloneKey.value, name: cloneKey.value, bpmnXml: xml });
    designerKey.value = cloneKey.value;
    designerXml.value = designerXml.value.replace(/<process\s+[^>]*id="[^"]+"/, m => m.replace(/id="[^"]+"/, `id="${cloneKey.value}"`));
    if (modeler) await modeler.importXML(designerXml.value);
    cloneKey.value = '';
    ElMessage.success('已复制为新模型，可修改后部署上线');
    await loadMeta();
  } catch (e) { err(e); }
}

// ========== 场景学习 ==========
async function launchScenario() {
  selectedBiz.value = 'scenarioProcess';
  selectBiz('scenarioProcess');
  tab.value = 'biz';
  await submitStart();
}

// ========== 历史与实例 ==========
const instances = ref<any[]>([]);
const instanceFinished = ref(false);
async function loadInstances() {
  try {
    instances.value = (await get(`/instances?finished=${instanceFinished.value}&limit=50`)) || [];
  } catch (e) { err(e); }
}

onMounted(async () => {
  await loadMeta();
  await loadTasks();
});
</script>

<style lang="scss" scoped>
.flw-workspace { font-size: 13px; }
.flw-section-title {
  font-weight: 600;
  margin-bottom: 8px;
  display: flex;
  align-items: center;
  justify-content: space-between;
}
.flw-biz-layout { display: flex; gap: 12px; min-height: 420px; }
.flw-biz-list { width: 260px; flex-shrink: 0; }
.flw-biz-card {
  border: 1px solid #e4e7ed;
  border-radius: 6px;
  padding: 10px;
  margin-bottom: 8px;
  cursor: pointer;
  background: #fff;
  &:hover { border-color: #409eff; }
  &.active { border-color: #409eff; background: #ecf5ff; }
}
.flw-biz-name { font-weight: 600; margin-bottom: 4px; }
.flw-biz-desc { color: #909399; font-size: 12px; line-height: 1.5; }
.flw-biz-form { flex: 1; min-width: 0; }
.flw-field-hint { color: #909399; font-size: 11px; }
.flw-diagram-box { margin-top: 12px; border-top: 1px dashed #dcdfe6; padding-top: 10px; }
.flw-svg-wrap {
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  background: #fff;
  overflow: auto;
  max-height: 42vh;
  :deep(svg) { display: block; max-width: none; }
}
.flw-designer-bar {
  background: #f4f4f5;
  border-radius: 4px;
  padding: 6px 10px;
  color: #606266;
  font-size: 12px;
  margin: 6px 0;
}
.flw-designer-layout { display: flex; gap: 10px; }
.flw-bpmn-canvas {
  flex: 1;
  min-width: 0;
  height: 520px;
  border: 1px solid #dcdfe6;
  border-radius: 4px;
  background: #fff;
}
.flw-xml-panel { width: 360px; flex-shrink: 0; }
.flw-xml-input { :deep(textarea) { font-family: Consolas, monospace; font-size: 11px; } }
.flw-guide-row { margin: 12px 0; p { line-height: 1.6; margin: 0; } code { color: #409eff; } }
</style>

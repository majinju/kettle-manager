import axios from '@/axios'
import { defineComponent, reactive, onMounted } from 'vue'
import { ElMessage } from 'element-plus'

const ZL_OPTIONS = [
  { value: '1', label: '复位' },
  { value: '2', label: '消音' },
  { value: '3', label: '自动' },
  { value: '4', label: '手动' },
  { value: '5', label: '启动' },
  { value: '6', label: '停止' },
]

/** 协议指令的可校验字段 */
type FieldKey = 'zlzjh' | 'zlhlh' | 'zlsbh' | 'bjlx' | 'zlbjdz'
type NumFieldKey = 'zlzjh' | 'zlhlh' | 'zlsbh' | 'bjlx'

/** 字段显示名：用于校验失败时的中文提示 */
const FIELD_LABELS: Record<FieldKey, string> = {
  zlzjh: '指令主机号',
  zlhlh: '指令回路号',
  zlsbh: '指令设备号',
  bjlx: '部件类型',
  zlbjdz: '指令部件地址',
}

/**
 * 按指令代码配置必填字段（参考 nocobase 表单必填校验风格）。
 * 目前内置消防控制常见语义；后续可改为字典驱动，只需替换本常量来源。
 */
const REQUIRED_BY_CODE: Record<string, FieldKey[]> = {
  '1': ['zlzjh'],                                              // 复位
  '2': ['zlzjh'],                                              // 消音
  '3': ['zlzjh', 'zlhlh'],                                     // 自动
  '4': ['zlzjh', 'zlhlh'],                                     // 手动
  '5': ['zlzjh', 'zlhlh', 'zlsbh', 'bjlx', 'zlbjdz'],           // 启动
  '6': ['zlzjh', 'zlhlh', 'zlsbh', 'bjlx', 'zlbjdz'],           // 停止
}

// 来自参考系统 dictionary 集合 ajzl 字典（55 项），value=dm, label=mc
const KEY_OPTIONS = [
  { value: '0', label: '运行状态' }, { value: '1', label: '火警' }, { value: '2', label: '故障' },
  { value: '3', label: '屏蔽' }, { value: '4', label: '监管' }, { value: '5', label: '启停' },
  { value: '6', label: '反馈' }, { value: '7', label: '延时' }, { value: '8', label: '主电故障' },
  { value: '9', label: '备电故障' }, { value: '10', label: '总线故障' },
  { value: '11', label: '手动状态' }, { value: '12', label: '配置改变' }, { value: '13', label: '复位状态' },
  { value: '14', label: '消音状态' }, { value: '21', label: '上' }, { value: '22', label: '下' },
  { value: '23', label: '确定' }, { value: '24', label: '取消' }, { value: '25', label: '删除(退出)' },
  { value: '26', label: '功能菜单' }, { value: '27', label: '*' }, { value: '28', label: '#' },
  { value: '29', label: '左' }, { value: '30', label: '右' }, { value: '41', label: '信息' },
  { value: '42', label: '隔离' }, { value: '43', label: '报警' }, { value: '44', label: '故障' },
  { value: '45', label: '报警设备关闭(声光停)' }, { value: '46', label: '报警设备启动(声光启)' },
  { value: '47', label: '报警延迟关闭' }, { value: '48', label: '建筑物内有人值班' },
  { value: '49', label: '远程报警关闭' }, { value: '50', label: '检查' }, { value: '51', label: '自检' },
  { value: '60', label: '0' }, { value: '61', label: '1' }, { value: '62', label: '2' },
  { value: '63', label: '3' }, { value: '64', label: '4' }, { value: '65', label: '5' },
  { value: '66', label: '6' }, { value: '67', label: '7' }, { value: '68', label: '8' },
  { value: '69', label: '9' }, { value: '71', label: 'F1' }, { value: '72', label: 'F2' },
  { value: '73', label: 'F3' }, { value: '74', label: 'F4' }, { value: '75', label: 'F5' },
  { value: '76', label: 'F6' }, { value: '77', label: 'F7' }, { value: '78', label: 'F8' },
  { value: '79', label: 'F9' },
]

export default defineComponent({
  name: 'WlwglControl',
  props: {
    record: { type: Object, default: () => ({}) },
    ids: { type: Array, default: () => [] },
  },
  emits: ['close'],
  setup(props, { emit }) {
    const state = reactive({
      loading: true,
      submitting: false,
      kzfs: '1',
      zl: '',
      zlzjh: 0,
      zlhlh: 0,
      zlsbh: 0,
      bjlx: 0,
      zlbjdz: '',
      lastCode: '',
      errorFields: [] as FieldKey[],
      keyOptions: KEY_OPTIONS.slice() as Array<{ value: string, label: string }>,
      keyFiltered: false,
      controllerName: '',
      record: {} as Record<string, any>,
    })
    const id = (props.ids && props.ids[0]) || ''

    /** 按键选项改为字典驱动（WLWGL_AJZL），不再硬编码；失败时回退内置列表 */
    const loadKeyOptions = async () => {
      try {
        const res: any = await axios.post({
          sys: { authCode: 'QTQX_ZDGL', cllx: 'zdList' },
          yobj: { zdlb: 'WLWGL_AJZL' },
        })
        const data = res?.data?.data || {}
        const list = Array.isArray(data)
          ? data
          : Object.keys(data).map(k => ({ dm: k, ...(data[k] || {}) }))
        const options = list
          .map((o: any) => ({ value: String(o.dm), label: o.mc || String(o.dm) }))
          .sort((a: any, b: any) => Number(a.px || 0) - Number(b.px || 0))
        if (options.length > 0) state.keyOptions = options
      } catch (e: any) {
        // 字典不可用时保持内置兜底，避免控制页整体不可用
      }
    }

    /** 按网关控制器（WLWGL_XHAJ.kzq = 支持型号反控范围 id）过滤按键；无配置则显示全部 */
    const loadModelKeys = async (rec: any) => {
      const kzq = rec && (rec.kongzhiId || rec.kzq)
      if (!kzq) return
      try {
        const res: any = await axios.post({
          sjdx: { dxdm: 'WLWGL_XHAJ' },
          sys: { cllx: 'select', authCode: 'WLWGL_XHAJ' },
          yobj: { kzq: String(kzq) },
          page: { pageNumber: 1, pageSize: 1 },
          fields: {},
        })
        const rows = res?.data?.list || res?.data?.rows || res?.data?.data?.list || []
        const row = rows[0]
        if (!row || !row.ajs) return
        const codes = String(row.ajs).split(',').map(v => v.trim()).filter(Boolean)
        if (codes.length === 0) return
        state.keyOptions = state.keyOptions.filter((o: any) => codes.includes(o.value))
        state.keyFiltered = true
        state.controllerName = row.kzqMc || String(kzq)
      } catch (e: any) {
        // 关联不到配置时保持全部按键，符合需求
      }
    }

    onMounted(async () => {
      if (props.record && props.record.wgbh) {
        state.record = props.record as any
        state.kzfs = String(state.record.kzfs || '1')
        state.zlzjh = Number(state.record.zlzjh || 0)
        state.zlhlh = Number(state.record.zlhlh || 0)
        state.zlsbh = Number(state.record.zlsbh || 0)
        state.bjlx = Number(state.record.bjlx || 0)
        await loadKeyOptions()
        await loadModelKeys(state.record)
        state.loading = false
        return
      }
      if (!id) {
        ElMessage.error('缺少网关ID参数')
        state.loading = false
        return
      }
      try {
        const res: any = await axios.post({
          sjdx: { dxdm: 'WLWGL_WGGL' },
          sys: { cllx: 'select', authCode: 'WLWGL_WGGL', ids: id },
          yobj: { id },
          fields: {},
          page: { pageSize: 1, pageNumber: 1 },
        })
        const rows = res?.data?.rows || res?.data?.data || []
        state.record = rows[0] || {}
        state.kzfs = String(state.record.kzfs || '1')
        state.zlzjh = Number(state.record.zlzjh || 0)
        state.zlhlh = Number(state.record.zlhlh || 0)
        state.zlsbh = Number(state.record.zlsbh || 0)
        state.bjlx = Number(state.record.bjlx || 0)
        await loadKeyOptions()
        await loadModelKeys(state.record)
      } catch (e: any) {
        ElMessage.error('加载网关信息失败：' + (e?.message || e))
      } finally {
        state.loading = false
      }
    })

    /** 空值判定：null/undefined/空白/0 均视为未填写（编号类字段 0 表示未选择） */
    const isBlank = (value: any): boolean => {
      if (value === null || value === undefined) return true
      const text = String(value).trim()
      return text === '' || text === '0'
    }

    /** 用户重新填写字段时清除该字段的错误态 */
    const clearFieldError = (key: FieldKey) => {
      state.errorFields = state.errorFields.filter((field: FieldKey) => field !== key)
    }

    /**
     * 协议模式按指令逐项校验必填字段。
     * @returns 缺失字段的中文名称数组；空数组表示校验通过。
     */
    const validateRequired = (mode: string, code: string): string[] => {
      state.errorFields = []
      if (mode !== '1') return []
      const required = REQUIRED_BY_CODE[code] || []
      const missing = required.filter((key: FieldKey) => isBlank(state[key]))
      state.errorFields = missing
      return missing.map((key: FieldKey) => FIELD_LABELS[key])
    }

    /** 点击指令/按键按钮即执行：mode=1 协议指令，mode=2 按键编码 */
    const run = async (mode: string, code: string, label: string) => {
      if (state.submitting) return
      // 校验不通过：明确提示缺失项并高亮输入框，绝不发送请求
      const missingLabels = validateRequired(mode, code)
      if (missingLabels.length > 0) {
        ElMessage.error(`${label} 缺少必填项：${missingLabels.join('、')}`)
        return
      }
      state.submitting = true
      state.zl = code
      state.lastCode = code
      try {
        const payload: any = {
          wgbh: state.record.wgbh,
          sbydz: state.record.sbydz,
          kzfs: mode,
          // 协议模式：zl=指令；按键模式：ajzl=按键编码（后端转成 zlkzfs/ajzl 报文）
          zl: mode === '1' ? code : '',
          ajzl: mode === '2' ? code : '',
          zlzjh: state.zlzjh || '',
          zlhlh: state.zlhlh || '',
          zlsbh: state.zlsbh || '',
          bjlx: state.bjlx || '',
          zlbjdz: state.zlbjdz,
        }
        const res: any = await axios.post({
          sjdx: { dxdm: 'WLWGL_WGGL' },
          sys: { cllx: 'control', authCode: 'WLWGL_WGGL' },
          yobj: payload,
          fields: {},
        })
        if (res?.status === false) {
          ElMessage.error(`${label} 执行失败：${res?.msg || ''}`)
        } else {
          ElMessage.success(`${label} 已执行`)
        }
      } catch (e: any) {
        ElMessage.error(`${label} 执行失败：${e?.message || e}`)
      } finally {
        state.submitting = false
      }
    }

    /** 协议模式数字输入框，带必填校验错误态 */
    const numField = (label: string, key: NumFieldKey) => {
      const invalid = state.errorFields.includes(key)
      return (
        <div style="display:flex;flex-direction:column;gap:4px;width:48%">
          <div style="display:flex;align-items:center;gap:8px">
            <span style={{ width: '100px', textAlign: 'right', color: invalid ? '#f56c6c' : '#606266' }}>
              {invalid ? '* ' : ''}{label}:
            </span>
            <input type="number" value={state[key]}
              onInput={(e: any) => { state[key] = Number(e.target.value); clearFieldError(key) }}
              style={{
                flex: 1, padding: '4px 8px', borderRadius: '4px',
                border: `1px solid ${invalid ? '#f56c6c' : '#dcdfe6'}`,
                background: invalid ? '#fef0f0' : '#fff',
              }} />
          </div>
          {invalid ? <div style="color:#f56c6c;font-size:12px;padding-left:108px">请填写{label}</div> : null}
        </div>
      )
    }

    return { state, run, numField, clearFieldError, ZL_OPTIONS, KEY_OPTIONS }
  },
  render() {
    const s = this.state
    const btnBase: any = {
      padding: '6px 14px', border: '1px solid #dcdfe6', borderRadius: '4px',
      background: '#fff', cursor: 'pointer', fontSize: '13px',
    }
    const commandButtons = () => this.ZL_OPTIONS.map((o) => (
      <button key={o.value} disabled={s.submitting}
        onClick={() => this.run('1', o.value, o.label)}
        style={{ ...btnBase, ...(s.lastCode === o.value ? { background: '#409eff', color: '#fff', borderColor: '#409eff' } : {}), ...(s.submitting ? { opacity: 0.6, cursor: 'not-allowed' } : {}) }}>
        {o.label}
      </button>
    ))

    return (
      <div style="padding:16px;max-width:900px">
        <h3 style="margin:0 0 16px">控制【网关管理】</h3>
        {s.loading ? <div>加载中...</div> : (
          <div>
            <div style="display:flex;flex-wrap:wrap;gap:12px 24px;margin-bottom:16px">
              <span>网关编号：{s.record.wgbh}</span>
              <span>设备源地址：{s.record.sbydz}</span>
              <span>具体位置：{s.record.jtwz}</span>
              <span>安装楼栋：{s.record.azld}</span>
              <span>安装楼层：{s.record.azlc}</span>
            </div>
            <div style="display:flex;align-items:center;gap:12px;margin-bottom:16px">
              <span>* 指令控制方式:</span>
              <label style="display:flex;align-items:center;gap:4px;cursor:pointer">
                <input type="radio" name="kzfs" value="1" checked={s.kzfs === '1'}
                  onChange={() => { s.kzfs = '1'; s.errorFields = [] }} />协议
              </label>
              <label style="display:flex;align-items:center;gap:4px;cursor:pointer">
                <input type="radio" name="kzfs" value="2" checked={s.kzfs === '2'}
                  onChange={() => { s.kzfs = '2'; s.errorFields = [] }} />按键
              </label>
            </div>
            {s.kzfs === '1' ? (
              <div>
                {/* 先填参数 */}
                <div style="display:flex;flex-wrap:wrap;gap:12px 24px;margin-bottom:12px">
                  {this.numField('指令主机号', 'zlzjh')}
                  {this.numField('指令回路号', 'zlhlh')}
                  {this.numField('指令设备号', 'zlsbh')}
                  {this.numField('部件类型', 'bjlx')}
                </div>
                <div style="display:flex;align-items:center;gap:8px;margin-bottom:16px">
                  <span style={{ width: '100px', textAlign: 'right', color: s.errorFields.includes('zlbjdz') ? '#f56c6c' : '#606266' }}>
                    {s.errorFields.includes('zlbjdz') ? '* ' : ''}指令部件地址:
                  </span>
                  <input value={s.zlbjdz}
                    onInput={(e: any) => { s.zlbjdz = e.target.value; this.clearFieldError('zlbjdz') }}
                    style={{
                      flex: 1, padding: '4px 8px', borderRadius: '4px',
                      border: `1px solid ${s.errorFields.includes('zlbjdz') ? '#f56c6c' : '#dcdfe6'}`,
                      background: s.errorFields.includes('zlbjdz') ? '#fef0f0' : '#fff',
                    }} />
                  {s.errorFields.includes('zlbjdz')
                    ? <span style="color:#f56c6c;font-size:12px">请填写指令部件地址</span>
                    : null}
                </div>
                {/* 参数填完后再展示指令按钮组 */}
                <div style="display:flex;align-items:flex-start;gap:8px;margin-bottom:16px;padding-top:12px;border-top:1px dashed #e4e7ed">
                  <span style="width:100px;text-align:right;padding-top:6px;color:#606266">* 指令:</span>
                  <div style="display:flex;flex-wrap:wrap;gap:8px;flex:1">
                    {commandButtons()}
                  </div>
                </div>
              </div>
            ) : (
              <div style="margin-bottom:16px">
                {s.keyFiltered ? (
                  <div style="margin-bottom:8px;font-size:12px;color:#606266">
                    已按控制器【{s.controllerName}】的型号按键配置过滤，仅显示 {s.keyOptions.length} 个按键；未配置时显示全部按键。
                  </div>
                ) : null}
                <div style="display:flex;align-items:flex-start;gap:8px">
                <span style="width:80px;text-align:right;padding-top:6px">* 按键指令:</span>
                <div style="display:flex;flex-wrap:wrap;gap:8px;flex:1">
                  {s.keyOptions.map((o) => (
                    <button key={o.value} disabled={s.submitting}
                      onClick={() => this.run('2', o.value, o.label)}
                      style={{ ...btnBase, ...(s.lastCode === o.value ? { background: '#409eff', color: '#fff', borderColor: '#409eff' } : {}), ...(s.submitting ? { opacity: 0.6, cursor: 'not-allowed' } : {}) }}>
                      {o.label}
                    </button>
                  ))}
                </div>
                </div>
              </div>
            )}
            <div style="display:flex;align-items:center;gap:8px">
              <span style="font-size:12px;color:#909399">点击指令/按键按钮即执行，无需再点"执行"</span>
              <button onClick={() => this.$emit('close')}
                style="padding:6px 20px;background:#fff;border:1px solid #dcdfe6;border-radius:4px;cursor:pointer">
                关闭
              </button>
            </div>
          </div>
        )}
      </div>
    )
  },
})

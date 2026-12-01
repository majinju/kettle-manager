import axios from '@/axios'
import { defineComponent, reactive, onMounted } from 'vue'

const ZL_OPTIONS = [
  { value: '1', label: '复位' },
  { value: '2', label: '消音' },
  { value: '3', label: '自动' },
  { value: '4', label: '手动' },
  { value: '5', label: '启动' },
  { value: '6', label: '停止' },
]
const KEY_OPTIONS = [
  '运行状态', '火警', '故障', '屏蔽', '监管', '启停', '反馈', '延时', '主电故障', '备电故障', '总线故障',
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
      msg: '',
      kzfs: '1',
      zl: '',
      zlzjh: 0,
      zlhlh: 0,
      zlsbh: 0,
      bjlx: 0,
      zlbjdz: '',
      record: {} as Record<string, any>,
    })
    const id = (props.ids && props.ids[0]) || ''

    onMounted(async () => {
      if (props.record && props.record.wgbh) {
        state.record = props.record as any
        state.kzfs = String(state.record.kzfs || '1')
        state.zlzjh = Number(state.record.zlzjh || 0)
        state.zlhlh = Number(state.record.zlhlh || 0)
        state.zlsbh = Number(state.record.zlsbh || 0)
        state.bjlx = Number(state.record.bjlx || 0)
        state.loading = false
        return
      }
      if (!id) {
        state.msg = '缺少网关ID参数'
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
      } catch (e: any) {
        state.msg = '加载网关信息失败：' + (e?.message || e)
      } finally {
        state.loading = false
      }
    })

    const exec = async () => {
      state.submitting = true
      state.msg = ''
      try {
        const payload: any = {
          wgbh: state.record.wgbh,
          sbydz: state.record.sbydz,
          jxfs: state.record.jxfs,
          kzfs: state.kzfs,
          zl: state.zl,
          zlzjh: state.zlzjh,
          zlhlh: state.zlhlh,
          zlsbh: state.zlsbh,
          bjlx: state.bjlx,
          zlbjdz: state.zlbjdz,
        }
        const res: any = await axios.post({
          sjdx: { dxdm: 'WLWGL_WGGL' },
          sys: { cllx: 'control', authCode: 'WLWGL_WGGL' },
          yobj: payload,
          fields: {},
        })
        state.msg = res?.status === false ? (res?.msg || '执行失败') : '执行成功'
      } catch (e: any) {
        state.msg = '执行失败：' + (e?.message || e)
      } finally {
        state.submitting = false
      }
    }

    const numField = (label: string, key: 'zlzjh' | 'zlhlh' | 'zlsbh' | 'bjlx') => (
      <div style="display:flex;align-items:center;gap:8px;width:48%">
        <span style="width:80px;text-align:right">{label}:</span>
        <input type="number" value={state[key]} onInput={(e: any) => (state[key] = Number(e.target.value))}
          style="flex:1;padding:4px 8px;border:1px solid #dcdfe6;border-radius:4px" />
      </div>
    )

    return { state, exec, numField, ZL_OPTIONS, KEY_OPTIONS }
  },
  render() {
    const s = this.state
    const btnBase: any = {
      padding: '6px 14px', border: '1px solid #dcdfe6', borderRadius: '4px',
      background: '#fff', cursor: 'pointer', fontSize: '13px',
    }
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
                  onChange={() => (s.kzfs = '1')} />协议
              </label>
              <label style="display:flex;align-items:center;gap:4px;cursor:pointer">
                <input type="radio" name="kzfs" value="2" checked={s.kzfs === '2'}
                  onChange={() => (s.kzfs = '2')} />按键
              </label>
            </div>
            {s.kzfs === '1' ? (
              <div>
                <div style="display:flex;align-items:center;gap:8px;margin-bottom:12px">
                  <span style="width:80px;text-align:right">* 指令:</span>
                  <div style="display:flex;flex-wrap:wrap;gap:8px">
                    {this.ZL_OPTIONS.map((o) => (
                      <button key={o.value} onClick={() => (s.zl = o.value)}
                        style={{ ...btnBase, ...(s.zl === o.value ? { background: '#409eff', color: '#fff', borderColor: '#409eff' } : {}) }}>
                        {o.label}
                      </button>
                    ))}
                  </div>
                </div>
                <div style="display:flex;flex-wrap:wrap;gap:12px 24px;margin-bottom:12px">
                  {this.numField('指令主机号', 'zlzjh')}
                  {this.numField('指令回路号', 'zlhlh')}
                  {this.numField('指令设备号', 'zlsbh')}
                  {this.numField('部件类型', 'bjlx')}
                </div>
                <div style="display:flex;align-items:center;gap:8px;margin-bottom:16px">
                  <span style="width:80px;text-align:right">指令部件地址:</span>
                  <input value={s.zlbjdz} onInput={(e: any) => (s.zlbjdz = e.target.value)}
                    style="flex:1;padding:4px 8px;border:1px solid #dcdfe6;border-radius:4px" />
                </div>
              </div>
            ) : (
              <div style="display:flex;align-items:flex-start;gap:8px;margin-bottom:16px">
                <span style="width:80px;text-align:right;padding-top:6px">* 按键指令:</span>
                <div style="display:flex;flex-wrap:wrap;gap:8px;flex:1">
                  {this.KEY_OPTIONS.map((label) => (
                    <button key={label} onClick={() => (s.zl = label)}
                      style={{ ...btnBase, ...(s.zl === label ? { background: '#409eff', color: '#fff', borderColor: '#409eff' } : {}) }}>
                      {label}
                    </button>
                  ))}
                </div>
              </div>
            )}
            <div style="display:flex;gap:8px">
              <button onClick={this.exec} disabled={s.submitting}
                style="padding:6px 20px;background:#409eff;color:#fff;border:none;border-radius:4px;cursor:pointer">
                执行
              </button>
              <button onClick={() => this.$emit('close')}
                style="padding:6px 20px;background:#fff;border:1px solid #dcdfe6;border-radius:4px;cursor:pointer">
                关闭
              </button>
            </div>
            {s.msg && <div style="margin-top:12px;color:#606266">{s.msg}</div>}
          </div>
        )}
      </div>
    )
  },
})

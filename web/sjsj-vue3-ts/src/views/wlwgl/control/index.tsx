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
      } catch (e: any) {
        ElMessage.error('加载网关信息失败：' + (e?.message || e))
      } finally {
        state.loading = false
      }
    })

    const exec = async () => {
      state.submitting = true
      try {
        const payload: any = {
          wgbh: state.record.wgbh,
          sbydz: state.record.sbydz,
          kzfs: state.kzfs,
          // 协议模式：zl=指令；按键模式：ajzl=按键编码（后端转成 zlkzfs/ajzl 报文）
          zl: state.kzfs === '1' ? state.zl : '',
          ajzl: state.kzfs === '2' ? state.zl : '',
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
          ElMessage.error(res?.msg || '执行失败')
        } else {
          ElMessage.success('执行成功')
        }
      } catch (e: any) {
        ElMessage.error('执行失败：' + (e?.message || e))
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
                  {this.KEY_OPTIONS.map((o) => (
                    <button key={o.value} onClick={() => (s.zl = o.value)}
                      style={{ ...btnBase, ...(s.zl === o.value ? { background: '#409eff', color: '#fff', borderColor: '#409eff' } : {}) }}>
                      {o.label}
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
          </div>
        )}
      </div>
    )
  },
})

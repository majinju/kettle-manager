/**
 * 控制弹窗按键分组（55 项，按 WLWGL_AJZL 的 value 精确归类）。
 *
 * 注意：字典中 dm=2 与 dm=44 的 mc 都是「故障」。这里不改字典名称（避免影响
 * 生产控制指令语义），仅通过 tip 属性在悬停时显示编码消歧；执行仍按 value。
 */

export interface KeyOption {
  value: string;
  label: string;
  tip?: string;
}

export interface KeyGroup {
  label: string;
  values: string[];
  options: KeyOption[];
}

/** 7 个功能分组，顺序即页面展示顺序 */
export const KEY_GROUPS: Array<{ label: string; values: string[] }> = [
  { label: '状态类', values: ['0', '11', '12', '13', '14', '5', '6', '7'] },
  { label: '火警/报警类', values: ['1', '43', '45', '46', '47', '48', '49'] },
  // value 2 与 44 同 label，靠 value 消歧
  { label: '故障/屏蔽类', values: ['2', '44', '3', '4', '8', '9', '10', '42'] },
  { label: '操作/导航类', values: ['21', '22', '29', '30', '23', '24', '25', '26', '41', '50', '51'] },
  { label: '符号类', values: ['27', '28'] },
  { label: '数字键', values: ['60', '61', '62', '63', '64', '65', '66', '67', '68', '69'] },
  { label: '功能键', values: ['71', '72', '73', '74', '75', '76', '77', '78', '79'] },
];

/**
 * 把当前可选的按键（可能已被控制器型号过滤）按功能分组。
 * 未命中 7 组的 value 统一放进「其他」兜底组，保证按键一个不丢。
 */
export function groupKeyOptions(options: KeyOption[]): KeyGroup[] {
  const source: KeyOption[] = Array.isArray(options) ? options : [];
  const used = new Set<string>()

  const groups: KeyGroup[] = KEY_GROUPS.map((group) => {
    const optionsInGroup = source
      .filter((option) => group.values.includes(option.value) && !used.has(option.value))
      .map((option) => ({
        ...option,
        tip: option.label === '故障' ? `故障（编码 ${option.value}）` : option.label,
      }))
    optionsInGroup.forEach((option) => used.add(option.value))
    return { label: group.label, values: group.values, options: optionsInGroup }
  }).filter((group) => group.options.length > 0)

  const rest = source
    .filter((option) => !used.has(option.value))
    .map((option) => ({ ...option, tip: option.label }))
  if (rest.length > 0) {
    groups.push({
      label: '其他',
      values: rest.map((option) => option.value),
      options: rest,
    })
  }

  return groups
}

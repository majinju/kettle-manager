/**
 * 字段语义分类（全系统单一事实源）
 *
 * 背景：本系统的字段渲染分散在三个入口——
 *   1. MyForm/index.tsx            编辑/详情表单
 *   2. MySelectGrid/initCxx        列表页查询区
 *   3. MySelectGrid/initTableColumn 列表页表格列
 * 三处各自用 switch 把 kjlx/zdlx 映射到控件与占行，规则重复且互相漂移；
 * 升级 vxe 官方版后又暴露出「大 JSON 字段仍用 $input 单行」等问题。
 *
 * 本模块把「字段元数据 → 语义分类 → 控件 + 占行」抽成纯函数，三处统一消费：
 *   - 配置只需要维护字段的 kjlx / zdlx / kzxx.kjkz 等元数据；
 *   - 控件语义、是否整行、默认控件都由这里一处决定；
 *   - 显式配置（kjkz.span / zdkd 编码）始终优先。
 * 同一份分类结果未来可直接供移动端渲染器复用（见 docs/mobile-adaptation-design.md）。
 */

/** 控件语义分类 */
export type FieldSemantic =
    | 'json'        // JSON 文档（用代码编辑器 + JSON 格式化）
    | 'textarea'    // 大段纯文本
    | 'richText'    // 富文本 / Markdown
    | 'file'        // 附件
    | 'image'       // 图片
    | 'subGrid'     // 子表
    | 'group'       // 分组标题
    | 'multiEnum'   // 多选枚举
    | 'enum'        // 单选枚举
    | 'date'        // 日期时间
    | 'number'      // 数字
    | 'switch'      // 开关
    | 'actions'     // 按钮组
    | 'custom'      // 插槽 / 自定义
    | 'text';       // 普通短文本（默认）

/** 分类结果 */
export interface FieldDescriptor {
    semantic: FieldSemantic;
    /** 是否应占整行（24 栅格） */
    fullRow: boolean;
    /** 表单/查询区默认控件名（vxe itemRender.name） */
    formRender: string;
    /** 表格列默认编辑控件名（vxe editRender.name），空串表示不可编辑 */
    columnRender: string;
}

/** 需要占整行的语义 */
const FULL_ROW_SEMANTICS: FieldSemantic[] = [
    'json', 'textarea', 'richText', 'file', 'image', 'subGrid', 'group'
];

/**
 * 大内容物理类型（大小写不敏感）。
 * 注意：zdlx 经后端字典翻译后实际值可能是 CLOB / JSON / VARCHAR2 / NUMBER，
 * 因此这里统一转小写再比较，避免「小写比较对大写值失配」的历史问题。
 */
const LONG_DB_TYPES = ['json', 'clob', 'text', 'longtext', 'nclob', 'blob'];

/** kjlx → 语义（按优先级匹配，越具体越靠前） */
const KJLX_SEMANTIC: Array<[string | string[], FieldSemantic]> = [
    [['jsoneditor', 'json', 'MyJsonEditor'], 'json'],
    [['$textarea', 'textarea'], 'textarea'],
    [['MyEditor', 'MyMixEditor', 'MyMarkDown', 'MyDocument'], 'richText'],
    [['MyFile'], 'file'],
    [['MyImage'], 'image'],
    [['MySelectGrid'], 'subGrid'],
    [['MyGroup'], 'group'],
    [['MyTransfer', 'MyDownListMultiple', '$checkbox'], 'multiEnum'],
    [['$switch'], 'switch'],
    [['$radio', '$select', 'MySelect', 'MyDownList', 'MyCascader', 'ElCascader'], 'enum'],
    [['ElDatePicker'], 'date'],
    [['ElInputNumber', 'MyNumPicker'], 'number'],
    [['$buttons'], 'actions'],
    [['slot', 'MyMenu', 'MyIconPicker', 'MyRealTimeMsg'], 'custom']
];

/** 语义 → 表单区默认控件 */
const FORM_RENDER: Record<FieldSemantic, string> = {
    json: 'MyMarkDown',
    textarea: '$textarea',
    richText: 'MyMarkDown',
    file: 'MyFile',
    image: 'MyImage',
    subGrid: 'MySelectGrid',
    group: 'MyGroup',
    multiEnum: 'MyCheckbox',
    enum: 'MySelect',
    date: 'ElDatePicker',
    number: 'ElInputNumber',
    switch: 'MySwitch',
    actions: '$buttons',
    custom: 'slot',
    text: '$input'
};

/** 语义 → 表格列默认编辑控件 */
const COLUMN_RENDER: Record<FieldSemantic, string> = {
    json: '',           // 大 JSON 列默认只读，展示省略 + tooltip
    textarea: 'textarea',
    richText: '',
    file: '',
    image: '',
    subGrid: '',
    group: '',
    multiEnum: 'MySelect',
    enum: 'MySelect',
    date: 'ElDatePicker',
    number: 'ElInputNumber',
    switch: 'MySwitch',
    actions: '',
    custom: '',
    text: '$input'
};

/**
 * 按 kjlx 判定语义；kjlx 缺失/未知时，用 zdlx（物理类型）兜底。
 * 这样即使字段没配 kjlx（如历史数据里的 sbsj），也能识别成 JSON/大文本。
 */
export function classifyField(field: any): FieldDescriptor {
    const kjlx = String(field?.kjlx || '').trim();
    const zdlx = String(field?.zdlx || '').trim().toLowerCase();

    let semantic: FieldSemantic = 'text';
    for (const [keys, sem] of KJLX_SEMANTIC) {
        const list = Array.isArray(keys) ? keys : [keys];
        if (list.indexOf(kjlx) !== -1) {
            semantic = sem;
            break;
        }
    }
    // kjlx 未命中具体语义（保持默认 text）时，用物理类型兜底识别大内容字段
    if (semantic === 'text' && LONG_DB_TYPES.indexOf(zdlx) !== -1) {
        semantic = zdlx === 'json' ? 'json' : 'textarea';
    }

    return {
        semantic,
        fullRow: FULL_ROW_SEMANTICS.indexOf(semantic) !== -1,
        formRender: FORM_RENDER[semantic],
        columnRender: COLUMN_RENDER[semantic]
    };
}

/**
 * 计算表单项占行（24 栅格）。
 * 优先级（高→低）：kzxx.kjkz.span / cllxkz[cllx].kjkz.span 显式配置 > zdkd 编码 > 语义自动判断 > 默认 8。
 * 注意：显式配置由调用方在 merge kjkz 时覆盖，本函数只给出「默认+语义」结果。
 *
 * @param field 字段元数据
 * @param zdkd  处理类型相关的宽度编码（MyForm 取 cllxkz[cllx].zdkd，查询区取 f.zdkd）
 */
export function resolveSpan(field: any, zdkd?: number): number {
    // zdkd 编码：>10000 表示显式占行，取模后换算（MyForm 用 %10000/100，查询区用 %100）
    if (zdkd && zdkd > 10000) {
        const span = Math.round((zdkd % 10000) / 100);
        if (span > 0 && span <= 24) {
            return span;
        }
    }
    return classifyField(field).fullRow ? 24 : 8;
}

/**
 * 查询/搜索表单控件降级（工单 #59）。
 *
 * 老版本行为：大文本 / 编辑器 / JSON 等大组件在查询区落到 switch 的 default，
 * 被强制渲染为普通单行输入框 '$input'；这些大组件只在编辑/新增表单里才展开。
 * 本函数把该行为固化为可测试的纯函数：大内容字段在查询区一律 '$input'，
 * 其余字段保持调用方已选定的控件（fallback）不变。
 */
export function resolveQueryRender(field: any, fallback: string): string {
    return classifyField(field).fullRow ? '$input' : fallback;
}

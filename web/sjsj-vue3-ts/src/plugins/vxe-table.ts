
import MyDownList from "../components/MyDownList";

import 'xe-utils';

//专业表单、表格工具vxe-table
import VXETable from 'vxe-table';
// v4.24 起 VxeGrid 不再随默认 components 安装，需要显式引入注册
import VxeGrid from 'vxe-table/es/vxe-grid';
import 'vxe-table/lib/style.css';

//vxe-table的饿了么扩展，支持饿了么的组件
import VxeExtend from "@/plugins/vxe-extend";
// import i18n from "@/i18n";

import VxeUI from '@majinju/vxe-pc-ui'
import '@majinju/vxe-pc-ui/lib/style.css'
// vxe-table 使用独立的 @vxe-ui/core@4.x 单例，全局配置必须同时写到该实例，
// 否则 table 的 showOverflow 等默认值取不到，单元格会走 pre-line 换行。
import { VxeUI as TableCoreUI } from '@vxe-ui/core'

import VxeUIPluginRenderElement from '@vxe-ui/plugin-render-element'
import '@vxe-ui/plugin-render-element/dist/style.css'

import VXETablePluginExportPDF from '@vxe-ui/plugin-export-pdf'
import VxeUIPluginExportXLSX from '@vxe-ui/plugin-export-xlsx'
import VxeUIPluginRenderChart from '@vxe-ui/plugin-render-chart'
import '@vxe-ui/plugin-render-chart/dist/style.css'

/**
 * 表单全局配置
 */
export const options = {
  // 对组件内置的提示语进行国际化翻译
  // i18n: (key: any, args: any) => i18n.global.t(key, args),
  // // 可选，对参数中的列头、校验提示..等进行自动翻译（只对支持国际化的有效）
  // translate(key: any, args: any) {
  //   // 例如，只翻译 "app." 开头的键值
  //   if (key && key.indexOf('app.') > -1) {
  //     return i18n.global.t(key, args)
  //   }
  //   return key
  // },
  size: "mini",
  elementSize: "small",
  input: {
    clearable: true,
    size: ""
  },
  select: {
    clearable: true,
    //不建议修改该默认值，如分页等场景会使用该控件，修改了默认值会导致分页异常
    // optionProps: {
    //   value: "dm",
    //   label: "mc"
    // }
  },
  switch: {
    size: ""
  },
  button: {
    size: ""
  },
  textarea: {
    showWordCount: true,
    maxlength: 5000,
    rows: 5,
    resize: "vertical",
    autosize: { minRows: 5, maxRows: 10 }
  },
  form: {
    titleColon: true,
    titleWidth: "100",
    titleAlign: "right",
    titleOverflow: "tooltip"
  },
  toolbar: {
    export: false,
    custom: false,
    size: ""
  },
  table: {
    border: true,
    resizable: true,
    autoResize: true,
    stripe: true,
    showOverflow: "tooltip",
    highlightHoverRow: true,
    highlightCurrentRow: true,
    maxHeight: 550,
    keepSource: true
  },
  column:{
    align: "center",
    // 列表列宽上限（工单#54）：原硬编码 200px 在 vxe 官方版升级后把操作列压到约 200px，
    // 按钮挤成一行。提为全局配置参数，统一放宽到 250px：普通列仍按字段宽度 zdkd 渲染，
    // 仅内容需要更宽的列（如操作列）才受此上限约束，不再给单个数据对象配死宽度。
    maxWidth: '250px'
  },
  pager: {
    pageSize: 10,
    pageSizes: [10, 20, 50, 100, 500],
    layouts: ['PrevJump', 'PrevPage', 'JumpNumber', 'NextPage', 'NextJump', 'Sizes', 'FullJump', 'Total'],
    className: "my-pager",
    autoHidden: false
  },
  modal: {
    // width: "80%",
    // height: "80%",
    resize: true,
    showZoom: true
  }
}
//复用
options.input.size = options.size;
options.switch.size = options.size;
options.button.size = options.size;
options.toolbar.size = options.size;
VxeUI.setConfig(options as any);
// 同一份全局配置写给 vxe-table 的 core；setConfig 内部为深合并，不会覆盖 core4 自带默认值
TableCoreUI.setConfig(options as any);
VxeUI.use(VXETablePluginExportPDF, {
  // 支持中文字体，字体库非常大，建议下载到项目本地
  fontName: 'SourceHanSans-Normal',
  fonts: [
    {
      fontName: 'SourceHanSans-Normal',
      fontUrl: '/resource/js/source-han-sans-normal.js'
    }
  ]
}).use(VxeUIPluginExportXLSX,{
}).use(VxeUIPluginRenderElement).use(VxeUIPluginRenderChart).use(VxeExtend)
// VxeUI.renderer.forEach((item: any,name:any) => {
//   console.log(item,name)
// })
export default (app: any) => {
  app.use(VxeUI).use(VXETable).use(VxeGrid);
  app.component(MyDownList);
}

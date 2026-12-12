import axios from "@/axios";
import {assignDeep, getByPath, isEmpty, isNumber, setByPath} from "@/utils/common";
import {nextTick, reactive, ref} from "vue";
import * as echarts from "echarts/core";
import {BarChart, LineChart, PieChart, ScatterChart} from "echarts/charts";
import {
    DatasetComponent, GridComponent, LegendComponent,
    TitleComponent, ToolboxComponent, TooltipComponent
} from "echarts/components";
import {CanvasRenderer} from "echarts/renderers";

// 低代码图表 option 由后台 kzxx 动态下发，可能用到下列任意图表/组件。
// 生产构建会 tree-shaking 掉 echarts 完整包入口的注册副作用，导致
// echarts.init 能创建实例、却没有任何 ChartView / CanvasPainter 图层（页面空白）。
// 这里按官方推荐显式注册，保证运行时一定有渲染器。
echarts.use([
    BarChart, LineChart, PieChart, ScatterChart,
    DatasetComponent, GridComponent, LegendComponent,
    TitleComponent, ToolboxComponent, TooltipComponent,
    CanvasRenderer
]);
import {VxeUI} from "@majinju/vxe-pc-ui";
import {ElMessage, ElMessageBox} from "element-plus";
import {options} from "@/plugins/vxe-table";

/**
 * 查询表格方法封装
 */
class SelectGridUtil {
    /**
     * 参数对象
     */
    private _myData:any=reactive<Object>({
        /**
         * 全局统一配置
         */
        options: options,
        tcckShow: false,
        tcckProps:{
            width:"80%",
            height:"80%"
        },
        showEdit: false,
        editTitle: "",
        //操作的行
        obj: null,
        editMode: null,
        /**
         * 对象基础信息
         */
        dxjcxx: {
            sjdx: {
                // dxdm:"",
                cscx:"1"
            },
            sys:{}
        },
        /**
         * 表格基础属性
         */
        gridOptions: {
            /**
             * 列表数据
             */
            data: [],
            /**
             * 分页配置
             */
            pagerConfig: {
                pageSize: options.pager.pageSize,
                pageSizes: options.pager.pageSizes,
                currentPage: 1,
                total: null
            },
        },
        selectReqData: {
            sys: {
                cllx: 'select'
            },
            page: {
                pageNumber: 1,
                totalRequired: true,
                pageSize: options.pager.pageSize,
                orderBy: ''
            },
            yobj: {}
        },
        formData: {
        },
        formRule: {
            // xmmc: [{ required: true, message: "请输入名称" }],
        }
    });
    /**
     * 输入参数对象
     */
    private _props:any = {};
    /**
     * 表格引用
     */
    private _xGrid=ref();
    /**
     * 图表引用
     */
    private _echartsRef=ref();
    /**
     * 音频引用
     */
    private _audio=ref();
    /**
     * 配置弹窗引用
     */
    private _xUpdate=ref();

    /**
     * 设置页大小
     * @param pageSize 页大小
     */
    setPageSize(pageSize: any){
        this._myData.selectReqData.page.pageSize = pageSize;
        this._myData.gridOptions.pagerConfig.pageSize = pageSize
    }
    /**
     * 设置当前页
     * @param currentPage 页大小
     */
    setPageNumber(currentPage: any){
        // 页码下限钳制为 1：vxe-pager 在首页越界或 total 未就绪时可能给出 0/空串，
        // 直接下发会让后端 offset 变成负数，导致 limit -10, 10 SQL 语法错误。
        const pageNumber = Math.max(1, Number(currentPage) || 1);
        this._myData.selectReqData.page.pageNumber = pageNumber;
        this._myData.gridOptions.pagerConfig.currentPage = pageNumber
    }
    /**
     * 分页切换事件
     * @param currentPage 当前页
     * @param pageSize 页大小
     */
    pageChange({ currentPage, pageSize }: any){
        this.setPageSize(pageSize);
        this.setPageNumber(currentPage);
        this._myData.selectReqData.page.totalRequired = false
        this.getList();
    }
    /**
     * 自定义字段排序
     * @param column
     */
    sortChange({ column }: any){
        let zddm = getByPath(column, "params.yszddm");
        if(isEmpty(zddm)){
            zddm = column.field

        }
        this._myData.selectReqData.page.orderBy = column.order ? (zddm + " " + column.order) : "";
        this._myData.selectReqData.page.totalRequired = false
        this.getList();
    }
    /**
     * 搜索按钮
     */
    search(){
        let fytjxs = getByPath(this._myData,"dxjcxx.sjdx.fytjxs")
        this._myData.fytjxs = isEmpty(fytjxs)?"1":fytjxs;
        //点击搜索按钮，恢复为第一页
        this.setPageNumber(1);
        this._myData.selectReqData.page.totalRequired = true
        this.getList()
    }
    /**
     * 获取总数
     */
    getTotal(){
        let query = { ...this._myData.selectReqData }
        query.page.totalRequired = true
        query.page.listRequired = false
        axios.post(query).then(req => {
            if (req.data.totalRow >= 0) {
                this._myData.gridOptions.pagerConfig.total = req.data.totalRow;
                this._myData.fytjxs = "0"
            }
        })
    }
    /**
     * 执行分页查询
     */
    getList(isLoading = true){
        this._myData.selectReqData.yobj = this._myData.formData;
        this._myData.selectReqData.page.listRequired = true;
        if (this._myData.fytjxs !== "1") {
            this._myData.selectReqData.page.totalRequired = false;
        }
        if (this._props.getList) {
            this._props.getList(this.getListMr, this._myData, this._xGrid)
        } else {
            this.getListMr(isLoading)
        }
    }
    getListMr(isLoading = true){
        axios.post(this._myData.selectReqData, { tloading: isLoading }).then(req => {
            if ((this._myData.selectReqData.page.totalRequired || this._myData.gridOptions.pagerConfig.total === null)
                && req.data.totalRow >= 0) {
                this._myData.gridOptions.pagerConfig.total = req.data.totalRow;
            }
            if (this._myData.fytjxs === "2" || this._myData.fytjxs === "3") {
                this._myData.gridOptions.pagerConfig.total = 9999999999999999999999;
            }
            this._myData.gridOptions.data = req.data.list
            if (!isEmpty(this._myData.lbmsValue)) {
                // lbmsChange 内部会用最新列表数据重建 option 并渲染图表，
                // 不能再把 req.data.list（数组）当作 echarts option 传进去。
                this.lbmsChange({ value: this._myData.lbmsValue })
            }
            this._xGrid.value.reloadData(this.myData.gridOptions.data)
            if (this.myData.bjsy && !isEmpty(this.myData.bjsy) && this._myData.audioPlay
                && this.myData.gridOptions.data.length > 0) {
                this._audio.value.play();
            }
        }).catch((e) => {
            console.log("查询失败：" + e);
            // 429 熔断/超时等失败场景：成功路径未执行，gridOptions.data 保持原值（旧数据不丢），
            // 仅轻提示，避免用户把“请求失败”误读为“暂无数据”
            ElMessage.warning("查询失败，已保留当前列表数据，请稍后重试");
        })
        if (this._myData.fytjxs === "2") {
            this.getTotal()
        }
    }
    lbmsChange({ value }: any){
        this._myData.lbmsValue = value
        if (value !== 'list') {
            this._myData.tableHideClass = "hidden"
            this._myData.lbmsList.map((item: any) => {
                if (item.dm === value) {
                    let option: any = {};
                    try {
                        option = typeof item.option === "string"
                            ? JSON.parse(item.option)
                            : JSON.parse(JSON.stringify(item.option || {}));
                    } catch (e) {
                        option = {};
                    }
                    if (!option.dataset) {
                        option.dataset = {};
                    }
                    option.dataset.source = this._myData.gridOptions.data
                    nextTick(() => {
                        this.updateEcharts(option)
                    })
                    return
                }
            })
        } else {
            this._myData.tableHideClass = ""
        }
    }
    updateEcharts(option: any){
        if(this._myData.tableHideClass !== "hidden"){
            return
        }
        const el = this._echartsRef.value;
        if (!el) {
            return
        }
        // 只有合法的 option 对象才交给 echarts；列表数据（数组）不是 option。
        if (!option || typeof option !== "object" || Array.isArray(option)) {
            return
        }
        // 复用同一 DOM 上已有实例，避免重复 init 产生空图层。
        let chart = echarts.getInstanceByDom(el);
        if (!chart) {
            chart = echarts.init(el);
        }
        // 低代码 kzxx 里 series 常写成单个对象，echarts 需要数组形式
        if (option.series && !Array.isArray(option.series)) {
            option.series = [option.series];
        }
        try {
            chart.clear();
            chart.setOption(option);
            // 容器由 v-show 控制，首次显示时宽度可能尚未布局完成，
            // 显式 resize 保证 zrender 取到正确尺寸并创建 canvas。
            chart.resize();
        } catch (e: any) {
            ElMessage.error("图表渲染失败：" + (e && e.message ? e.message : e));
            return;
        }
        this._myData.echarts = chart;
    }

    /**
     * 序号配置
     */
    seqMethod({ rowIndex }: any) {
        return this._myData.gridOptions.pagerConfig.pageSize *
            (this._myData.gridOptions.pagerConfig.currentPage - 1) + rowIndex + 1;
    }
    /**
     * 后台请求
     */
    htqq(params:any){
        return axios.post(assignDeep({
            sjdx:this._myData.dxjcxx.sjdx,
            sys:{
                authCode: this._myData.dxjcxx.sys.authCode,
            }
        },params));
    }

    /**
     * 获取主键字段
     */
    getZjzd(){
        return getByPath(this,"_myData.dxjcxx.sjdx.zddmZjzd")||"id"

    }
    plsc(row?: any){
        const cr = this._xGrid.value.getCheckboxRecords(true);
        if (cr.length === 0&& row === undefined && !this._myData.czqbsj) {
            //没有选中行，且没有要求不选择记录，且不是操作具体某行记录,且没有操作全部数据
            ElMessage.warning("请选择要操作的数据");
            return;
        }
        ElMessageBox.confirm("你确定删除吗?", "提示", {
            confirmButtonText: "确定",
            cancelButtonText: "取消",
            type: "warning"
        }).then(async () => {
            let ids: any[] = []
            cr.forEach((item: any) => {
                ids.push(item[this.getZjzd()]);
            });
            if (row) {
                ids = [row[this.getZjzd()]];
            }
            await this.htqq({
                sys:{
                    cllx:"plsc",
                    ids:ids
                }
            }).then((response: any) => {
                ElMessage.success(response.msg)
                this.getList()
            })
        }).catch(function () {
            console.info("用户取消操作：删除" )
        })
    }
    /**
     * 导出模板
     */
    dcmb(){
        axios.download({
            sjdx:this._myData.dxjcxx.sjdx,
            sys:{
                authCode: this._myData.dxjcxx.sys.authCode,
                cllx:"dcmb"
            }
        });
    }
    /**
     * 导出模板
     */
    dcdqysj(){
        axios.download({
            sjdx:this._myData.dxjcxx.sjdx,
            sys:{
                authCode: this._myData.dxjcxx.sys.authCode,
                cllx:"dcdqysj"
            },
            yobj:this._myData.selectReqData.yobj,
            page:this._myData.selectReqData.page
        });
    }
    /**
     * 导出模板
     */
    dcsj(){
        axios.download({
            sjdx:this._myData.dxjcxx.sjdx,
            sys:{
                authCode: this._myData.dxjcxx.sys.authCode,
                cllx:"dcsj"
            },
            yobj:this._myData.selectReqData.yobj,
            page: {
                pageSize:5000
            }
        });
    }

    /**
     * 数据批量上传
     */
    async sjplsc(){
        //调用文件上传接口后，再拿着返回的文件对象信息请求设置的处理类型。
        const { files } = await VxeUI.readFile({
            multiple: true
        })
        //后台请求参数,默认
        let htqqcs = {
            "sys.authCode": "QTQX",
            "sys.cllx": "upload",
            // "yobj.sjzt": "default"
        }
        const formBody = new FormData();
        for (const key in htqqcs) {
            formBody.append(key, htqqcs[key]);
        }
        for (let i = 0; i < files.length; i++) {
            formBody.append("files", files[i]);
        }
        axios.upload(formBody).then((res: any) => {
            if (res.status) {
                this.htqq({
                    sys: {
                        cllx:"sjplsc",
                        files: res.data,
                    },
                }).then((response: any) => {
                    ElMessage.info({
                        message: response.msg ? response.msg : "操作成功",
                        showClose: true,
                        duration: 10000
                    })
                    this.getList()
                }).catch(error => {
                    if (error.code === 1001) {
                        axios.post({
                            sjdx: {
                                "dxdm": "SYS_LOG_SJSCCW"
                            },
                            sys: {
                                "cllx": "dxjcxx"
                            }
                        }).then(async res0 => {
                            setByPath(this._myData,"tcckProps.title","数据上传错误列表")
                            this._myData.tcckShow = true
                            await nextTick()
                            await nextTick()
                            res0.data.sys.cllx = 'select'
                            res0.data.fields.qqid.cxmrz = error.qqid
                            await this._xUpdate.value.initPage(res0.data);
                        })
                    }
                });
            }
        });
    }
    editOpen(title:string, editMode:string, row:any){
        this._myData.editTitle = title
        this._myData.editMode = editMode;
        this._myData.obj = row;
        this._myData.showEdit = true;
    };
    editClose(flush=false){
        this._myData.showEdit = false;
        if(flush){
            this.search();
        }
    }
    updateClose(){
        this._myData.tcckShow = false;
    }
    validateFullMsg(errMap:any){
        const msgList: string[] = []
        Object.values(errMap).forEach((errList: any) => {
            errList.forEach((params: any) => {
                const { rowIndex, column, rules } = params
                rules.forEach((rule: any) => {
                    msgList.push(`第 ${rowIndex + 1} 行 ${column.title} 校验错误：${rule.message}`)
                })
            })
        })
        VxeUI.modal.message({
            status: 'error',
            slots: {
                default () {
                    return (
                        <div class="red" style="max-height: 400px;overflow: auto;">
                        {
                            msgList.map(msg => <div>{ msg }</div>)
                        }
                        </div>
                )
                }
            }
        })
        return;
    }
    footerMethod(){
        let data = this._myData.gridOptions.data;
        const fields = this._myData.dxjcxx.fields;
        let hj = {}
        for (const key in fields) {
            const f = fields[key];
            let jshj = getByPath(f.kzxxObj, "cllxkz.select.jshj");
            if (typeof jshj === "number") {
                //根据配置计算合计
                hj[key] = data.reduce((acc: any, cur: any) => {
                    if(isEmpty(cur[key])){
                        return acc;
                    }
                    if(!isNumber(cur[key])){
                        ElMessage.warning(`${key}列数据${cur[key]}非数字，无法计算合计`)
                        return acc;
                    }
                    return acc + Number(cur[key])
                }, 0).toFixed(jshj)
            }else if(jshj){
                hj[key] = jshj
            }
        }
        return [ hj ]
    }
    constructor(myData: any) {
        assignDeep(this._myData,myData);
        assignDeep(this._myData,{
            selectReqData: {
                sjdx: this._myData.dxjcxx.sjdx,
                sys: {
                    authCode: this._myData.dxjcxx.sys.authCode,
                }
            }
        });
        //初始化查询
        if (this._myData.dxjcxx.sjdx.cscx === '1') {
            this.search();
        }
    }

    get myData(): any {
        return this._myData;
    }

    set myData(value: any) {
        this._myData = value;
    }

    get xGrid(): any {
        return this._xGrid;
    }

    set xGrid(value: any) {
        this._xGrid = value;
    }

    get props(): any {
        return this._props;
    }

    set props(value: any) {
        this._props = value;
    }

    get echartsRef(): any {
        return this._echartsRef;
    }

    set echartsRef(value: any) {
        this._echartsRef = value;
    }

    get audio(): any {
        return this._audio;
    }

    set audio(value: any) {
        this._audio = value;
    }

    get xUpdate(): any {
        return this._xUpdate;
    }

    set xUpdate(value: any) {
        this._xUpdate = value;
    }
}
export default SelectGridUtil;
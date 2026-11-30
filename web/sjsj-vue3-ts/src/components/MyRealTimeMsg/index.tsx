import { defineComponent, nextTick, onBeforeUnmount, reactive, ref, watch } from "vue";
import { useSocketStore } from '@/store/modules/socket'
import classes from './index.module.scss'
import { HomeFilled } from "@element-plus/icons-vue";
export default defineComponent({
    name: "MyRealTimeMsg",
    inheritAttrs: true,
    props: {
        mdddl: {
            type: String,
            default: null
        },
        mddxl: {
            type: String,
            default: null
        }
    },
    setup: (props, context) => {
        const socketStore = useSocketStore()

        const scrollbarRef = ref()

        let autoScroll = ref(true)

        let dataList: any[] = reactive([])

        // 订阅服务端实时消息。socket store 会登记订阅并在每次（重）连接后自动重放，
        // 因此断线重连、切换系统重建连接后仍能继续收到日志。
        const subscribe = () => {
            if (props.mdddl) {
                socketStore.sendMsg({ "xxlb": "1", mdddl: props.mdddl, mddxl: props.mddxl })
            }
        }
        subscribe()

        // 弹窗复用场景下目的地可能变化，变化时重新订阅（store 会先移除旧订阅）
        watch(() => [props.mdddl, props.mddxl], () => {
            dataList.splice(0, dataList.length)
            subscribe()
        })

        // $onAction 必须手动停止，否则弹窗反复打开会累积监听器，导致重复追加/内存泄漏
        const stopAction = socketStore.$onAction(({ name, args }: any) => {
            //监听receiveMsg方法
            if (name === 'receiveMsg') {
                if (args[0].mdddl && args[0].mdddl === props.mdddl && args[0].mddxl == props.mddxl) {
                    dataList.push(args[0].xxnr)
                    if (args[0].xxlb === '00') {
                        // 保持数组引用，直接重新赋值会丢失响应式
                        dataList.splice(0, dataList.length)
                    }
                    if (scrollbarRef.value) {
                        scrollbarRef.value.update()
                    }
                    if (autoScroll.value) {
                        nextTick(() => {
                            if (scrollbarRef.value) {
                                scrollbarRef.value.setScrollTop(99999999999999999999999999)
                            }
                        })
                    }
                }
            }
        })

        const changeAutoScroll = () => {
            autoScroll.value = !(autoScroll.value);
        }

        onBeforeUnmount(() => {
            stopAction()
            if (props.mdddl) {
                socketStore.sendMsg({ "xxlb": "2", mdddl: props.mdddl, mddxl: props.mddxl })
            }
        })
        return {
            changeAutoScroll,
            scrollbarRef,
            autoScroll,
            dataList,
        };

    },
    render() {
        return <div class={classes.container}>
            <div class={classes.title}>
                <div class={classes.autoScroll} onClick={this.changeAutoScroll}>
                    自动滚动：{this.autoScroll ? "开" : "关"}
                    <el-icon><HomeFilled /></el-icon>
                </div>
            </div>
            <div style="height: 500px;padding:10px">
                <el-scrollbar ref="scrollbarRef" key={this.dataList.length}>
                    {this.dataList.map((item: any) => {
                        return <div>{item}</div>
                    })}
                </el-scrollbar></div></div>
    }
});

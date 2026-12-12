/*
 * @Date: 2022-09-27 10:44:37
 * @LastEditTime: 2022-10-29 18:21:44
 * @Description: websocket
 */
import { store } from '@/store';
import socket from '@/utils/socket';
import { defineStore } from 'pinia';
import { useUserStore } from '@/store/modules/user';
import axios from "@/axios";


interface SocketState {
    // websocket 实例
    ws: any;
    /**
     * 当前生效的目的地订阅消息（xxlb=1）。
     * 服务端 jtmddSet 是「按连接」保存的，websocket 断开重连（或切换系统重建连接）
     * 后服务端是一份全新的会话，原先的订阅全部丢失，导致实时日志不再推送。
     * 这里集中保存订阅，在每次连接建立成功后统一重放。
     */
    subscriptions: any[];
    /**
     * 当前 websocket 连接所使用的登录令牌。
     * 服务端按 token 识别用户身份，登录成功后 token 变化，
     * 旧连接必须废弃重建，否则订阅仍以旧身份注册导致收不到推送。
     */
    token: string;

}

export const useSocketStore = defineStore({
    id: 'sockets',
    state: (): SocketState => ({
        ws: undefined,
        subscriptions: [],
        token: ''
    }),
    getters: {
        getCurrentMenu(): any {
            // return this.currentMenu;
        },
    },
    actions: {
        initSocket() {
            const token: string = useUserStore().getToken || ''
            // 登录身份变化（如临时用户登录正式账号）后，旧连接必须废弃重建
            if (this.ws && token && this.token !== token) {
                this.close()
            }
            if (!this.ws) {
                this.token = token
                this.ws = new socket({
                    // @ts-ignore
                    url: axios.getBaseURL() + '/xtxx/' + token,
                    onopen: () => {
                        // 每次建连（含自动重连）后重放全部订阅，恢复服务端的 jtmddSet
                        this.replaySubscriptions()
                    },
                    onmessage: (data: any) => {
                        if (data) {
                            this.receiveMsg(data)
                        }
                    }
                })
            }
        },
        close(){
            if (this.ws) {
                this.ws.destroy();
                this.ws = null;
            }
        },
        /**
         * 重放当前所有目的地订阅。连接刚建立时 socket.send 可直接使用；
         * 尚未 OPEN 时 socket 内部会等待，不会丢消息。
         */
        replaySubscriptions() {
            if (!this.ws || !this.subscriptions.length) {
                return
            }
            this.subscriptions.forEach((msg: any) => {
                this.ws && this.ws.send({ ...msg });
            })
        },
        /**
         * @description: 发送消息；xxlb=1/2 的目的地订阅在此统一登记，供重连后重放
         * @param {any} data
         * @return {*}
         */
        sendMsg(data: any) {
            if (!data) {
                return
            }
            if (data.xxlb === '1') {
                const exists = this.subscriptions.some((s: any) =>
                    s.mdddl === data.mdddl && s.mddxl === data.mddxl)
                if (!exists) {
                    this.subscriptions.push({ mdddl: data.mdddl, mddxl: data.mddxl, xxlb: '1' })
                }
            } else if (data.xxlb === '2') {
                this.subscriptions = this.subscriptions.filter((s: any) =>
                    !(s.mdddl === data.mdddl && s.mddxl === data.mddxl))
            }
            // 订阅可能早于 socket 初始化（弹窗打开时首页尚未建立连接），此处兜底初始化
            this.initSocket()
            if (this.ws) {
                this.ws.send(data)
            }
        },
        /**
         * @description: 接收消息后的处理
         * @param {any} data
         * @return {*}
         */
        receiveMsg(data: any) {
            // this.socketList.unshift(data);
        }
    },
})

// Need to be used outside the setup
export function useSocketStoreWithOut() {
    return useSocketStore(store);
}

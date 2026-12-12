/*
 * @Date: 2022-12-08 15:35:57
 * @LastEditTime: 2023-02-02 16:32:10
 * @Description: 
 */

import { getCds } from "@/utils/net";
import IHomeMode from "./IHomeMode";
import { useUserStore } from "@/stores/modules/user";


/**
 * @description: Home数据持久化实现层
 * @return {*}
 */
export default class HomeModelImp implements IHomeMode {
    getCds(): Promise<void> {
        return new Promise((resolve, reject) => {
            const systemCode = useUserStore().getCurrentSystemCode
            getCds(systemCode).then((result) => {
                if (!result.data.status) {
                    reject(new Error(result.data.msg || '获取菜单失败'));
                    return;
                }
                const payload: any = result.data.data
                // 兼容两种返回：老版本 [{children:[...]}]；新版本 {list:[扁平菜单]}
                let list: any[] = Array.isArray(payload) ? payload : (payload && payload.list) || []
                if (list.length === 0) {
                    resolve([])
                    return
                }
                if (list[0].children) {
                    resolve(list[0].children)
                    return
                }
                // 按 fqx（父权限 id）把扁平菜单还原成树，与 PC 端 router.ts 保持一致
                const nodes = new Map<string, any>()
                list.forEach((item: any) => {
                    nodes.set(item.id, { ...item, children: [] })
                })
                nodes.forEach((item: any) => {
                    const parent = item.fqx && nodes.get(item.fqx)
                    if (parent && parent !== item) parent.children.push(item)
                })
                const root = list.find((item: any) => item.dm === systemCode) || list[0]
                const rootNode = root && nodes.get(root.id)
                resolve(rootNode ? rootNode.children : [])
            }).catch((err) => {
                reject(new Error(err));
            })
        })
    }

    /**
     * 业务页一级分组。getCds 已直接返回根节点 children（物联网管理/系统管理/数据接入）。
     * 这里统一做空数组兜底，避免接口异常时页面读取 result[0] 报错。
     * @returns 一级分组数组，每项含 name/dm/children
     */
    getGroups(): Promise<any[]> {
        return this.getCds().then((result: any) => (Array.isArray(result) ? result : []));
    }


}

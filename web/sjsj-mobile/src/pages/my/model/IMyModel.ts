/*
 * @Date: 2022-12-06 15:16:53
 * @LastEditTime: 2022-12-30 18:08:02
 * @Description: 
 */

/**
 * UserLogin数据持久化接口层
 */
export default interface IMyModel {

    /**
     * 清除缓存信息
     */
    clearStorage(): Promise<void>

    /**
     * 获取系统列表
     */
    getSysList(): Promise<Array<Object>>

    /**
     * 切换系统列表
     */
    checkSys(item: any): void

    /**
     * 更新用户信息
     */
    updateUserInfo(user: any): void

}

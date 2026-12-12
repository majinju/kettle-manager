/*
 * @Date: 2022-12-08 15:35:57
 * @LastEditTime: 2022-12-08 16:21:44
 * @Description: 
 */

/**
 * @description: Home数据持久化接口层
 * @return {*}
 */
export default interface IHomeMode {

    getCds(): Promise<void>;
}

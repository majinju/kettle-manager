/*
 * @Date: 2023-01-31 17:10:11
 * @LastEditTime: 2023-01-31 17:16:11
 * @Description: 
 */
import UserRegister from '../bean/UserRegister'

/**
 * Register数据持久化接口层
 */
export default interface IRegisterModel {

    UserRegister(data: UserRegister): Promise<any>
}

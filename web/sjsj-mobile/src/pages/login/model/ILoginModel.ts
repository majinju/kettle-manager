
import UserLogin from "../bean/UserLogin"

/**
 * UserLogin数据持久化接口层
 */
export default interface ILoginModel {
    /**
     * 用户登录
     * @param {object} data
     */
    UserLogin(data: object): Promise<UserLogin>

    wxLogin(token: string): Promise<UserLogin>

    UserLogout(): Promise<void>
}

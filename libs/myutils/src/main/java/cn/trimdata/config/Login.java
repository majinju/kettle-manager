package cn.trimdata.config;

import lombok.Getter;
import lombok.Setter;

/**
 * 登录配置
 */
@Setter
@Getter
public class Login {
    /**
     * 是否启用，默认登录
     */
    private Boolean defaultLogin;
    /**
     * 登录失败次数
     */
    private Integer dlsbcs = 5;
    /**
     * 请求并发限制
     */
    private Integer qqbfxz=10;
    /**
     * 自实现请求并发控制开关（#53）：false=关闭，系统已接入 Cloud 组件做并发控制。
     * 只关闭不删除原信号量逻辑，设为 true 可恢复历史行为用于对比验证。
     */
    private Boolean bfkg=false;
    /**
     * 用户同时在线会话数限制
     */
    private Integer tszxhhsxz=20;
    /**
     * 登录IP限制
     */
    private String ipxz;
    /**
     * 验证码启用，默认启用
     */
    private Boolean yzmEnabled=true;
}

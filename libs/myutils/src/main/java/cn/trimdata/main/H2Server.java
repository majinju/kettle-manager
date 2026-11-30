/**
 * Project Name:myutils
 * Date:2018年12月29日
 * Copyright (c) 2018, jingma All Rights Reserved.
 */

package cn.trimdata.main;

import cn.trimdata.exception.MyException;
import org.h2.tools.Server;

import java.sql.SQLException;

/**
 * 本地 H2 服务。<br/>
 * 安全约束：仅绑定回环地址、禁止外部访问、必须提供数据库口令、允许自动建库。<br/>
 * 生产/测试环境请使用 Testcontainers 或嵌入式 H2，不要依赖本类对外提供服务。
 */
public class H2Server {

    private static final String LOOPBACK = "127.0.0.1";
    private static final String PASSWORD_ENV = "H2_DB_PASSWORD";

    public static void main(String[] args) throws SQLException {
        String password = System.getenv(PASSWORD_ENV);
        if (password == null || password.isBlank()) {
            throw new MyException("启动 H2 服务必须设置环境变量 " + PASSWORD_ENV);
        }
        Server.main(buildArgs(password));
    }

    /**
     * 构造强制安全参数的 H2 启动参数，忽略外部传入参数。
     */
    static String[] buildArgs(String password) {
        if (password == null || password.isBlank()) {
            throw new MyException("H2 数据库口令不能为空");
        }
        return new String[]{
                "-tcp", "-tcpPort", "9092", "-tcpBind", LOOPBACK,
                "-web", "-webPort", "8182", "-webBind", LOOPBACK,
                "-ifNotExists", "-key", password
        };
    }
}

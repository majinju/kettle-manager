package cn.trimdata.sb.myutils;

import cn.trimdata.constants.SysAuth;
import cn.trimdata.domain.SysQxYhxx;
import cn.trimdata.sjsj.web.UserManager;
import com.alibaba.fastjson2.JSONObject;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Collections;

import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 用户权限判断测试。
 *
 * <p>覆盖无需访问数据库即可确定的权限放行规则。</p>
 */
@DisplayName("用户权限判断")
class UserManagerAuthTest {

    @Test
    @DisplayName("内部调用直接放行")
    void internalCallPass() {
        assertTrue(UserManager.hasAuth(null, "TEST_QX", null, true));
    }

    @Test
    @DisplayName("没有用户信息时默认放行")
    void noUserPass() {
        assertTrue(UserManager.hasAuth((SysQxYhxx) null, "TEST_QX"));
    }

    @Test
    @DisplayName("拥有系统最高权限时放行")
    void systemAuthPass() {
        SysQxYhxx user = SysQxYhxx.builder()
                .yhdm("test")
                .qxMap(Collections.singletonMap(SysAuth.QTQX_SYS.name(), new JSONObject()))
                .build();

        assertTrue(UserManager.hasAuth(user, "ANY_QX"));
    }
}

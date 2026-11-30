package cn.trimdata.main;

import cn.trimdata.exception.MyException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * H2Server 安全参数单元测试：确保不会对外网开放、强制口令与自动建库。
 */
public class H2ServerTest {

    @Test
    @DisplayName("启动参数仅绑定回环地址且包含口令与自动建库")
    void buildArgsSafe() {
        String[] args = H2Server.buildArgs("secret");
        List<String> list = Arrays.asList(args);
        assertTrue(list.contains("-ifNotExists"));
        assertTrue(list.contains("-key"));
        assertTrue(list.contains("secret"));
        assertEquals("127.0.0.1", list.get(list.indexOf("-tcpBind") + 1));
        assertEquals("127.0.0.1", list.get(list.indexOf("-webBind") + 1));
        assertFalse(list.contains("-tcpAllowOthers"));
        assertFalse(list.contains("-webAllowOthers"));
    }

    @Test
    @DisplayName("口令为空时拒绝启动")
    void buildArgsRejectsBlankPassword() {
        assertThrows(MyException.class, () -> H2Server.buildArgs(""));
        assertThrows(MyException.class, () -> H2Server.buildArgs(null));
    }
}

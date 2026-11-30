package cn.trimdata.iframe;

import cn.trimdata.domain.SysSjglZnjh;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.lang.reflect.Field;

import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * AutoId 参数化 SQL 回归测试：确保编号 SQL 不再拼接外部 id。
 */
public class AutoIdTest {

    @Test
    @DisplayName("参数化重载创建 AutoId 并保存绑定参数")
    void useWithParams() throws Exception {
        AutoId ai = AutoId.use("TEST_PARAM_SQL", "select max(wjbh) from t where xgjh=?", "abc' or 1=1--");
        assertNotNull(ai);
        Field maxSql = AutoId.class.getDeclaredField("maxSql");
        maxSql.setAccessible(true);
        assertTrue(((String) maxSql.get(ai)).contains("?"));
        Field params = AutoId.class.getDeclaredField("maxSqlParams");
        params.setAccessible(true);
        Object[] values = (Object[]) params.get(ai);
        assertNotNull(values);
        assertTrue(values.length == 1);
    }

    @Test
    @DisplayName("SysSjglZnjh.setId 使用占位符而不是拼接")
    void setIdUsesPlaceholder() throws Exception {
        SysSjglZnjh obj = new SysSjglZnjh();
        obj.setId("abc");
        AutoId ai = obj.getAutoId();
        assertNotNull(ai);
        Field maxSql = AutoId.class.getDeclaredField("maxSql");
        maxSql.setAccessible(true);
        String sql = (String) maxSql.get(ai);
        assertTrue(sql.contains("?"));
        assertTrue(!sql.contains("'abc'"));
    }
}

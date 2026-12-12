package cn.trimdata.json;

import com.alibaba.fastjson2.JSONException;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 锁定 JsonUtil 的布尔语义：这些规则必须与 fastjson 1.x 及原先的
 * fastjson2 2.0.66-sjsj2 补丁版一致，切回官方 fastjson2 后不得回归。
 * 官方 2.0.66 的 TypeUtils.toBoolean("1"/"Y"/"yes"/"on")=false，本测试确保
 * 业务侧通过 JsonUtil 取值时行为不变。
 */
class JsonUtilBooleanTest {

    @Test
    void trueLiterals() {
        String[] trues = {"1", "t", "T", "y", "Y", "true", "TRUE", "True", "yes", "YES", "on", "ON", " 1 ", "\tY\n"};
        for (String s : trues) {
            assertEquals(Boolean.TRUE, JsonUtil.castToBoolean(s), "should be true: [" + s + "]");
        }
    }

    @Test
    void falseLiterals() {
        String[] falses = {"0", "f", "F", "n", "N", "false", "FALSE", "no", "NO", "off", "OFF", "unknown", "2"};
        for (String s : falses) {
            assertEquals(Boolean.FALSE, JsonUtil.castToBoolean(s), "should be false: [" + s + "]");
        }
    }

    @Test
    void nullAndEmpty() {
        assertNull(JsonUtil.castToBoolean(null));
        assertNull(JsonUtil.castToBoolean(""));
        assertNull(JsonUtil.castToBoolean("   "));
        assertNull(JsonUtil.castToBoolean("null"));
        assertNull(JsonUtil.castToBoolean("NULL"));
    }

    @Test
    void nativeTypes() {
        assertEquals(Boolean.TRUE, JsonUtil.castToBoolean(Boolean.TRUE));
        assertEquals(Boolean.FALSE, JsonUtil.castToBoolean(Boolean.FALSE));
        assertEquals(Boolean.TRUE, JsonUtil.castToBoolean(1));
        assertEquals(Boolean.FALSE, JsonUtil.castToBoolean(0));
        assertEquals(Boolean.FALSE, JsonUtil.castToBoolean(2));
        assertEquals(Boolean.TRUE, JsonUtil.castToBoolean(1L));
    }

    @Test
    void unsupportedTypeThrows() {
        assertThrows(JSONException.class, () -> JsonUtil.castToBoolean(new Object()));
    }

    @Test
    void myJSONObjectDelegatesToJsonUtil() {
        MyJSONObject obj = MyJSONObject.parseObject("{\"a\":\"1\",\"b\":\"0\",\"c\":\"yes\"}");
        assertTrue(obj.getBooleanValue("a"));
        assertFalse(obj.getBooleanValue("b"));
        assertTrue(obj.getBooleanValue("c"));
    }
}

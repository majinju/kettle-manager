package cn.trimdata.json;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import com.alibaba.fastjson2.TypeReference;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 合并后的 JsonUtil 覆盖原 JsonUtil / JsonPathKit / TypeCast 三类的核心能力。
 */
public class JsonUtilMergeTest {

    @Test
    @DisplayName("JSONPath 读写：非路径键不处理，路径键可读写删")
    void jsonPathReadWrite() {
        JSONObject json = JSON.parseObject("{\"a\":{\"b\":[1,2]}}");
        assertTrue(JsonUtil.isPath("$.a.b"));
        assertFalse(JsonUtil.isPath("a.b"));
        assertEquals(2, JsonUtil.getIntValue(json, "$.a.b[1]"));
        assertTrue(JsonUtil.set(json, "$.a.c", "x"));
        assertEquals("x", JsonUtil.getString(json, "$.a.c"));
        assertTrue(JsonUtil.contains(json, "$.a.c"));
        assertTrue(JsonUtil.remove(json, "$.a.c"));
        assertNull(JsonUtil.get(json, "$.a.c"));
    }

    @Test
    @DisplayName("JSONPath 复杂类型：JSONObject/JSONArray/泛型对象")
    void jsonPathTypedRead() {
        JSONObject json = JSON.parseObject("{\"obj\":{\"id\":1},\"list\":[1,2],\"bean\":{\"name\":\"n\"}}");
        assertEquals(1, JsonUtil.getJSONObject(json, "$.obj").getIntValue("id"));
        assertEquals(2, JsonUtil.getJSONArray(json, "$.list").size());
        Bean bean = JsonUtil.getObject(json, "$.bean", new TypeReference<Bean>() {
        });
        assertNotNull(bean);
        assertEquals("n", bean.getName());
    }

    @Test
    @DisplayName("类型转换：布尔语义保持 fastjson1 兼容")
    void typeCastBoolean() {
        assertEquals(Boolean.TRUE, JsonUtil.castToBoolean("1"));
        assertEquals(Boolean.TRUE, JsonUtil.castToBoolean("Y"));
        assertEquals(Boolean.TRUE, JsonUtil.castToBoolean("yes"));
        assertEquals(Boolean.FALSE, JsonUtil.castToBoolean("0"));
        assertEquals(Boolean.FALSE, JsonUtil.castToBoolean("off"));
        assertNull(JsonUtil.castToBoolean(null));
        assertEquals(Integer.valueOf(2), JsonUtil.castToInt("2"));
        assertEquals(Long.valueOf(3L), JsonUtil.castToLong("3"));
    }

    @Test
    @DisplayName("类型转换：JSONObject/JSONArray 宽松转换")
    void typeCastJson() {
        Map<String, Object> map = new HashMap<>();
        map.put("a", 1);
        assertEquals(1, JsonUtil.castToJSONObject(map).getIntValue("a"));
        assertEquals(1, JsonUtil.castToJSONObject("{\"a\":1}").getIntValue("a"));
        JSONArray array = JsonUtil.castToJSONArray(Arrays.asList(1, 2));
        assertEquals(2, array.size());
        assertEquals(2, JsonUtil.castToJSONArray("[1,2]").size());
    }

    @Test
    @DisplayName("序列化与深克隆：不写 @type，且保留运行时类型")
    void serializeAndClone() {
        JSONObject json = JSON.parseObject("{\"sys\":{\"token\":\"t1\"}}");
        String text = JsonUtil.objToStr(json);
        assertFalse(text.contains("@type"));
        JSONObject copy = JsonUtil.clone(json);
        JsonUtil.set(copy, "$.sys.token", "t2");
        assertEquals("t1", JsonUtil.getString(json, "$.sys.token"));
        assertEquals("t2", JsonUtil.getString(copy, "$.sys.token"));
    }

    @Test
    @DisplayName("合并：Map 中 >delete 删除字段，List 追加")
    void merge() {
        JSONObject target = JSON.parseObject("{\"a\":1,\"list\":[1]}");
        Map<String, Object> source = new HashMap<>();
        source.put("a", ">delete");
        source.put("list", Arrays.asList(2));
        JsonUtil.mergeJSONObject(target, source);
        assertFalse(target.containsKey("a"));
        assertEquals(2, target.getJSONArray("list").size());
    }

    public static class Bean {
        private String name;

        public String getName() {
            return name;
        }

        public void setName(String name) {
            this.name = name;
        }
    }
}

package cn.trimdata.json;

import cn.trimdata.iframe.MyParams;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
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
 * fastjson2 迁移后的 JSONPath 兼容性测试。
 * <p>
 * 验证原来依赖 fastjson 1.x 定制版 {@code JSONObject} 提供的
 * {@code set(path,value)} / {@code getXxx("$.a.b")} 能力在原生 fastjson2 +
 * {@link MyJSONObject} / {@link JsonUtil} 下行为一致。
 * </p>
 *
 * @author jingma
 */
class JsonPathCompatTest {

    @Test
    @DisplayName("MyJSONObject：多层级路径取值")
    void testGetByPath() {
        MyJSONObject json = MyJSONObject.parseObject("{\"sys\":{\"key\":\"v1\",\"num\":7},\"list\":[{\"id\":1},{\"id\":2}]}");
        assertEquals("v1", json.getString("$.sys.key"));
        assertEquals(7, json.getIntValue("$.sys.num"));
        assertEquals(Integer.valueOf(7), json.getInteger("$.sys.num"));
        assertEquals(Long.valueOf(7L), json.getLong("$.sys.num"));
        assertEquals(2, json.getIntValue("$.list[1].id"));
        assertNotNull(json.getJSONObject("$.sys"));
        assertEquals("v1", json.getJSONObject("$.sys").getString("key"));
        JSONArray list = json.getJSONArray("$.list");
        assertNotNull(list);
        assertEquals(2, list.size());
        //普通 key 行为不变
        assertEquals("v1", json.getJSONObject("sys").getString("key"));
        assertNull(json.getString("$.not.exists"));
    }

    @Test
    @DisplayName("MyJSONObject：路径赋值可自动创建中间层")
    void testSetByPath() {
        MyJSONObject json = MyJSONObject.parseObject("{\"a\":{\"b\":1}}");
        assertTrue(json.set("$.a.c", 2));
        assertEquals(2, json.getIntValue("$.a.c"));
        //中间层不存在时自动创建
        assertTrue(json.set("$.x.y.z", "deep"));
        assertEquals("deep", json.getString("$.x.y.z"));
        //普通 key 仍按字面量写入
        assertTrue(json.set("plain", "p"));
        assertEquals("p", json.get("plain"));
        assertEquals("p", json.getString("plain"));
    }

    @Test
    @DisplayName("MyJSONObject：字面量路径 key 优先，兼容 BasicBean 的扁平扩展属性")
    void testLiteralKeyFirst() {
        Map<String, Object> map = new HashMap<>();
        map.put("$.flat.key", "literal");
        MyJSONObject json = new MyJSONObject(map);
        assertEquals("literal", json.getString("$.flat.key"));
        assertTrue(json.containsKey("$.flat.key"));
    }

    @Test
    @DisplayName("MyJSONObject：序列化不污染原对象")
    void testToJSONStringNoPollution() {
        MyJSONObject json = MyJSONObject.parseObject("{\"a\":1}");
        int before = json.size();
        String text = json.toJSONString();
        assertEquals("{\"a\":1}", text);
        assertEquals(before, json.size());
    }

    @Test
    @DisplayName("MyJSONObject.wrap：读取代理到底层 Map")
    void testWrapRead() {
        Map<String, Object> map = new HashMap<>();
        map.put("a", "1");
        MyJSONObject json = MyJSONObject.wrap(map);
        assertEquals("1", json.getString("a"));
        //底层变化立即可见
        map.put("a", "2");
        assertEquals("2", json.getString("a"));
        map.put("b", Map.of("c", 3));
        assertEquals(3, json.getIntValue("$.b.c"));
        assertEquals(2, json.size());
        assertTrue(json.containsKey("b"));
        assertFalse(json.isEmpty());
        assertEquals("v0", json.getOrDefault("none", "v0"));
    }

    @Test
    @DisplayName("MyJSONObject.wrap：写入代理到底层 Map")
    void testWrapWrite() {
        Map<String, Object> map = new HashMap<>();
        MyJSONObject json = MyJSONObject.wrap(map);
        json.put("x", 1);
        assertEquals(1, map.get("x"));
        //路径写入落到最下层
        assertTrue(json.set("$.y.z", "deep"));
        assertTrue(map.get("y") instanceof Map);
        assertEquals("deep", json.getString("$.y.z"));
        json.remove("x");
        assertFalse(map.containsKey("x"));
        json.putAll(Map.of("k1", "v1", "k2", "v2"));
        assertEquals("v1", map.get("k1"));
        json.clear();
        assertTrue(map.isEmpty());
    }

    @Test
    @DisplayName("MyJSONObject.wrap：序列化反映底层数据且不污染")
    void testWrapSerialize() {
        Map<String, Object> map = new HashMap<>();
        map.put("a", 1);
        MyJSONObject json = MyJSONObject.wrap(map);
        assertEquals("{\"a\":1}", json.toJSONString());
        assertEquals(1, map.size());
    }

    @Test
    @DisplayName("MyParams：路径读写与参数对象语义")
    void testMyParams() {
        MyParams params = MyParams.parseObject("{\"yobj\":{\"zdlb\":\"SYS_ZDLB\",\"dm\":\"1\"}}");
        assertEquals("SYS_ZDLB", params.getString("$.yobj.zdlb"));
        assertEquals("1", params.getString("$.yobj.dm"));
        assertEquals("SYS_ZDLB", params.yobj().getString("zdlb"));
        params.set("$.yobj.mc", "名称");
        assertEquals("名称", params.getString("$.yobj.mc"));
        assertTrue(params.containsKey("$.yobj.mc"));
        assertFalse(params.containsKey("$.yobj.nothing"));
    }

    @Test
    @DisplayName("JsonUtil：对原生 JSONObject 的路径读写")
    void testJsonUtil() {
        JSONObject json = JSON.parseObject("{\"a\":{\"b\":[1,2,3]}}");
        assertEquals(2, JsonUtil.getIntValue(json, "$.a.b[1]"));
        assertEquals(Integer.valueOf(2), JsonUtil.getInteger(json, "$.a.b[1]"));
        assertTrue(JsonUtil.set(json, "$.a.c", "x"));
        assertEquals("x", JsonUtil.getString(json, "$.a.c"));
        assertTrue(JsonUtil.contains(json, "$.a.c"));
        assertTrue(JsonUtil.remove(json, "$.a.c"));
        assertNull(JsonUtil.get(json, "$.a.c"));
        //非路径写法不做解析
        assertNull(JsonUtil.get(json, "a.b"));
        assertFalse(JsonUtil.set(json, "a.b", 1));
    }

    @Test
    @DisplayName("JsonUtil：结果封装转换")
    void testJsonUtilConvert() {
        JSONObject json = JSON.parseObject("{\"list\":[{\"id\":1},{\"id\":2}]}");
        JSONArray array = JsonUtil.getJSONArray(json, "$.list");
        assertNotNull(array);
        assertEquals(2, array.size());
        assertEquals(Arrays.asList(1, 2), array.toJavaList(JSONObject.class).stream()
                .map(o -> o.getIntValue("id")).toList());
    }

    @Test
    @DisplayName("JsonUtil：不写入类型信息的序列化与深克隆")
    void testJsonUtilClone() {
        MyParams params = MyParams.parseObject("{\"sys\":{\"token\":\"t1\"},\"yobj\":{\"id\":1}}");
        String text = JsonUtil.objToStr(params);
        assertFalse(text.contains("@type"), "序列化结果不应包含类型信息：" + text);
        MyParams copy = JsonUtil.clone(params);
        assertNotNull(copy);
        assertEquals("t1", copy.getString("$.sys.token"));
        assertEquals(1, copy.getIntValue("$.yobj.id"));
        //修改副本不应影响原对象
        copy.set("$.sys.token", "t2");
        assertEquals("t1", params.getString("$.sys.token"));
    }

    @Test
    @DisplayName("JsonUtil：合并 JSON 对象（含数组追加与删除标记）")
    void testMergeJSONObject() {
        JSONObject target = JSON.parseObject("{\"a\":1,\"list\":[1]}");
        Map<String, Object> source = new HashMap<>();
        source.put("a", 2);
        source.put("b", "x");
        source.put("list", Arrays.asList(2, 3));
        source.put("c", ">delete");
        JsonUtil.mergeJSONObject(target, source);
        assertEquals(2, target.getIntValue("a"));
        assertEquals("x", target.getString("b"));
        assertEquals(Arrays.asList(1, 2, 3), target.getJSONArray("list").toJavaList(Integer.class));
    }
}

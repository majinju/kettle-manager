package cn.trimdata.iframe;

import cn.trimdata.json.MyJSONObject;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * {@link MyParams#object(String, Class)} 的类型保持测试。
 * <p>
 * 回归背景：迁移 fastjson2 时该方法一度把 {@code JSONObject.class.isAssignableFrom(t)}
 * 的所有类型都转成 {@link MyJSONObject}，导致 {@code Result extends JSONObject} 被
 * 换成了兄弟类型，{@code yobj(Result.class)} 抛
 * {@code ClassCastException: MyJSONObject cannot be cast to Result}，前端所有请求
 * 都返回空响应并提示"网络请求异常"。
 * </p>
 *
 * @author jingma
 */
class MyParamsObjectTest {

    @Test
    @DisplayName("yobj 里已经是 Result 时必须原样返回")
    void resultInstanceKeepsItsType() {
        MyParams params = new MyParams();
        Result result = Result.success("处理完成", "payload");
        // 模拟 LjqManager.sendResult 的 myParams.put(KEY_YOBJ, r)
        params.put(MyParams.KEY_YOBJ, result);

        Result actual = params.yobj(Result.class);

        assertSame(result, actual);
        assertEquals("处理完成", actual.getMsg());
        assertEquals("payload", actual.getData());
    }

    @Test
    @DisplayName("yobj 是普通 Map 时也要转成 Result 而不是 MyJSONObject")
    void mapConvertsToResultSubclass() {
        MyParams params = new MyParams();
        Map<String, Object> map = new LinkedHashMap<>();
        map.put(Result.STATUS, "1");
        map.put(Result.MSG, "ok");
        params.put(MyParams.KEY_YOBJ, map);

        Result actual = params.yobj(Result.class);

        assertNotNull(actual);
        assertInstanceOf(Result.class, actual);
        assertTrue(actual.getBooleanValue(Result.STATUS));
        assertEquals("ok", actual.getMsg());
    }

    @Test
    @DisplayName("通用容器仍包装成 MyJSONObject 以保留 JSONPath 能力")
    void genericContainerKeepsPathAbility() {
        MyParams params = new MyParams();
        Map<String, Object> map = new LinkedHashMap<>();
        Map<String, Object> sys = new LinkedHashMap<>();
        sys.put("key", "value");
        map.put("sys", sys);
        params.put(MyParams.KEY_OBJ, map);

        MyJSONObject actual = params.obj();

        assertInstanceOf(MyJSONObject.class, actual);
        assertEquals("value", actual.getString("$.sys.key"));
        actual.set("$.sys.key", "changed");
        assertEquals("changed", actual.getString("$.sys.key"));
    }
}

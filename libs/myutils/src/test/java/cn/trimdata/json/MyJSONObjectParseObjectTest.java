package cn.trimdata.json;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;
import com.alibaba.fastjson2.JSONReader;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * {@link MyJSONObject#parseObject(String, JSONReader.Feature...)} 宽松语法兼容测试。
 * <p>
 * 回归背景：线上 sys_sjgl_sjzd.kzxx 存的是人工编写的类 JS 对象（字段名不带引号、
 * 字符串单引号），fastjson 1.x 默认允许，迁移 fastjson2 后传空 Feature 数组会报
 * {@code not allow unquoted fieldName}，导致「数据对象」「数据字段」等页面
 * jcxx 初始化失败（属性赋值错误 kzxx）。线上 3104 条配置中 3 条受影响。
 * </p>
 *
 * @author jingma
 */
class MyJSONObjectParseObjectTest {

    @Test
    @DisplayName("线上 kzxx 样例：未加引号字段名可解析")
    void unquotedFieldNames() {
        String text = "{\n"
                + "\tcllxkz:{\n"
                + "\t\tselect:{\n"
                + "\t\t\tjshj:\"合计\"\n"
                + "\t\t}\n"
                + "\t},\n"
                + "  \"yzgz\":{ \"update\":{ \"zdpd\":{ \"value\":\"SYS_SJGL_SJDX_DXDMCQ\" } } }\n"
                + "}";
        MyJSONObject obj = MyJSONObject.parseObject(text);
        assertEquals("合计", obj.getString("$.cllxkz.select.jshj"));
        assertEquals("SYS_SJGL_SJDX_DXDMCQ", obj.getString("$.yzgz.update.zdpd.value"));
    }

    @Test
    @DisplayName("单引号字符串 + 未加引号字段名 + 数组可解析")
    void jsStyleConfig() {
        String text = "{ kjkz:{ itemRender:{ props:{ gridOptions:{ columns:[ "
                + "{ type: 'seq', width: 50, title: '序号' } ] } } } } }";
        MyJSONObject obj = MyJSONObject.parseObject(text);
        assertEquals("seq", obj.getString("$.kjkz.itemRender.props.gridOptions.columns[0].type"));
        assertEquals(50, obj.getIntValue("$.kjkz.itemRender.props.gridOptions.columns[0].width"));
    }

    @Test
    @DisplayName("显式传入其它 Feature 时仍保留宽松语义")
    void explicitFeaturesKeepLenient() {
        MyJSONObject obj = MyJSONObject.parseObject("{ a:1 }", JSONReader.Feature.SupportAutoType);
        assertEquals(1, obj.getIntValue("a"));
    }

    @Test
    @DisplayName("标准 JSON 与空对象行为不变")
    void standardJsonUnchanged() {
        assertEquals("v", MyJSONObject.parseObject("{\"a\":\"v\"}").getString("a"));
        MyJSONObject empty = MyJSONObject.parseObject("{}");
        assertNotNull(empty);
        assertTrue(empty.isEmpty());
    }

    @Test
    @DisplayName("数字 key 归一为字符串，序列化输出合法 JSON")
    void numericKeysNormalized() {
        // 线上 SYS_SJGL_SJDX 的 dcdzbjs 配置就是 {1:"BRIGHT_GREEN",3:"DARK_RED"}。
        // fastjson2 宽松解析会把 1/3 存成 Integer，序列化成 {1:"..."} 是非法 JSON，
        // 前端 axios 静默 parse 失败后只弹「网络请求异常」，数据对象页整体打不开。
        MyJSONObject obj = MyJSONObject.parseObject(
                "{ dcdzbjs:{1:\"BRIGHT_GREEN\",3:\"DARK_RED\"}, list:[{2:\"X\"}] }");
        Map<?, ?> map = (Map<?, ?>) obj.get("dcdzbjs");
        assertEquals("BRIGHT_GREEN", map.get("1"));
        assertEquals("DARK_RED", map.get("3"));

        String json = obj.toString();
        assertFalse(json.contains("{1:"), "数字 key 必须加引号: " + json);
        JSONObject reparsed = JSON.parseObject(json);
        assertEquals("BRIGHT_GREEN", reparsed.getJSONObject("dcdzbjs").getString("1"));
        assertEquals("X", reparsed.getJSONArray("list").getJSONObject(0).getString("2"));
    }
}

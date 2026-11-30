package cn.trimdata.myutils.test;

import cn.trimdata.myutils.StringUtil;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * StringUtil 纯单元测试：命名转换、数字校验、字节截取、十六进制转换、树构建。
 */
public class StringTest {

    @Test
    @DisplayName("下划线与驼峰可双向转换")
    public void namingConvert() {
        assertEquals("sssDddEe1", StringUtil.underlineTohump("sss_ddd_ee1"));
        assertEquals("sssDddEe1", StringUtil.underlineTohump("SSS_DDD_EE1"));
        assertEquals("sss_ddd_ee1", StringUtil.humpToUnderline("sssDddEe1"));
        assertEquals("Abc", StringUtil.upperCaseFast("abc"));
        assertEquals("aBC", StringUtil.lowerCaseFast("ABC"));
        assertEquals(null, StringUtil.underlineTohump(""));
        assertEquals(null, StringUtil.humpToUnderline(""));
        assertEquals(null, StringUtil.upperCaseFast(""));
        assertEquals(null, StringUtil.lowerCaseFast(""));
    }

    @Test
    @DisplayName("数字校验覆盖整数、小数、空值和非法格式")
    public void validateNumber() {
        assertTrue(StringUtil.validateNumber("0"));
        assertTrue(StringUtil.validateNumber("123"));
        assertTrue(StringUtil.validateNumber("12.34"));
        assertEquals(false, StringUtil.validateNumber(""));
        assertEquals(false, StringUtil.validateNumber(null));
        assertEquals(false, StringUtil.validateNumber("-1"));
        assertEquals(false, StringUtil.validateNumber("12."));
        assertEquals(false, StringUtil.validateNumber("1e3"));
        assertEquals(false, StringUtil.validateNumber("1.2.3"));
    }

    @Test
    @DisplayName("按UTF-8字节截取，避免截断多字节字符")
    public void substrByByte() {
        assertEquals("中文字", StringUtil.substrByByte("中文字符", 9));
        assertEquals("中文", StringUtil.substrByByte("中文字符", 7));
        assertEquals("abc", StringUtil.substrByByte("abc", 10));
        assertEquals("", StringUtil.substrByByte("", 3));
        assertEquals("", StringUtil.substrByByte(null, 3));
    }

    @Test
    @DisplayName("十六进制与字节数组互转")
    public void hexConvert() {
        assertEquals("0fff", StringUtil.bytesToHexString(new byte[]{0x0f, (byte) 0xff}));
        assertArrayEquals(new byte[]{0x0f, (byte) 0xff}, StringUtil.hexStringToBytes("0Fff"));
        assertThrows(IllegalArgumentException.class, () -> StringUtil.bytesToHexString(new byte[0]));
        assertThrows(IllegalArgumentException.class, () -> StringUtil.hexStringToBytes(""));
    }

    @Test
    @DisplayName("UTF-8 编码：ASCII 原样保留，中文转百分号编码")
    public void toUtf8() {
        assertEquals("abc", StringUtil.toUtf8("abc"));
        assertEquals("%E4%B8%AD", StringUtil.toUtf8("中"));
    }

    @Test
    @DisplayName("默认值与首个非空值")
    public void valueHelpers() {
        assertEquals("def", StringUtil.valByDef("", "def"));
        assertEquals("val", StringUtil.valByDef("val", "def"));
        assertEquals("x", StringUtil.fastNotNull(null, "", "x"));
        assertEquals(null, StringUtil.fastNotNull(null, ""));
        assertEquals(" like #{sql.kzcs.f_like} ", StringUtil.addInput("f", "%a%"));
        assertEquals(" = #{yobj.f} ", StringUtil.addInput("f", "a"));
        assertEquals("", StringUtil.addInput("f", null));
    }

    @Test
    @DisplayName("树构建：多根节点与多层子节点")
    public void buildTree() {
        List<JSONObject> nodes = new ArrayList<>();
        nodes.add(node("1", null));
        nodes.add(node("2", "1"));
        nodes.add(node("3", "2"));
        nodes.add(node("4", null));

        JSONArray tree = StringUtil.buildTree(nodes, "pid", "id");
        assertEquals(2, tree.size());
        JSONObject first = tree.getJSONObject(0);
        assertEquals("1", first.getString("id"));
        JSONArray children = first.getJSONArray(StringUtil.KEY_CHILDREN);
        assertEquals(1, children.size());
        JSONArray grandChildren = children.getJSONObject(0).getJSONArray(StringUtil.KEY_CHILDREN);
        assertEquals(1, grandChildren.size());
        assertEquals("3", grandChildren.getJSONObject(0).getString("id"));

        assertTrue(StringUtil.buildTree(new ArrayList<>(), "pid", "id").isEmpty());
        assertTrue(StringUtil.buildTree(Arrays.asList(node("9", "8")), "pid", "id").isEmpty());
    }

    private JSONObject node(String id, String pid) {
        JSONObject node = new JSONObject();
        node.put("id", id);
        node.put("pid", pid);
        return node;
    }
}

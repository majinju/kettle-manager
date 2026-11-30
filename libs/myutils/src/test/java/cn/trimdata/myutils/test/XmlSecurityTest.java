package cn.trimdata.myutils.test;

import cn.trimdata.myutils.XmlUtil;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;

/**
 * XML 安全解析回归测试：拒绝 DTD/外部实体，正常 XML 仍能转换。
 */
public class XmlSecurityTest {

    @Test
    @DisplayName("正常 XML 转 JSON")
    void normalXml() {
        assertEquals("v", XmlUtil.xmlToJsonObject("<root a=\"1\"><k>v</k></root>")
                .getJSONObject("k").getString("#text"));
        assertNotNull(XmlUtil.xmlToJson("<root><k>v</k></root>"));
    }

    @Test
    @DisplayName("包含 DOCTYPE 的 XML 被拒绝（防 XXE）")
    void rejectDoctype() {
        String xxe = "<!DOCTYPE root [<!ENTITY xxe SYSTEM \"file:///C:/Windows/win.ini\">]>"
                + "<root><k>&xxe;</k></root>";
        assertEquals(null, XmlUtil.xmlToJsonObject(xxe));
    }

    @Test
    @DisplayName("外部实体引用不会读取本地文件")
    void noExternalEntity() {
        String xxe = "<!DOCTYPE root [<!ENTITY xxe SYSTEM \"file:///C:/Windows/win.ini\">]>"
                + "<root><k>&xxe;</k></root>";
        Object result = XmlUtil.xmlToJson(xxe);
        assertEquals(null, result);
    }
}

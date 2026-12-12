package cn.trimdata.myutils.test;

import cn.trimdata.exception.MyException;
import cn.trimdata.myutils.HttpInterface;
import cn.trimdata.myutils.HttpUtil;
import com.alibaba.fastjson2.JSONObject;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.LinkedHashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/**
 * HttpUtil 纯单元测试：用 Mockito 替换真正的 HTTP 实现，只验证参数组装与结果解析。
 */
@ExtendWith(MockitoExtension.class)
public class HttpUtilMockTest {

    private static final String URL = "http://example.com/api";

    @Mock
    private HttpInterface hi;

    private HttpUtil httpUtil;

    @BeforeEach
    public void setUp() {
        httpUtil = new HttpUtil(hi);
        httpUtil.setQqbm("UTF-8");
        httpUtil.setCssc(1000);
        httpUtil.setRp(new JSONObject());
        httpUtil.setRepHeards(new JSONObject());
    }

    @Test
    @DisplayName("字符串响应按指定编码读取")
    public void strResponse() {
        when(hi.inputStream(anyString(), any(), anyString(), anyInt(), any(JSONObject.class), any(JSONObject.class)))
                .thenReturn(stream("hello 中文"));

        String result = httpUtil.str(URL, null, "UTF-8", 1000, new JSONObject(), new JSONObject());

        assertEquals("hello 中文", result);
        verify(hi).inputStream(eq(URL), isNull(), eq("UTF-8"), eq(1000),
                any(JSONObject.class), any(JSONObject.class));
    }

    @Test
    @DisplayName("Map参数自动转换为URL编码的表单串，空值被忽略")
    public void mapParamConverted() {
        Map<String, Object> params = new LinkedHashMap<>();
        params.put("a", 1);
        params.put("b", "中");
        params.put("c", null);
        when(hi.inputStream(anyString(), any(), anyString(), anyInt(), any(JSONObject.class), any(JSONObject.class)))
                .thenReturn(stream(""));

        httpUtil.str(URL, params, "UTF-8", 1000, new JSONObject(), new JSONObject());

        ArgumentCaptor<Object> captor = ArgumentCaptor.forClass(Object.class);
        verify(hi).inputStream(eq(URL), captor.capture(), eq("UTF-8"), eq(1000),
                any(JSONObject.class), any(JSONObject.class));
        assertEquals("a=1&b=%E4%B8%AD&", captor.getValue());
    }

    @Test
    @DisplayName("JSON响应解析为JSONObject，空响应返回空对象")
    public void jsonResponse() {
        when(hi.inputStream(anyString(), any(), anyString(), anyInt(), any(JSONObject.class), any(JSONObject.class)))
                .thenReturn(stream("{\"a\":1}"))
                .thenReturn(stream(""));

        JSONObject first = httpUtil.josnByJson(URL, null);
        JSONObject second = httpUtil.josnByJson(URL, null);

        assertEquals(1, first.getIntValue("a"));
        assertTrue(second.isEmpty());
    }

    @Test
    @DisplayName("非法JSON响应抛出MyException")
    public void invalidJson() {
        when(hi.inputStream(anyString(), any(), anyString(), anyInt(), any(JSONObject.class), any(JSONObject.class)))
                .thenReturn(stream("not-json"));

        assertThrows(MyException.class, () -> httpUtil.josnByJson(URL, null));
    }

    @Test
    @DisplayName("空地址在发起请求前被拦截")
    public void blankUrl() {
        assertThrows(MyException.class,
                () -> httpUtil.str("", null, "UTF-8", 1000, new JSONObject(), new JSONObject()));
        verifyNoInteractions(hi);
    }

    @Test
    @DisplayName("读取响应流失败转换为MyException")
    public void readFailure() throws IOException {
        InputStream in = mock(InputStream.class);
        lenient().when(in.read(any(byte[].class))).thenThrow(new IOException("boom"));
        lenient().when(in.read(any(byte[].class), anyInt(), anyInt())).thenThrow(new IOException("boom"));
        lenient().when(in.read()).thenThrow(new IOException("boom"));
        when(hi.inputStream(anyString(), any(), anyString(), anyInt(), any(JSONObject.class), any(JSONObject.class)))
                .thenReturn(in);

        MyException ex = assertThrows(MyException.class,
                () -> httpUtil.str(URL, null, "UTF-8", 1000, new JSONObject(), new JSONObject()));

        assertTrue(ex.getMessage().startsWith("读取输入流失败"));
        verify(hi).inputStream(eq(URL), isNull(), eq("UTF-8"), eq(1000),
                any(JSONObject.class), any(JSONObject.class));
    }

    private InputStream stream(String content) {
        return new ByteArrayInputStream(content.getBytes(StandardCharsets.UTF_8));
    }
}

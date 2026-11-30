package cn.trimdata.sb.myutils;

import cn.trimdata.domain.SysSjglFile;
import cn.trimdata.domain.SysSjglSjdx;
import cn.trimdata.domain.SysSjglSjzd;
import cn.trimdata.exception.ExcelReadException;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.sjsj.web.SjdxExcelReader;
import org.apache.fesod.sheet.FesodSheet;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

/**
 * 数据对象 Excel 读取测试。
 *
 * <p>覆盖表头映射、模板校验、行数据组装以及真实 xlsx 文件的读取流程。</p>
 */
@DisplayName("数据对象Excel读取")
class SjdxExcelReaderTest {

    private SysSjglSjdx sjdx;
    private MyParams myParams;
    private SysSjglFile file;
    private Map<String, Object> tails;

    @BeforeEach
    void setUp() {
        sjdx = new SysSjglSjdx();
        sjdx.setDxdm("TEST_DX");
        sjdx.setDxmc("测试数据对象");
        tails = new HashMap<>();
        sjdx.setTails(tails);

        Map<String, SysSjglSjzd> fields = new LinkedHashMap<>();
        fields.put("xm", field("xm", "姓名", 0, "1"));
        fields.put("nl", field("nl", "年龄", 1, "0"));

        myParams = new MyParams();
        myParams.put("fields", fields);
        myParams.put("yobj", new JSONObject());
        // 关闭入库校验，避免测试依赖数据库
        myParams.sys().setSjyz(0);

        file = SysSjglFile.builder().id("file-1").wjm("用户导入.xlsx").wjlx("xlsx").build();
    }

    @Test
    @DisplayName("表头支持字段名称和带字段代码两种写法")
    void matchHeadByZdmcOrZdmcWithZddm() {
        SjdxExcelReader reader = new SjdxExcelReader(sjdx, myParams, file);

        reader.invokeHeadMap(head("姓名", "年龄[nl]"), null);

        assertEquals(2, reader.getFields().size());
        assertEquals(0, reader.getFields().get("xm").getPx().intValue());
        assertEquals(1, reader.getFields().get("nl").getPx().intValue());
    }

    @Test
    @DisplayName("按表头列位置组装每行数据并跳过空值")
    void invokeBuildsRowData() {
        SjdxExcelReader reader = new SjdxExcelReader(sjdx, myParams, file);
        reader.invokeHeadMap(head("姓名", "年龄[nl]"), null);

        Map<Integer, String> row = new HashMap<>();
        row.put(0, "张三");
        row.put(1, "18");
        reader.invoke(row, null);

        Map<Integer, String> rowWithBlank = new HashMap<>();
        rowWithBlank.put(0, " ");
        rowWithBlank.put(1, "20");
        reader.invoke(rowWithBlank, null);

        JSONArray result = reader.getResult();
        assertEquals(2, result.size());

        JSONObject first = result.getJSONObject(0);
        assertEquals("张三", first.getString("xm"));
        assertEquals("18", first.getString("nl"));
        assertEquals("用户导入.xlsx", first.getString("myWjm"));
        assertEquals("file-1", first.getString("mySswj"));

        JSONObject second = result.getJSONObject(1);
        assertFalse(second.containsKey("xm"), "空白单元格不应写入数据");
        assertEquals("20", second.getString("nl"));
    }

    @Test
    @DisplayName("合并参数中的公共字段到每一行")
    void mergeCommonFieldFromYobj() {
        JSONObject yobj = new JSONObject();
        yobj.put("ly", "web");
        myParams.put("yobj", yobj);

        SjdxExcelReader reader = new SjdxExcelReader(sjdx, myParams, file);
        reader.invokeHeadMap(head("姓名", "年龄[nl]"), null);

        Map<Integer, String> row = new HashMap<>();
        row.put(0, "李四");
        reader.invoke(row, null);

        assertEquals("web", reader.getResult().getJSONObject(0).getString("ly"));
    }

    @Test
    @DisplayName("严格校验时缺少必填字段应报错")
    void missingRequiredField() {
        tails.put("ygjy", true);

        SjdxExcelReader reader = new SjdxExcelReader(sjdx, myParams, file);

        ExcelReadException e = assertThrows(ExcelReadException.class,
                () -> reader.invokeHeadMap(head("年龄[nl]"), null));
        assertTrue(e.getMessage().contains("姓名"), "异常信息应包含缺失的字段名称");
    }

    @Test
    @DisplayName("存在未知字段且不允许无效字段时应报错")
    void invalidHeadField() {
        SjdxExcelReader reader = new SjdxExcelReader(sjdx, myParams, file);

        ExcelReadException e = assertThrows(ExcelReadException.class,
                () -> reader.invokeHeadMap(head("姓名", "年龄[nl]", "未知列"), null));
        assertTrue(e.getMessage().contains("未知列"));
    }

    @Test
    @DisplayName("读取真实xlsx文件返回数据结果")
    void disposeExcelReadRealFile() {
        byte[] bytes = createXlsx();

        SysSjglFile xlsxFile = mock(SysSjglFile.class);
        when(xlsxFile.getWjlx()).thenReturn("xlsx");
        when(xlsxFile.getWjm()).thenReturn("用户导入.xlsx");
        when(xlsxFile.getId()).thenReturn("file-1");
        when(xlsxFile.getFileBytes()).thenReturn(bytes);
        when(xlsxFile.getInputStream()).thenReturn(new ByteArrayInputStream(bytes));

        SjdxExcelReader reader = new SjdxExcelReader(sjdx, myParams, xlsxFile);

        Result result = reader.disposeExcel();

        assertTrue(result.isStatus());
        assertEquals("用户导入.xlsx数据读取完成", result.getMsg());
        JSONArray data = result.getJSONArray(Result.DATA);
        assertEquals(1, data.size());

        JSONObject row = data.getJSONObject(0);
        assertEquals("张三", row.getString("xm"));
        assertEquals("18", row.getString("nl"));
        assertEquals("用户导入.xlsx", row.getString("myWjm"));
    }

    private static SysSjglSjzd field(String zddm, String zdmc, int px, String mbzs) {
        return SysSjglSjzd.builder().zddm(zddm).zdmc(zdmc).px(px).mbzs(mbzs).build();
    }

    private static Map<Integer, String> head(String... names) {
        Map<Integer, String> head = new LinkedHashMap<>();
        for (int i = 0; i < names.length; i++) {
            head.put(i, names[i]);
        }
        return head;
    }

    private static byte[] createXlsx() {
        List<List<String>> head = new ArrayList<>();
        head.add(Collections.singletonList("姓名"));
        head.add(Collections.singletonList("年龄[nl]"));

        List<List<Object>> rows = new ArrayList<>();
        rows.add(Arrays.asList("张三", "18"));

        ByteArrayOutputStream out = new ByteArrayOutputStream();
        FesodSheet.write(out).head(head).sheet("数据").doWrite(rows);
        return out.toByteArray();
    }
}

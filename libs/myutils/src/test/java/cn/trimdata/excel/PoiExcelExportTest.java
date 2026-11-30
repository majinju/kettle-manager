package cn.trimdata.excel;

import org.apache.fesod.sheet.FesodSheet;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.ss.usermodel.Workbook;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.openxmlformats.schemas.spreadsheetml.x2006.main.CTWorkbook;

import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.net.URL;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Enumeration;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Excel 导出依赖兼容性回归测试。
 *
 * <p>历史故障：lib 中同时存在 POI 4.x 的 {@code poi-ooxml-schemas} 与 POI 5.x 的
 * {@code poi-ooxml-lite}，两者都含
 * {@code org.openxmlformats.schemas.spreadsheetml.x2006.main.CTWorkbook}。
 * 容器以 {@code -cp "sjsj.jar:lib/*"} 启动，目录项顺序不确定，旧类可能抢先加载，
 * 而它没有 {@code Factory} 字段，导致 XSSFWorkbook 抛
 * {@code NoSuchFieldError: CTWorkbook.Factory}，所有 Excel 导出失败。
 */
class PoiExcelExportTest {

    private static final String CT_WORKBOOK_RESOURCE =
            "org/openxmlformats/schemas/spreadsheetml/x2006/main/CTWorkbook.class";

    @Test
    @DisplayName("classpath 中只能有一份 CTWorkbook，且必须来自 poi-ooxml-lite")
    void onlyOneSchemaProvider() throws Exception {
        List<String> providers = new ArrayList<>();
        Enumeration<URL> urls = getClass().getClassLoader().getResources(CT_WORKBOOK_RESOURCE);
        while (urls.hasMoreElements()) {
            providers.add(urls.nextElement().toString());
        }
        assertEquals(1, providers.size(),
                "存在多套 OOXML schema 类，会导致 NoSuchFieldError: CTWorkbook.Factory，providers=" + providers);
        assertTrue(providers.get(0).contains("poi-ooxml-lite"),
                "CTWorkbook 必须来自 POI 5.x 的 poi-ooxml-lite，实际=" + providers.get(0));
    }

    @Test
    @DisplayName("CTWorkbook 必须带有 XSSFWorkbook 依赖的 Factory 字段")
    void factoryFieldPresent() throws Exception {
        assertNotNull(CTWorkbook.class.getDeclaredField("Factory"));
    }

    @Test
    @DisplayName("EasyExcel 能写出 xlsx，且 POI 能读回表头与数据")
    void writeAndReadBack() throws Exception {
        List<List<String>> head = new ArrayList<>();
        head.add(Collections.singletonList("主键"));
        head.add(Collections.singletonList("统计指标"));
        head.add(Collections.singletonList("次数"));
        List<List<Object>> data = new ArrayList<>();
        data.add(Arrays.asList("B15FEE07E9C247DAB42058902AB28C99", "临时用户", "523"));
        data.add(Arrays.asList("BC5D77315CA84C6C807988E3CD17E70D", "系统管理员", "415"));

        ByteArrayOutputStream os = new ByteArrayOutputStream();
        FesodSheet.write(os).head(head).sheet("Sheet1").doWrite(data);
        byte[] bytes = os.toByteArray();
        assertTrue(bytes.length > 0);
        assertEquals(0x50, bytes[0] & 0xFF, "应为 ZIP(xlsx) 文件头 PK");

        try (Workbook wb = new XSSFWorkbook(new ByteArrayInputStream(bytes))) {
            Sheet sheet = wb.getSheetAt(0);
            assertEquals("Sheet1", sheet.getSheetName());
            assertEquals(3, sheet.getLastRowNum() + 1);
            assertEquals("主键", sheet.getRow(0).getCell(0).getStringCellValue());
            assertEquals("系统管理员", sheet.getRow(2).getCell(1).getStringCellValue());
        }
    }
}

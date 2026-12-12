package cn.trimdata.iframe;

import com.alibaba.fastjson2.JSON;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * {@link PageInfo#getPageNumber()} 页码下限钳制测试。
 * <p>
 * 回归背景：beetl-sql 按 {@code offset = (pageNumber - 1) * pageSize} 计算分页起始行。
 * 前端在首页点"上一页"会提交 {@code pageNumber: ""}，fastjson 1.x 反序列化时空串/null
 * 保留字段默认值 1，而 fastjson2 转成 0 覆盖默认值，导致 offset=-10、MySQL 报
 * {@code limit -10, 10} 语法错误（店铺管理等所有分页查询在第一页点上一页必现）。
 * </p>
 *
 * @author jingma
 */
class PageInfoPageNumberTest {

    @Test
    @DisplayName("空串页码反序列化后钳制为 1")
    void emptyStringClampsToOne() {
        PageInfo page = JSON.parseObject("{\"pageNumber\":\"\",\"pageSize\":10}", PageInfo.class);
        assertEquals(1, page.getPageNumber());
        assertEquals(0L, (long) page.getPageNumber() - 1); // offset 起点，恒 >= 0
    }

    @Test
    @DisplayName("null 页码反序列化后钳制为 1")
    void nullClampsToOne() {
        PageInfo page = JSON.parseObject("{\"pageNumber\":null,\"pageSize\":10}", PageInfo.class);
        assertEquals(1, page.getPageNumber());
    }

    @Test
    @DisplayName("负数与 0 页码经 setter 钳制为 1")
    void negativeAndZeroClampToOne() {
        PageInfo page = new PageInfo();
        page.setPageNumber(0);
        assertEquals(1, page.getPageNumber());
        page.setPageNumber(-5);
        assertEquals(1, page.getPageNumber());
    }

    @Test
    @DisplayName("正常页码保持原值")
    void positivePageNumberKept() {
        PageInfo page = JSON.parseObject("{\"pageNumber\":3,\"pageSize\":10}", PageInfo.class);
        assertEquals(3, page.getPageNumber());
        PageInfo p2 = new PageInfo();
        p2.setPageNumber(7);
        assertEquals(7, p2.getPageNumber());
    }

    @Test
    @DisplayName("缺省页码保持默认值 1")
    void absentPageNumberDefaultsToOne() {
        PageInfo page = JSON.parseObject("{\"pageSize\":10}", PageInfo.class);
        assertEquals(1, page.getPageNumber());
    }
}

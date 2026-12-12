package cn.trimdata.myutils.test;

import cn.trimdata.myutils.DateUtil;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.format.DateTimeParseException;
import java.util.Date;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * DateUtil 纯单元测试：解析、格式化、季度/月末边界、时长转换。
 */
public class DateUtilTest {

    @Test
    @DisplayName("常见日期格式解析")
    public void parseDate() {
        assertEquals("2024-01-02 03:04:05",
                DateUtil.doFormatDate(DateUtil.parseDate("2024-01-02 03:04:05"), DateUtil.DATE_FORMATTER_L));
        assertEquals("2024-01-02", DateUtil.doFormatDate(DateUtil.parseDate("2024/1/2"), DateUtil.DATE_FORMATTER_S));
        assertEquals("20240102030405",
                DateUtil.doFormatDate(DateUtil.parseDate("20240102030405"), DateUtil.DATE_FORMATTER14));
        Date date = new Date();
        assertEquals(date, DateUtil.parseDate(date));
        assertEquals(date.getTime(), DateUtil.parseDate(date.getTime()).getTime());
    }

    @Test
    @DisplayName("空值、无法识别、非法月份返回 null")
    public void parseDateInvalid() {
        assertNull(DateUtil.parseDate((Object) null));
        assertNull(DateUtil.parseDate(""));
        assertNull(DateUtil.parseDate("无"));
        assertNull(DateUtil.parseDate("2024-13-01"));
        assertNull(DateUtil.parseDate("2024-02-30"));
    }

    @Test
    @DisplayName("格式化与14位时间字符串")
    public void format() {
        assertEquals("20240102030405", DateUtil.dateToStr14("2024-01-02 03:04:05"));
        assertNull(DateUtil.dateToStr14("bad"));
        assertNull(DateUtil.doFormatDate((Date) null, DateUtil.DATE_FORMATTER_S));
        assertEquals("2024-01-02", DateUtil.doFormatDate(1704153600000L, DateUtil.DATE_FORMATTER_S));
    }

    @Test
    @DisplayName("季度与月末：闰年二月、平年二月")
    public void seasonAndMonthBoundary() {
        assertEquals(1, DateUtil.getSeasons(DateUtil.parseDate("2024-01-15")));
        assertEquals(2, DateUtil.getSeasons(DateUtil.parseDate("2024-04-01")));
        assertEquals(3, DateUtil.getSeasons(DateUtil.parseDate("2024-07-01")));
        assertEquals(4, DateUtil.getSeasons(DateUtil.parseDate("2024-10-01")));
        assertEquals(0, DateUtil.getSeasons(null));

        assertEquals("2024-02-29 23:59:59",
                DateUtil.doFormatDate(DateUtil.getMonthLastDay(2024, 2), DateUtil.DATE_FORMATTER_L));
        assertEquals("2023-02-28 23:59:59",
                DateUtil.doFormatDate(DateUtil.getMonthLastDay(2023, 2), DateUtil.DATE_FORMATTER_L));
        assertEquals("2023-12-31", DateUtil.doFormatDate(DateUtil.getYearLastDay(2023), DateUtil.DATE_FORMATTER_S));
    }

    @Test
    @DisplayName("日期比较：差值、空值、跨年月份差")
    public void compare() {
        Date start = DateUtil.parseDate("2024-01-01 00:00:00");
        Date end = DateUtil.parseDate("2024-01-01 00:00:01");
        assertEquals(1000L, DateUtil.compare(start, end));
        assertEquals(0L, DateUtil.compare(null, end));
        assertEquals(0L, DateUtil.compare(start, null));
        assertEquals(14, DateUtil.compareMonth(DateUtil.parseDate("2023-01-01"), DateUtil.parseDate("2024-03-01")));
        assertEquals(0, DateUtil.compareMonth(start, start));
    }

    @Test
    @DisplayName("带单位时长串转毫秒，非法格式抛异常")
    public void duration() {
        assertEquals(5_400_000L, DateUtil.scSjStrToLong("1H30M"));
        assertEquals(10_002L, DateUtil.scSjStrToLong("10.002S"));
        assertEquals(1_209_600_000L, DateUtil.scStrToLong("P14D"));
        assertThrows(DateTimeParseException.class, () -> DateUtil.scSjStrToLong("10X"));
        assertThrows(DateTimeParseException.class, () -> DateUtil.scStrToLong("14D"));
    }

    @Test
    @DisplayName("空日期对象的年、月、日返回约定值")
    public void nullDateGetters() {
        assertEquals(-1, DateUtil.getYear(null));
        assertEquals(0, DateUtil.getMonth(null));
        assertEquals(0, DateUtil.getDay(null));
        assertTrue(DateUtil.getDay(new Date()) > 0);
    }
}

package cn.trimdata.myutils.test;

import cn.trimdata.myutils.SfzhUtil;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * SfzhUtil 纯单元测试：身份证校验位、15转18、信息提取。
 */
public class SfzhUtilTest {

    private static final String ID_18 = "11010519491231002X";
    private static final String ID_15 = "110105491231002";

    @Test
    @DisplayName("合法的18位与15位身份证")
    public void validateValid() {
        assertTrue(SfzhUtil.validateCard(ID_18));
        assertTrue(SfzhUtil.validateCard(ID_15));
        assertTrue(SfzhUtil.validateIdCard18(ID_18));
        assertTrue(SfzhUtil.validateIdCard15(ID_15));
    }

    @Test
    @DisplayName("校验位错误、长度错误、非法日期均不通过")
    public void validateInvalid() {
        assertFalse(SfzhUtil.validateCard("110105194912310021"));
        assertFalse(SfzhUtil.validateCard(""));
        assertFalse(SfzhUtil.validateIdCard18(ID_15));
        assertFalse(SfzhUtil.validateIdCard15(ID_18));
        assertFalse(SfzhUtil.validateIdCard15("110105491332002"));
    }

    @Test
    @DisplayName("15位身份证补全年份并计算校验位")
    public void conver15To18() {
        assertEquals(ID_18, SfzhUtil.conver15CardTo18(ID_15));
        assertEquals(ID_18, SfzhUtil.conver15CardTo18(ID_18));
        assertNull(SfzhUtil.conver15CardTo18("123"));
    }

    @Test
    @DisplayName("从身份证提取生日、性别、省份")
    public void extractInfo() {
        assertEquals("19491231", SfzhUtil.getBirthByIdCard(ID_18));
        assertEquals("19491231", SfzhUtil.getBirthByIdCard(ID_15));
        assertEquals(1949, SfzhUtil.getYearByIdCard(ID_18).intValue());
        assertEquals(12, SfzhUtil.getMonthByIdCard(ID_18).intValue());
        assertEquals(31, SfzhUtil.getDateByIdCard(ID_18).intValue());
        assertEquals("2", SfzhUtil.getGenderByIdCard(ID_18));
        assertEquals("北京", SfzhUtil.getProvinceByIdCard(ID_18));
        assertNull(SfzhUtil.getProvinceByIdCard("99"));
    }

    @Test
    @DisplayName("数字判断与日期合法性边界")
    public void helpers() {
        assertTrue(SfzhUtil.isNum("123"));
        assertFalse(SfzhUtil.isNum("12a"));
        assertFalse(SfzhUtil.isNum(""));
        assertFalse(SfzhUtil.isNum(null));
        assertTrue(SfzhUtil.valiDate(2000, 2, 29));
        assertFalse(SfzhUtil.valiDate(2023, 2, 29));
        assertFalse(SfzhUtil.valiDate(1900, 2, 29));
        assertFalse(SfzhUtil.valiDate(2023, 13, 1));
        assertFalse(SfzhUtil.valiDate(2023, 4, 31));
    }
}

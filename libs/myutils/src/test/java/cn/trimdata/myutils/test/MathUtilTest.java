package cn.trimdata.myutils.test;

import cn.trimdata.myutils.MathUtil;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

/**
 * MathUtil 纯单元测试：浮点精度、四舍五入与除零异常。
 */
public class MathUtilTest {

    @Test
    @DisplayName("BigDecimal 四则运算消除浮点误差")
    public void arithmetic() {
        assertEquals(0.3, MathUtil.add(0.1, 0.2));
        assertEquals(0.2, MathUtil.subtract(0.3, 0.1));
        assertEquals(1.4383, MathUtil.multiply(7.57, 0.19));
        assertEquals(0.333333, MathUtil.divide(1, 3));
        assertEquals(-0.1, MathUtil.add(0.2, -0.3));
    }

    @Test
    @DisplayName("四舍五入：保留0位与边界值")
    public void round() {
        assertEquals(1.23, MathUtil.round(1.2345, 2));
        assertEquals(1.24, MathUtil.round(1.235, 2));
        assertEquals(2.0, MathUtil.round(1.5, 0));
        assertEquals(3.0, MathUtil.round(2.5, 0));
        assertEquals(1.0, MathUtil.round(1.0, 4));
    }

    @Test
    @DisplayName("除数为0抛出 ArithmeticException")
    public void divideByZero() {
        assertThrows(ArithmeticException.class, () -> MathUtil.divide(1, 0));
    }
}

package cn.trimdata.myutils.test;

import cn.trimdata.exception.MyException;
import cn.trimdata.myutils.ExtractPathUtil;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.io.File;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 解压路径穿越防护测试。
 */
public class ExtractPathUtilTest {

    @Test
    @DisplayName("合法子路径允许解压")
    void safePath() {
        assertTrue(ExtractPathUtil.isSafeExtractPath("F:/tmp/unzip", new File("F:/tmp/unzip/a/b.txt")));
    }

    @Test
    @DisplayName("包含 .. 的穿越路径被拒绝")
    void rejectTraversal() {
        assertFalse(ExtractPathUtil.isSafeExtractPath("F:/tmp/unzip", new File("F:/tmp/unzip/../evil.txt")));
        assertThrows(MyException.class,
                () -> ExtractPathUtil.requireSafeExtractPath("F:/tmp/unzip", new File("F:/tmp/evil.txt")));
    }
}

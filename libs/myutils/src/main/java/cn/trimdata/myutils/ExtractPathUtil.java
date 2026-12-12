package cn.trimdata.myutils;

import cn.trimdata.exception.MyException;

import java.io.File;
import java.io.IOException;

/**
 * 压缩文件解压路径校验，防止 Zip Slip（路径穿越）。
 */
public final class ExtractPathUtil {

    private ExtractPathUtil() {
    }

    /**
     * 校验目标文件必须位于解压根目录之内。
     */
    public static boolean isSafeExtractPath(String destDir, File target) {
        if (destDir == null || target == null) {
            return false;
        }
        try {
            String root = new File(destDir).getCanonicalPath() + File.separator;
            String path = target.getCanonicalPath();
            return path.startsWith(root);
        } catch (IOException e) {
            throw new MyException("解压路径校验失败", e);
        }
    }

    /**
     * 校验不通过时直接抛异常。
     */
    public static void requireSafeExtractPath(String destDir, File target) {
        if (!isSafeExtractPath(destDir, target)) {
            throw new MyException("压缩条目路径非法，疑似 Zip Slip：" + target);
        }
    }
}

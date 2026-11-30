package cn.trimdata.sb.myutils;

import cn.trimdata.sjsj.myutils.Msg;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.context.i18n.LocaleContextHolder;
import org.springframework.context.support.ResourceBundleMessageSource;

import java.util.Locale;

import static org.junit.jupiter.api.Assertions.assertEquals;

/**
 * 国际化消息测试。
 */
@DisplayName("国际化消息")
class MsgTest {

    @BeforeEach
    void setUp() {
        ResourceBundleMessageSource source = new ResourceBundleMessageSource();
        source.setBasename("i18n/message");
        source.setDefaultEncoding("UTF-8");
        source.setFallbackToSystemLocale(false);
        new Msg(source).init();
    }

    @AfterEach
    void tearDown() {
        LocaleContextHolder.resetLocaleContext();
    }

    @Test
    @DisplayName("中文环境返回中文消息并支持参数替换")
    void zhCnMessage() {
        LocaleContextHolder.setLocale(Locale.CHINA);

        assertEquals("操作成功", Msg.msg("common.czcg"));
        assertEquals("必须设置处理类型：abc", Msg.msg("interceptor.bxsscllx", "abc"));
    }

    @Test
    @DisplayName("英文环境返回英文消息并支持参数替换")
    void enUsMessage() {
        LocaleContextHolder.setLocale(Locale.US);

        assertEquals("Operation is successful", Msg.msg("common.czcg"));
        assertEquals("The processing type must be set: abc", Msg.msg("interceptor.bxsscllx", "abc"));
    }
}

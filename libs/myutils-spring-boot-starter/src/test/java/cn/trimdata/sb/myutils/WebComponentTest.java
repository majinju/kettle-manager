package cn.trimdata.sb.myutils;

import cn.trimdata.domain.SysSjglSjdx;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.sjsj.myutils.AMyParams;
import cn.trimdata.sjsj.myutils.MyHandlerInterceptor;
import cn.trimdata.sjsj.myutils.MyParamsHandlerMethodArgumentResolver;
import cn.trimdata.sjsj.myutils.MyResponseBodyAdvice;
import cn.trimdata.sjsj.myutils.MySjdx;
import cn.trimdata.sjsj.myutils.MySjdxHandlerMethodArgumentResolver;
import cn.trimdata.sjsj.web.LjqInterface;
import cn.trimdata.sjsj.web.LjqManager;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.core.MethodParameter;
import org.springframework.http.server.ServletServerHttpRequest;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.web.context.request.ServletWebRequest;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Web 层组件测试：参数解析器、响应体处理、请求上下文。
 */
@DisplayName("Web层组件")
class WebComponentTest {

    static class TestController {
        public void params(@AMyParams MyParams myParams) {
        }

        public void paramsWithoutAnnotation(MyParams myParams) {
        }

        public void sjdx(@MySjdx SysSjglSjdx sjdx) {
        }
    }

    @Test
    @DisplayName("只解析带@AMyParams注解的参数")
    void resolveAnnotatedMyParams() throws Exception {
        MethodParameter annotated = new MethodParameter(
                TestController.class.getMethod("params", MyParams.class), 0);
        MethodParameter notAnnotated = new MethodParameter(
                TestController.class.getMethod("paramsWithoutAnnotation", MyParams.class), 0);

        MyParamsHandlerMethodArgumentResolver resolver = new MyParamsHandlerMethodArgumentResolver();
        assertTrue(resolver.supportsParameter(annotated));
        assertFalse(resolver.supportsParameter(notAnnotated));
    }

    @Test
    @DisplayName("参数解析器从当前请求上下文获取MyParams")
    void resolveMyParamsFromContext() throws Exception {
        MyParams myParams = new MyParams();
        LjqManager.setMyParams(myParams);
        try {
            MethodParameter annotated = new MethodParameter(
                    TestController.class.getMethod("params", MyParams.class), 0);

            Object resolved = new MyParamsHandlerMethodArgumentResolver()
                    .resolveArgument(annotated, null, null, null);

            assertSame(myParams, resolved);
        } finally {
            LjqManager.setMyParams(null);
        }
    }

    @Test
    @DisplayName("数据对象参数从请求属性中获取")
    void resolveSjdxFromRequestAttribute() throws Exception {
        SysSjglSjdx sjdx = new SysSjglSjdx();
        MockHttpServletRequest request = new MockHttpServletRequest();
        request.setAttribute(LjqInterface.KEY_SJDX, sjdx);

        MethodParameter annotated = new MethodParameter(
                TestController.class.getMethod("sjdx", SysSjglSjdx.class), 0);
        MySjdxHandlerMethodArgumentResolver resolver = new MySjdxHandlerMethodArgumentResolver();

        assertTrue(resolver.supportsParameter(annotated));
        assertSame(sjdx, resolver.resolveArgument(annotated, null,
                new ServletWebRequest(request), null));
    }

    @Test
    @DisplayName("Result返回值交给拦截器处理，不再走默认序列化")
    void interceptResultBody() {
        MockHttpServletRequest request = new MockHttpServletRequest();
        ServletServerHttpRequest serverRequest = new ServletServerHttpRequest(request);
        Result result = Result.success("ok");

        Object body = new MyResponseBodyAdvice().beforeBodyWrite(result, null, null, null,
                serverRequest, null);

        assertNull(body, "Result 已自行处理，应返回空对象");
        assertSame(result, request.getAttribute(MyHandlerInterceptor.RETURN_BODY));
    }

    @Test
    @DisplayName("非Result返回值原样返回")
    void keepNormalBody() {
        MockHttpServletRequest request = new MockHttpServletRequest();
        ServletServerHttpRequest serverRequest = new ServletServerHttpRequest(request);
        Object body = new Object();

        Object result = new MyResponseBodyAdvice().beforeBodyWrite(body, null, null, null,
                serverRequest, null);

        assertSame(body, result);
    }
}

package cn.trimdata.myutils.test;

import cn.trimdata.myutils.HttpByHttpClient;
import cn.trimdata.myutils.HttpUtil;
import com.alibaba.fastjson2.JSONObject;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import javax.net.ssl.HostnameVerifier;
import javax.net.ssl.HttpsURLConnection;
import javax.net.ssl.SSLContext;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.Arrays;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * HTTPS 证书校验回归测试：默认严格认证，仅在显式传参时忽略证书，且不覆盖 JVM 全局 SSL 配置。
 */
class HttpSecurityTest {

    @Test
    @DisplayName("my-hlzs 仅显式 true 时忽略证书，默认严格认证")
    void ignoreCertificateFlagRequiresExplicitTrue() throws Exception {
        Method method = HttpUtil.class.getDeclaredMethod("shouldIgnoreCertificate", JSONObject.class);
        method.setAccessible(true);

        assertFalse((Boolean) method.invoke(null, new JSONObject()));
        JSONObject falseFlag = new JSONObject();
        falseFlag.put(HttpUtil.IGNORE_CERTIFICATE_PARAM, "false");
        assertFalse((Boolean) method.invoke(null, falseFlag));
        JSONObject trueFlag = new JSONObject();
        trueFlag.put(HttpUtil.IGNORE_CERTIFICATE_PARAM, "true");
        assertTrue((Boolean) method.invoke(null, trueFlag));
    }

    @Test
    @DisplayName("忽略证书工具可用但不修改 JVM 全局 SSL 默认值")
    void trustAllHelpersDoNotOverrideGlobalDefaults() throws Exception {
        Object beforeFactory = HttpsURLConnection.getDefaultSSLSocketFactory();
        Object beforeVerifier = HttpsURLConnection.getDefaultHostnameVerifier();

        Method contextMethod = HttpUtil.class.getDeclaredMethod("trustAllHttpsCertificates");
        contextMethod.setAccessible(true);
        SSLContext context = (SSLContext) contextMethod.invoke(null);
        assertNotNull(context);

        Method verifierMethod = HttpUtil.class.getDeclaredMethod("getHostnameVerifier");
        verifierMethod.setAccessible(true);
        HostnameVerifier verifier = (HostnameVerifier) verifierMethod.invoke(null);
        assertTrue(verifier.verify("any-host", null));

        assertSame(beforeFactory, HttpsURLConnection.getDefaultSSLSocketFactory());
        assertSame(beforeVerifier, HttpsURLConnection.getDefaultHostnameVerifier());
    }

    @Test
    @DisplayName("HttpClient 同时保留默认校验证书与显式忽略证书两个客户端")
    void httpClientKeepsBothModes() throws Exception {
        Field strict = HttpByHttpClient.class.getDeclaredField("clientYzzs");
        Field ignore = HttpByHttpClient.class.getDeclaredField("clientHlzs");
        strict.setAccessible(true);
        ignore.setAccessible(true);
        assertNotNull(strict.get(null));
        assertNotNull(ignore.get(null));
        assertEquals(2, Arrays.stream(HttpByHttpClient.class.getDeclaredFields())
                .filter(f -> f.getType().getName().endsWith("CloseableHttpClient"))
                .count());
    }
}

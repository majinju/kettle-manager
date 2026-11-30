package cn.trimdata.sb.myutils;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.io.InputStream;
import java.io.InputStreamReader;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Properties;

import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * beetl.properties 里的 {@code FNP.*} 是按类名反射加载的，编译器不参与校验，
 * 类被替换或移除时只在容器启动期才会暴露。
 * <p>
 * fastjson 1.x 迁移到 2.x 时就踩过这个坑：{@code FNP.json}/{@code FNP.typeu} 还指向
 * {@code com.alibaba.fastjson.JSON}/{@code com.alibaba.fastjson.util.TypeUtils}，
 * 而 1.x 的 jar 已被排除，启动时直接 ClassNotFoundException。这里做守护。
 * </p>
 *
 * @author jingma
 */
class BeetlFunctionPackageTest {

    /**
     * 读取 beetl.properties 中的 FNP 配置，key 为函数包前缀（如 json），value 为实现类全名
     *
     * @return FNP 配置
     * @throws Exception 读取失败
     */
    private static Map<String, String> loadFnp() throws Exception {
        Properties properties = new Properties();
        try (InputStream in = BeetlFunctionPackageTest.class.getClassLoader()
                .getResourceAsStream("beetl.properties")) {
            assertTrue(in != null, "classpath 中找不到 beetl.properties");
            properties.load(new InputStreamReader(in, StandardCharsets.UTF_8));
        }
        Map<String, String> fnp = new LinkedHashMap<>();
        for (String name : properties.stringPropertyNames()) {
            if (name.startsWith("FNP.")) {
                fnp.put(name.substring("FNP.".length()), properties.getProperty(name).trim());
            }
        }
        return fnp;
    }

    @Test
    @DisplayName("beetl.properties 中所有 FNP 函数包都能在 classpath 加载")
    void fnpClassesResolvable() throws Exception {
        Map<String, String> fnp = loadFnp();
        assertTrue(fnp.size() >= 10, "FNP 配置数量异常：" + fnp);

        ClassLoader classLoader = Thread.currentThread().getContextClassLoader();
        List<String> missing = new ArrayList<>();
        for (Map.Entry<String, String> entry : fnp.entrySet()) {
            try {
                // 只校验类存在，不触发静态初始化，避免依赖 Spring 上下文的类被误初始化
                Class.forName(entry.getValue(), false, classLoader);
            } catch (ClassNotFoundException e) {
                missing.add(entry.getKey() + " = " + entry.getValue());
            }
        }
        assertTrue(missing.isEmpty(), "以下 FNP 指向的类在 classpath 中不存在，模板调用会失败：" + missing);
    }

    @Test
    @DisplayName("json / typeu 函数包暴露模板所需的静态方法")
    void fastjsonNamespacesUsable() throws Exception {
        Map<String, String> fnp = loadFnp();
        assertStaticMethod(fnp.get("json"), "parseObject", String.class);
        assertStaticMethod(fnp.get("json"), "toJSONString", Object.class);
        assertStaticMethod(fnp.get("typeu"), "castToInt", Object.class);
        assertStaticMethod(fnp.get("typeu"), "castToString", Object.class);
        assertStaticMethod(fnp.get("typeu"), "cast", Object.class, Class.class);
    }

    /**
     * 断言目标类存在指定签名的静态方法
     *
     * @param className 类全名
     * @param method    方法名
     * @param args      参数类型
     * @throws Exception 反射异常
     */
    private static void assertStaticMethod(String className, String method, Class<?>... args) throws Exception {
        assertTrue(className != null, "beetl.properties 缺少该函数包配置");
        Method m = Class.forName(className).getMethod(method, args);
        assertTrue(Modifier.isStatic(m.getModifiers()), className + "." + method + " 必须是静态方法");
    }
}

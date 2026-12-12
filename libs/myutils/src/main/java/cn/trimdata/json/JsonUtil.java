/**
 * Project Name:myutils
 * Date:2017年8月28日
 * Copyright (c) 2017, jingma All Rights Reserved.
 */

package cn.trimdata.json;

import cn.trimdata.domain.BasicBean;
import cn.trimdata.exception.MyException;
import cn.trimdata.myutils.ClassUtil;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONException;
import com.alibaba.fastjson2.JSONObject;
import com.alibaba.fastjson2.JSONPath;
import com.alibaba.fastjson2.JSONReader;
import com.alibaba.fastjson2.JSONWriter;
import com.alibaba.fastjson2.TypeReference;
import com.alibaba.fastjson2.util.TypeUtils;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Map.Entry;

/**
 * JSON 统一工具类：序列化、反序列化、深克隆、对象合并、JSONPath 读写、类型转换。
 * <p>
 * 由原 {@code JsonUtil} / {@code JsonUtil} / {@code JsonUtil} 三个类合并而来，
 * 避免同包内多个工具类职责重叠。布尔语义保持 fastjson 1.x 兼容规则（见 {@link #castToBoolean(Object)}）。
 * </p>
 *
 * @author jingma
 */
public class JsonUtil {

    /**
     * JSONPath 根前缀
     */
    public static final String ROOT = "$";

    /**
     * 复制对象属性（目标在前，来源在后）
     *
     * @param mb   目标对象
     * @param ly   来源对象
     * @param path jsonpath 路径
     */
    public static void copy(Object mb, Object ly, String path) {
        JSONPath.set(mb, path, JSONPath.eval(ly, path));
    }

    /**
     * @param o 待序列化对象
     * @return 序列化的字符串（不写入类型信息）
     */
    public static String objToStr(Object o) {
        return JSON.toJSONString(o);
    }

    /**
     * @param str 待转换的字符串
     * @param t   目标类型
     * @param <T> 泛型
     * @return 解析结果
     */
    public static <T> T strToObj(String str, Class<T> t) {
        return JSON.parseObject(str, t);
    }

    /**
     * 深克隆对象，保留顶层及所有嵌套对象的运行时类型。
     * <p>
     * 与 {@link #objToStr(Object)} 的“不写类型信息”契约不同，克隆必须使用带
     * {@code @type} 的序列化 + 开启 autoType 的反序列化，否则嵌套的 POJO（如
     * MyParams 中的 SysQxYhxx user）会被降级为普通 JSONObject，导致按实参类型
     * 匹配的方法（如 BeetlSQL 模板里的 {@code um.hasAuth(user,...)}）找不到重载。
     * 这是 fastjson 1.x → 2.x 迁移中 objToStr 去掉 WriteClassName 后的回归修复。
     * </p>
     *
     * @param o 待克隆对象（内部构造的对象，非外部不可信输入）
     * @return 深克隆对象，且保留对象类型
     */
    public static <T> T clone(T o) {
        if (o == null) {
            return null;
        }
        String typed = JSON.toJSONString(o, JSONWriter.Feature.WriteClassName);
        return (T) JSON.parseObject(typed, Object.class, JSONReader.Feature.SupportAutoType);
    }

    /**
     * 合并多个 JSON 对象到目标对象
     */
    public static JSONObject mergeJSONObjects(JSONObject newObj, JSONObject... jsonObjects) {
        if (newObj == null) {
            newObj = new JSONObject();
        }
        for (JSONObject obj : jsonObjects) {
            mergeJSONObject(newObj, obj);
        }
        return newObj;
    }

    public static JSONObject mergeJSONObject(JSONObject newObj, BasicBean obj) {
        mergeJSONObject(newObj, obj.toJSONObject());
        return newObj;
    }

    public static <T extends BasicBean> T mergeJSONObject(T newObj, Object obj) {
        JSONObject json;
        if (obj instanceof JSONObject) {
            json = (JSONObject) obj;
        } else if (obj instanceof BasicBean) {
            json = ((BasicBean) obj).toJSONObject();
        } else {
            throw new MyException("不支持的类型：" + obj.getClass());
        }
        for (Entry<String, ?> e : json.entrySet()) {
            if (e.getValue() == null) {
                continue;
            }
            Object val = ClassUtil.getVal(e.getKey(), null, newObj);
            if (val instanceof JSONObject) {
                if (e.getValue() instanceof JSONObject) {
                    mergeJSONObject((JSONObject) val, (JSONObject) e.getValue());
                } else if (e.getValue() instanceof BasicBean) {
                    mergeJSONObject((JSONObject) val, (BasicBean) e.getValue());
                } else {
                    throw new MyException("对象合并异常，模板是json对象，来源为：" + e.getValue().getClass().getName());
                }
            } else if (val instanceof BasicBean) {
                if (e.getValue() instanceof JSONObject) {
                    mergeJSONObject((BasicBean) val, e.getValue());
                } else if (e.getValue() instanceof BasicBean) {
                    mergeJSONObject((BasicBean) val, e.getValue());
                } else {
                    throw new MyException("对象合并异常，模板是json对象，来源为：" + e.getValue().getClass().getName());
                }
            } else {
                ClassUtil.setVal(e.getKey(), e.getValue(), newObj);
            }
        }
        return newObj;
    }

    /**
     * 合并 Map 到 JSON 对象；值为 {@code ">delete"} 时删除对应 key
     */
    public static <T> JSONObject mergeJSONObject(JSONObject newObj, Map<String, T> obj) {
        if (obj == null) {
            return newObj;
        }
        for (Entry<String, T> e : obj.entrySet()) {
            if (">delete".equals(e.getValue())) {
                newObj.remove(e.getKey());
            } else if (newObj.get(e.getKey()) instanceof BasicBean) {
                mergeJSONObject((BasicBean) newObj.get(e.getKey()), e.getValue());
            } else if (e.getValue() instanceof BasicBean) {
                JSONObject nk = newObj.getJSONObject(e.getKey());
                if (nk == null) {
                    newObj.put(e.getKey(), e.getValue());
                } else {
                    mergeJSONObject(nk, (BasicBean) e.getValue());
                    newObj.put(e.getKey(), JSON.parseObject(JSON.toJSONString(nk),
                            newObj.get(e.getKey()).getClass()));
                }
            } else if (e.getValue() instanceof JSONObject) {
                JSONObject nk = newObj.getJSONObject(e.getKey());
                if (nk == null) {
                    newObj.put(e.getKey(), e.getValue());
                } else {
                    mergeJSONObject(nk, (JSONObject) e.getValue());
                    if (newObj.get(e.getKey()) instanceof BasicBean) {
                        newObj.put(e.getKey(), JSON.parseObject(JSON.toJSONString(nk),
                                newObj.get(e.getKey()).getClass()));
                    } else {
                        newObj.put(e.getKey(), nk);
                    }
                }
            } else if (e.getValue() instanceof List) {
                List<Object> nk = newObj.getJSONArray(e.getKey());
                if (nk == null) {
                    nk = new JSONArray();
                    newObj.put(e.getKey(), nk);
                }
                nk.addAll((List<Object>) e.getValue());
                newObj.put(e.getKey(), nk);
            } else {
                newObj.put(e.getKey(), e.getValue());
            }
        }
        return newObj;
    }

    // ---------------- JSONPath 读写 ----------------

    /**
     * 是否 JSONPath 写法（以 {@code $} 开头）
     */
    public static boolean isPath(Object key) {
        return key instanceof String && ((String) key).startsWith(ROOT);
    }

    /**
     * 按路径取值；非路径或取不到返回 null
     */
    public static Object get(Object root, String path) {
        if (root == null || !isPath(path)) {
            return null;
        }
        return JSONPath.eval(root, path);
    }

    public static String getString(Object root, String path) {
        return cast(get(root, path), String.class);
    }

    public static boolean getBooleanValue(Object root, String path) {
        Boolean value = getBoolean(root, path);
        return value != null && value;
    }

    public static Boolean getBoolean(Object root, String path) {
        return cast(get(root, path), Boolean.class);
    }

    public static Integer getInteger(Object root, String path) {
        return cast(get(root, path), Integer.class);
    }

    public static int getIntValue(Object root, String path) {
        Integer value = getInteger(root, path);
        return value == null ? 0 : value;
    }

    public static Long getLong(Object root, String path) {
        return cast(get(root, path), Long.class);
    }

    public static JSONObject getJSONObject(Object root, String path) {
        return castToJSONObject(get(root, path));
    }

    public static JSONArray getJSONArray(Object root, String path) {
        return castToJSONArray(get(root, path));
    }

    public static <T> T getObject(Object root, String path, Class<T> clazz) {
        return cast(get(root, path), clazz);
    }

    public static <T> T getObject(Object root, String path, TypeReference<T> type) {
        Object value = get(root, path);
        if (value == null) {
            return null;
        }
        return TypeUtils.cast(value, type.getType());
    }

    /**
     * 按路径写值；父层级不存在时自动创建
     */
    public static boolean set(Object root, String path, Object value) {
        if (root == null || !isPath(path)) {
            return false;
        }
        JSONPath.set(root, path, value);
        return true;
    }

    /**
     * 按路径删除
     */
    public static boolean remove(Object root, String path) {
        if (root == null || !isPath(path)) {
            return false;
        }
        JSONPath.remove(root, path);
        return true;
    }

    public static boolean contains(Object root, String path) {
        return get(root, path) != null;
    }

    // ---------------- 类型转换 ----------------

    /**
     * 转为 Boolean，保持 fastjson 1.x / JSONObject.getBoolean 语义：
     * "1"/"t"/"y"/"true"/"yes"/"on" 为 true，"0"/"f"/"n"/"false"/"no"/"off" 为 false，
     * null/空串/"null" 返回 null；数字仅 intValue==1 为 true。
     */
    public static Boolean castToBoolean(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Boolean) {
            return (Boolean) value;
        }
        if (value instanceof Number) {
            return ((Number) value).intValue() == 1;
        }
        if (value instanceof String) {
            String str = (String) value;
            int end = str.length();
            int start = 0;
            while (start < end && str.charAt(start) <= ' ') {
                start++;
            }
            while (end > start && str.charAt(end - 1) <= ' ') {
                end--;
            }
            int len = end - start;
            if (len == 0) {
                return null;
            }
            switch (len) {
                case 1:
                    char c = str.charAt(start);
                    return c == '1' || c == 'T' || c == 't' || c == 'Y' || c == 'y'
                            ? Boolean.TRUE : Boolean.FALSE;
                case 2:
                    return (str.charAt(start) | 0x20) == 'o' && (str.charAt(start + 1) | 0x20) == 'n'
                            ? Boolean.TRUE : Boolean.FALSE;
                case 3:
                    return (str.charAt(start) | 0x20) == 'y' && (str.charAt(start + 1) | 0x20) == 'e'
                            && (str.charAt(start + 2) | 0x20) == 's'
                            ? Boolean.TRUE : Boolean.FALSE;
                case 4:
                    char c0 = (char) (str.charAt(start) | 0x20);
                    char c1 = (char) (str.charAt(start + 1) | 0x20);
                    char c2 = (char) (str.charAt(start + 2) | 0x20);
                    char c3 = (char) (str.charAt(start + 3) | 0x20);
                    if (c0 == 'n' && c1 == 'u' && c2 == 'l' && c3 == 'l') {
                        return null;
                    }
                    return c0 == 't' && c1 == 'r' && c2 == 'u' && c3 == 'e'
                            ? Boolean.TRUE : Boolean.FALSE;
                default:
                    return Boolean.FALSE;
            }
        }
        throw new JSONException("Can not cast '" + value.getClass() + "' to boolean");
    }

    public static Integer castToInt(Object value) {
        return TypeUtils.toInteger(value);
    }

    public static Long castToLong(Object value) {
        return TypeUtils.toLong(value);
    }

    public static Double castToDouble(Object value) {
        return TypeUtils.toDouble(value);
    }

    public static Float castToFloat(Object value) {
        return TypeUtils.toFloat(value);
    }

    public static String castToString(Object value) {
        return value == null ? null : value.toString();
    }

    public static <T> T castToJavaBean(Object value, Class<T> clazz) {
        return cast(value, clazz);
    }

    /**
     * 按目标类型转换；JSONObject/JSONArray 走宽松语义，其余委托 fastjson2 TypeUtils
     */
    public static <T> T cast(Object value, Class<T> clazz) {
        if (value == null) {
            return null;
        }
        if (clazz == JSONObject.class) {
            return clazz.cast(castToJSONObject(value));
        }
        if (clazz == JSONArray.class) {
            return clazz.cast(castToJSONArray(value));
        }
        return TypeUtils.cast(value, clazz);
    }

    /**
     * 转为 JSON 对象，兼容 fastjson 1.x JSONObject.getJSONObject 宽松语义
     */
    @SuppressWarnings("unchecked")
    public static JSONObject castToJSONObject(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof JSONObject) {
            return (JSONObject) value;
        }
        if (value instanceof Map) {
            return new JSONObject((Map<String, Object>) value);
        }
        if (value instanceof String) {
            String str = ((String) value).trim();
            if (str.isEmpty() || "null".equalsIgnoreCase(str)) {
                return null;
            }
            return JSON.parseObject(str);
        }
        Object json = JSON.toJSON(value);
        if (json instanceof JSONObject) {
            return (JSONObject) json;
        }
        if (json instanceof Map) {
            return new JSONObject((Map<String, Object>) json);
        }
        return null;
    }

    /**
     * 转为 JSON 数组，语义同 {@link #castToJSONObject(Object)}
     */
    public static JSONArray castToJSONArray(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof JSONArray) {
            return (JSONArray) value;
        }
        if (value instanceof Collection || value.getClass().isArray()) {
            return (JSONArray) JSON.toJSON(value);
        }
        if (value instanceof String) {
            String str = ((String) value).trim();
            if (str.isEmpty() || "null".equalsIgnoreCase(str)) {
                return null;
            }
            return JSON.parseArray(str);
        }
        Object json = JSON.toJSON(value);
        return json instanceof JSONArray ? (JSONArray) json : null;
    }
}

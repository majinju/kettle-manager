/**
 * Project Name:myutils
 * Date:2017年8月24日
 * Copyright (c) 2017, jingma All Rights Reserved.
 */

package cn.trimdata.myutils;

import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import org.dom4j.Attribute;
import org.dom4j.Document;
import org.dom4j.DocumentException;
import org.dom4j.Element;
import org.dom4j.io.SAXReader;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.StringReader;

/**
 * xml工具 <br/>
 * date: 2017年8月24日 <br/>
 * @author jingma
 * @version 0.1
 */
public class XmlUtil {

    private static final Logger log = LoggerFactory.getLogger(XmlUtil.class);

    /**
     * 安全 XML 解析：禁用 DTD 与外部实体，防止 XXE。
     */
    private static SAXReader safeReader() {
        SAXReader reader = new SAXReader();
        try {
            reader.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
            reader.setFeature("http://xml.org/sax/features/external-general-entities", false);
            reader.setFeature("http://xml.org/sax/features/external-parameter-entities", false);
            reader.setFeature("http://apache.org/xml/features/nonvalidating/load-external-dtd", false);
        } catch (org.xml.sax.SAXException e) {
            throw new IllegalStateException("无法启用 XML 安全解析配置", e);
        }
        reader.setEntityResolver((publicId, systemId) -> new org.xml.sax.InputSource(new StringReader("")));
        return reader;
    }

    /**
     * xml 转 json（兼容旧签名，解析失败返回 null）
     */
    public static Object xmlToJson(String xmlStr) {
        return xmlToJsonObject(xmlStr);
    }

    /**
     * xml 转 fastjson JSONObject（安全解析，禁止 XXE）
     *
     * @param xmlStr 源 xml 字符串
     * @return 解析结果
     */
    public static JSONObject xmlToJsonObject(String xmlStr) {
        try {
            Document doc = safeReader().read(new StringReader(xmlStr));
            JSONObject json = new JSONObject();
            dom4j2Json(doc.getRootElement(), json);
            return json;
        } catch (DocumentException e) {
            log.warn("xml解析失败", e);
            return null;
        }
    }

    /**
     * xml 转 JSON 数组的兼容入口：单根元素时返回包含根元素的数组。
     */
    public static JSONArray xmlToJsonArray(String xmlStr) {
        JSONArray array = new JSONArray();
        array.add(xmlToJsonObject(xmlStr));
        return array;
    }

    /**
     * xml 转 JSON 对象（保留旧方法名）
     */
    public static JSONObject xmlToJson2(String xmlStr) {
        return xmlToJsonObject(xmlStr);
    }

    /**
     * 递归转换 dom4j 元素到 JSONObject
     */
    private static void dom4j2Json(Element element, JSONObject json) {
        for (Object o : element.attributes()) {
            Attribute attr = (Attribute) o;
            if (StringUtil.isNotBlank(attr.getValue())) {
                json.put("@" + attr.getName(), attr.getValue());
            }
        }
        for (Object o : element.elements()) {
            Element child = (Element) o;
            JSONObject childJson = new JSONObject();
            dom4j2Json(child, childJson);
            Object old = json.get(child.getName());
            if (old instanceof JSONArray) {
                ((JSONArray) old).add(childJson);
            } else if (old != null) {
                JSONArray array = new JSONArray();
                array.add(old);
                array.add(childJson);
                json.put(child.getName(), array);
            } else {
                json.put(child.getName(), childJson);
            }
        }
        if (element.getTextTrim().length() > 0 && json.isEmpty()) {
            json.put("#text", element.getTextTrim());
        }
    }
}

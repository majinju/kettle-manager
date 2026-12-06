package cn.trimdata.sjsj.wlwgl;

import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.json.MyJSONObject;
import cn.trimdata.myutils.HttpUtil;
import cn.trimdata.sjsj.web.DefaultLjq;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Scope;
import org.springframework.stereotype.Service;

/**
 * 物联网管理定制动作：同步网关、控制、采集。<br/>
 * 在数据对象 WLWGL_WGGL 的"拦截器"中配置 cn.trimdata.sjsj.wlwgl.WgglLjq 后生效。<br/>
 * topic 与 payload 与 nocobase customRequest 一致，走 EMQX HTTP API。<br/>
 * JSON 容器统一使用定制版 {@link MyJSONObject}，取值直接用其 getString(key, default)，
 * 不再另写 null 判断辅助方法。
 */
@Slf4j
@Service("WgglLjq")
@Scope("prototype")
public class WgglLjq extends DefaultLjq {

    private static final String TOPIC = "common/wggl";
    private static final String MQTT_API = "http://192.168.1.25:18834/api/v5";
    private static final String MQTT_PUBLISH = "/publish";
    private static final String MQTT_AUTH = "Basic ZWQ0YzgzYTk0YTNmNzBjODpyWkg5Q0U5QUZGSzJHckVPOUFpanFYbllQUzNMN0N6ZHFzZU14SHNtVTFrR3pI";

    /** 同步网关：与 nocobase customRequest fxbz7ktpshk 一致 */
    public Result synGateway(MyParams myParams) {
        MyJSONObject row = myParams.yobj();
        MyJSONObject payload = new MyJSONObject();
        payload.put("wgbh", row.getString("wgbh", ""));
        payload.put("sbydz", row.getString("sbydz", ""));
        payload.put("jxfs", czdm(row, "jiexiId"));
        payload.put("kzfs", czdm(row, "kongzhiId"));
        payload.put("btlCan1", row.get("canBtl"));
        payload.put("btl4851", row.get("btl_485_1"));
        payload.put("dtpzcs", row.getString("dtpzcs", ""));
        return publish(payload, "同步网关");
    }

    /**
     * 控制：与参考系统实际发送的 MQTT 报文一致。
     * 协议模式：zlkzfs=1, zl=指令(1~6), ajzl=""；
     * 按键模式：zlkzfs=2, zl="", ajzl=按键编码；其余空值统一发空串（不发 0）。
     */
    public Result control(MyParams myParams) {
        MyJSONObject row = myParams.yobj();
        MyJSONObject payload = new MyJSONObject();
        payload.put("wgbh", row.getString("wgbh", ""));
        payload.put("sbydz", row.getString("sbydz", ""));
        payload.put("zl", "");
        payload.put("zlzjh", row.getString("zlzjh", ""));
        payload.put("zlhlh", row.getString("zlhlh", ""));
        payload.put("zlsbh", row.getString("zlsbh", ""));
        payload.put("bjlx", row.getString("bjlx", ""));
        payload.put("zlbjdz", row.getString("zlbjdz", ""));
        String kzfs = row.getString("kzfs", "");
        if ("2".equals(kzfs)) {
            payload.put("zlkzfs", "2");
            payload.put("ajzl", row.getString("ajzl", ""));
        } else {
            payload.put("zlkzfs", "1");
            payload.put("ajzl", "");
            payload.put("zl", row.getString("zl", ""));
        }
        return publish(payload, "控制");
    }

    /** 采集：下发采集指令 */
    public Result collect(MyParams myParams) {
        MyJSONObject row = myParams.yobj();
        MyJSONObject payload = new MyJSONObject();
        String[] keys = {"xiaoqu", "zjxh", "port", "cksj", "wgbh", "sbydz"};
        for (String key : keys) {
            payload.put(key, row.getString(key, ""));
        }
        return publish(payload, "采集");
    }

    private Result publish(MyJSONObject payload, String action) {
        MyJSONObject body = new MyJSONObject();
        body.put("qos", 0);
        body.put("topic", TOPIC);
        body.put("retain", false);
        body.put("payload", payload.toJSONString());
        body.put("payload_encoding", "plain");
        MyJSONObject header = new MyJSONObject();
        header.put(HttpUtil.CONTENT_TYPE, "application/json");
        header.put(HttpUtil.AUTHORIZATION, MQTT_AUTH);
        try {
            HttpUtil.builder().url(MQTT_API + MQTT_PUBLISH).param(body).rp(header).build().josnByJson();
            return success(action + "成功", payload);
        } catch (Exception e) {
            log.error("{}失败", action, e);
            return failed(action + "失败：" + e.getMessage());
        }
    }

    private String czdm(MyJSONObject row, String idField) {
        Object id = row.get(idField);
        if (id == null) {
            return "";
        }
        MyJSONObject r = new MyJSONObject(db("default").findFirst("select czdm from zhxf_xtgl_zczjxh where id=?", id));
        String czdm = r.getString("czdm");
        return czdm == null ? row.getString(idField, "") : czdm;
    }
}

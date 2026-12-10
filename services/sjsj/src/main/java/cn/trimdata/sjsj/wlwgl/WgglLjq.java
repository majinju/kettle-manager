package cn.trimdata.sjsj.wlwgl;

import org.springframework.context.annotation.Scope;
import org.springframework.stereotype.Service;

import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;

import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.json.MyJSONObject;
import cn.trimdata.myutils.HttpUtil;
import cn.trimdata.sjsj.web.DefaultLjq;
import cn.trimdata.sjsj.wlwgl.domain.Wggl;
import lombok.extern.slf4j.Slf4j;

/**
 * 物联网管理定制动作：同步网关、控制。<br/>
 * 在数据对象 WLWGL_WGGL 的"拦截器"中配置 cn.trimdata.sjsj.wlwgl.WgglLjq 后生效。<br/>
 * topic 与 payload 与 nocobase customRequest 一致，走 EMQX HTTP API。<br/>
 * 入参和报文共用 {@link Wggl} 实体，空字段由 fastjson2 自动跳过。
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
        Wggl row = myParams.yobj(Wggl.class);
        Wggl payload = row.synPayload(czdm(row.getJiexiId()), czdm(row.getKongzhiId()));
        return publish(payload, "同步网关");
    }

    /** 控制：协议模式 zlkzfs=1、zl=指令；按键模式 zlkzfs=2、ajzl=按键编码。 */
    public Result control(MyParams myParams) {
        Wggl row = myParams.yobj(Wggl.class);
        return publish(row.controlPayload(), "控制");
    }

    private Result publish(Wggl payload, String action) {
        PublishBody body = new PublishBody(0, TOPIC, false, JSON.toJSONString(payload), "plain");
        MyJSONObject header = new MyJSONObject();
        header.put(HttpUtil.CONTENT_TYPE, "application/json");
        header.put(HttpUtil.AUTHORIZATION, MQTT_AUTH);
        try {
            HttpUtil.builder().url(MQTT_API + MQTT_PUBLISH).param(JSON.toJSONString(body)).rp(header).build()
                    .josnByJson();
            return success(action + "成功", payload);
        } catch (Exception e) {
            log.error("{}失败", action, e);
            return failed(action + "失败：" + e.getMessage());
        }
    }

    private String czdm(Object id) {
        if (id == null) {
            return "";
        }
        JSONObject r = db("default").findFirst("select czdm from zhxf_xtgl_zczjxh where id=?", id);
        String czdm = r.getString("czdm");
        return czdm == null ? id.toString() : czdm;
    }

    /** EMQX HTTP API 请求体。 */
    private record PublishBody(int qos, String topic, boolean retain, String payload, String payload_encoding) {
    }
}

package cn.trimdata.sjsj.wlwgl;

import cn.trimdata.iframe.Conf;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.myutils.HttpUtil;
import cn.trimdata.sjsj.web.DefaultLjq;
import com.alibaba.fastjson2.JSONObject;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Scope;
import org.springframework.stereotype.Service;

/**
 * 物联网管理定制动作：同步网关、控制、采集。<br/>
 * 在数据对象 WLWGL_WGGL 的"拦截器"中配置全类名 cn.trimdata.sjsj.wlwgl.WgglLjq 后生效。<br/>
 * MQTT HTTP 网关地址通过系统参数配置：wlwgl.mqtt.api / wlwgl.mqtt.publish / wlwgl.mqtt.auth。
 */
@Slf4j
@Service("WgglLjq")
@Scope("prototype")
public class WgglLjq extends DefaultLjq {

    private static final String TOPIC = "common/wggl";

    /** 同步网关：把网关配置下发给 MQTT */
    public Result synGateway(MyParams myParams) {
        JSONObject row = myParams.yobj();
        JSONObject payload = new JSONObject();
        payload.put("wgbh", row.getString("wgbh"));
        payload.put("sbydz", row.getString("sbydz"));
        payload.put("jxfs", row.getString("jxfs"));
        payload.put("kzfs", row.getString("kzfs"));
        payload.put("btlCan1", row.get("canBtl"));
        payload.put("btl4851", row.get("btl_485_1"));
        payload.put("dtpzcs", row.getString("dtpzcs"));
        return publish(payload, "同步网关");
    }

    /** 控制：下发控制指令 */
    public Result control(MyParams myParams) {
        JSONObject row = myParams.yobj();
        JSONObject payload = new JSONObject();
        String[] keys = {"wgbh", "sbydz", "jxfs", "kzfs", "zl", "zlzjh", "zlhlh", "zlsbh", "bjlx", "zlbjdz"};
        for (String key : keys) {
            payload.put(key, row.get(key));
        }
        return publish(payload, "控制指令下发");
    }

    /** 采集：下发采集指令 */
    public Result collect(MyParams myParams) {
        JSONObject row = myParams.yobj();
        JSONObject payload = new JSONObject();
        String[] keys = {"wgbh", "sbydz", "xiaoqu", "zjxh", "port", "cksj"};
        for (String key : keys) {
            payload.put(key, row.get(key));
        }
        return publish(payload, "采集指令下发");
    }

    private Result publish(JSONObject payload, String action) {
        String api = Conf.getVal("wlwgl.mqtt.api");
        String publish = Conf.getVal("wlwgl.mqtt.publish");
        String auth = Conf.getVal("wlwgl.mqtt.auth");
        if (isBlank(api) || isBlank(publish)) {
            return failed("未配置 MQTT 参数（wlwgl.mqtt.api / wlwgl.mqtt.publish），无法执行" + action);
        }
        JSONObject body = new JSONObject();
        body.put("qos", 0);
        body.put("topic", TOPIC);
        body.put("retain", false);
        body.put("payload", payload.toJSONString());
        body.put("payload_encoding", "plain");
        JSONObject header = new JSONObject();
        header.put(HttpUtil.CONTENT_TYPE, "application/json");
        if (!isBlank(auth)) {
            header.put(HttpUtil.AUTHORIZATION, auth);
        }
        try {
            JSONObject rsp = HttpUtil.builder().url(api + publish).param(body).rp(header).build().josnByJson();
            return success(action + "成功", rsp);
        } catch (Exception e) {
            log.error("{}失败", action, e);
            return failed(action + "失败：" + e.getMessage());
        }
    }

    private static boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }
}

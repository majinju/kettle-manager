package cn.trimdata.vo;

import cn.trimdata.iframe.Conf;
import com.alibaba.fastjson2.util.TypeUtils;

/**
 * 智能交换线程池配置
 */
public class ZnjhTPConfig extends TPConfig {

    @Override
    public Integer getCorePoolSize() {
        return valByDef(corePoolSize, TypeUtils.toInteger(Conf.getVal(
                "benma666.znjh.thread-pool.core-pool-size","5")));
    }

    public Integer getKeepAliveSeconds() {
        return valByDef(keepAliveSeconds, TypeUtils.toInteger(Conf.getVal(
                "benma666.znjh.thread-pool.keep-alive-seconds","600")));
    }

    public Integer getMaxPoolSize() {
        return valByDef(maxPoolSize, TypeUtils.toInteger(Conf.getVal(
                "benma666.znjh.thread-pool.max-pool-size","5")));
    }

    public Integer getQueueCapacity() {
        return valByDef(queueCapacity, TypeUtils.toInteger(Conf.getVal(
                "benma666.znjh.thread-pool.queue-capacity","20000")));
    }
}

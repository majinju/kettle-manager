package cn.trimdata.params;

import cn.trimdata.domain.BasicBean;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.params.other.Dcsjycl;
import com.alibaba.fastjson2.JSONObject;
import lombok.*;

/**
 * 其他参数
 */
@Setter
@Getter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Other extends BasicBean {
    /**
     * 原始请求参数,将原始请求参数克隆备份一份，可能会用到，如：跨网请求需要原始请求参数
     */
    private MyParams ysParams;
    /**
     * 原始请求表单参数备份
     */
    private JSONObject yobj;
    /**
     * 导出数据预处理对象
     */
    private Dcsjycl dcsjycl;
}

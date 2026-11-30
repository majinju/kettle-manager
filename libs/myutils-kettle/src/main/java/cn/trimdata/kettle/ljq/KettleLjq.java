package cn.trimdata.kettle.ljq;

import cn.trimdata.dict.Cllx;
import cn.trimdata.iframe.MyParams;
import cn.trimdata.iframe.Result;
import cn.trimdata.sjsj.web.DefaultLjq;

public class KettleLjq extends DefaultLjq {
    @Override
    public Result jcxx(MyParams myParams) {
        if (!Cllx.dxjcxx.name().equals(getCllx(myParams)) || myParams.containsKey("$.yobj.zyk")) {
            getSjdx().setDxzt(requireNonNull(myParams.getString("$.yobj.zyk"), "资源库不能为空"));
        }
        return super.jcxx(myParams);
    }
}

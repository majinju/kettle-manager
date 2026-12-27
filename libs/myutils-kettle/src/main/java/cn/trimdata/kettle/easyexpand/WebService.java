/**
* Project Name:KettleUtil
* Date:2016年6月29日
* Copyright (c) 2016, jingma All Rights Reserved.
*/

package cn.trimdata.kettle.easyexpand;

import cn.trimdata.iframe.Result;
import cn.trimdata.myutils.WebserviceUtil;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONWriter;
import com.alibaba.fastjson2.JSONArray;
import com.alibaba.fastjson2.JSONObject;
import org.pentaho.di.core.row.RowMetaInterface;
import org.pentaho.di.core.row.ValueMeta;
import org.pentaho.di.core.variables.VariableSpace;
import org.pentaho.di.trans.TransMeta;
import org.pentaho.di.trans.step.StepMeta;
import org.pentaho.di.trans.steps.easyexpand.EasyExpandRunBase;

import java.util.Map;
import java.util.Vector;

/**
 * WebService插件<br/>
 * date: 2016年6月29日 <br/>
 * @author jingma
 * @version 
 */
public class WebService extends EasyExpandRunBase{
    private static final String WSDL_RUL = "WSDL地址";
    private static final String SERVICE_NAME = "服务名称";
    private static final String PORT_NAME = "端口名称";
    private static final String OPERATION_NAME = "操作名称";
    private static final String PARAMS_ARR = "参数字段列表";
    private static final String TIME_OUT = "超时时长";
    /**
    * ws操作工具类
    */
    private WebserviceUtil invoker;
    /**
    * 具体处理每一行数据
     * @return 
    * @see cn.trimdata.kettle.steps.easyexpand.EasyExpandRunBase#dispose(Object[])
    */
    @Override
    protected Result dispose(Object[] outputRow) {
        Vector<String> ps = new Vector<String>();
        JSONArray paramsArr = configInfo.getJSONArray(PARAMS_ARR);
        if(paramsArr == null){
            paramsArr = new JSONArray();
        }
        for(String p:paramsArr.toList(String.class)){
            ps.addElement(outputRow[getFieldIndex(p)].toString());
        }
        try {
            Map<?, ?> result = invoker.invoke(configInfo.getString(SERVICE_NAME),
                    configInfo.getString(PORT_NAME),
                    configInfo.getString(OPERATION_NAME), ps,
                    configInfo.getIntValue(TIME_OUT)*1000);
            outputRow[getFieldIndex("RESULT")] = JSON.toJSON(result);
        } catch (Exception e) {
            throw new RuntimeException("请求失败",e);
        }
        return success("完成");
    }
    /**
    *
    * @see cn.trimdata.kettle.steps.easyexpand.EasyExpandRunBase#init()
    */
    @Override
    protected void init() {
        String url = configInfo.getString(WSDL_RUL);
        try {
            invoker = new WebserviceUtil(url);
        } catch (Exception e) {
            throw new RuntimeException("url:"+url,e);
        }
    }

    /**
     *
     * @see cn.trimdata.kettle.steps.easyexpand.EasyExpandRunBase#getDefaultConfigInfo(org.pentaho.di.trans.TransMeta, String)
     */
     @Override
     public String getDefaultConfigInfo(TransMeta transMeta, String stepName) throws Exception{
        JSONObject params = new JSONObject();
        params.put(WSDL_RUL, "");
        params.put(SERVICE_NAME, "");
        params.put(PORT_NAME, "");
        params.put(OPERATION_NAME, "");
        params.put(TIME_OUT, "15");
        //创建一个JSON数组对象，用于存放数组参数
        JSONArray arr = new JSONArray();
        arr.add("arr1");
        arr.add("arr2");
        params.put(PARAMS_ARR, arr);
        return JSON.toJSONString(params, JSONWriter.Feature.PrettyFormat);
    }
    
    public void getFields(RowMetaInterface r, String origin, RowMetaInterface[] info, StepMeta nextStep, VariableSpace space) {
        //添加输出到下一步的字段
        tjzd(r,"RESULT",ValueMeta.TYPE_STRING,ValueMeta.TRIM_TYPE_BOTH,origin,"请求结果");
    }
}

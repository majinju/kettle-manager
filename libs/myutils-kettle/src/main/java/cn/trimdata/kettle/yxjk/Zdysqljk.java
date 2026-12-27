package cn.trimdata.kettle.yxjk;

import cn.trimdata.crypt.DesUtil;
import cn.trimdata.domain.SysSjglSjzt;
import cn.trimdata.myutils.StringUtil;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONWriter;
import com.alibaba.fastjson2.JSONObject;
import org.pentaho.di.core.database.util.Db;
import org.pentaho.di.trans.TransMeta;


/**
 * 自定义sql：自定义sql监控必须依赖数据库，且必须是第一位
 * @Date 2019年1月29日下午3:45:37
 */
public class Zdysqljk extends YxjkRunBase{
	private static final String SQL_QUERYZDYSQL = "根据id查询自定义监控配置信息sql";
	private final static String SQL_QUERYSJK_BYDM = "根据数据库代码查询数据库配置信息sql";
	private final static String PARAM_DECRYPT = "数据库连接密码解密密钥";

	@Override
	public JkResult test(Object[] outputRow) {
		String jtrwid = outputRow[getFieldIndex(JKRW_JTRW)].toString();//具体任务id
		String code = outputRow[getFieldIndex(JKRW_RWDJ)].toString();//任务等级对应相应的报警消息等级
		//自定义监控配置信息
		JSONObject zdysqlObj = YxjkInit.jkdb.findFirst(configInfo.getString(SQL_QUERYZDYSQL), jtrwid);
		if(zdysqlObj==null){
			return JkResult.error("自定义sql监控-" + outputRow[getFieldIndex(JKRW_RWMC)].toString() + "未找到其具体任务",code,JkConstants.YCLX_007);
		}
		String zdysql = zdysqlObj.getString("sql");
    	if(StringUtil.isBlank(zdysql)){
    		return JkResult.error("自定义sql监控-" + outputRow[getFieldIndex(JKRW_RWMC)].toString() + "未配置自定义sql",code,JkConstants.YCLX_016);
    	}
    	//数据库信息
		JSONObject sjkObj = YxjkInit.jkdb.findFirst(configInfo.getString(SQL_QUERYSJK_BYDM),zdysqlObj.getString("sjk"));
		String jndi = sjkObj.getString("jndi");
		cn.trimdata.sjzt.Db zdyjkdb = null;
		//调度应用数据库
    	if(StringUtil.isNotBlank(jndi)){
    		zdyjkdb = Db.use(jndi);
    	}else{
        	try {
        		String url = sjkObj.getString("ljc");
            	String user = sjkObj.getString("yhm");
        		String password = DesUtil.decrypt(sjkObj.getString("mm"), configInfo.getString(PARAM_DECRYPT));
        		zdyjkdb = Db.use("dddb",new SysSjglSjzt( url, user, password));
			} catch (Exception e) {
				e.printStackTrace();
				ku.logBasic("监测到数据库："+sjkObj.getString("mc")+"连接异常！",e);
				return JkResult.error("监测到调度数据库" + sjkObj.getString("mc") + "连接异常：" + e.getMessage(),code,JkConstants.YCLX_006);
			}
    	}
    	//执行自定义sql监控查询结果:1.返回的code字段：1-本次监测正常，2-本次监测异常 ; 2.返回的msg字段：异常原因信息
    	JSONObject result = null;
    	try {
    		//执行自定义sql监控查询结果:1.返回的code字段：1-本次监测正常，2-本次监测异常 ; 2.返回的msg字段：异常原因信息
        	result = zdyjkdb.findFirst(zdysql);
		} catch (Exception e) {
			ku.logBasic("自定义sql监控-" + outputRow[getFieldIndex(JKRW_RWMC)].toString() + "执行sql出错。请检查！",e);
			return JkResult.error("自定义sql监控-" + outputRow[getFieldIndex(JKRW_RWMC)].toString() + "执行sql出错："+e.getMessage(),
    				code,JkConstants.YCLX_017);
		}
    	if(result==null){
    		return JkResult.error("自定义sql监控-" + outputRow[getFieldIndex(JKRW_RWMC)].toString() + "配置有误：执行sql无结果返回。请检查！",
    				code,JkConstants.YCLX_017);
    	}else{
    		if(!result.containsKey("code")||!result.containsKey("msg")){
    			return JkResult.error("自定义sql监控-" + outputRow[getFieldIndex(JKRW_RWMC)].toString() + "配置有误：无code或者msg字段返回。请检查！",
    					code,JkConstants.YCLX_018);
    		}
    		if("1".equals(result.getString("code"))){//监测正常
    			return JkResult.success();
    		}else if("2".equals(result.getString("code"))){//监测异常
    			return JkResult.error(result.getString("msg"),code,JkConstants.YCLX_019);
    		}
    	}
		return JkResult.success();
	}

	@Override
	public String getDefaultConfigInfo(TransMeta transMeta, String stepName) throws Exception {
		//创建一个JSON对象，用于构建配置对象，避免直接拼字符串构建JSON字符串
        JSONObject params = new JSONObject();
        params.put(SQL_QUERYZDYSQL, "select * from sys_yxjk_zdysql where id = ?");
        params.put(SQL_QUERYSJK_BYDM, "select * from sys_sjgl_sjzt where dm = ? ");
        params.put(PARAM_DECRYPT, "5zIcmw5qVZs=");
		return JSON.toJSONString(params, JSONWriter.Feature.PrettyFormat);
	}

}

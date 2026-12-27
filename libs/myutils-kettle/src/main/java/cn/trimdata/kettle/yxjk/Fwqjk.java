package cn.trimdata.kettle.yxjk;

import cn.trimdata.myutils.StringUtil;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONWriter;
import com.alibaba.fastjson2.JSONObject;
import org.pentaho.di.trans.TransMeta;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class Fwqjk extends YxjkRunBase{
	private static final String PARAM_TIMEOUT = "超时时长（毫秒）";
	private static final String PARAM_PINGTIMES = "请求次数";
	private static final String SQL_QUERYFWQ = "查询服务器的配置信息sql";

	@Override
	public JkResult test(Object[] outputRow) {
		String jtrw = outputRow[getFieldIndex(JKRW_JTRW)].toString();
		String code = outputRow[getFieldIndex(JKRW_RWDJ)].toString();
		JSONObject obj = YxjkInit.jkdb.findFirst(configInfo.getString(SQL_QUERYFWQ), jtrw);
		String ip = obj.getString("ip");
		if(StringUtil.isNotBlank(ip)){
//			boolean state = ping(ip,configInfo.getInteger(PARAM_PINGTIMES),configInfo.getInteger(PARAM_TIMEOUT));
			String ipAddress = ip;
			int pingTimes = configInfo.getInteger(PARAM_PINGTIMES);
			int timeOut = configInfo.getInteger(PARAM_TIMEOUT);

			BufferedReader in = null;
	        Runtime r = Runtime.getRuntime();  // 将要执行的ping命令,此命令是windows格式的命令
	        String osName = System.getProperty("os.name");//获取操作系统类型
	        String pingCommand = "";
	        if(osName.toLowerCase().contains("linux")){
	        	pingCommand = "ping -c " + pingTimes + " -i 0" + ipAddress;
	        }else{
	        	pingCommand = "ping " + ipAddress + " -n " + pingTimes + " -w " + timeOut; //毫秒
	        }
	        //String pingCommand = "ping " + ipAddress + " -n " + pingTimes    + " -w " + timeOut;
	        try {   // 执行命令并获取输出
	            Process p = r.exec(pingCommand);
	            if (p == null) {
	            	return JkResult.error("监测到IP："+ip+" 网络不通", code,JkConstants.YCLX_010);
	            }
	            // 逐行检查输出,计算类似出现=23ms TTL=62字样的次数
	            in = new BufferedReader(new InputStreamReader(p.getInputStream()));
	            int connectedCount = 0;
	            String line = null;
	            while ((line = in.readLine()) != null) {
	                connectedCount += getCheckResult(line);
	            }
	            // 如果出现类似=23ms TTL=62这样的字样,出现的次数=测试次数则返回真 ，不一样则认为监测有问题
	            if(connectedCount != pingTimes){
	            	return JkResult.error("监测到IP："+ip+" 网络不通", code,JkConstants.YCLX_010);
	            }
	        } catch (Exception ex) {
	        	// 出现异常则返回假
	            ku.logDebug("监测到IP："+ip+"连接异常",ex);
	            return JkResult.error("监测到IP："+ip+" 网络连接异常：" + ex.getMessage(), code,JkConstants.YCLX_010);
	        } finally {
	            try {
	                in.close();
	            } catch (IOException e) {
	                ku.logDebug("监测到IP："+ip+"关闭连接异常",e);
	                return JkResult.error("监测到IP："+ip+" 网络连接异常：" + e.getMessage(), code,JkConstants.YCLX_010);
	            }
	        }
//			if(!state){
//				return JkResult.error("监测到IP："+ip+" 网络不通", code,JkConstants.YCLX_010);
//			}
		}else{
			return JkResult.error("服务器监控"+outputRow[getFieldIndex(JKRW_RWMC)].toString()+"中服务器IP地址未配置！",code,JkConstants.YCLX_011);
		}
		return JkResult.success("",code);
	}

	/**
	 * 能否ping通IP地址
	 * @param server IP地址
	 * @param timeout 超时时长
	 * @return true能ping通
	 */
	public boolean pingServer(String server, int timeout) {
       BufferedReader in = null;
       Runtime r = Runtime.getRuntime();
       String pingCommand = "ping " + server + " -n 1 -w " + timeout;
       try {
           Process p = r.exec(pingCommand);
           if (p == null) {
               return false;
           }
           in = new BufferedReader(new InputStreamReader(p.getInputStream()));
           String line = null;
           while ((line = in.readLine()) != null) {
               if (line.startsWith("Reply from")) {
                   return true;
               }
           }
       } catch (Exception ex) {
           ex.printStackTrace();
           return false;
       } finally {
           try {
               in.close();
           } catch (IOException e) {
               e.printStackTrace();
           }
       }
       return false;
	}

	/**
	 * ping服务器
	 * @param ipAddress ip地址
	 * @param pingTimes 请求次数
	 * @param timeOut 超时时长，毫秒
	 * @return
	 */
	public boolean ping(String ipAddress, int pingTimes, int timeOut) {
        BufferedReader in = null;
        Runtime r = Runtime.getRuntime();  // 将要执行的ping命令,此命令是windows格式的命令
        String osName = System.getProperty("os.name");//获取操作系统类型
        String pingCommand = "";
        if(osName.toLowerCase().contains("linux")){
        	pingCommand = "ping -c " + pingTimes + " -i 0" + ipAddress;
        }else{
        	pingCommand = "ping " + ipAddress + " -n " + pingTimes + " -w " + timeOut; //毫秒
        }
        //String pingCommand = "ping " + ipAddress + " -n " + pingTimes    + " -w " + timeOut;
        try {   // 执行命令并获取输出
            Process p = r.exec(pingCommand);
            if (p == null) {
                return false;
            }
            // 逐行检查输出,计算类似出现=23ms TTL=62字样的次数
            in = new BufferedReader(new InputStreamReader(p.getInputStream()));
            int connectedCount = 0;
            String line = null;
            while ((line = in.readLine()) != null) {
                connectedCount += getCheckResult(line);
            }
            // 如果出现类似=23ms TTL=62这样的字样,出现的次数=测试次数则返回真
            return connectedCount == pingTimes;
        } catch (Exception ex) {
        	// 出现异常则返回假
            ex.printStackTrace();
            return false;
        } finally {
            try {
                in.close();
            } catch (IOException e) {
                e.printStackTrace();
            }
        }
    }

    //若line含有=18ms TTL=16字样,说明已经ping通,返回1,否則返回0.
    private int getCheckResult(String line) {
        Pattern pattern = Pattern.compile("(\\d+ms)(\\s+)(TTL=\\d+)", Pattern.CASE_INSENSITIVE);
        Matcher matcher = pattern.matcher(line);
        while (matcher.find()) {
            return 1;
        }
        return 0;
    }


	@Override
	public String getDefaultConfigInfo(TransMeta transMeta, String stepName) throws Exception {
		//创建一个JSON对象，用于构建配置对象，避免直接拼字符串构建JSON字符串
        JSONObject params = new JSONObject();
        params.put(PARAM_TIMEOUT, "2000");
        params.put(PARAM_PINGTIMES, "50");
        params.put(SQL_QUERYFWQ, "select * from sys_qx_fwq where id = ? ");
		return JSON.toJSONString(params, JSONWriter.Feature.PrettyFormat);
	}

}

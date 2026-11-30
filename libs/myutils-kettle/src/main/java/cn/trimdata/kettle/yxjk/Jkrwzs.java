package cn.trimdata.kettle.yxjk;

import cn.trimdata.iframe.Result;
import cn.trimdata.myutils.DateUtil;
import cn.trimdata.myutils.StringUtil;
import com.alibaba.fastjson2.JSONObject;
import org.pentaho.di.core.exception.KettleException;
import org.pentaho.di.core.exception.KettleStepException;
import org.pentaho.di.core.row.RowDataUtil;
import org.pentaho.di.core.row.RowMetaInterface;
import org.pentaho.di.core.row.ValueMeta;
import org.pentaho.di.core.variables.VariableSpace;
import org.pentaho.di.trans.step.StepMeta;
import org.pentaho.di.trans.steps.easyexpand.EasyExpand;
import org.pentaho.di.trans.steps.easyexpand.EasyExpandData;
import org.pentaho.di.trans.steps.easyexpand.EasyExpandRunBase;

import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Map;
import java.util.Map.Entry;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 监控任务阻塞<br/>
 * 依赖的监控任务此次还未执行监控时，会阻塞此监控任务。将此监控任务信息放入内存中进行等待，
 * 待所有依赖作业完成才进行此监控任务的执行
 */
public class Jkrwzs extends EasyExpandRunBase{
	/**
    * kettleUtil控件
    */
    protected static EasyExpand kucopy;
    protected static EasyExpandData datacopy;
	/**
	 * 监控任务-依赖任务状态
	 */
	private static final String JKRW_YLRWZT = "ylrwzt";
	/**
	 * 监控任务-异常依赖任务：如果依赖任务异常的话，将依赖任务名称放入此字段中；如果依赖任务正常，此字段为空
	 */
	private static final String JKRW_YCYLRW = "ycylrw";
	/**
	 * 监控任务-任务批次号
	 */
	private static final String JKRW_RWPCH = "rwpch";
	/*** 监控任务-任务状态：0-未知*/
	public final static String RWZT_WZ = "0";
	/*** 监控任务-任务状态：1-正常*/
	public final static String RWZT_ZC = "1";
	/*** 监控任务-任务状态：2-本身异常*/
	public final static String RWZT_BSYC = "2";
	/*** 监控任务-任务状态：3-依赖异常*/
	public final static String RWZT_YLYC = "3";
	/*** 监控任务-任务状态：4-已知异常*/
	public final static String RWZT_YZYC = "4";
	/**
	 * map<监控任务id,list<依赖任务id>>，将批次号不同的依赖任务id放入list中
	 */
	public static Map<String,List<String>> zsMap = new ConcurrentHashMap<String,List<String>>();
	/**
	 * 阻塞任务解除+1，计数标识
	 */
	public static int count = 0;
	/**
	 * 死循环关闭
	 */
	public static boolean flag = true;
	/**
	 * 监测死循环
	 */
	public static Date begin = new Date();

    /**
     * 初始化工作
     */
    protected void init(){
    	kucopy = ku;
    	datacopy = data;
    	//每次初始化清空阻塞map
		if(zsMap!=null){
			zsMap.clear();
		}
    }

    /**
     * 移除作业key的阻塞作业
     * @param key 作业主键
     * @param yljkid 依赖任务的id
     * @param ylrw 依赖任务对象
     * @throws KettleStepException
     */
    public static synchronized void moveZs(String key,String yljkid,JSONObject ylrw) throws KettleStepException{
    	//依赖作业
		List<String> list = zsMap.get(key);
		//依赖返回的监控任务
		if(null!=list&&list.contains(yljkid)){
			//依赖任务异常，此次阻塞任务判定为异常，将依赖任务状态设置为异常，并解除阻塞，推向下一步
			if(RWZT_BSYC.equals(ylrw.getString("rwzt"))
					||RWZT_YLYC.equals(ylrw.getString("rwzt"))
						||RWZT_YZYC.equals(ylrw.getString("rwzt"))){
				Object[] outputRow = createData(key);
				outputRow[getFieldIndexCopy(JKRW_YLRWZT)] = RWZT_YLYC;
				outputRow[getFieldIndexCopy(JKRW_RWPCH)] = YxjkInit.rwpch;
				outputRow[getFieldIndexCopy(JKRW_YCYLRW)] = ylrw.getString("rwmc");
				kucopy.putRow(datacopy.outputRowMeta, outputRow);
				//解除阻塞
				zsMap.remove(key);
				count--;
				begin = new Date();
			}else{
				//移除此次依赖作业
				list.remove(yljkid);
				begin = new Date();
			}
		}
		//list为空时，依赖任务全部完成，向下一步推送，进行阻塞任务监控
		if(null!=list&&list.isEmpty()){
			Object[] outputRow = createData(key);
			outputRow[getFieldIndexCopy(JKRW_YLRWZT)] = RWZT_ZC;
			outputRow[getFieldIndexCopy(JKRW_RWPCH)] = YxjkInit.rwpch;
			kucopy.putRow(datacopy.outputRowMeta, outputRow);
			//解除阻塞
			zsMap.remove(key);
			count--;
			begin = new Date();
		}
    }

    @Override
    protected void end() throws Exception {
    	while(flag&&!(ku.isStopped()||ku.getTrans().isStopped()||!ku.isRunning()||!ku.getTrans().isRunning())){
    		if(zsMap.isEmpty()){
    			return;
    		}else{
    			Thread.sleep(2000l);
    			synchronized (zsMap) {
	    			for (String key : zsMap.keySet()) {
	    				for(String yljkid : Jkrwhf.hfMap.keySet()){
	    					moveZs(key, yljkid, Jkrwhf.hfMap.get(yljkid));
	        			}
	    			}
    			}
    		}
    		//上次zsMap变动的最新时间与当前时间进行判断，如果差值超过5分钟，认定程序已陷入死循环
    		if(DateUtil.compare(begin,new Date())>300000){
    			ku.logError("【上次zsMap变动的最新时间与当前时间进行判断，如果差值超过5分钟，认定程序已陷入死循环!】，"
    					+ "当前zsMap："+zsMap.toString());
    		}
    	}
    	flag = true;
    }


	/**
	 *  判断阻塞状态
	 * @param yljkid 依赖监控id
	 * @param ylrw 依赖监控信息
	 * @throws KettleException
	 */
	public static void judgeZszt(String yljkid,JSONObject ylrw){
		synchronized (zsMap) {
			//遍历map中的所有的阻塞任务id
			for (String key : zsMap.keySet()) {
				try {
					moveZs(key, yljkid, ylrw);
				} catch (KettleStepException e) {
					kucopy.logError("移除阻塞作业出错！", e);
				}
			}
		}
	}


	/**
	 * 根据监控任务id生成对象数组，便于后面向下一步推送数据
	 * @param jkrwid
	 * @return
	 */
	public static Object[] createData(String jkrwid){
		//创建输出记录
        Object[] outputRow = RowDataUtil.createResizedCopy(new Object[]{} , datacopy.outputRowMeta.size() );
        //从监控任务缓存中取此次阻塞的监控任务配置数据
        JSONObject jkrwObj = YxjkInit.jkrwMap.get(jkrwid);
        //将阻塞监控数据放入源流数据中重新推向下一步
		for(Entry<String, Object> ent:jkrwObj.entrySet()){
			outputRow[getFieldIndexCopy(ent.getKey())] = jkrwObj.getString(ent.getKey());
		}
		return outputRow;
	}

	/**
    * 处理具体每一行数据 <br/>
    * @author jingma
    * @param outputRow
	 * @return
    */
    protected Result dispose(Object[] outputRow) throws Exception{
    	//任务批次
    	String rwpch = YxjkInit.rwpch;
    	outputRow[getFieldIndex(JKRW_RWPCH)] = rwpch;
    	String ylrw = "";
    	if(null != outputRow[getFieldIndex("ylrw")]){
    		ylrw = outputRow[getFieldIndex("ylrw")].toString();
    	}
    	//将有依赖的监控任务进行阻塞
    	if(StringUtil.isNotBlank(ylrw)){
    		String ylrwids[] = outputRow[getFieldIndex("ylrw")].toString().split(",");
        	String jkrwid = outputRow[getFieldIndex("id")].toString();

    		for(String ylrwid : ylrwids){
        		List<String> list = null;
    			if(zsMap.containsKey(jkrwid)){
    				list = zsMap.get(jkrwid);
    			}else{
    				list = new ArrayList<String>();
    				zsMap.put(jkrwid, list);
    			}
    			JSONObject ylrwObj = YxjkInit.jkrwMap.get(ylrwid);
            	if(ylrwObj==null || "0".equals(ylrwObj.getString("yxx"))){
            		continue;
            	}
            	list.add(ylrwid);
        	}
			count++;
			return success(RETURN_99);
    	}else{
    		outputRow[getFieldIndex(JKRW_YLRWZT)] = RWZT_ZC;
    		return success("成功");
    	}
    }

    /**
     * 获取输出字段在数组中的下标 <br/>
     * @see org.pentaho.di.core.row.ValueMetaInterface
     * @author jingma
     * @param field 字段名称
     * @return 下标
     */
     public static int getFieldIndexCopy(String field){
         return datacopy.outputRowMeta.indexOfValue(field.toUpperCase());
     }


	@Override
	public void getFields(RowMetaInterface r, String origin, RowMetaInterface[] info, StepMeta nextStep,
			VariableSpace space) {
		tjzd(r,JKRW_YLRWZT,ValueMeta.TYPE_STRING,ValueMeta.TRIM_TYPE_BOTH,origin,"依赖任务状态");
		tjzd(r,JKRW_YCYLRW,ValueMeta.TYPE_STRING,ValueMeta.TRIM_TYPE_BOTH,origin,"异常依赖任务");
	}
}

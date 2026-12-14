package cn.trimdata.kettle.yxjk;

import cn.trimdata.myutils.DateUtil;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONWriter;
import com.alibaba.fastjson2.JSONObject;
import org.pentaho.di.core.database.util.Db;
import org.pentaho.di.job.entries.easyexpand.JobEntryEasyExpandRunBase;

import java.util.Map;

/**
 * 生成作业的任务批次号等初始化工作
 * @date 2019年1月10日下午3:58:31
 */
public class YxjkInit extends JobEntryEasyExpandRunBase {
	public static final String JKRW_DBCODE = "查询监控任务所用数据源";
	public static final String QUERY_JKRW_SQL = "查询所有的监控任务SQL语句";
    /**
     * 根据id查询监控任务sql语句
     */
    public static final String QUERY_JKRW_BYID_SQL = "根据id查询监控任务sql语句";
	/**
	 * 更新数据载体状态SQL语句
	 */
	public static final String UPDATE_SJZT_ZT_SQL = "update sys_sjgl_sjzt t set t.zt = ? where t.id = ? and t.yxx = '1' ";
	/**
	 * 更新应用状态SQL语句
	 */
	public static final String UPDATE_APP_ZT_SQL = "update sys_qx_app t set t.zt = ? where t.id = ? and t.yxx = '1' ";
	/**
	 * 更新服务器状态SQL语句
	 */
	public static final String UPDATE_FWQ_ZT_SQL = "update sys_qx_fwq t set t.zt = ? where t.id = ? and t.yxx = '1' ";
	/**
	 * 更新自定义sql状态SQL语句
	 */
	public static final String UPDATE_ZDYSQL_ZT_SQL = "update sys_yxjk_zdysql t set t.zt = ? where t.id = ? and t.yxx = '1' ";
	/**
	 * 任务批次号：格式RWPC-uuid
	 */
	public static String rwpch;
	/**
	 * 所有的监控任务缓存
	 */
	public static Map<String,JSONObject> jkrwMap;
	/**
	 * 监控数据库操作对象
	 */
	public static Db jkdb = null;
	public static String queryJkrwByIdSql = "";

	@Override
	protected boolean run() throws Exception {
		init();
		return true;
	}

	private void init(){
		jeku.logBasic("-----------------------------------------此次作业运行初始化加载开始---------------------------------------");
		jkdb = Db.use(configInfo.getString(JKRW_DBCODE));
		jeku.logBasic("------------缓存监控任务操作数据源" + configInfo.getString(JKRW_DBCODE));

		rwpch = DateUtil.getGabDate();
		jeku.logBasic("------------本次作业任务批次号：" + rwpch);

		jkrwMap = jkdb.findMap("id", configInfo.getString(QUERY_JKRW_SQL));
		jeku.logBasic("------------监控任务数为：" + jkrwMap.size());

		queryJkrwByIdSql = configInfo.getString(QUERY_JKRW_BYID_SQL);
		jeku.logBasic("------------根据id查询监控任务sql：" + queryJkrwByIdSql);
		jeku.logBasic("-----------------------------------------此次作业运行初始化加载结束---------------------------------------");
	}

	@Override
	public String getDefaultConfigInfo() throws Exception {
		JSONObject params = new JSONObject();
		params.put(JKRW_DBCODE, "yxjk");
		params.put(QUERY_JKRW_SQL, "select ID,CJSJ,GXSJ,YXX,to_char(PX) PX,KZXX,CJRXM,CJRDM,CJRDWMC,CJRDWDM,RWLX,JTRW,LXRXM,LXRDM,LXDWDM,YLRW,RWZT,(select case zd.mc when '0' then '3' when '1' then t.rwdj end as rwdj from sys_sjgl_tyzd zd where zd.zdlb='SYS_MYSERVICE_APPCONFIG' and zd.dm = 'yxjk.sfyj') as RWDJ,CLFK,JCSJ,XXMB,YCYY,RWMC,RWLB,RWDM,RWDS,RWPCH,YCLX from sys_yxjk_jkrw t order by px ");
		params.put(QUERY_JKRW_BYID_SQL, "select * from sys_yxjk_jkrw t where t.id = ? ");
		return JSON.toJSONString(params, JSONWriter.Feature.PrettyFormat);
    }

	/**
	 * 根据id查询监控任务，可在后面流程中调用
	 * @param id
	 * @return
	 */
	public static JSONObject queryJkrwById(String id){
		return jkdb.findFirst(queryJkrwByIdSql,id);
	}

	/**
	 * 更新应用状态
	 * @param id 主键
	 * @param zt 状态
	 * @return
	 */
	public static int updateAppById(String id,String zt){
		return jkdb.update(UPDATE_APP_ZT_SQL, zt, id);
	}

	/**
	 * 更新数据载体监控状态
	 * @param id 主键
	 * @param zt 状态
	 * @return
	 */
	public static int updateSjztById(String id,String zt){
		return jkdb.update(UPDATE_SJZT_ZT_SQL, zt, id);
	}

	/**
	 * 更新服务器监控状态
	 * @param id 主键
	 * @param zt 状态
	 * @return
	 */
	public static int updateFwqById(String id,String zt){
		return jkdb.update(UPDATE_FWQ_ZT_SQL, zt, id);
	}

	/**
	 * 更新自定义sql监控状态
	 * @param id 主键
	 * @param zt 状态
	 * @return
	 */
	public static int updateZdySqlById(String id,String zt){
		return jkdb.update(UPDATE_ZDYSQL_ZT_SQL, zt, id);
	}
}

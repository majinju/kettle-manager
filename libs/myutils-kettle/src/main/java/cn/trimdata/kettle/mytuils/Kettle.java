package cn.trimdata.kettle.mytuils;

import cn.trimdata.domain.SysSjglSjzt;
import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.BasicObject;
import cn.trimdata.iframe.CacheFactory;
import cn.trimdata.iframe.Conf;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.sjzt.BasicSjzt;
import com.alibaba.fastjson2.JSON;
import com.alibaba.fastjson2.JSONObject;
import lombok.Getter;
import org.pentaho.di.core.KettleClientEnvironment;
import org.pentaho.di.core.KettleEnvironment;
import org.pentaho.di.core.database.DatabaseMeta;
import org.pentaho.di.core.exception.KettleException;
import org.pentaho.di.core.gui.Point;
import org.pentaho.di.core.gui.SwingGC;
import org.pentaho.di.core.parameters.NamedParams;
import org.pentaho.di.core.variables.VariableSpace;
import org.pentaho.di.job.Job;
import org.pentaho.di.job.JobHopMeta;
import org.pentaho.di.job.JobMeta;
import org.pentaho.di.job.JobPainter;
import org.pentaho.di.job.entries.job.JobEntryJob;
import org.pentaho.di.job.entries.special.JobEntrySpecial;
import org.pentaho.di.job.entries.trans.JobEntryTrans;
import org.pentaho.di.job.entry.JobEntryBase;
import org.pentaho.di.job.entry.JobEntryCopy;
import org.pentaho.di.job.entry.JobEntryInterface;
import org.pentaho.di.repository.*;
import org.pentaho.di.repository.filerep.KettleFileRepository;
import org.pentaho.di.repository.filerep.KettleFileRepositoryMeta;
import org.pentaho.di.repository.kdr.KettleDatabaseRepository;
import org.pentaho.di.repository.kdr.KettleDatabaseRepositoryMeta;
import org.pentaho.di.trans.TransHopMeta;
import org.pentaho.di.trans.TransMeta;
import org.pentaho.di.trans.TransPainter;
import org.pentaho.di.trans.TransPreviewFactory;
import org.pentaho.di.trans.step.StepInterface;
import org.pentaho.di.trans.step.StepMeta;
import org.pentaho.di.trans.step.StepMetaInterface;
import org.pentaho.di.trans.steps.jobexecutor.JobExecutorMeta;
import org.pentaho.di.trans.steps.transexecutor.TransExecutorMeta;

import java.awt.image.BufferedImage;
import java.lang.Thread.State;
import java.util.*;
import java.util.Map.Entry;

/**
 * Function: kettle定制化开发工具集. <br/>
 * date: 2015年4月29日 <br/>
 *
 * @author jingma
 * @version 0.0.1
 * @since JDK 1.6
 */
@Getter
public class Kettle extends BasicObject {
    /**
     * 资源库Map
     */
    private static final Map<String, Kettle> kettleMap = new HashMap<>();
    /**
     * kettle模板缓存
     */
    private static final Map<String, Object> tpMap = CacheFactory.use("kettleTP", CacheFactory.TYPE_MEMORY);
    private static final Map<String, String> dbTypeMap = new HashMap<>();
    /**
     * 资源库
     */
    private final Repository repository;

    static {
        dbTypeMap.put("oracle", "Oracle");
        dbTypeMap.put("mysql", "Mysql");
    }

    public Kettle(SysSjglSjzt sjzt) {
        try {
            //初始化kettle环境
            if (!KettleEnvironment.isInitialized()) {
                KettleEnvironment.init();
                KettleClientEnvironment.getInstance().setClient(KettleClientEnvironment.ClientType.SPOON);
            }
            //数据对象的kettle配置
            JSONObject kettleConfig = sjzt.getKzxxObj().getJSONObject("kettleConfig");
            if(isBlank(kettleConfig)){
                throw new MyException("资源库的数据载体没有配置kettle资源库的账号密码："+sjzt.getDm());
            }
            repository = createDBRepByJndi(sjzt.getDm(), dbTypeMap.get(sjzt.getLx()), sjzt.getDm(),
                    kettleConfig.getString("kuser"), kettleConfig.getString("kpass"));
            kettleMap.put(sjzt.getDm(), this);
        } catch (Exception e) {
            throw new MyException("初始化资源库失败：" + sjzt, e);
        }
    }

    public static DatabaseMeta createDatabaseMetaByJndi(String dm){
        SysSjglSjzt sjzt = BasicSjzt.getSjzt(dm);
        return createDatabaseMeta(dm, dbTypeMap.get(sjzt.getLx()),
                DatabaseMeta.dbAccessTypeCode[DatabaseMeta.TYPE_ACCESS_JNDI],null,
                dm, null, null, null, null,null);
    }

    /**
     * 创建JNDI数据库资源库 <br/>
     *
     * @param name 数据库连接名称
     * @param type 数据库类型
     * @param db   jndi名称
     * @author jingma
     */
    private static Repository createDBRepByJndi(String name, String type,
                                                String db, String kuser, String kpass) throws KettleException {
        return createDBRep(name, type, DatabaseMeta.dbAccessTypeCode[DatabaseMeta.TYPE_ACCESS_JNDI],
                null, db, null, null, null, null, kuser, kpass);
    }

    /**
     * createDBRep:创建数据库资源库. <br/>
     *
     * @param name   数据库连接名称
     * @param type   数据库类型
     * @param access 访问类型
     * @param host   ip地址
     * @param db     数据库名称
     * @param port   端口
     * @param user   数据库用户名
     * @param pass   数据库密码
     * @param params 参数对象
     * @return 初始化的资源库
     * @author jingma
     * @since JDK 1.6
     */
    private static Repository createDBRep(String name, String type, String access, String host,
                                          String db, String port, String user, String pass, JSONObject params,
                                          String kuser, String kpass) throws KettleException {
        return createDBRep(name, type, access, host,
                db, port, user, pass, name, name, name + "数据库资源库", params, kuser, kpass);
    }

    /**
     * createDBRep:创建数据库资源库. <br/>
     *
     * @param name        数据库连接名称
     * @param type        数据库类型
     * @param access      访问类型
     * @param host        ip地址
     * @param db          数据库名称
     * @param port        端口
     * @param user        数据库用户名
     * @param pass        数据库密码
     * @param id          资源库id
     * @param repName     资源库名称
     * @param description 资源库描述
     * @param params      参数对象
     * @return 已经初始化的资源库
     * @author jingma
     * @since JDK 1.6
     */
    private static Repository createDBRep(String name, String type, String access, String host,
                                          String db, String port, String user, String pass, String id, String repName,
                                          String description, JSONObject params, String kuser, String kpass) throws KettleException {
        DatabaseMeta dataMeta = createDatabaseMeta(name, type, access, host,
                db, port, user, pass, params, null);
        //资源库元对象
        KettleDatabaseRepositoryMeta kettleDatabaseMeta =
                new KettleDatabaseRepositoryMeta(id, repName, description, dataMeta);
        return createRep(kettleDatabaseMeta, id, kuser, kpass);
    }

    /**
     * createFileRep:创建文件资源库. <br/>
     *
     * @param id            资源库id
     * @param repName       资源库名称
     * @param description   资源库描述
     * @param baseDirectory 资源库目录
     * @return 已经初始化的资源库
     * @author jingma
     * @since JDK 1.6
     */
    private static Repository createFileRep(String id, String repName,
                                            String description, String baseDirectory, String kuser, String kpass) throws KettleException {
        KettleFileRepositoryMeta fileRepMeta = new KettleFileRepositoryMeta(id, repName, description, baseDirectory);
        return createRep(fileRepMeta, id, kuser, kpass);
    }

    /**
     * 创建资源库 <br/>
     *
     * @param baseRepositoryMeta 资源库元数据
     * @param id                 id
     * @author jingma
     */
    private static Repository createRep(BaseRepositoryMeta baseRepositoryMeta, String id,
                                        String kuser, String kpass) throws KettleException {
        if (kettleMap.containsKey(id)) {
            kettleMap.get(id).close();
        }
        Repository repository;
        if (baseRepositoryMeta instanceof KettleDatabaseRepositoryMeta) {
            //创建资源库对象
            repository = new KettleDatabaseRepository();
            //给资源库赋值
            repository.init((KettleDatabaseRepositoryMeta) baseRepositoryMeta);
        } else {
            //创建资源库对象
            repository = new KettleFileRepository();
            //给资源库赋值
            repository.init((KettleFileRepositoryMeta) baseRepositoryMeta);
        }
        repository.connect(kuser, kpass);
        slog.info(repository.getName() + "资源库连接成功");
        return repository;
    }

    /**
     * 获取指定资源库 <br/>
     *
     * @param repId 资源id
     * @return 资源库
     * @author jingma
     */
    public static Kettle use(String repId) {
        Kettle rep = kettleMap.get(repId);
        if (rep == null) {
            return new Kettle(BasicSjzt.getSjzt(repId));
        }
        return rep;
    }

    private void close() {
        repository.disconnect();
        kettleMap.remove(repository.getName());
    }

    /**
     * 创建数据连接元数据对象 <br/>
     *
     * @param name            数据库连接名称
     * @param type            数据库类型
     * @param access          访问类型
     * @param host            ip地址
     * @param db              数据库名称
     * @param port            端口
     * @param user            数据库用户名
     * @param pass            数据库密码
     * @param params          参数对象
     * @param validationQuery 验证sql
     * @author jingma
     */
    public static DatabaseMeta createDatabaseMeta(String name, String type,
                                                   String access, String host, String db, String port, String user,
                                                   String pass, JSONObject params, String validationQuery) {
        //创建资源库数据库对象，类似我们在spoon里面创建资源库
        DatabaseMeta dm = new DatabaseMeta(name, type, access, host, db, port, user, pass);
        if (params != null) {
            for (Entry<String, Object> ent : params.entrySet()) {
                dm.addExtraOption(type, ent.getKey(), ent.getValue() + "");
            }
        }
        //设置强制小写，不然mysql好像有问题
        dm.setForcingIdentifiersToLowerCase(true);

        //设置连接池
        if (StringUtil.isNotBlank(validationQuery)) {
            dm.setUsingConnectionPool(true);
            dm.setInitialPoolSize(2);
            dm.setMaximumPoolSize(5);
            Properties poolp = new Properties();
//                poolp.put("testOnBorrow", "true");
//                poolp.put("testOnReturn", "true");
            poolp.put("testWhileIdle", "true");
            poolp.put("timeBetweenEvictionRunsMillis", 5 * 60 * 1000);
            poolp.put("validationQuery", validationQuery);
            poolp.put("maxActive", 20);
            poolp.put("characterEncoding", "utf-8");
            dm.setConnectionPoolingProperties(poolp);
        }
        return dm;
    }

    /**
     * loadJob:通过id加载job. <br/>
     *
     * @param jobId 数字型job的id，数据库资源库时用此方法
     * @return job元数据
     * @author jingma
     * @since JDK 1.6
     */
    public JobMeta loadJob(long jobId) throws KettleException {
        return repository.loadJob(new LongObjectId(jobId), null);
    }

    /**
     * loadJob:通过id加载job. <br/>
     *
     * @param jobId 字符串job的id，文件资源库时用此方法
     * @return job元数据
     * @author jingma
     * @since JDK 1.6
     */
    public JobMeta loadJob(String jobId) throws KettleException {
        return repository.loadJob(new StringObjectId(jobId), null);
    }

    /**
     * loadTrans:加载作业. <br/>
     *
     * @param jobname   作业名称
     * @param directory 作业路径
     * @return 作业元数据
     * @author jingma
     * @since JDK 1.6
     */
    public JobMeta loadJob(String jobname, String directory) throws KettleException {
        return loadJob(jobname, directory, repository);
    }

    /**
     * loadTrans:加载作业. <br/>
     *
     * @param jobname    作业名称
     * @param directory  作业路径
     * @param repository 资源库
     * @return 作业元数据
     * @author jingma
     * @since JDK 1.6
     */
    public static JobMeta loadJob(String jobname, String directory, Repository repository) throws KettleException {
        RepositoryDirectoryInterface dir = repository.findDirectory(directory);
        return repository.loadJob(jobname, dir, null, null);
    }

    /**
     * loadTrans:加载作业. <br/>
     *
     * @param jobname   作业名称
     * @param directory 作业路径
     * @return 作业元数据
     * @author jingma
     * @since JDK 1.6
     */
    public JobMeta loadJob(String jobname, long directory) throws KettleException {
        return loadJob(jobname, directory, repository);
    }

    /**
     * loadTrans:加载作业. <br/>
     *
     * @param jobname    作业名称
     * @param directory  作业路径
     * @param repository 资源库
     * @return 作业元数据
     * @author jingma
     * @since JDK 1.6
     */
    public static JobMeta loadJob(String jobname, long directory, Repository repository) throws KettleException {
        RepositoryDirectoryInterface dir = repository.
                findDirectory(new LongObjectId(directory));
        return repository.loadJob(jobname, dir, null, null);
    }

    /**
     * 删除作业，不级联删除 <br/>
     *
     * @param id_job 作业id
     * @author jingma
     */
    public void delJob(long id_job) throws KettleException {
        delJob(id_job, repository);
    }

    /**
     * 删除作业，不级联删除 <br/>
     *
     * @param id_job     作业id
     * @param repository 资源库
     * @author jingma
     */
    public static void delJob(long id_job, Repository repository) throws KettleException {
        repository.deleteJob(new LongObjectId(id_job));
    }

    /**
     * 删除转换，不级联删除 <br/>
     *
     * @param id 作业id
     * @author jingma
     */
    public void delTrans(long id) throws KettleException {
        delTrans(id, repository);
    }

    /**
     * 删除转换，不级联删除 <br/>
     *
     * @param id         作业id
     * @param repository 资源库
     * @author jingma
     */
    public static void delTrans(long id, Repository repository) throws KettleException {
        repository.deleteTransformation(new LongObjectId(id));
    }

    /**
     * 加载转换 <br/>
     *
     * @param id 转换id
     * @author jingma
     */
    public TransMeta loadTrans(long id) throws KettleException {
        return repository.loadTransformation(new LongObjectId(id), null);
    }

    /**
     * loadTrans:加载转换. <br/>
     *
     * @param transname 转换名称
     * @param directory 转换路径
     * @return 转换元数据
     * @author jingma
     * @since JDK 1.6
     */
    public TransMeta loadTrans(String transname, String directory) throws KettleException {
        return loadTrans(transname, directory, repository);
    }

    /**
     * loadTrans:加载转换. <br/>
     *
     * @param transname  转换名称
     * @param directory  转换路径
     * @param repository 资源库
     * @return 转换元数据
     * @author jingma
     * @since JDK 1.6
     */
    public static TransMeta loadTrans(String transname, String directory, Repository repository) throws KettleException {
        RepositoryDirectoryInterface dir = repository.findDirectory(directory);
        return repository.loadTransformation(transname, dir, null, true, null);
    }

    /**
     * loadTrans:根据job元数据获取指定转换元数据. <br/>
     *
     * @param jobMeta   job元数据
     * @param teansName 转换名称
     * @return 转换元数据
     * @author jingma
     * @since JDK 1.6
     */
    public TransMeta loadTrans(JobMeta jobMeta, String teansName) throws KettleException {
        JobEntryTrans trans = (JobEntryTrans) (jobMeta.findJobEntry(teansName).getEntry());
        return loadTrans(trans.getTransname(), trans.getDirectory());
    }

    /**
     * 加载作业中的作业实体 <br/>
     *
     * @param jobMeta      父作业
     * @param jobEntryName 作业名称
     * @param jobEntryMeta 用于承载将要加载的作业
     * @author jingma
     */
    public <T extends JobEntryBase> T loadJobEntry(JobMeta jobMeta, String jobEntryName,
                                                   T jobEntryMeta) throws KettleException {
        return loadJobEntry(jobMeta.findJobEntry(jobEntryName).getEntry().getObjectId(), jobEntryMeta);
    }

    /**
     * 加载作业中的作业实体 <br/>
     *
     * @param entryId      job实体id
     * @param jobEntryMeta 用于承载将要加载的作业
     * @author jingma
     */
    public <T extends JobEntryBase> T loadJobEntry(ObjectId entryId,
                                                   T jobEntryMeta) throws KettleException {
        jobEntryMeta.loadRep(repository, null,
                entryId, null, null);
        jobEntryMeta.setObjectId(entryId);
        return jobEntryMeta;
    }

    /**
     * 查找JOB的开始控件 <br/>
     *
     * @param jobMeta JOB元数据
     * @return 开始控件
     * @author jingma
     */
    public static JobEntrySpecial findStart(JobMeta jobMeta) {
        for (int i = 0; i < jobMeta.nrJobEntries(); i++) {
            JobEntryCopy jec = jobMeta.getJobEntry(i);
            JobEntryInterface je = jec.getEntry();
            if (je.getPluginId().equals("SPECIAL")) {
                return (JobEntrySpecial) je;
            }
        }
        return null;
    }

    /**
     * 保存资源库对象 <br/>
     *
     * @param repositoryElement 资源库对象
     * @author jingma
     */
    public void saveRepositoryElement(RepositoryElementInterface repositoryElement) throws KettleException {
        saveRepositoryElement(repository, repositoryElement);
    }

    /**
     * 保存资源库对象 <br/>
     *
     * @param repository        要保存到的资源库
     * @param repositoryElement 资源库对象
     * @author jingma
     */
    public static void saveRepositoryElement(Repository repository, RepositoryElementInterface repositoryElement) throws KettleException {
        repository.save(repositoryElement, null, null, true);
    }

    /**
     * saveTrans:保存转换. <br/>
     *
     * @param transMeta 转换元数据
     * @author jingma
     * @since JDK 1.6
     */
    public void saveTrans(TransMeta transMeta) throws KettleException {
        saveRepositoryElement(repository, transMeta);
    }

    /**
     * saveTrans:保存转换. <br/>
     *
     * @param repository 要保存到的资源库
     * @param transMeta  转换元数据
     * @author jingma
     * @since JDK 1.6
     */
    public static void saveTrans(Repository repository, TransMeta transMeta) throws KettleException {
        saveRepositoryElement(repository, transMeta);
    }

    /**
     * saveJob:保存job. <br/>
     *
     * @param jobMeta job元数据
     * @author jingma
     * @since JDK 1.6
     */
    public void saveJob(JobMeta jobMeta) throws KettleException {
        saveRepositoryElement(repository, jobMeta);
    }

    /**
     * saveJob:保存job. <br/>
     *
     * @param repository 要保存到的资源库
     * @param jobMeta    job元数据
     * @author jingma
     * @since JDK 1.6
     */
    public static void saveJob(Repository repository, JobMeta jobMeta) throws KettleException {
        saveRepositoryElement(repository, jobMeta);
    }

    /**
     * isDirectoryExist:判断指定的job目录是否存在. <br/>
     *
     * @author jingma
     * @since JDK 1.6
     */
    public static boolean isDirectoryExist(Repository repository, String directoryName) {
        try {
            RepositoryDirectoryInterface dir = repository.findDirectory(directoryName);
            return dir == null;
        } catch (KettleException e) {
            slog.error("判断job目录是否存在失败！", e);
        }
        return true;
    }

    /**
     * 获取或创建目录 <br/>
     *
     * @param parentDirectory 父级目录
     * @param directoryName   要创建的目录
     * @author jingma
     * @since JDK 1.6
     */
    public RepositoryDirectoryInterface getOrMakeDirectory(String parentDirectory, String directoryName) throws KettleException {
        RepositoryDirectoryInterface parent = repository.findDirectory(parentDirectory);
        if (StringUtil.isBlank(parentDirectory)) {
            parent = new RepositoryDirectory(null, "/");
            parent.setObjectId(new LongObjectId(0));
        }
        if (StringUtil.isNotBlank(directoryName)) {
            RepositoryDirectoryInterface dir = repository.findDirectory(parentDirectory + "/" + directoryName);
            if (dir == null) {
                dir = repository.createRepositoryDirectory(parent, directoryName);
            }
            return dir;
        } else {
            return parent;
        }
    }

    /**
     * 创建多级目录 <br/>
     */
    public RepositoryDirectoryInterface makeDirs(String directoryName) throws KettleException {
        if (StringUtil.isNotBlank(directoryName)) {
            String parentDirectory = "";
            String[] dirArr = directoryName.replace("\\", "/").split("/");
            for (String dirStr : dirArr) {
                try {
                    if (StringUtil.isNotBlank(dirStr)) {
                        RepositoryDirectoryInterface p = getOrMakeDirectory(parentDirectory, dirStr);
                        parentDirectory = p.getPath();
                    }
                } catch (Exception e) {
                    slog.error("创建目录失败：" + directoryName + "," + parentDirectory + "," + dirStr, e);
                }
            }
            return getOrMakeDirectory(parentDirectory, null);
        } else {
            throw new MyException("创建的目录为空");
        }
    }

    /**
     * 获取指定的job目录. <br/>
     *
     * @author jingma
     * @since JDK 1.6
     */
    public String getDirectory(long dirId) throws KettleException {
        return getDirectory(new LongObjectId(dirId));
    }

    /**
     * 获取指定的job目录. <br/>
     *
     * @author jingma
     * @since JDK 1.6
     */
    public String getDirectory(ObjectId dirId) throws KettleException {
        RepositoryDirectoryInterface dir = repository.findDirectory(dirId);
        if (dir == null) {
            return null;
        } else {
            return dir.getPath();
        }
    }

    /**
     * 将步骤smi设置到转换trans中<br/>
     *
     * @param teans    转换元数据
     * @param stepName 步骤名称
     * @param smi      步骤
     * @author jingma
     */
    public static void setStepToTrans(TransMeta teans, String stepName, StepMetaInterface smi) {
        StepMeta step = teans.findStep(stepName);
        step.setStepMetaInterface(smi);
    }

    /**
     * 将步骤smi设置到转换trans中并保存到资源库 <br/>
     *
     * @param teans    转换元数据
     * @param stepName 步骤名称
     * @param smi      步骤
     * @author jingma
     */
    public void setStepToTransAndSave(TransMeta teans, String stepName, StepMetaInterface smi) throws KettleException {
        setStepToTrans(teans, stepName, smi);
        saveTrans(teans);
    }

    /**
     * 步骤数据预览 <br/>
     *
     * @param teans       转换
     * @param testStep    步骤名称
     * @param smi         步骤实体
     * @param previewSize 预览的条数
     * @return 预览结果
     * @author jingma
     */
    public static List<List<Object>> stepPreview(TransMeta teans,
                                                 String testStep, StepMetaInterface smi, int previewSize) {
        TransMeta previewMeta = TransPreviewFactory.generatePreviewTransformation(
                teans,
                smi,
                testStep);
        TransPreviewUtil tpu = new TransPreviewUtil(
                previewMeta,
                new String[]{testStep},
                new int[]{previewSize});
        tpu.doPreview();
        return TransPreviewUtil.getData(tpu.getPreviewRowsMeta(testStep), tpu.getPreviewRows(testStep));
    }

    /**
     * 停止作业，包含子作业和转换 <br/>
     *
     * @author jingma
     */
    public static void jobStopAll(Job job) {
        job.stopAll();
        JobMeta jobMeta = job.getJobMeta();
        for (JobEntryCopy jec : jobMeta.getJobCopies()) {
            if (jec.isTransformation()) {
                JobEntryTrans jet = (JobEntryTrans) jec.getEntry();
                if (jet.getTrans() != null) {
                    jet.getTrans().stopAll();
                }
            } else if (jec.isJob()) {
                JobEntryJob jej = (JobEntryJob) jec.getEntry();
                if (jej.getJob() != null) {
                    jobStopAll(jej.getJob());
                }
            }
        }
    }

    /**
     * 结束作业，包含子作业和转换 <br/>
     *
     * @author jingma
     */
    public static void jobKillAll(Job job) {
        job.stopAll();
        JobMeta jobMeta = job.getJobMeta();
        for (JobEntryCopy jec : jobMeta.getJobCopies()) {
            if (jec.isTransformation()) {
                JobEntryTrans jet = (JobEntryTrans) jec.getEntry();
                if (jet.getTrans() != null) {
                    jet.getTrans().killAll();
                }
            } else if (jec.isJob()) {
                JobEntryJob jej = (JobEntryJob) jec.getEntry();
                if (jej.getJob() != null) {
                    jobKillAll(jej.getJob());
                }
            }
        }
        //采用线程中断结束卡住的线程
        if (job.getState().equals(State.BLOCKED) || job.getState().equals(State.TIMED_WAITING)) {
            try {
                job.stopAll();
            } catch (Throwable e) {
                slog.debug("直接结束线程异常：" + job.getName(), e);
            }
        } else {
            job.interrupt();
        }
    }

    /**
     * 将指定job复制到KettleUtils中的资源库 <br/>
     *
     * @param jobName        job名称
     * @param jobPath        job路径
     * @param fromRepository 来源资源库
     * @param toRepository   目标资源库
     * @author jingma
     */
    public static void jobCopy(String jobName, String jobPath, Repository fromRepository,
                               Repository toRepository) throws KettleException {
        JobMeta jobMeta = Kettle.loadJob(jobName, jobPath, fromRepository);
        for (JobEntryCopy jec : jobMeta.getJobCopies()) {
            if (jec.isTransformation()) {
                JobEntryTrans jet = (JobEntryTrans) jec.getEntry();
                transCopy(jet.getObjectName(), jet.getDirectory(), fromRepository, toRepository);
            } else if (jec.isJob()) {
                JobEntryJob jej = (JobEntryJob) jec.getEntry();
                jobCopy(jej.getObjectName(), jej.getDirectory(), fromRepository, toRepository);
            }
        }
        jobMeta.setRepository(toRepository);
        jobMeta.setMetaStore(toRepository.getMetaStore());
        if (isDirectoryExist(toRepository, jobPath)) {
            //所在目录不存在则创建
            toRepository.createRepositoryDirectory(toRepository.findDirectory("/"), jobPath);
        }
        Kettle.saveJob(toRepository, jobMeta);
    }

    /**
     * 将指定转换复制到KettleUtils中的资源库 <br/>
     *
     * @param transName      转换名称
     * @param transPath      转换路径
     * @param fromRepository 来源资源库
     * @param toRepository   目标资源库
     * @author jingma
     */
    public static void transCopy(String transName, String transPath, Repository fromRepository,
                                 Repository toRepository) throws KettleException {
        TransMeta tm = Kettle.loadTrans(transName, transPath, fromRepository);
        for (StepMeta sm : tm.getSteps()) {
            if (sm.isJobExecutor()) {
                JobExecutorMeta jem = (JobExecutorMeta) sm.getStepMetaInterface();
                jobCopy(jem.getJobName(), jem.getDirectoryPath(), fromRepository, toRepository);
            } else if (sm.getStepMetaInterface() instanceof TransExecutorMeta) {
                TransExecutorMeta te = (TransExecutorMeta) sm.getStepMetaInterface();
                transCopy(te.getTransName(), te.getDirectoryPath(), fromRepository, toRepository);
            }
        }
        if (isDirectoryExist(toRepository, transPath)) {
            //所在目录不存在则创建
            toRepository.createRepositoryDirectory(toRepository.findDirectory("/"), transPath);
        }
        tm.setRepository(toRepository);
        tm.setMetaStore(toRepository.getMetaStore());
        Kettle.saveTrans(toRepository, tm);
    }

    /**
     * 获取作业id <br/>
     * 获取当前作业所在目录是否有相同的作业
     *
     * @param jm 当前作业
     * @return 存在则返回id，不存在则返回null
     * @author jingma
     */
    public ObjectId getJobId(JobMeta jm) {
        return getJobId(jm.getName(), jm.getRepositoryDirectory());
    }

    /**
     * 作业转换id <br/>
     *
     * @param name                作业名称
     * @param repositoryDirectory 作业目录
     * @return 存在则返回id，不存在则返回null
     * @author jingma
     */
    public ObjectId getJobId(String name,
                             RepositoryDirectoryInterface repositoryDirectory) {
        try {
            return repository.getJobId(name, repositoryDirectory);
        } catch (KettleException e) {
            slog.debug("获取作业id失败", e);
        }
        return null;
    }

    /**
     * 获取转换id <br/>
     * 获取当前转换所在目录是否有相同的转换
     *
     * @param tm 当前转换
     * @return 存在则返回id，不存在则返回null
     * @author jingma
     */
    public ObjectId getTransformationID(TransMeta tm) {
        return getTransformationID(tm.getName(), tm.getRepositoryDirectory());
    }

    /**
     * 获取转换id <br/>
     *
     * @param name                转换名称
     * @param repositoryDirectory 转换目录
     * @return 存在则返回id，不存在则返回null
     * @author jingma
     */
    public ObjectId getTransformationID(String name,
                                        RepositoryDirectoryInterface repositoryDirectory) {
        try {
            return repository.getTransformationID(name, repositoryDirectory);
        } catch (KettleException e) {
            slog.debug("获取转换id失败", e);
        }
        return null;
    }

    /**
     * 修复转换连接线 <br/>
     *
     * @param tm 转换元数据
     * @author jingma
     */
    public static void repairTransHop(TransMeta tm) {
        for (int i = 0; i < tm.nrTransHops(); i++) {
            TransHopMeta hop = tm.getTransHop(i);
            hop.setFromStep(tm.findStep(hop.getFromStep().getName()));
            hop.setToStep(tm.findStep(hop.getToStep().getName()));
        }
    }

    /**
     * 将来源对象的参数拷贝到目标对象，并根据要求修改 <br/>
     *
     * @param target 要设置的目标对象
     * @param source 来源对象
     * @param params 要修改的参数
     * @author jingma
     */
    public static void setParams(NamedParams target,
                                 NamedParams source, Map<String, String> params) {
        //修改参数
        target.eraseParameters();
        try {
            for (String key : source.listParameters()) {
                String defaultVal = source.getParameterDefault(key);
                if (params.containsKey(key)) {
                    defaultVal = params.get(key);
                }
                target.addParameterDefinition(key, defaultVal,
                        source.getParameterDescription(key));
            }
        } catch (Exception e) {
            slog.error("保存参数失败", e);
        }
    }

    public static void setParams(NamedParams target, JSONObject params) {
        try {
            for (String key : params.keySet()) {
                JSONObject p = params.getJSONObject(key);
                target.addParameterDefinition(key, p.getString("默认值"),
                        p.getString("参数名称"));
            }
        } catch (Exception e) {
            slog.error("保存参数失败", e);
        }
    }

    /**
     * 修复JOB的连接线，克隆的job连接线不能显示 <br/>
     *
     * @param jm job元数据
     * @author jingma
     */
    public static void repairHop(JobMeta jm) {
        for (JobHopMeta hop : jm.getJobhops()) {
            hop.setFromEntry(jm.findJobEntry(hop.getFromEntry().getName()));
            hop.setToEntry(jm.findJobEntry(hop.getToEntry().getName()));
        }
    }

    /**
     * 获取参数 <br/>
     *
     * @return 值
     * @author jingma
     */
    public static String getProp(VariableSpace vs, String key) {
        String value = vs.environmentSubstitute("${" + key + "}");
        if (value.startsWith("${")) {
            return "";
        } else {
            return value;
        }
    }

    /**
     * 获取参数并解析为JSON对象 <br/>
     *
     * @return 值
     * @author jingma
     */
    public static JSONObject getPropJSONObject(VariableSpace vs, String key) {
        String value = getProp(vs, key);
        if (StringUtil.isNotBlank(value)) {
            return JSON.parseObject(value);
        } else {
            return null;
        }
    }

    /**
     * 获取根job <br/>
     *
     * @author jingma
     */
    public static Job getRootJob(Job rootjob) {
        while (rootjob != null && rootjob.getParentJob() != null) {
            rootjob = rootjob.getParentJob();
        }
        return rootjob;
    }

    /**
     * 获取根job <br/>
     *
     * @author jingma
     */
    public static Job getRootJob(JobEntryBase jee) {
        Job rootjob = jee.getParentJob();
        return getRootJob(rootjob);
    }

    /**
     * 获取根job <br/>
     *
     * @author jingma
     */
    public static Job getRootJob(StepInterface si) {
        Job rootjob = si.getTrans().getParentJob();
        return getRootJob(rootjob);
    }

    /**
     * 获取根job的id <br/>
     *
     * @author jingma
     */
    public static String getRootJobId(JobEntryBase jee) {
        return getRootJob(jee).getObjectId().getId();
    }

    /**
     * 获取根job的id <br/>
     *
     * @author jingma
     */
    public static String getRootJobId(StepInterface si) {
        Job rootjob = getRootJob(si);
        if (rootjob != null) {
            return rootjob.getObjectId().getId();
        } else {
            return null;
        }
    }

    /**
     * 获取根job的名称 <br/>
     *
     * @author jingma
     */
    public static String getRootJobName(StepInterface si) {
        Job rootjob = getRootJob(si);
        if (rootjob != null) {
            return rootjob.getObjectName();
        } else {
            return null;
        }
    }

    /**
     * 绘制作业图/转换图时的候选字体：容器基础镜像通常只有 DejaVu（无中文字形），
     * 不指定中文字体时标签里的中文会渲染成方块。
     */
    private static final String[] IMAGE_FONT_CANDIDATES = {
            "WenQuanYi Zen Hei", "Noto Sans CJK SC", "Noto Sans SC", "Source Han Sans SC",
            "Microsoft YaHei", "SimHei", "SimSun", "Arial"};

    /**
     * 实际使用的绘图字体，首次调用时按“配置优先 + 系统已装优先”解析后缓存
     */
    private static volatile String imageFontName;

    /**
     * 获取绘图字体名：优先 benma666.km.image-font-name 配置，其次按候选列表取系统已安装的字体
     *
     * @return 字体名
     */
    public static String getImageFontName() {
        if (imageFontName == null) {
            synchronized (Kettle.class) {
                if (imageFontName == null) {
                    String name = "Arial";
                    //配置中心可能尚未初始化（如 kettle 独立运行时），此时按系统已装字体选择
                    String config = "";
                    try {
                        config = Conf.getVal("benma666.km.image-font-name", "");
                    } catch (Throwable t) {
                        slog.debug("未取到绘图字体配置，按系统字体选择", t);
                    }
                    if (StringUtil.isNotBlank(config) && isFontAvailable(config.trim())) {
                        name = config.trim();
                    } else {
                        for (String candidate : IMAGE_FONT_CANDIDATES) {
                            if (isFontAvailable(candidate)) {
                                name = candidate;
                                break;
                            }
                        }
                    }
                    imageFontName = name;
                    slog.info("作业图/转换图绘图字体：" + name);
                }
            }
        }
        return imageFontName;
    }

    /**
     * 判断字体是否已安装（未安装时 AWT 会回退到 Dialog，family 与请求名不一致）
     *
     * @param fontName 字体名
     * @return true 表示已安装
     */
    private static boolean isFontAvailable(String fontName) {
        try {
            return fontName.equalsIgnoreCase(new java.awt.Font(fontName, java.awt.Font.PLAIN, 10).getFamily());
        } catch (Throwable t) {
            return false;
        }
    }

    /**
     * 服务端中文字形自检：在服务端 JVM 内用当前绘图字体渲染“中”和“口”并比对字形。
     *
     * <p>字体缺中文时 AWT 回退到无中文字形的字体，两个字都会画成同一个 tofu 方块（哈希相同）；
     * 字体正常时两者字形不同（哈希不同）。检测发生在服务端容器内、使用真实绘图字体，
     * 结果随作业图接口返回供部署测试断言，避免本地 AWT 检测的环境不一致假阳性。</p>
     *
     * @return 含 fontName / chineseOk / zhHash / kouHash 的检查结果
     */
    public static JSONObject checkChineseGlyph() {
        JSONObject r = new JSONObject();
        String fontName = getImageFontName();
        r.put("fontName", fontName);
        try {
            java.awt.Font font = new java.awt.Font(fontName, java.awt.Font.PLAIN, 48);
            int zh = glyphHash(glyphImage("中", font));
            int kou = glyphHash(glyphImage("口", font));
            boolean ok = zh != kou;
            r.put("zhHash", zh);
            r.put("kouHash", kou);
            r.put("chineseOk", ok);
            slog.info("服务端中文字形自检：字体={} 中={} 口={} 正常={}", fontName, zh, kou, ok);
        } catch (Throwable t) {
            r.put("chineseOk", false);
            r.put("error", String.valueOf(t.getMessage()));
            slog.error("服务端中文字形自检失败", t);
        }
        return r;
    }

    private static BufferedImage glyphImage(String text, java.awt.Font font) {
        BufferedImage img = new BufferedImage(96, 96, BufferedImage.TYPE_INT_RGB);
        java.awt.Graphics2D g = img.createGraphics();
        g.setColor(java.awt.Color.WHITE);
        g.fillRect(0, 0, img.getWidth(), img.getHeight());
        g.setColor(java.awt.Color.BLACK);
        g.setRenderingHint(java.awt.RenderingHints.KEY_ANTIALIASING,
                java.awt.RenderingHints.VALUE_ANTIALIAS_ON);
        g.setFont(font);
        g.drawString(text, 8, 64);
        g.dispose();
        return img;
    }

    private static int glyphHash(BufferedImage img) {
        int hash = 0;
        for (int y = 0; y < img.getHeight(); y++) {
            for (int x = 0; x < img.getWidth(); x++) {
                hash = 31 * hash + img.getRGB(x, y);
            }
        }
        return hash;
    }

    /**
     * 生成转换图 <br/>
     *
     * @author jingma
     */
    public static BufferedImage generateTransformationImage(TransMeta transMeta) throws Exception {
        float magnification = 1.0f;
        Point maximum = transMeta.getMaximum();
        maximum.multiply(magnification);

        SwingGC gc = new SwingGC(null, maximum, 32, 0, 0);
        TransPainter transPainter =
                new TransPainter(
                        gc, transMeta, maximum, null, null, null, null, null, new ArrayList<>(),
                        new ArrayList<StepMeta>(), 32, 1, 0, 0, true, getImageFontName(), 10);
        transPainter.setMagnification(magnification);
        transPainter.buildTransformationImage();

        return (BufferedImage) gc.getImage();
    }

    /**
     * 生成作业图 <br/>
     *
     * @author jingma
     */
    public static BufferedImage generateJobImage(JobMeta jobMeta) throws Exception {
        float magnification = 1.0f;
        Point maximum = jobMeta.getMaximum();
        maximum.multiply(magnification);

        SwingGC gc = new SwingGC(null, maximum, 32, 0, 0);
        JobPainter jobPainter =
                new JobPainter(
                        gc, jobMeta, maximum, null, null, null, null, null, new ArrayList<>(),
                        new ArrayList<>(), 32, 1, 0, 0, true, getImageFontName(), 10);
        jobPainter.setMagnification(magnification);
        jobPainter.drawJob();
        return (BufferedImage) gc.getImage();
    }

    /**
     * loadTrans:加载作业模板. <br/>
     *
     * @param jobname   作业名称
     * @param directory 作业路径
     * @return 作业元数据
     * @author jingma
     * @since JDK 1.6
     */
    public JobMeta loadJobTP(String jobname, String directory) throws KettleException {
        Object o = tpMap.get(directory + jobname);
        JobMeta tp;
        if (o == null) {
            tp = loadJob(jobname, directory, repository);
            tpMap.put(directory + jobname, tp);
        } else {
            tp = (JobMeta) o;
        }
        tp = (JobMeta) tp.realClone(false);
        repairHop(tp);
        return tp;
    }

    /**
     * loadTrans:加载转换模板. <br/>
     *
     * @param transname 转换名称
     * @param directory 转换路径
     * @return 转换元数据
     * @author jingma
     * @since JDK 1.6
     */
    public TransMeta loadTransTP(String transname, String directory) throws KettleException {
        Object o = tpMap.get(directory + transname);
        TransMeta tp;
        if (o == null) {
            tp = loadTrans(transname, directory, repository);
            tpMap.put(directory + transname, tp);
        } else {
            tp = (TransMeta) o;
        }
        tp = (TransMeta) tp.realClone(false);
        repairTransHop(tp);
        return tp;
    }
}


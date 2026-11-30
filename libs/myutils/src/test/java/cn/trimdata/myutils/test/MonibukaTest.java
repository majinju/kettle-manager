package cn.trimdata.myutils.test;

import cn.trimdata.iframe.Conf;
import cn.trimdata.myutils.HttpUtil;
import lombok.extern.slf4j.Slf4j;

import java.io.UnsupportedEncodingException;
import java.net.URLEncoder;

@Slf4j
public class MonibukaTest {
    //流媒体服务器地址
    public static final String HOST_URL = "http://192.168.5.243:8075";

    //流媒体本地地址
    //播放地址：http://localhost:8080/preview/
    public static final String LOCAL_URL = "http://localhost:8080";

    /***
     * 拉流
     * @param streamPath 流标识
     * @param type 类型 rtsp hls
     * @param target 拉流地址
     * @throws UnsupportedEncodingException
     */
    public static void pull(String streamPath,String type,String target) throws UnsupportedEncodingException {
        String url = LOCAL_URL;
        if("rtsp".equals(type)){
            //正常情况会根据streamPath查找对应的拉流路径
            String encodedUrl = URLEncoder.encode(target, "UTF-8");
            url = url+"/rtsp2/api/pull?target="+encodedUrl+"&streamPath="+streamPath;
        }else if("hls".equals(type)){
            url = url+"/hls/api/pull?streamPath="+streamPath+"&target="+target;
        }else{
            log.error("协议错误");
        }
        String str = HttpUtil.doStrByGet(url,null);
        log.info("是否成功：{}",str);
    }

    /***
     * 关闭流
     * @param streamPath 流标识
     */
    public static void clos(String streamPath){
        String str = HttpUtil.doStrByGet(LOCAL_URL+"/api/closestream?streamPath="+streamPath,null);
        log.info("结果：{}",str);
    }

    /**
     * 录播  返回id 用于停止录播
     * @param streamPath 流标识
     * @param fragment 分片时间 秒
     */
    public static String record(String streamPath,String fragment)  {
        //录播
        String str = HttpUtil.doStrByGet(
                LOCAL_URL+"/record/api/start?type=flv&streamPath="+streamPath+"&fragment="+fragment,null);
        System.out.println("结果id："+str);
        return str;
    }

    /***
     * 停止录播
     * @param id 录播获取的id
     * @return
     */
    public static void stopRecord(String id) {
        //停止录播
        String str = HttpUtil.doStrByGet(LOCAL_URL+"/record/api/stop?id="+id,null);
        System.out.println("结果："+str);
    }

    /**
     * 获取录制的历史视频
     */
    public static void data() {
        String url = LOCAL_URL+"/record/api/list?type=flv";
        String str = HttpUtil.doStrByGet(url,null);
        log.info("结果",str);

    }

    public static void main(String[] args) throws UnsupportedEncodingException {
        Conf.defaultInit();
//        pull("live/hls","hls","https://hls01open.ys7.com/openlive/temp.m3u8?t=DWVCN7jC5A1iuRS0XHVtDfPDDMfGMeUoMeaS4SXNYksEddXk9AojMwL-cqMMqCO8");
//        pull("live/rtsp","rtsp","rtsp://admin:123456@ctbx.trimdata.cn:8052/video1");
        pull("live/xnc","rtsp","rtsp://admin:cqrb1234@192.168.8.17:554/Streaming/Channels/101");
//        clos("live/hls");
//        record("rtsp/102","300s");
//        stopRecord("rtsp/102/flv");
    }


}

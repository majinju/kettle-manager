package cn.trimdata.sjsj.web;

import cn.trimdata.iframe.HdInterface;
import cn.trimdata.iframe.Result;
import cn.trimdata.myutils.StringUtil;

import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 异步结果等待管理 <br/>
 * 用于穿透调用、HTTP回调等跨请求场景：请求方注册等待，结果方交付结果
 *
 * @author jingma
 */
public class WaitResultManager {
    /**
     * 穿透调用结果等待集合，key为结果文件名
     */
    private static final Map<String, CompletableFuture<Result>> CTDY_WAIT = new ConcurrentHashMap<>();
    /**
     * 回调方法等待集合，key为回调请求id
     */
    private static final Map<String, HdcstWait> HDCST_WAIT = new ConcurrentHashMap<>();

    /**
     * 回调等待信息
     */
    public static class HdcstWait {
        /**
         * 回调方法
         */
        private final HdInterface hdff;
        /**
         * 等待回调结果
         */
        private final CompletableFuture<Result> future;

        public HdcstWait(HdInterface hdff, CompletableFuture<Result> future) {
            this.hdff = hdff;
            this.future = future;
        }

        public HdInterface getHdff() {
            return hdff;
        }

        public CompletableFuture<Result> getFuture() {
            return future;
        }
    }

    /**
     * 注册穿透调用结果等待
     * @param key 结果文件名
     * @return 等待结果对象
     */
    public static CompletableFuture<Result> waitCtdy(String key) {
        CompletableFuture<Result> future = new CompletableFuture<>();
        CTDY_WAIT.put(key, future);
        return future;
    }

    /**
     * 移除穿透调用等待
     * @param key 结果文件名
     * @param future 等待结果对象
     */
    public static void removeCtdy(String key, CompletableFuture<Result> future) {
        //带上值移除，避免误删同一key后续注册的等待对象
        CTDY_WAIT.remove(key, future);
    }

    /**
     * 交付穿透调用结果，等待方已超时或不存在时返回false
     * @param key 结果文件名
     * @param result 调用结果
     * @return 是否存在等待者
     */
    public static boolean completeCtdy(String key, Result result) {
        if(StringUtil.isBlank(key)){
            return false;
        }
        CompletableFuture<Result> future = CTDY_WAIT.remove(key);
        return future != null && future.complete(result);
    }

    /**
     * 注册回调等待
     * @param hdqqid 回调请求id
     * @param hdff 回调方法
     * @return 等待回调结果对象
     */
    public static CompletableFuture<Result> waitHdcst(String hdqqid, HdInterface hdff) {
        CompletableFuture<Result> future = new CompletableFuture<>();
        HDCST_WAIT.put(hdqqid, new HdcstWait(hdff, future));
        return future;
    }

    /**
     * 获取回调等待信息
     * @param hdqqid 回调请求id
     * @return 回调等待信息，没有时为空
     */
    public static HdcstWait getHdcst(String hdqqid) {
        return HDCST_WAIT.get(hdqqid);
    }

    /**
     * 移除回调等待
     * @param hdqqid 回调请求id
     * @param future 等待回调结果对象
     */
    public static void removeHdcst(String hdqqid, CompletableFuture<Result> future) {
        HdcstWait wait = HDCST_WAIT.get(hdqqid);
        if(wait != null && wait.getFuture() == future){
            HDCST_WAIT.remove(hdqqid, wait);
        }
    }

    /**
     * 交付回调结果，等待方已超时或不存在时返回false
     * @param hdqqid 回调请求id
     * @param result 回调结果
     * @return 是否存在等待者
     */
    public static boolean completeHdcst(String hdqqid, Result result) {
        if(StringUtil.isBlank(hdqqid)){
            return false;
        }
        HdcstWait wait = HDCST_WAIT.remove(hdqqid);
        return wait != null && wait.getFuture().complete(result);
    }
}

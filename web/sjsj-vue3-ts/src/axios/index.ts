import _ from 'lodash';
import { nextTick } from 'vue'
import { ElMessage, ElLoading, ElMessageBox } from 'element-plus'
import axios from "axios";
import router from '../router'
import { isEmpty, myPrivateKey, myPublicKey, sm2DecryptStr, sm2Encrypt } from "@/utils/common";
// import { useUserStore } from '@/store/modules/user';

let loadingInstance: any; //loading 实例
let needLoadingRequestCount = 0; //当前正在请求的数量

//防抖：将 300ms 间隔内的关闭 loading 便合并为一次。防止连续请求时， loading闪烁的问题。
//因为有时会碰到在一次请求完毕后又立刻又发起一个新的请求的情况（比如删除一个表格一行后立刻进行刷新）
//这种情况会造成连续 loading 两次，并且中间有一次极短的闪烁。通过防抖可以让 300ms 间隔内的 loading 便合并为一次，避免闪烁的情况。
var hideLoading = _.debounce(() => {
  loadingInstance.close();
  loadingInstance = null;
}, 300);

function showLoading() {
  if (needLoadingRequestCount === 0 && !loadingInstance) {
    loadingInstance = ElLoading.service({
      text: '数据请求中！', background: 'rgba(0,0,0,0.3)'
    });
  }
  needLoadingRequestCount++;
}

function closeLoading() {
  nextTick(() => { // 以服务的方式调用的 Loading 需要异步关闭
    needLoadingRequestCount--;
    needLoadingRequestCount = Math.max(needLoadingRequestCount, 0); // 保证大于等于0
    if (needLoadingRequestCount === 0) {
      if (loadingInstance) {
        hideLoading()
      }
    }
  });
}

// Full config:  https://github.com/axios/axios#request-config
let config = {
  baseURL: "",
  timeout: 60 * 1000 * 10, // Timeout
  withCredentials: true, // Check cross-site Access-Control
  ctdy: true, //穿透调用
  tloading: true, //是否加载等待框
  responseType: 'json',
  header: {
    'Content-Type': 'application/json;charset=utf-8',
    post: {
      'Content-Type': 'application/json;charset=utf-8'
    },
    get: {
      'Content-Type': 'multipart/form-data'
    }
  }
};
const server = axios.create(config as any);
// @ts-ignore
const ctyd = window.WEB_CONFIG.ctdy;
// @ts-ignore
const ctdyTimeOut = window.WEB_CONFIG.ctdyTimeOut;
// @ts-ignore
const publicKey = window.WEB_CONFIG.publicKey;
// 添加请求拦截器
server.interceptors.request.use(
  function (config: any) {
    // config.headers.token = useUserStore().getToken;
    if (config.ctdy && ctyd) {
      config.headers["sys-ctdy"] = ctyd;
      config.headers["sys-timeout"] = ctdyTimeOut ? ctdyTimeOut : 2500;
    }
    if (config.tloading) {
      showLoading()
    }
    return config;
  },
  function (error) {
    closeLoading()

    // 对请求错误做些什么
    ElMessage({
      message: `错误信息：${error}!`,
      type: 'error',
      duration: 5 * 1000
    })
    return Promise.reject(error);
  }
);

// 添加响应拦截器
server.interceptors.response.use(
  function (response) {
    // 对响应数据做点什么
    closeLoading()

    let data = response.data;
    // raw 模式（rawGet/rawPost 直连 REST 接口）：后台返回裸 JSON（无 code 字段），
    // 直接透传给调用方，由页面自行处理业务错误
    if (response.config && response.config.raw) {
      return Promise.resolve(data)
    }
    if(!response.headers){
      ElMessage({
        message: `服务没有正确返回消息头，请联系管理员!`,
        type: 'error',
        duration: 5 * 1000
      })
    }
    const headers: any = response.headers || {};
    if (headers["content-type"]&&headers["content-type"].includes("text/plain")
    &&!headers["filename"]) {
      data = sm2DecryptStr(data, myPrivateKey)
    }
    if (!data.code&&headers["filename"]) {
      //下载文件的场景
      response.data.filename = decodeURI(headers["filename"]);
    }else if(data.code!==200){
      errorMessageHand(data.code, data);
      return Promise.reject(data);
    }
    return Promise.resolve(data)
  },
  function (error) {
    // 对响应错误做点什么
    closeLoading()

    // 防御：网络错误/超时无 response；部分 4xx/5xx 响应（如网关转发）无 headers
    const resp: any = (error && error.response) || {};
    const headers: any = resp.headers || {};
    let data: any = resp.data;

    // raw 模式（demo 演示接口）：HTTP 错误时把服务端真实错误内容交回调用方展示，
    // 不走全局错误弹窗，避免出现 "Cannot read properties of undefined (reading 'content-type')"
    if (error && error.config && error.config.raw) {
      const msg = (data && (data.message || data.msg || data.detail || data.error))
        || resp.statusText || error.message || '请求失败';
      return Promise.reject({ message: msg, status: resp.status, data: data });
    }

    // 429：网关 Sentinel 熔断限流。此处静默 reject（不弹阻断框），由 post 出口的重试层
    // 退避重试；重试耗尽后统一轻提示“服务器繁忙”，避免引导/翻页期间反复弹窗。
    if (resp.status === 429 || (data && parseInt(data.code) === 429)) {
      return Promise.reject({ code: 429, msg: BUSY_MSG });
    }

    if (headers["content-type"]&&headers["content-type"].includes("text/plain")) {
      data = sm2DecryptStr(data, myPrivateKey)
    }
    if (data instanceof Blob) {
      let blob = new Blob([data]);
      blob.text().then(function (data: any) {
        data = JSON.parse(data);
        errorMessageHand(data.code, data);
        return Promise.reject(data);
      })
    } else {
      if (!data) {
        data = {
          code: resp.status,
          msg: resp.statusText || resp.status
        }
      }
      errorMessageHand(data.code, data);
      return Promise.reject(data);
    }
  }
);
/**
 * 提示标志，避免重复提示
 * @type {boolean}
 */
let ts = false;
// 429（网关 Sentinel 熔断限流）专项提示：与笼统的“网络请求异常”区分，便于用户与排查
const BUSY_MSG = '服务器繁忙，请稍后重试';
// 查询类请求（sys.cllx 为 select/get）可安全重试；写操作（insert/update/delete 等）绝不重试，避免重复提交
const READ_CLLX = ['select', 'get'];
const isReadBizRequest = (data: any): boolean => {
  return !!(data && data.sys && READ_CLLX.indexOf(String(data.sys.cllx || '').toLowerCase()) >= 0);
};
const sleep = (ms: number) => new Promise<void>((resolve) => setTimeout(resolve, ms));
/**
 * 读请求自动重试退避：命中 429 熔断或网络中断/超时时重试，最多 retries 次，间隔取 delays 序列。
 * 重试耗尽仍 429 时，统一轻提示“服务器繁忙”，不再弹阻断式弹窗。
 */
function retryOnBusy(send: () => Promise<any>, retries: number, delays: number[]): Promise<any> {
  return send().catch((err: any) => {
    const code = err && err.code !== undefined ? parseInt(err.code) : NaN;
    const isBusy = code === 429;
    // 无响应体且为 axios 原生超时/网络中断：查询类可安全重试
    const isNetError = !!(err && !err.response && (err.code === 'ECONNABORTED' || err.code === 'ERR_NETWORK'));
    if ((isBusy || isNetError) && retries > 0) {
      return sleep(delays[delays.length - retries]).then(() => retryOnBusy(send, retries - 1, delays));
    }
    if (isBusy) {
      ElMessage({ message: BUSY_MSG, type: 'error', duration: 3 * 1000 });
    }
    throw err;
  });
}
function errorMessageHand(status: any, data: any) {
  status = parseInt(status)
  switch (status) {
    case 200:
      //正常
      break
    case 403:
      // token失效
      if (!ts) {
        ts = true;
        ElMessageBox.confirm((data.msg || '该操作没有权限') + '，请确认是否拥有该权限，重新登陆试试', {
          confirmButtonText: "重新登陆",
          cancelButtonText: "取消",
          type: "error"
        }).then(() => {
          ts = false
          router.push('/login').then();
        }).catch(() => {
          ts = false
          console.log("没有权限，用户没有重新登陆");
        })
      }
      break
    default:
      // 其他错误，直接抛出错误提示
      if (!ts) {
        ts = true;
        ElMessageBox.alert(data.msg || '网络请求异常，请联系管理员', '提示', {
          confirmButtonText: 'OK',
          type: "warning",
          callback: (action: any) => {
            ts = false
          },
        }).then(function () {
          ts = false
        });
      }
  }
}
const httpHandle = {
  setToken: function (token: any) {
    server.defaults.headers['token'] = token;
  },
  setBaseURL: function (baseURL: any) {
    server.defaults.baseURL = baseURL;
    console.log("后台服务路径：" + baseURL);
  },
  getBaseURL: function (): string {
    return server.defaults.baseURL||"";
  },
  /**
   * 常规数据处理
   * @param data
   * @param config 自定义配置
   * @returns {*}
   */
  post: (data: any, config?: any) => {
    let reqData = {
      url: '/default',
      method: 'post',
      data: data, ...config
    }
    // 分页参数统一在请求出口归一化：部分列表组件首屏会提交 pageNumber:''/0、
    // pageSize:0，后端按 offset=(pageNumber-1)*pageSize 计算会得到负数，
    // MySQL 直接报 limit -10, 10 语法错误。此处一处兜底覆盖所有列表组件。
    if (reqData.data && reqData.data.page) {
      const p = reqData.data.page;
      p.pageNumber = Math.max(1, Number(p.pageNumber) || 1);
      p.pageSize = Math.max(1, Number(p.pageSize) || 10);
    }
    // 读/写判定必须在加密前完成：加密后 reqData.data 已被密文替换，sys.cllx 不可再读
    const readRequest = isReadBizRequest(reqData.data);
    if (!isEmpty(publicKey)) {
      //如果设置了公钥则进行加密
      reqData.data.sys.publicKey = myPublicKey;
      reqData.data = sm2Encrypt(reqData.data, publicKey);
      reqData.headers = {
        'Content-Type': 'text/plain'
      }
    }
    // 查询类请求：429 熔断/网络抖动自动重试退避（最多 2 次，间隔 1s/2s）；
    // 写操作不重试（retries=0），但 429 时仍统一提示“服务器繁忙”。
    return retryOnBusy(() => server(reqData), readRequest ? 2 : 0, [1000, 2000])
  },
  /**
   * 直连 REST GET：不走 /default 通用分发，用于调用后台自定义 REST 接口（如 /demo/**）
   * @param url 相对 baseURL 的地址（如 /demo/netty/status）
   * @param config 自定义配置
   */
  rawGet: (url: string, config?: any) => {
    return server({ url: url, method: 'get', raw: true, ...config });
  },
  /**
   * 直连 REST POST：同 rawGet
   */
  rawPost: (url: string, data?: any, config?: any) => {
    return server({ url: url, method: 'post', data: data, raw: true, ...config });
  },
  /**
   * 上传文件
   * @param data 表单数据
   * @param config 自定义配置
   * @returns {*}
   */
  upload: (data: any, config?: any) => {
    return server({
      url: '/default',
      headers: {
        'Content-Type': 'multipart/form-data'
      },
      method: 'post',
      data: data, ...config
    })
  },
  /**
   * 下载文件
   * @param data 数据
   * @param config 自定义配置
   */
  download: (data: any, config?: any) => {
    server({
      url: '/default',
      method: 'post',
      data: data,
      responseType: 'blob', ...config
    }).then((req: any) => {
      if(!req){
        console.info("没有返回体")
        return
      }
      let blob = new Blob([req]);
      let href = URL.createObjectURL(blob);
      let event = new MouseEvent("click");
      let a = document.createElement("a");
      a.href = href;
      if (req.filename) {
        a.download = req.filename;
      } else {
        a.download = data.sys.dcwjm;
      }
      a.dispatchEvent(event);
      URL.revokeObjectURL(href);
    })
  }
}

export default httpHandle;

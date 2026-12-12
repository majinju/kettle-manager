
// 与 PC 端共用同一后端统一入口：/sjsj-ht/default
// H5 走同源相对路径（部署到 web 容器后由 nginx 代理 /sjsj-ht）；
// 小程序/App 走环境变量配置的完整地址。
const ENV: any = import.meta.env || {}
const API_ROOT: string = ENV.VITE_APP_API_BASE_ROOT || '/sjsj-ht'
const API_HOST_ENV: string = ENV.VITE_APP_API_BASE_HOST || ''

export default class api {
    //条件编译
    // #ifdef   H5
    public static readonly HOST = `${API_ROOT}/default`;
    // #endif

    //#ifndef H5
    // @ts-ignore
    public static readonly HOST = `${API_HOST_ENV}${API_ROOT}/default`;
    public static readonly PROJECT_CODE = ENV.VITE_APP_PROJECT_CODE || 'bmsj';
    //#endif

    //用户注册
    public static readonly register = {
        sys: {
            authCode: "QTQX_YHZC",
            cllx: "insert"
        }

    }

    //登录接口
    public static readonly login = {
        sjdx: { dxdm: "SYS_QX_YHXX_MRDL" },
        sys: { cllx: "yhdl" },
    }

    //登出接口
    public static readonly logout = {
        sjdx: {
            dxdm: 'SYS_QX_YHXX_MRDL'
        },
        sys: {
            cllx: 'yhtc'
        }
    }

    //获取权限信息
    public static readonly getCds = {
        sys: {
            authCode: "QTQX_QXXX",
            cllx: "cds"
        },
        yobj: {
            treeModel: 'cds'
        }
    }
    //初始化数据对象
    public static readonly initSjdx = {
        sys: {
            cllx: "dxjcxx"
        }
    }
    //新增数据对象
    public static readonly insertSjdx = {
        sys: {
            cllx: "insert"
        }
    }

    //更新数据对象
    public static readonly updateSjdx = {
        sys: {
            cllx: "update"
        }
    }

    //获取数据对象列表
    public static readonly getSjdxList = {
        sys: {
            cllx: "select"
        }
    }
    //获取系统基础信息
    public static readonly getXtjcxx = {
        sjdx: { dxdm: "SYS_QX_QTQX" },
        sys: { cllx: "xtjcxx" }
    }
    //获取后端版本号
    public static readonly getSysVersion = {
        sys: {
            authCode: "QTQX_ZDGL",
            cllx: "zdObj"
        },
        yobj: {
            dm: "sys.version",
            zdlb: "SYS_COMMON_APPCONFIG"
        }

    }

    //获取字典列表
    public static readonly getDictList = {
        sys: {
            authCode: "QTQX_ZDGL",
            cllx: "zdList",
        },
    }

    //获取字典树
    public static readonly getDictTree = {
        sys: {
            authCode: "QTQX_ZDGL",
            cllx: "zdTree",
        },
    }
    //字典搜索
    public static readonly getDictSearch = {
        sys: {
            authCode: "QTQX_ZDGL",
            cllx: "zdSearch",
            pageCllx: "select"
        }
    }
    //获取指定字典对象
    public static readonly getDictObj = {
        sys: {
            authCode: "QTQX_ZDGL",
            cllx: "zdObj"
        }
    }

    //获取系统列表
    public static readonly getSysList = {
        sjdx: {
            dxdm: "SYS_QX_QTQX",
        },
        sys: {
            cllx: "getTreeCN",
        },
        yobj: {
            treeModel: "cds",
        }
    }

    //定制首页：通知公告（与 PC Home.getXtxx 同款，不带 authCode）
    public static readonly notice = {
        sjdx: { dxdm: 'SYS_PTGL_XTXX' },
        sys: { cllx: 'select' },
        page: { pageNumber: 1, pageSize: 5 },
        yobj: { ydzt: '0' }
    }

    //定制首页：统计卡总数查询模板（总量字段取 data.totalRow）
    public static readonly stat = {
        sys: { cllx: 'select' },
        page: { pageNumber: 1, pageSize: 1, totalRequired: true }
    }

    //更新用户信息
    public static readonly updateUserInfo = {
        sjdx: {
            dxdm: "SYS_QX_YHXX"
        },
        sys:{
            cllx: "update"
        }
    }
}

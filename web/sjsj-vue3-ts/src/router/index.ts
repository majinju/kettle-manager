/*
 * @Date: 2022-09-23 14:34:01
 * @LastEditTime: 2023-02-07 11:14:00
 * @Description: 路由
 */
import { createRouter, createWebHashHistory, createWebHistory, RouteRecordRaw } from 'vue-router'
import { useRouterStore } from '@/store/modules/router';
import {useUserStore} from "@/store/modules/user";

//默认页面路由
const defaultRoutes: Array<RouteRecordRaw> = [
  {
    path: '/login',
    name: 'Login',
    // component: () => import('@/views/common/Login/login.vue')
    component: () => import('@/views/common/Login')
  },
  {
    name: 'Redirect',
    path: '/redirect/:path(.*)',
    component: () => import('@/views/common/redirect'),
    meta: {
      hidden: true,
      title: '重定向'
    }
  },
  {
    // 工单 #29：Flowable 完整样例直达入口（不依赖数据库菜单配置，ys/my 均可访问）
    // 必须以 /sjdx 开头：setRouter 的 zdpdxt 逻辑会把 path1 当作系统编码写入
    // currentSystemCode，独立顶级路径会污染系统编码并导致「没有该系统权限」。
    path: '/sjdx/flowable-demo',
    name: 'FlowableDemo',
    component: () => import('@/views/kfzfw/kfgj/ynldemo/index.vue'),
    meta: { hidden: true, title: 'Flowable 完整样例' }
  },
  {
    path: '/404',
    name: 'NotFound',
    component: () => import('@/views/common/Error')
  },
  {
    path: '/bootError',
    name: 'BootError',
    component: () => import('@/views/common/BootError'),
    meta: {
      hidden: true,
      title: '启动引导失败'
    }
  }
]

//登陆后基础页面路由
const businessRouter: Array<RouteRecordRaw> = [
  {
    path: "/singleHome",
    name: "singleHome",
    component: () => import('@/views/common/Home/singleHome'),
    children: [
      {
        path: 'sjdx',
        name: 'singleSjdx',
        component: () => import('@/components/Sjdx')
      },
    ]
  },
  {
    path: "/",
    name: "Home",
    component: () => import('@/views/common/Home'),
    children: [
      {
        path: 'sjdx',
        name: 'Sjdx',
        component: () => import('@/components/Sjdx'),
        children: [{
          path: 'myMenu',
          name: 'myMenu',
          component: () => import('@/components/Sjdx')
        }
        ]
      },
    ]
  }]

const errorRouter: Array<RouteRecordRaw> = [
  { // 当没有匹配到正确路由的时候，匹配notOpen组件
    path: '/:pathMatch(.*)*',   // 这个地方做了一个路由匹配。如果没有，则跳转到LoginOut组件里面
    component: () => import('@/views/common/Error'),
    meta: {
      footShow: false // true显示，false隐藏
    }
  }]

const router = createRouter({
  history: createWebHashHistory(),
  routes: defaultRoutes,
})

/**
 * 安全判断登录态：优先用 localStorage 的 token（与 user.getToken 一致），
 * 不依赖 pinia store（守卫早期 store 可能未就绪，抛异常会导致 next() 永不调用、深链白屏）。
 */
function hasTokenSafely(): boolean {
  try {
    return !!(localStorage.getItem('token') || useUserStore().getToken())
  } catch {
    return !!localStorage.getItem('token')
  }
}

// @router/routers.ts 中添加前置路由守卫
router.beforeEach(async (to, from, next) => {
  // 注意：在beforeEach中调用pinia存储的菜单状态是为了避免` Did you forget to install pinia?`这个bug
  const routerStore = useRouterStore()
  console.log('hasRoute', routerStore.hasRoute)
  if (to.path === '/login' || to.path === '/404' || to.path === '/bootError') {
    next()
  } else if (!hasTokenSafely()) {
    // 未登录直接访问深链（如 /SJDS/KETTLE/ZYGL）：先记原目标再跳登录页，
    // 禁止走 setRouter 拉菜单（无 token 会报「没有该系统权限」弹窗并卡在深链）。
    // 修复前用户截图即此缺陷；登录成功后由 user.login 读 loginRedirect 回跳。
    sessionStorage.setItem('loginRedirect', to.fullPath)
    next('/login')
  } else if (!routerStore.hasRoute) {
    // 启动引导请求失败（如 429 熔断/网络异常）时：不白屏、不踢登录，
    // 记录原目标路径后进 /bootError 兜底页，由用户手动重试恢复。
    try {
      await routerStore.setRouter(true)
    } catch (e) {
      console.log('启动引导失败，进入兜底页', e)
      sessionStorage.setItem('bootRedirect', to.fullPath)
      next('/bootError')
      return
    }
    next(to)
  }else {
    if (to.path == '/' || to.path == ''|| to.path == '/'+useUserStore().getCurrentSystemCode) {
      let menuTree = routerStore.getMenuTree;
      if(menuTree.length==0){
        next('/login');
        return;
      }
      next(routerStore.getIndex(menuTree[0]))
    } else {
      next()
    }
  }
})

export { businessRouter, errorRouter }

export default router

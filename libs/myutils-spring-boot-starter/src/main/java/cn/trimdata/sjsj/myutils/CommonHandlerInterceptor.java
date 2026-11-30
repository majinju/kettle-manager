package cn.trimdata.sjsj.myutils;

import cn.trimdata.iframe.BasicObject;
import cn.trimdata.iframe.Conf;
import cn.trimdata.myutils.WebUtil;
import org.springframework.web.servlet.HandlerInterceptor;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * * 通用拦截器
 */
public class CommonHandlerInterceptor  extends BasicObject implements HandlerInterceptor {
    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) throws Exception {
        //获取真实ip
        final String realIpAddr = WebUtil.getRealIpAddr(request);
        if(!isBlank(Conf.getUtilConfig().getLogin().getIpxz())
                &&!realIpAddr.matches(Conf.getUtilConfig().getLogin().getIpxz())){
            log.info("{}ip不在限制范围内", realIpAddr);
            //ip校验
            WebUtil.sendJson(response,failed("你不在ip限制范围内", realIpAddr));
            return false;
        }
        return HandlerInterceptor.super.preHandle(request, response, handler);
    }
}

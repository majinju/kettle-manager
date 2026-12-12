package cn.trimdata.sjsj.myutils;

import cn.trimdata.iframe.Conf;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.WebSecurityCustomizer;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.web.SecurityFilterChain;

import java.util.ArrayList;
import java.util.List;

@Configuration(proxyBeanMethods = false)
public class WebSecurityConfig {

    private String[] ignoredPatterns() {
        List<String> patterns = new ArrayList<>();
        patterns.add("/druid/**");
        patterns.add("/sjdx**");
        patterns.add("/auth**");
        patterns.add("/default**");
        patterns.add("/default/**");
        patterns.add("/xtxx/**");
        patterns.add("/" + Conf.getUtilConfig().getService().getAddr() + "**");
        List<String> securityAddr = Conf.getUtilConfig().getService().getSecurityAddr();
        if (securityAddr != null && !securityAddr.isEmpty()) {
            patterns.addAll(securityAddr);
        }
        return patterns.toArray(new String[0]);
    }

    @Bean
    public WebSecurityCustomizer webSecurityCustomizer() {
        return web -> web.ignoring().requestMatchers(ignoredPatterns());
    }

    @Bean
    @Order(2)
    public SecurityFilterChain webSecurityFilterChain(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(auth -> auth.anyRequest().authenticated())
                .formLogin(AbstractHttpConfigurer::disable)
                .httpBasic(Customizer.withDefaults());
        return http.build();
    }
}

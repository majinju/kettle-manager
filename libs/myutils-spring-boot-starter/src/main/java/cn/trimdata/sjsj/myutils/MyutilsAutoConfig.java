package cn.trimdata.sjsj.myutils;

import cn.trimdata.constants.UtilConst;
import cn.trimdata.exception.MyException;
import cn.trimdata.iframe.CacheFactory;
import cn.trimdata.myutils.StringUtil;
import cn.trimdata.sjsj.myutils.cache.RedisCacheProvider;
import cn.trimdata.sjsj.web.IndexController;
import cn.trimdata.sjsj.web.UserManager;
import cn.trimdata.sjzt.Db;
import com.alibaba.druid.pool.DruidDataSource;
import com.alibaba.fastjson2.support.spring6.data.redis.GenericFastJsonRedisSerializer;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.AutoConfigureAfter;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.jdbc.autoconfigure.DataSourceAutoConfiguration;
import org.springframework.boot.webmvc.autoconfigure.WebMvcAutoConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.serializer.StringRedisSerializer;
import org.springframework.web.socket.server.standard.ServerEndpointExporter;

import javax.sql.DataSource;

/**
 * Springboot自动配置
 */
@Configuration
@AutoConfigureAfter({DataSourceAutoConfiguration.class, WebMvcAutoConfiguration.class})
@Import({Msg.class,ApplicationInit.class, IndexController.class})
public class MyutilsAutoConfig {

    /**
     * 默认数据库类型
     */
    @Value("${spring.datasource.dbtype}")
    String dbType;
    /**
     * 数据源
     */
    DataSource dataSource;

    public MyutilsAutoConfig(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    @Bean("mydb")
    public Db db() {
        if (dataSource == null) {
            throw new MyException("必须配置默认数据源");
        } else if (dataSource instanceof DruidDataSource) {
            return Db.use(UtilConst.DEFAULT, (DruidDataSource) dataSource);
        } else if (StringUtil.isNotBlank(dbType)) {
            return Db.use(UtilConst.DEFAULT, dataSource, dbType);
        } else {
            throw new MyException("非druid连接池时必须配置数据库类型：spring.datasource.dbtype");
        }
    }

    @Bean("redisTemplate")
    @SuppressWarnings("all")
    @ConditionalOnProperty("spring.data.redis.enabled")
    public RedisTemplate<String, Object> redisTemplate(RedisConnectionFactory factory) {
        RedisTemplate<String, Object> redisTemplate = new RedisTemplate<String, Object>();
        StringRedisSerializer redisKeySerializer = new StringRedisSerializer();
        GenericFastJsonRedisSerializer redisValueSerializer = new GenericFastJsonRedisSerializer();
        redisTemplate.setConnectionFactory(factory);
        // 序列化 key 和 value
        redisTemplate.setKeySerializer(redisKeySerializer);
        redisTemplate.setValueSerializer(redisValueSerializer);
        redisTemplate.setHashKeySerializer(redisKeySerializer);
        redisTemplate.setHashValueSerializer(redisValueSerializer);
        new UserManager(redisTemplate);
        CacheFactory.register(new RedisCacheProvider(redisTemplate));
        return redisTemplate;
    }

    /**
     * websocket配置
     */
    @ConditionalOnProperty("benma666.web-socket-enabled")
    @Bean
    public ServerEndpointExporter serverEndpointExporter(){
        return new ServerEndpointExporter();
    }
}

package cn.trimdata.sjzt;

import cn.trimdata.sjzt.bdwj.Bdwj;
import cn.trimdata.sjzt.fastdfs.FastDFS;
import cn.trimdata.sjzt.ftp.Ftp;
import cn.trimdata.sjzt.kafka.Kafka;
import cn.trimdata.sjzt.mqtt.Mqtt;
import cn.trimdata.sjzt.rabbit.RabbitMQ;
import lombok.Getter;

/**
 * 载体类型
 */
@Getter
public enum SjztLx {
    bdwj(Bdwj.class),
    ftp(Ftp.class),
    kafka(Kafka.class),
    rabbitmq(RabbitMQ.class),
    fastdfs(FastDFS.class),
    minio(Minio.class),
    mqtt(Mqtt.class),
    es(ES.class),
    email(Email.class)
    ;
    /**
     * 该载体的操作类
     */
    private final Class<?> ztClass;
    SjztLx(Class<?> ztClass){
        this.ztClass = ztClass;
    }
}

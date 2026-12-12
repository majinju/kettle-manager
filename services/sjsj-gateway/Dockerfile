FROM eclipse-temurin:27-jre
LABEL maintainer="jingma"
ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8
WORKDIR /app
COPY sjsj-gateway.jar app.jar
# SkyWalking Java Agent（运行时挂载，避免镜像体积膨胀）
ENV SW_AGENT_NAME=sjsj-gateway \
    SW_AGENT_COLLECTOR_BACKEND_SERVICES=192.168.1.25:11800
EXPOSE 9000
# SkyWalking 9.7.0 agent 与 JDK 27 不兼容，暂不挂载；待 agent 升级后恢复
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
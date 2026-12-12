FROM eclipse-temurin:27-jre
LABEL maintainer="jingma"
ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8
WORKDIR /app
COPY sjsj-admin.jar app.jar
EXPOSE 8091
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
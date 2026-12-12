# 我的工具包

集成工作学习中常用工具。

## 测试说明

- 纯单元测试：`mvn test`，基于 JUnit5 + Mockito，不依赖数据库、Redis、外网。
- 跳过测试构建：`mvn package -DskipTests`（不要使用 `-Dmaven.test.skip=true`）。
- 集成测试：默认通过 `@Tag("integration")` 隔离，不参与 `mvn test`。
  本地有 Docker 时可执行：
  `mvn test -DexcludedGroups= -Dtest=MySqlContainerTest`
  镜像默认 `mysql:8.0`，如需国内镜像：
  `mvn test -DexcludedGroups= -Dtest=MySqlContainerTest -Dtestcontainers.mysql.image=docker.m.daocloud.io/library/mysql:8.0`
  未安装 Docker 时，`@Testcontainers(disabledWithoutDocker = true)` 会让该测试自动跳过。
- 仍依赖外部 HTTP/FTP/ZooKeeper 等环境的历史测试已标记 `@Tag("integration")` 或 `@Ignore`。


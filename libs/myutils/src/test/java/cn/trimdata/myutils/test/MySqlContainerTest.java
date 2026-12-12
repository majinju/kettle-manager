package cn.trimdata.myutils.test;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.testcontainers.containers.MySQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.Statement;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * Testcontainers 集成测试示例：使用临时 MySQL 容器验证真实 JDBC 读写。
 *
 * <p>默认不参与 mvn test（@Tag("integration") 已被 surefire 排除）。
 * 本地有 Docker 时执行：mvn test -DexcludedGroups= -Dtest=MySqlContainerTest。</p>
 *
 * <p>镜像默认 mysql:8.0，可通过 -Dtestcontainers.mysql.image 覆盖，例如：
 * docker.m.daocloud.io/library/mysql:8.0。容器随测试结束自动销毁，不落持久化数据。</p>
 */
@Testcontainers(disabledWithoutDocker = true)
@Tag("integration")
@DisplayName("MySQL 容器化集成测试")
public class MySqlContainerTest {

    private static final DockerImageName MYSQL_IMAGE = DockerImageName
            .parse(System.getProperty("testcontainers.mysql.image", "mysql:8.0"))
            .asCompatibleSubstituteFor("mysql");

    @Container
    private static final MySQLContainer<?> MYSQL = new MySQLContainer<>(MYSQL_IMAGE)
            .withDatabaseName("myutils_it")
            .withUsername("it_user")
            .withPassword("it_pwd");

    @Test
    @DisplayName("容器启动、建表、写入、查询")
    public void crudWorks() throws Exception {
        assertTrue(MYSQL.isRunning());

        try (Connection conn = DriverManager.getConnection(
                MYSQL.getJdbcUrl(), MYSQL.getUsername(), MYSQL.getPassword());
             Statement stmt = conn.createStatement()) {
            stmt.execute("create table t_user(id int primary key, name varchar(32))");
            stmt.executeUpdate("insert into t_user values(1, '张三')");

            try (ResultSet rs = stmt.executeQuery("select name from t_user where id = 1")) {
                assertTrue(rs.next());
                assertEquals("张三", rs.getString(1));
                assertFalse(rs.next());
            }
        }
    }
}

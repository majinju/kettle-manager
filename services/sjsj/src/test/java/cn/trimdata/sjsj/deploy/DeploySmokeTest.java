package cn.trimdata.sjsj.deploy;

import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestMethodOrder;

import java.net.URI;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;

import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 部署后冒烟专项——本类只保留部署环境独有的烟测：
 * 外网入口反代、前端静态入口可达。
 *
 * <h2>职责边界</h2>
 * 登录/登出/验证码 → {@link AuthTest}；菜单/字典/字段/对象/翻页/条件查询/按钮/
 * 网关联动/上传错误 → {@link MetaDataTest}；Kettle 作业/转换/作业图 → {@link KettleTest}。
 *
 * <h2>用例清单</h2>
 * <ul>
 * <li>externalEntrypointAcceptsPost — 外网入口反代专项（T-24 发现 nginx 缺 /sjds-ht location 导致 POST 405）。</li>
 * <li>staticEntrypointIsServed — 前端静态入口 HTTP 200 + 内容含登录/脚本片段。</li>
 * </ul>
 */
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class DeploySmokeTest extends BaseSmokeTest {

    /**
     * 外网入口反代专项（T-24/浏览器实测发现）：用户外网入口 POST /sjds-ht/default 曾返回
     * 405 Method Not Allowed（宝塔 nginx 2000 缺 /sjds-ht location，落到静态 server），
     * 而内网 8190 直连正常——典型"内网全绿、对外不可用"假阳性。
     * 本用例强制打 front-url 的外网 API 路径，确保反代把 POST 正确转到应用。
     */
    @Test
    @Order(1)
    void externalEntrypointAcceptsPost() throws Exception {
        requireLogin();
        String external = FRONT_URL.isBlank() ? BASE_URL : FRONT_URL.replaceFirst("/+$", "");
        String url = external + "/sjds-ht/default";
        HttpRequest req = HttpRequest.newBuilder(URI.create(url))
                .timeout(Duration.ofSeconds(20))
                .header("Content-Type", "application/json")
                .header("token", token)
                .POST(HttpRequest.BodyPublishers.ofString(
                        "{\"sjdx\":{\"dxdm\":\"SYS_QX_QTQX\"},\"sys\":{\"cllx\":\"getTreeCN\"},\"yobj\":{\"treeModel\":\"cds\"}}"))
                .build();
        HttpResponse<String> r = client.send(req, HttpResponse.BodyHandlers.ofString());
        assertNotEquals(405, r.statusCode(), "外网入口 " + url + " POST 返回 405（nginx 缺 /sjds-ht 反代）");
        assertTrue(r.statusCode() == 200 || r.statusCode() == 401,
                "外网入口 " + url + " HTTP " + r.statusCode() + ": " + r.body());
        if (r.statusCode() == 200) {
            ok(MAPPER.readTree(r.body()), "外网入口 getTreeCN");
        }
    }

    /**
     * 前端静态入口可达：优先用 front-url；未配置则从 API base-url 推导
     * （单体环境同源，去掉末尾上下文路径后补 /）。
     */
    @Test
    @Order(2)
    void staticEntrypointIsServed() throws Exception {
        String root = FRONT_URL.isBlank()
                ? BASE_URL.replaceFirst("/(sjsj-ht|sjds-ht)/?$", "")
                : FRONT_URL.replaceFirst("/+$", "");
        HttpRequest request = HttpRequest.newBuilder(URI.create(root + "/"))
                .timeout(Duration.ofSeconds(15))
                .GET()
                .build();
        HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
        assertTrue(response.statusCode() == 200, "前端入口返回 " + response.statusCode());
        assertTrue(response.body().contains("登录") || response.body().contains("login")
                        || response.body().contains("src="),
                "前端入口内容异常");
    }
}

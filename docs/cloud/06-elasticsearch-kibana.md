# 06 Elasticsearch 7.17 + Kibana：存储与可视化

## 1. 在本环境中的两个身份

1. **SkyWalking 的存储**：链路数据写进 `sw_*` 索引。
2. **学习/测试用的 ES 环境**：对外开放 9200，配 Kibana 5601，可以练 DSL、建索引、写聚合查询。

## 2. ES 核心概念（和 MySQL 对照最快）

| ES | MySQL | 说明 |
|---|---|---|
| index（索引） | table | 一类文档的集合，如 `learn-demo` |
| document（文档） | row | 一条 JSON 数据 |
| field（字段） | column | 有类型（text/keyword/long/date…） |
| mapping | schema | 字段类型定义，可动态生成也可显式指定 |
| shard / replica | 分库/从库 | 分片负责水平扩展，副本负责高可用 |
| `_search` | select | 查询入口，支持全文检索与聚合 |

两个必须理解的点：

- **text vs keyword**：`text` 会分词（用于全文检索），`keyword` 不分词（用于精确匹配、排序、聚合）。日志/枚举类字段用 keyword。
- **近实时（NRT）**：写入后默认 1 秒才可被搜到（refresh_interval），不是实时数据库。

## 3. 当前部署（/data/cloud/skywalking）

```yaml
elasticsearch:
  image: elasticsearch:7.17.10
  environment:
    - discovery.type=single-node        # 单节点，跳过选主
    - xpack.security.enabled=true       # 开启认证（学习环境也不能裸奔）
    - "ES_JAVA_OPTS=-Xms1g -Xmx1g"
  volumes:
    - ./es-data:/usr/share/elasticsearch/data
  ports:
    - "9200:9200"                       # 已改为对外监听（原来是 127.0.0.1）

kibana:
  image: kibana:7.17.10
  environment:
    - ELASTICSEARCH_HOSTS=http://elasticsearch:9200
    - ELASTICSEARCH_USERNAME=kibana_system
    - ELASTICSEARCH_PASSWORD=Sjsj@2026kb
    - I18N_LOCALE=zh-CN
  ports:
    - "5601:5601"
```

**账号**：

| 用户 | 密码 | 用途 |
|---|---|---|
| elastic | Sjsj@2026es | 超级用户，Kibana 登录、curl、Dev Tools |
| kibana_system | Sjsj@2026kb | Kibana 服务端连接 ES 用，不建议人工登录 |

初始化步骤（重要，顺序不能错）：

```bash
# 1. 改 compose 开启 xpack.security 后重建 ES
cd /data/cloud/skywalking && docker compose up -d elasticsearch

# 2. 7.x 没有 reset-password 命令，用 setup-passwords 批量初始化
docker exec skywalking-es elasticsearch-setup-passwords auto -b
#    记录输出的 elastic 密码

# 3. 用初始密码改成固定密码（脚本化，避免交互）
curl -u elastic:<初始密码> -X POST "http://127.0.0.1:9200/_security/user/elastic/_password" \
  -H "Content-Type: application/json" -d '{"password":"Sjsj@2026es"}'

curl -u elastic:Sjsj@2026es -X POST "http://127.0.0.1:9200/_security/user/kibana_system/_password" \
  -H "Content-Type: application/json" -d '{"password":"Sjsj@2026kb"}'

# 4. 带认证重启 OAP（必须配 SW_ES_USER/SW_ES_PASSWORD）与 Kibana
cd /data/cloud/skywalking && docker compose up -d
```

## 4. 验证

```bash
# 集群健康（green/yellow 都正常，单节点副本未分配是 yellow）
curl -u elastic:Sjsj@2026es "http://127.0.0.1:9200/_cluster/health?pretty"

# 索引列表（应有 13 个左右 sw_ 索引）
curl -u elastic:Sjsj@2026es "http://127.0.0.1:9200/_cat/indices?v"

# Kibana 状态（无认证 401 是正常的，说明登录保护生效）
curl -u elastic:Sjsj@2026es "http://127.0.0.1:5601/api/status"
```

浏览器 `http://192.168.1.25:5601`，用 `elastic / Sjsj@2026es` 登录 → 左侧「开发工具（Dev Tools）」。

## 5. 学习用索引与常用 DSL

已建好 `learn-demo` 练习索引。以下命令可直接粘到 Dev Tools：

```json
# 1. 查看索引结构
GET learn-demo/_mapping

# 2. 写入文档（不指定 id 自动生成）
POST learn-demo/_doc
{ "name": "order-1", "type": "biz", "amount": 99.5, "createdAt": "2026-11-13T10:00:00" }

# 3. 精确查询（keyword）
GET learn-demo/_search
{ "query": { "term": { "type.keyword": "biz" } } }

# 4. 全文检索（text）
GET learn-demo/_search
{ "query": { "match": { "msg": "elasticsearch" } } }

# 5. 范围 + 排序
GET learn-demo/_search
{ "query": { "range": { "amount": { "gte": 10 } } }, "sort": [ { "amount": "desc" } ] }

# 6. 聚合（相当于 group by）
GET learn-demo/_search
{ "size": 0, "aggs": { "by_type": { "terms": { "field": "type.keyword" } } } }

# 7. 删除索引（危险操作）
DELETE learn-demo
```

curl 版本：

```bash
curl -u elastic:Sjsj@2026es -X PUT "http://192.168.1.25:9200/learn-demo" \
  -H "Content-Type: application/json" \
  -d '{"settings":{"number_of_shards":1,"number_of_replicas":0}}'

curl -u elastic:Sjsj@2026es -X POST "http://192.168.1.25:9200/learn-demo/_doc/1?refresh=true" \
  -H "Content-Type: application/json" \
  -d '{"name":"sjsj","type":"spring-cloud","msg":"hello elasticsearch"}'

curl -u elastic:Sjsj@2026es "http://192.168.1.25:9200/learn-*/_search?pretty"
```

## 6. 注意事项

1. **安全必开且不要用默认空密码**：9200 暴露到局域网后，无认证的 ES 是最常见的被挖矿入口。
2. **密码不要写进代码仓库**：本项目密码只写在服务器 compose 与本文档的部署说明里，代码里通过环境变量注入。
3. **单节点不要副本**：`number_of_replicas: 1` 在单节点会一直 yellow（副本分不出去），学习环境设为 0。
4. **内存锁**：`bootstrap.memory_lock=true` + `ulimits.memlock: -1` 防止堆内存被换出，性能更稳。
5. **Kibana 版本必须与 ES 完全一致**（7.17.10 对 7.17.10），否则连不上。
6. **不要对 `sw_*` 索引随便写/删**：SkyWalking 的索引有固定 mapping，改了会写不进数据；清理请用 SkyWalking 的 TTL 配置。
7. **磁盘水位**：ES 默认 85% 只读水位，磁盘满会导致索引变为只读（`index.blocks.read_only_allow_delete`），需要 `PUT _all/_settings` 解除。

## 7. 面试常问

1. 倒排索引是什么？——把"文档 → 词项"反过来建成"词项 → 文档列表"，全文检索才能做到 O(1) 词项定位。
2. 为什么 ES 写入近实时？——写入先进内存 buffer + translog，refresh 后才生成新的 segment 供检索。
3. 深分页问题？——`from+size` 有 `max_result_window` 限制（默认 10000），大分页用 `search_after` 或 scroll。
4. ES 和 MySQL 怎么配合？——MySQL 存权威数据，ES 做检索/聚合的冗余副本，通过同步（Canal/Logstash/业务双写）保持一致。

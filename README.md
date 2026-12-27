# sjsj 通用低代码框架（master）

基于 Spring Boot + Vue3 的通用低代码数据平台框架底座。全面参数化，采用类似前端框架的参数组织形式，使系统足够灵活、可配置性极强；通用增删改查、数据模板下载/批量上传/导出、列表编辑、记录复制等能力均由配置驱动，无需生成代码。

## 分支职责

| 分支 | 职责 |
|---|---|
| `master` | 通用软件开发框架底座，不涉及 kettle 专属页面/模块/SQL/测试/依赖；所有通用改动先在此提交 |
| `kettle` | 在通用框架上定制的开源 kettle 管理平台，承载 kettle 专属增量 |
| `kettle-my` | 包含自有开发信息、服务器信息、私有配置与开发过程资产的 kettle 分支 |

三分支严格单向合并：`master → kettle → kettle-my`，禁止反向合并。详细职责与落点清单见 `docs/agents/rules-git.md` P2.1，坐标与环境见 `docs/ENV.md`，规则入口见根目录 `AGENTS.md`。

## 模块结构

- `libs/myutils`：通用工具库
- `libs/myutils-spring-boot-starter`：Spring Boot 通用 starter
- `services/sjsj`：低代码主服务
- `services/sjsj-gateway` / `services/sjsj-admin`：网关与管理端
- `web/sjsj-vue3-ts` / `web/sjsj-mobile`：前端与移动端

## 框架特点

1. 技术选型：前后端采用 Spring Boot、BeetlSQL、Druid、Vue3、Vxe-table、Element Plus 等主流方案。
2. DAO 工具：BeetlSQL 以 Markdown 形式组织 SQL，代码量小、可读性强。
3. 多数据源支持：动态配置数据源，一处配置多处使用，封装 Db 工具简化常用数据库操作。
4. 全面参数化：数据对象、字段、字典、菜单、权限、按钮均配置驱动，配置修改实时生效。
5. 接口统一：PC 端、App 端、第三方共用统一接口与参数校验/转换机制。
6. 日志封装：统一日志框架，支持异常日志入库与操作日志参数自动翻译为中文。
7. 权限体系：角色支持父子继承，支持按钮操作级授权。
8. 低代码与文件服务：通用 CRUD、批量上传/导出、去重插入更新，统一文件与字典服务。
9. 定时任务与智能交换：集成 XXL-JOB，并提供跨网数据交换能力。

## 构建

```bash
mvn -o -ntp -DskipTests -pl services/sjsj -am install
```

## 相关文档

- [文档索引](./docs/README.md)
- [系统架构文档](./docs/系统架构文档.md)
- [部署手册](./docs/deploy/部署手册.md)

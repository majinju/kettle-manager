# Git 仓库瘦身清理清单（待确认）

Gitee 远端限制 1024MB，当前仓库 blobs 合计约 **3199MB**（11872 个对象）。以下为梳理结果，确认后再执行清理。

## 一、当前工作区大目录（会被 .gitignore 排除，但历史中仍有）

| 路径 | 文件数 | 大小 | 性质 |
|---|---:|---:|---|
| `docs/docker/data/mysql/data` | 315 | 2326 MB | MySQL 运行数据（.ibd/binlog），**不该入库** |
| `docs/docker/data-my/sjsj/logs` | 105 | 759 MB | JobManager 运行日志，**不该入库** |
| `docs/docker/data-my/mysql/data` | 239 | 481 MB | MySQL 运行数据 |
| `docs/dist/lib` | 280 | 164 MB | 依赖 jar（可 Maven 重下） |
| `docs/docker/sjsj/skywalking-agent` | 206 | 50 MB | Agent（部署产物） |
| `docs/docker/data-my/nginx/logs` | 2 | 36 MB | nginx 日志 |

## 二、Git 历史大文件分类（blobs 合计）

| 类别 | 文件数 | 大小 | 代表文件 |
|---|---:|---:|---|
| JAR | 1577 | 999 MB | rocksdbjni-6.19.3.jar(34M)、skywalking-agent.jar(29M)、kettle-ui-swt 多版本(各8M)、kettle-engine 多版本(各8M) |
| LOG/TXT | 121 | 728 MB | nginx access.log(37M)、JobManager_*.txt(各20M，几十个)、获取公网ip_*.txt(20M) |
| OTHER | 8813 | 712 MB | 各类源码/资源 |
| DB 数据 | 149 | 326 MB | sys_log_fwzr.ibd(113M)、binlog(70M/60M)、ib_logfile(50M×2) |
| DB 日志 | 18 | 256 MB | binlog/ib_logfile |
| WEB 资源 | 1193 | 136 MB | source-han-sans-normal.js(45M + gz 21M) |
| ZIP | 1 | 42 MB | src/main/resources/config/common.zip |

**Top 10 单文件**：
1. `docs/docker/data-my/mysql/data/sjsj2_zs/sys_log_fwzr.ibd` — 113 MB
2. `docs/docker/data-my/mysql/data/binlog.000016` — 70 MB
3. `docs/docker/data/mysql/data/binlog.000042` — 60 MB
4. `docs/docker/data-my/mysql/data/ib_logfile0/1` — 50 MB ×2
5. `docs/docker/data-my/nginx/html/sjds/resource/js/source-han-sans-normal.js` — 45 MB
6. `src/main/resources/config/common.zip` — 44 MB
7. `docs/docker/data/mysql/data/mysql.ibd` — 38 MB
8. `docs/docker/data-my/nginx/logs/access.log` — 37 MB
9. `doc/lib/rocksdbjni-6.19.3.jar` — 36 MB
10. `docs/docker/data-my/mysql/data/mysql.ibd` — 33 MB

## 三、清理方案（确认后执行）

1. **补 .gitignore**（不删工作区，只防再入库）：
   ```
   doc/lib/ doc/dist/lib/ docs/dist/lib/ docs/lib/ doc/ext-lib/
   *.jar  *.ibd  binlog.*  ib_logfile*  *.zip
   docs/docker/**/logs/
   ```
   注意：`*.jar` 会忽略 `.mvn/wrapper/maven-wrapper.jar`（已用 `!` 例外保留），需评估。
2. **清空历史**：用 `git filter-repo --path <大目录> --invert-paths` 重写全部历史，移除上述大文件。
3. **强推三远端**：`git push --force --all` + `--tags`（⚠️ 重写历史，需团队确认；Gitee 需要仓库 GC）。
4. **验证**：重写后 `git count-objects -vH` 应降到 1GB 以下。

## 四、风险提示

- 重写历史会改变所有 commit hash，已 clone 的协作者需重新 clone。
- `docs/dist/lib` 的 jar 若被部署脚本依赖，需改为从 Maven 仓库下载或保留在部署机本地。
- 本清单仅为梳理，**未执行任何删除/重写**。

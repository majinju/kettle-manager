# libs-build 本地改写清单（全部未提交，供存档）

> ⚠️ 读法说明：目录级包名重命名（src/main/java/cn/benma666 → cn/trimdata）在 git status 中表现为
> 原路径全部 " D 删除" + 新路径 untracked（src/main/java/cn/trimdata/...）。**这是包名迁移的预期形态，不是误删**。
> 各仓库共通改写：① groupId/package/import/资源文本 cn.benma666 → cn.trimdata（二进制安全替换，601 文件）；
> ② 目录重命名 benma666→trimdata；③ antrun <tasks>→<target> 兼容修正（myutils 主 pom 两个 execution phase 置 none）。
> 服务器 lib 兜底 jar 与替身父 POM 源文件均存于 D:/workspace/libs-build/server-jars/ 与 fake-pentaho-parents/。

生成时间：2026-12-09；基线：各仓库 sb2 分支（xxl_job 例外：commit d72e920b；pentaho-kettle 例外：sb2 8117a4f）


## my-parent（D:/workspace/libs-build/my-parent）

- HEAD: be2d3d6 build: 版本升级到 0.4.0-SNAPSHOT，lombok 1.18.48，geronimo-jaxrpc，编译 proc=full
- branch: sb2
- 本地修改文件数: 1；删除: 0；untracked: 0
  -  M pom.xml
- 含 cn.trimdata 包名内容的文件数（包名迁移范围近似）: 1

## myutils（D:/workspace/libs-build/myutils）

- HEAD: 55377a1 build: 修复Java模块化split package依赖冲突
- branch: sb2
- 本地修改文件数: 6；删除: 219；untracked: 2
  -  M AGENTS.md
  -  M docs/superpowers/plans/2026-11-11-cache-refactor.md
  -  M docs/superpowers/specs/2026-11-11-cache-refactor-design.md
  -  M pom.xml
  -  M src/main/resources/other/pojo.btl
  -  M src/test/resources/logback.xml
  - 删除（antrun install 拷贝导致）示例: [' D src/main/java/cn/benma666/beetl/ReThrowErrorHandler.java', ' D src/main/java/cn/benma666/config/Benma666.java', ' D src/main/java/cn/benma666/config/Data.java']
- 含 cn.trimdata 包名内容的文件数（包名迁移范围近似）: 225

## myutils-noweb-build(noweb分支worktree)（D:/workspace/libs-build/myutils-noweb-build）

- HEAD: cdd52a8 fix: 连续失败熔断改为可配置且默认关闭（测试环境暴露真实问题）
- branch: (detached d72e920b)
- 本地修改文件数: 6；删除: 216；untracked: 4
  -  M docs/superpowers/plans/2026-11-11-cache-refactor.md
  -  M docs/superpowers/specs/2026-11-11-cache-refactor-design.md
  -  M pom.xml
  -  M src/main/resources/beetl.properties
  -  M src/main/resources/logback.xml
  -  M src/main/resources/other/pojo.btl
  - 删除（antrun install 拷贝导致）示例: [' D doc/lib/lombok-1.18.38.jar', ' D doc/lib/xml-apis-1.4.01.jar', ' D src/main/java/cn/benma666/beetl/ReThrowErrorHandler.java']
- 含 cn.trimdata 包名内容的文件数（包名迁移范围近似）: 220

## myutils-spring-boot-starter（D:/workspace/libs-build/myutils-spring-boot-starter）

- HEAD: 0a7581d build: 版本升级到 0.4.0-SNAPSHOT；日志监听器/ExcelReader/QxglLjq 等多处微调
- branch: sb2
- 本地修改文件数: 5；删除: 82；untracked: 2
  -  M pom.xml
  -  M src/main/resources/META-INF/spring-configuration-metadata.json
  -  M src/main/resources/META-INF/spring.factories
  -  M src/main/resources/beetl.properties
  -  M src/main/resources/logback-spring.xml
  - 删除（antrun install 拷贝导致）示例: [' D src/main/java/cn/benma666/sjsj/job/BasicJob.java', ' D src/main/java/cn/benma666/sjsj/job/LcclJob.java', ' D src/main/java/cn/benma666/sjsj/job/SjtbJob.java']
- 含 cn.trimdata 包名内容的文件数（包名迁移范围近似）: 87

## myutils-kettle（D:/workspace/libs-build/myutils-kettle）

- HEAD: 5baa28e build: 版本升级到 0.4.0-SNAPSHOT；Kettle.job.stop() 修复为 stopAll()；KettleManager/TimingUtil 等微调
- branch: sb2
- 本地修改文件数: 1；删除: 62；untracked: 1
  -  M pom.xml
  - 删除（antrun install 拷贝导致）示例: [' D src/main/java/cn/benma666/kettle/bdhc/Bdgzcl.java', ' D src/main/java/cn/benma666/kettle/bdhc/BdhcUtil.java', ' D src/main/java/cn/benma666/kettle/bdhc/QlbdHmbd.java']
- 含 cn.trimdata 包名内容的文件数（包名迁移范围近似）: 63

## pentaho-kettle（D:/workspace/libs-build/pentaho-kettle）

- HEAD: 8117a4f feat: 升级到 0.3.0-SNAPSHOT 并统一 fastjson2/官方 druid
- branch: sb2
- 本地修改文件数: 14；删除: 0；untracked: 0
  -  M assemblies/lib/pom.xml
  -  M core/pom.xml
  -  M core/src/main/java/org/pentaho/di/core/database/util/Db.java
  -  M dbdialog/pom.xml
  -  M engine/pom.xml
  -  M engine/src/main/java/org/pentaho/di/job/entries/easyexpand/JobEntryEasyExpand.java
  -  M engine/src/main/java/org/pentaho/di/job/entries/easyexpand/JobEntryEasyExpandRunBase.java
  -  M engine/src/main/java/org/pentaho/di/trans/steps/easyexpand/EasyExpand.java
  -  M engine/src/main/java/org/pentaho/di/trans/steps/easyexpand/EasyExpandMeta.java
  -  M engine/src/main/java/org/pentaho/di/trans/steps/easyexpand/EasyExpandRunBase.java
  -  M rundir/classes/logback.xml
  -  M ui/pom.xml
  -  M ui/src/main/java/org/pentaho/di/ui/job/entries/easyexpand/JobEntryEasyExpandDialog.java
  -  M ui/src/main/java/org/pentaho/di/ui/trans/steps/easyexpand/EasyExpandDialog.java
- 含 cn.trimdata 包名内容的文件数（包名迁移范围近似）: 13

## xxl_job（D:/workspace/libs-build/xxl_job）

- HEAD: d72e920b 以cn.benma666上传maven中央仓库
- branch: (detached d72e920b)
- 本地修改文件数: 3；删除: 0；untracked: 0
  -  M pom.xml
  -  M xxl-job-admin/pom.xml
  -  M xxl-job-core/pom.xml
- 含 cn.trimdata 包名内容的文件数（包名迁移范围近似）: 3
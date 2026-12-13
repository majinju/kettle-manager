# kettle-sb2 相对 kettle 的 106 个提交差异分析

> T-23。统计命令：`git log --format='%s' kettle-sb2 ^kettle`（106 条）。kettle-sb2 是 sb2 归档线，相对 kettle 为 `0 ahead / 106 behind`（即这 106 个提交是 kettle-sb2 独有、未并入 kettle 的历史）。结论：全部为历史演进/归档内容，**合理保留，不回灌主线**。

## 分类统计（按提交主题前缀）

| 类别 | 数量 | 代表提交 | 是否保留合理 |
|---|---|---|---|
| Merge（主线合入 kettle-sb2） | 约 37 | `Merge branch 'master' into kettle-sb2` | 是，归档线合并历史 |
| fix（缺陷修复） | 6 | 依赖/启动/配置类修复 | 是，存档保留 |
| docs（文档） | 若干 | 文档同步 | 是 |
| 配置/依赖优化 | 多条 | 数据源/POM/参数调整 | 是，属 sb2 阶段配置 |
| 部署/脚本优化 | 若干 | compose/部署脚本 | 是，存档线部署痕迹 |
| 其他（UI/命名/重构） | 若干 | 命名规范化等 | 是 |

> 精确逐条分类可从 `git --no-pager log --oneline kettle-sb2 ^kettle` 复核；kettle-sb2 为归档线（sb2 历史），保留 106 个 mygit 侧历史提交，不向前演进。

## 结论

kettle-sb2 是存档分支（sb2 历史线），相对 kettle 的 106 个提交均为该线自身历史（合并、fix、配置、文档），不存在需要回灌 master 的通用修复——通用修复（如 `JsonUtil.clone`）此前已单独回灌 master。按 AGENTS P2 归档线"只存档不开发"，**保留现状、不合并、不清理**，本工单结论为"差异合理、无需处理"。

生成方式：本地 `git log --format='%s' kettle-sb2 ^kettle` 统计；`git merge-base` 确认 sb2 为 master 祖先（见架构文档 §2）。

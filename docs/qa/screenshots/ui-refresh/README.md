# UI 整改 · 逐页截图索引

> 对应 PRD：`docs/prd/prd-ui-refresh.md`；架构设计：`docs/design/design-ui-refresh.md`；逐页核对清单：`docs/qa/checklist-ui-refresh.md`。
> 本目录原为 `qa/screenshots/2026-12-05/`，2026-12-08 docs 治理时去掉日期改名。

## 正式交付证据（5 页 before/after）

| 页面 | 截图 |
|---|---|
| 定制首页 | `01_定制首页_2after.png` |
| 移动业务页 | `01_移动业务页_1before.png`、`02_移动业务页_2after.png` |
| 型号按键 | `03_型号按键_1before.png`、`03_型号按键_2after.png` |
| 协议控制 | `04_协议控制_1before.png`、`04_协议控制_2after.png`、`04b_协议校验_2after.png` |
| 按键控制 | `05_按键控制_1before.png`、`05_按键控制_2after.png` |

## 过程截图（qa_verify_*，24 张）

QA 独立验收过程留痕（登录态、tab 切换、dashboard、PC/H5 渲染、edge 状态等），不作为正式交付证据，保留供追溯。

## 待补

- `06_新增修复_2after.png`：型号按键"新增"按钮缺陷（45 SQL `sfxyxzjl=FALSE`）修复后的实测截图，实测期间因环境负载高 + 429 限流未归档，待补。

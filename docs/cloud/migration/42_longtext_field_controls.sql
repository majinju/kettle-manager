-- 大内容字段统一用正确的控件类型并占整行（全系统复盘 2026-12-04）
-- 问题：sbsj(上报数据)/dtpzcs(动态配置参数) 的 kjlx 都是 $input（单行文本框），
--       大段 JSON/文本被压在一行里显示不全；参考系统中「动态配置参数」是整行大文本框。
-- 方案：
--   - sbsj  : kjlx=jsoneditor → MyMarkDown 代码编辑器（codeType=json，带格式化），占整行
--   - dtpzcs: kjlx=$textarea  → 多行大文本框（自适应高度），占整行
--   - 同时在 kzxx.kjkz.span 显式写 24，前端 resolveSpan/assignDeep(kjkz) 双保险
-- 说明：前端新增 src/utils/fieldSemantic.ts 统一语义分类，三处入口（表单/查询/列）共用；
--       zdlx 大小写不敏感，kjlx 缺失时用 zdlx 兜底，避免历史数据失配。

-- 注意：kzxx 是 varchar(4000) 而非 JSON 列，且库/连接字符集下 JSON_SET 的 $ 路径不生效，
-- 因此这里直接整体赋值（原值为 '{}'，无其它需保留的扩展项）。
-- 1) 上报数据：JSON 代码编辑器 + 整行
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET kjlx = 'jsoneditor',
    kzxx = '{"kjkz":{"span":24}}'
WHERE zddm = 'sbsj';

-- 2) 动态配置参数：大文本框 + 整行
UPDATE sjsj2_dev.sys_sjgl_sjzd
SET kjlx = '$textarea',
    kzxx = '{"kjkz":{"span":24}}'
WHERE zddm = 'dtpzcs';

-- 3) 校验结果
SELECT zddm, kjlx, zdlx, JSON_EXTRACT(kzxx, '$.kjkz.span') AS span
FROM sjsj2_dev.sys_sjgl_sjzd
WHERE zddm IN ('sbsj', 'dtpzcs');

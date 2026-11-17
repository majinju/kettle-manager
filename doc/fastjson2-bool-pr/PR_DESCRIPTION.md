# PR：统一布尔转换语义，并对齐 fastjson 1.x 的可识别字面量

> 目标仓库：`alibaba/fastjson2`（基线 2.0.66，官方最新 release；main @ `35111f3` 中相关文件与 2.0.66 逐字节一致）
> 建议标题：`Unify boolean conversion semantics and accept 1.x-compatible literals (case-insensitive)`
> 建议分支：`fix/typeutils-boolean-consistency`
> 状态：**暂不推送**。本次按评审意见补充了 1.x 源码比对证据，并把判断规则从"照抄 JSONObject"改为更完善的统一规则集。

---

## English (PR body)

### Problem

In fastjson2 2.0.66 (and current `main`), the same value is converted to a
boolean differently depending on which API is used. There are **three**
independent implementations:

1. `TypeUtils#toBoolean(Object)` / `#toBooleanValue(Object)` — uses
   `Boolean.parseBoolean(str)` for strings, and only accepts `1`/`0` for numbers
   (other numbers throw `JSONException`).
2. `JSONObject#getBoolean(String)` — uses
   `"true".equalsIgnoreCase(str) || "1".equals(str)` and `intValue() == 1`.
3. `TypeUtils#parseBoolean(byte[], int, int)` / `#parseBoolean(char[], int, int)`
   (used by `CSVReaderUTF8` / `CSVReaderUTF16`) — treats a single `'1'` / `'Y'`
   or the 4 characters `true` (case-insensitive) as true.

`FieldReaderBool` also calls `TypeUtils.toBoolean`, so deserializing a `Boolean`
field from `"1"` yields `false` while reading the same value through
`JSONObject` yields `true`.

### Evidence: comparison with fastjson 1.x source

We extracted and compared the official `com.alibaba:fastjson:1.2.83`
sources jar from Maven Central with the project's fork
`cn.benma666:fastjson:1.2.83`. The `castToBoolean` method bodies are
**byte-for-byte identical** in both jars — the fork only added JSONPath
get/set to `JSONObject`, it never changed boolean semantics. In other words,
the behaviour below is official fastjson 1.x, not a local modification.

`fastjson 1.2.83` — `TypeUtils.java:1025-1065`:

```java
public static Boolean castToBoolean(Object value) {
    if (value == null) return null;
    if (value instanceof Boolean) return (Boolean) value;
    if (value instanceof BigDecimal) return intValue((BigDecimal) value) == 1;
    if (value instanceof Number) return ((Number) value).intValue() == 1;
    if (value instanceof String) {
        String strVal = (String) value;
        if (strVal.length() == 0 || "null".equals(strVal) || "NULL".equals(strVal))
            return null;
        if ("true".equalsIgnoreCase(strVal) || "1".equals(strVal)) return TRUE;
        if ("false".equalsIgnoreCase(strVal) || "0".equals(strVal)) return FALSE;
        if ("Y".equalsIgnoreCase(strVal) || "T".equals(strVal)) return TRUE;
        if ("F".equalsIgnoreCase(strVal) || "N".equals(strVal)) return FALSE;
    }
    throw new JSONException("can not cast to boolean, value : " + value);
}
```

`fastjson 1.2.83` — `JSONObject.java:191-220`:

```java
public Boolean getBoolean(String key) {
    Object value = get(key);
    if (value == null) return null;
    return castToBoolean(value);              // single implementation
}
public boolean getBooleanValue(String key) {
    Boolean booleanVal = castToBoolean(get(key));
    return booleanVal != null && booleanVal;
}
```

So **1.x had exactly one conversion rule shared by the utility methods and
`JSONObject`**. fastjson2 split it into three, and dropped the `Y/T/F/N`
literals from two of them.

Note also a 1.x wart worth fixing while unifying: `"Y"`/`"F"` used
`equalsIgnoreCase`, but `"T"`/`"N"` used case-sensitive `equals` — so `"t"`
and `"n"` threw `JSONException` even though `"Y"`/`"y"` worked.

#### Behaviour matrix (measured, not inferred)

| input | 1.x `castToBoolean` | 2.x `toBoolean` (before) | 2.x `JSONObject#getBoolean` (before) | 2.x `parseBoolean(byte[]/char[])` (before) | **unified rule (after)** |
| --- | --- | --- | --- | --- | --- |
| `"1"` | true | **false** | true | true | **true** |
| `"0"` | false | false | false | false | **false** |
| `"true"` / `"TRUE"` | true | true | true | true | **true** |
| `"false"` / `"FALSE"` | false | false | false | false | **false** |
| `"Y"` / `"y"` | true | false | false | true (uppercase only) | **true** |
| `"T"` / `"t"` | true / **throws** | false | false | false | **true** |
| `"F"` / `"f"` | false | false | false | false | **false** |
| `"N"` / `"n"` | false / **throws** | false | false | false | **false** |
| `"yes"` / `"on"` | throws | false | false | false | **true** |
| `"no"` / `"off"` | throws | false | false | false | **false** |
| `"null"` / `"NULL"` | null | null / false | null | false | **null** |
| `""` / whitespace | null / throws | false | null | null (len 0) | **null** |
| `Integer 1` | true | true | true | n/a | **true** |
| `Integer 2` | false | **throws** | false | n/a | **false** |
| arbitrary string | throws | false | false | false | **false** (keeps 2.x lenient behaviour) |

### Why this matters

Many systems (low-code platforms, configuration tables, CSV imports) store
boolean flags as `"1"`/`"0"` strings, or as `Y/N`, `T/F`, `yes/no`, `on/off`.
When migrating from 1.x to fastjson2, a mechanical replacement of
`castToBoolean` with `TypeUtils.toBoolean` silently flips every `"1"` flag to
false — no exception, no warning. Problems we actually hit:

- Excel template "required field" flags stopped being enforced;
- datasource / switch-style configuration options were silently disabled;
- `FieldReaderBool` deserialization disagreed with `JSONObject#getBoolean`;
- CSV boolean columns only recognised `1`/`Y`/`true`, not `T`/`yes`/`on`.

This class of bug is very expensive to diagnose because nothing throws.

### Change

Define **one** rule set in `TypeUtils.parseBoolean(String)` and make every
other entry point delegate to it:

- `TypeUtils#toBoolean(Object)` — String branch delegates to
  `parseBoolean(String)`; numbers still `intValue() == 1`; unsupported types
  still throw `JSONException`.
- `TypeUtils#toBooleanValue(Object)` — delegates to `toBoolean`.
- `JSONObject#getBoolean(String)` — delegates to `toBoolean`.
- `TypeUtils#parseBoolean(byte[], int, int)` / `#parseBoolean(char[], int, int)`
  — delegate to `parseBoolean(String)`, so CSV and JSON can no longer drift.

Accepted literals (**all case-insensitive**, surrounding whitespace ignored):

- true: `"1"`, `"t"`, `"y"`, `"true"`, `"yes"`, `"on"`
- false: `"0"`, `"f"`, `"n"`, `"false"`, `"no"`, `"off"`
- null: `null`, empty/blank, `"null"`
- unrecognised strings → `false` (unchanged from fastjson2, more forgiving
  than 1.x which threw)
- `Number` → `intValue() == 1`; `Boolean` unchanged; other types →
  `JSONException`

This is a superset of 1.x (`1/true/Y/T/F/N/0/false`) plus the common
`yes/no/on/off` spellings, and fixes the case-sensitivity inconsistency of
`"T"`/`"N"` in 1.x. Implementation uses `regionMatches(true, ...)` so the
string path is allocation-free; the CSV byte/char overloads now allocate one
`String` per value, which is acceptable because CSV readers are not the JSON
hot path (and can be optimised later without changing semantics).

### Behaviour changes (intentional)

- `toBoolean("1")`: `false` → `true` (the original regression)
- `toBoolean("Y"/"y"/"T"/"t"/"yes"/"on")`: `false` → `true`
- `toBoolean("n"/"f"/"no"/"off")`: unchanged `false`, now explicitly recognised
- `toBoolean("NULL")`: `false` → `null`
- `toBoolean(2)`: `JSONException` → `false` (aligns with `JSONObject`)
- `JSONObject#getBoolean("Y"/"T"/"yes"/"on")`: `false` → `true`
- `parseBoolean(byte[]/char[])`: now also recognises `t`, `y`, `yes`, `on`,
  `TRUE`, etc.
- Unknown strings stay `false`; unsupported types still throw.

If maintainers prefer strict `Boolean.parseBoolean` semantics, the symmetric
fix would be to tighten `JSONObject#getBoolean` instead — but that would break
1.x compatibility and real `"1"`/`"0"` configuration data, so we chose the
compatible direction.

### Tests

`core/src/test/java/com/alibaba/fastjson2/util/TypeUtilsBooleanTest.java`:

- `toBoolean` / `toBooleanValue` / `JSONObject#getBoolean` agree for 32 inputs;
- true/false literal matrices with mixed case and surrounding whitespace;
- explicit 1.x compatibility assertions (`1`, `Y`, `T`, `0`, `F`, `N`) plus
  the 1.x case-sensitivity fix (`t`, `n`);
- null-ish values and numbers;
- `parseBoolean(byte[]/char[])` agrees with `parseBoolean(String)` for 25
  literals;
- unsupported types still throw.

Verified locally: new suite 7/7 pass; `TypeUtils*`, `JSONObject*Test`,
`CSV*Test`, `*Bool*Test` regression suite passes; downstream application
tests pass with the patched core packaged as a local `2.0.66-sjsj2` artifact.

---

## 中文说明（问题背景与证据，供交流用）

### 1.x 到底怎么做的

从 Maven Central 下载官方 `com.alibaba:fastjson:1.2.83-sources.jar`，与本项目
此前使用的定制版 `cn.benma666:fastjson:1.2.83-sources.jar` 逐行比对，
`TypeUtils.castToBoolean` 两个 jar 里**完全一致**（定制只改了 `JSONObject`
的 JSONPath 取值/赋值，没动布尔逻辑）。所以下面就是官方 1.x 行为：

- `TypeUtils.castToBoolean`（`TypeUtils.java:1025-1065`）：
  `1/true/Y/T` → true，`0/false/F/N` → false，`null`/`""`/`"null"`/`"NULL"`
  → null，其它字符串抛 `JSONException`；数字 `intValue()==1` 为 true。
- `JSONObject.getBoolean/getBooleanValue`（`JSONObject.java:191-220`）
  **直接调用 `castToBoolean`**，即 1.x 里工具方法和 JSONObject 共用一套语义。

有意思的是 1.x 自己也不完全一致：`"Y"`/`"F"` 用 `equalsIgnoreCase`，
`"T"`/`"N"` 却用区分大小写的 `equals`，所以小写 `"t"`/`"n"` 会抛异常。

### 2.x 变成了三套

| 位置 | 规则 |
| --- | --- |
| `TypeUtils.toBoolean/toBooleanValue` | 字符串走 `Boolean.parseBoolean`，只认 `"true"`；数字只接受 1/0，其它抛异常 |
| `JSONObject.getBoolean` | `"true"`（忽略大小写）或 `"1"` 为 true；数字 `intValue()==1` |
| `TypeUtils.parseBoolean(byte[]/char[])`（CSV 用） | 单字符 `'1'`/`'Y'` 或 4 字符 `true`（忽略大小写）为 true |

本项目从 1.x 迁移到 2.x 时，把调用点机械替换成 `TypeUtils.toBoolean`，
恰好挑了**不认 `"1"` 也不认 `Y/T/F/N`** 的那条路径，低代码平台里以
`"1"/"0"` 存储的开关类配置静默失效：Excel 模板必填校验不触发、数据源开关
关闭、`FieldReaderBool` 反序列化 Boolean 字段也把 `"1"` 读成 false。
这类问题没有异常、没有日志，排查成本很高。

### 本次改动

不再"照抄 JSONObject 的简陋规则"，而是把判断逻辑一次性补全并收敛到
`TypeUtils.parseBoolean(String)` 这一个地方：

- **true**：`1`、`t`、`y`、`true`、`yes`、`on`
- **false**：`0`、`f`、`n`、`false`、`no`、`off`
- **全部忽略大小写、允许前后空白**；`null`/空串/`"null"` → null；
  数字 `intValue()==1`；未识别字符串仍返回 false（保持 2.x 宽容语义，
  比 1.x 抛异常更安全）；不支持的类型仍抛 `JSONException`。
- `toBoolean` → `parseBoolean(String)`，`toBooleanValue` → `toBoolean`，
  `JSONObject.getBoolean` → `toBoolean`，CSV 的两个 `parseBoolean` 重载
  → `parseBoolean(String)`。库内从三套语义变成一套。

改动文件：

- `core/src/main/java/com/alibaba/fastjson2/util/TypeUtils.java`
- `core/src/main/java/com/alibaba/fastjson2/JSONObject.java`
- `core/src/test/java/com/alibaba/fastjson2/util/TypeUtilsBooleanTest.java`（新增）

补丁文件：`0001-fix-unify-boolean-conversion-semantics.patch`

---

## 本地提交方式（**当前按要求暂不推送**，材料备好后再执行）

```bash
# 在自己的 fork 上，基于官方 main 应用补丁
git clone https://github.com/<your-account>/fastjson2.git
cd fastjson2
git remote add upstream https://github.com/alibaba/fastjson2.git
git fetch upstream
git checkout -b fix/typeutils-boolean-consistency upstream/main
git apply --3way /path/to/0001-fix-unify-boolean-conversion-semantics.patch
git add -A && git commit -m "fix: unify boolean conversion semantics and accept 1.x-compatible literals"
git push origin fix/typeutils-boolean-consistency

# 然后创建 PR（任选其一）
gh pr create --repo alibaba/fastjson2 --base main \
  --head <your-account>:fix/typeutils-boolean-consistency \
  --title "Unify boolean conversion semantics and accept 1.x-compatible literals" \
  --body-file PR_DESCRIPTION.md
# 或打开 https://github.com/alibaba/fastjson2/compare/main...<your-account>:fix/typeutils-boolean-consistency
```

> 当前机器 `https://github.com` 的 git/网页访问被本地代理拒绝（CONNECT 502），
> 且 `~/.git-credentials` 只保存了内网 gitea 凭据，没有 GitHub PAT；
> `api.github.com` 可匿名读取，但创建 fork / 推送分支 / 开 PR 都需要认证。
> 本次按用户要求**不推送 PR**：先把 1.x 证据和判断逻辑补全，待确认后再提交。

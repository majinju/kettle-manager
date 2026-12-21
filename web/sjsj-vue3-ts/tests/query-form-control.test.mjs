/**
 * 工单 #59 回归用例：查询/搜索表单中大组件必须降级为普通单行输入框。
 *
 * 运行：node tests/query-form-control.test.mjs
 * 断言对象：src/utils/fieldSemantic.ts 导出的 resolveQueryRender(field, fallback)
 * 大内容字段（日志/大文本/JSON/编辑器等）在查询区一律返回 '$input'，
 * 非大内容字段保持调用方原有控件（fallback）不变。
 */
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import Module from 'node:module';
import ts from 'typescript';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const src = path.join(root, 'src/utils/fieldSemantic.ts');
const js = ts.transpileModule(fs.readFileSync(src, 'utf8'), {
  compilerOptions: {
    module: ts.ModuleKind.CommonJS,
    target: ts.ScriptTarget.ES2020
  }
}).outputText;
const mod = new Module(src);
mod.filename = src;
mod.paths = Module._nodeModulePaths(path.dirname(src));
mod._compile(js, src);
const { resolveQueryRender } = mod.exports;

assert.equal(
  typeof resolveQueryRender,
  'function',
  '#59: fieldSemantic.ts 必须导出 resolveQueryRender(field, fallback)'
);

const largeCases = [
  [{ kjlx: '$textarea' }, '$textarea', '日志/大文本'],
  [{ kjlx: 'textarea' }, '$textarea', '大文本别名'],
  [{ kjlx: 'json' }, 'MyMarkDown', 'JSON'],
  [{ kjlx: 'jsoneditor' }, 'MyMarkDown', 'JSON 编辑器'],
  [{ kjlx: 'MyJsonEditor' }, 'MyMarkDown', 'JSON 编辑器别名'],
  [{ kjlx: 'MyEditor' }, 'MyMarkDown', '富文本编辑器'],
  [{ kjlx: 'MyMixEditor' }, 'MyMarkDown', '混合编辑器'],
  [{ kjlx: 'MyMarkDown' }, 'MyMarkDown', 'Markdown 编辑器'],
  [{ kjlx: 'MyDocument' }, 'MyMarkDown', '文档编辑器']
];
for (const [field, fallback, name] of largeCases) {
  assert.equal(
    resolveQueryRender(field, fallback),
    '$input',
    `#59 ${name}(${field.kjlx}) 在查询区应降级为普通输入框`
  );
}

const keepCases = [
  [{ kjlx: '$select' }, 'MySelect'],
  [{ kjlx: '$radio' }, 'MyCheckbox'],
  [{ kjlx: 'ElDatePicker' }, 'ElDatePicker'],
  [{ kjlx: 'ElInputNumber' }, 'MyNumPicker'],
  [{ kjlx: '$input' }, '$input']
];
for (const [field, fallback] of keepCases) {
  assert.equal(
    resolveQueryRender(field, fallback),
    fallback,
    `#59 非大组件 ${field.kjlx} 应保持原控件 ${fallback}`
  );
}

console.log('PASS #59 查询表单大组件降级用例：全部通过');

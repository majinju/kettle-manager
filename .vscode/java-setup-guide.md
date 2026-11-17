# VSCode Java开发环境配置指南

## 插件安装

1. 打开VSCode，点击左侧的扩展图标（或按`Ctrl+Shift+X`）
2. 在搜索框中输入插件名称并安装：
   - Java Extension Pack (vscjava.vscode-java-pack)
   - Language Support for Java (redhat.java)
   - Debugger for Java (vscjava.vscode-java-debug)
   - Maven for Java (vscjava.vscode-maven)
   - Test Runner for Java (vscjava.vscode-java-test)
   - Java Dependency Viewer (vscjava.vscode-java-dependency)
   - Lombok Annotations Support (vscjava.vscode-lombok)
   - Spring Boot Extension Pack (vmware.vscode-boot-dev-pack)
   - CheckStyle for Java (shengchen.vscode-checkstyle)
   - GitLens (eamodio.gitlens)

## 配置说明

### settings.json 主要配置项说明

1. **Java运行时配置**：
   ```json
   "java.home": "${env:JAVA_HOME}",
   "java.configuration.runtimes": [
     {
       "name": "JavaSE-1.8",
       "path": "${env:JAVA_HOME}",
       "default": true
     }
   ]
   ```
   确保VSCode使用正确的Java 1.8运行时。

2. **代码补全配置**：
   ```json
   "java.completion.favoriteStaticMembers": [
     "org.junit.Assert.*",
     "org.junit.jupiter.api.Assertions.*",
     "java.util.Objects.requireNonNull",
     "java.util.Arrays.*"
   ]
   ```
   添加常用静态方法到代码补全列表。

3. **代码格式化配置**：
   ```json
   "java.format.settings.url": "https://raw.githubusercontent.com/google/styleguide/gh-pages/eclipse-java-google-style.xml",
   "java.format.settings.profile": "GoogleStyle"
   ```
   使用Google Java代码风格。

4. **保存时自动操作**：
   ```json
   "[java]": {
     "editor.formatOnSave": true,
     "editor.codeActionsOnSave": {
       "source.organizeImports": true
     }
   }
   ```
   保存时自动格式化代码并整理导入语句。

## 如何使用

1. **导入Maven项目**：
   - 打开VSCode命令面板（`Ctrl+Shift+P`）
   - 运行"Maven: Import Maven Projects"

2. **调试Java代码**：
   - 在代码中设置断点
   - 点击调试图标，选择"Debug Java"

3. **运行测试**：
   - 在测试类中点击"Run Test"按钮
   - 或在命令面板运行"Java: Run All Tests"

4. **格式化代码**：
   - 使用快捷键`Shift+Alt+F`
   - 或启用了保存时自动格式化

希望这个配置能帮助您在VSCode中获得良好的Java开发体验！
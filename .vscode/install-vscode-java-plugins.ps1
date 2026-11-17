# VSCode Java插件自动安装脚本

# 检查VSCode是否可用
if (-not (Get-Command 'code' -ErrorAction SilentlyContinue)) {
    Write-Host "错误: 未找到VSCode命令行工具。请确保VSCode已安装并添加到系统PATH中。" -ForegroundColor Red
    exit 1
}

# 从extensions.json读取插件列表
$extensionsFile = Join-Path $PSScriptRoot "extensions.json"
if (-not (Test-Path $extensionsFile)) {
    Write-Host "错误: 未找到插件配置文件 $extensionsFile" -ForegroundColor Red
    exit 1
}

try {
    $extensionsData = Get-Content -Path $extensionsFile -Encoding UTF8 | ConvertFrom-Json
    $plugins = $extensionsData.recommendations

    if (-not $plugins -or $plugins.Length -eq 0) {
        Write-Host "警告: 未在配置文件中找到推荐插件列表" -ForegroundColor Yellow
        exit 0
    }

    Write-Host "开始安装VSCode Java开发插件..."
    Write-Host "共需安装 $($plugins.Length) 个插件"

    # 安装每个插件
    $successCount = 0
    $failCount = 0
    $failedPlugins = @()

    foreach ($plugin in $plugins) {
        Write-Host "正在安装: $plugin"
        try {
            code --install-extension $plugin --force
            if ($LASTEXITCODE -eq 0) {
                Write-Host "成功安装: $plugin" -ForegroundColor Green
                $successCount++
            } else {
                Write-Host "安装失败: $plugin (退出码: $LASTEXITCODE)" -ForegroundColor Red
                $failCount++
                $failedPlugins += $plugin
            }
        } catch {
            Write-Host "安装失败: $plugin - $($_.Exception.Message)" -ForegroundColor Red
            $failCount++
            $failedPlugins += $plugin
        }
    }

    Write-Host "`n安装结果摘要:" -ForegroundColor Yellow
    Write-Host "成功安装: $successCount 个插件"
    Write-Host "安装失败: $failCount 个插件"

    if ($failedPlugins.Length -gt 0) {
        Write-Host "`n安装失败的插件列表:" -ForegroundColor Red
        $failedPlugins | ForEach-Object { Write-Host "- $_" }
    }
} catch {
    Write-Host "处理插件配置文件时出错: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

Write-Host "`n脚本执行完成。" -ForegroundColor Blue
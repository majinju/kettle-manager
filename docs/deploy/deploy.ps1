# ============================================================
# sjsj 本地部署脚本（Windows，唯一本地侧脚本）
# 合并自原 cloudctl.ps1，职责：本地构建 -> 归集 dist -> 上传服务器 -> 调用服务器 deploy.sh
# 服务器侧脚本为同目录 deploy.sh（原 cloudctl.sh + docker/deploy.sh 合并版）。
#
# dist 目录结构（<项目根>/dist）：
#   app/ gateway/ admin/ web/(dist + mobile/) infra/ monitor/ seata/ kafka/ docs/ scripts/ _packages/
#
# 用法（默认参数即可完成常用部署，基础功能无需显式参数名）：
#   .\deploy.ps1                                      默认 status：查看远端状态
#   .\deploy.ps1 stage                                只归集，查看 dist 内容（-Action 为首个参数可省略）
#   .\deploy.ps1 pack                                 构建+归集+打离线部署包
#   .\deploy.ps1 deploy                               构建+上传+远端部署 ys（默认 Server=192.168.1.25、Env=ys、Target=all）
#   .\deploy.ps1 deploy -Env my                       部署 my（远端根 /data/sjds-my、mode=my、宿主3306、cloud全套）
#   .\deploy.ps1 deploy -Target app,web               只部署指定组件
#   .\deploy.ps1 status | start | stop | restart      远端生命周期
#   .\deploy.ps1 bbqh -OldVersion 0.4.0-SNAPSHOT -NewVersion 0.5.0-SNAPSHOT  版本切换
#   .\deploy.ps1 zip                                  打包部署物料为 target/sjsj.zip
#   .\deploy.ps1 verify -TestBaseUrl https://trimdata.cn:2001/sjds-ht   运行部署冒烟测试
#
# 参数（均有合理默认，按需覆盖）：
#   -Action   stage|build|pack|upload|deploy|start|stop|restart|status|verify|logs|destroy|clean|bbqh|zip（默认 status）
#   -Target   组件名逗号分隔：app,gateway,admin,web（默认 all）
#   -Env   ys|my（默认 ys）：决定远端根与部署模式；ys=/data/sjds-ys、my=/data/sjds-my
#   -Server/-User/-RemoteRoot   远端连接（默认 192.168.1.25/root/，RemoteRoot 由 Env 推导，可显式覆盖）
#   -SkipBuild/-SkipWeb  跳过构建 / 不处理前端
#   -OldVersion/-NewVersion  bbqh 用
#   -TestBaseUrl/-TestUser/-TestPassword/-TestCaptcha  部署冒烟测试参数，优先读同名环境变量
# ============================================================
param(
    [Parameter(Position=0)]
    [ValidateSet('stage','build','pack','upload','deploy','start','stop','restart','status','verify','logs','destroy','clean','bbqh','zip')]
    [string]$Action = 'status',
    [string]$Target = 'all',
    [string]$Server = '192.168.1.25',
    [string]$User = 'root',
    [string]$Env = 'ys',
    [string]$RemoteRoot = '',
    [switch]$SkipBuild,
    [switch]$SkipWeb,
    [string]$OldVersion,
    [string]$NewVersion,
    [string]$TestBaseUrl,
    [string]$TestFrontUrl,
    [string]$TestUser,
    [string]$TestPassword,
    [string]$TestCaptcha
)

$ErrorActionPreference = 'Stop'

# ---------- 环境常量（主应用 Boot4 需 JDK27；笔记本仅盘符改 D:，其余与 25pc 一致） ----------
$JDK      = 'D:\devtool\jdk27_win64'
$Maven    = 'D:\devtool\apache-maven-3.8.6\bin\mvn.cmd'
$Repo     = 'F:\repository'

# 项目根目录（脚本位于 <root>/docs/deploy）
$Root     = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$Dist     = Join-Path $Root 'dist'
$Packages = Join-Path $Dist '_packages'

# 环境推导：ys=/data/sjds-ys、my=/data/sjds-my；-RemoteRoot 可显式覆盖
if (-not $RemoteRoot) {
    $RemoteRoot = if ($Env -eq 'my') { '/data/sjds-my' } else { '/data/sjds-ys' }
}

$Projects = @{
    app     = Join-Path $Root 'services\sjsj'
    gateway = Join-Path $Root 'services\sjsj-gateway'
    admin   = Join-Path $Root 'services\sjsj-admin'
    web     = Join-Path $Root 'web\sjsj-vue3-ts'
    mobile  = Join-Path $Root 'web\sjsj-mobile'
}
$Statics  = @{
    infra   = (Join-Path $Root 'docs\deploy\cloud')
    monitor = (Join-Path $Root 'docs\deploy\monitor')
    seata   = (Join-Path $Root 'docs\deploy\seata')
    kafka   = (Join-Path $Root 'docs\deploy\kafka')
}

function Log($msg) { Write-Host "[deploy] $msg" -ForegroundColor Cyan }

function Build-Maven($project, $name) {
    Log "构建 $name（JDK: $JDK）"
    $env:JAVA_HOME = $JDK
    # 离线 + 指定本地仓库；不依赖已废弃的 -llr（Maven 3.9.9 会报错）
    & $Maven -f "$project\pom.xml" clean package '-DskipTests' "-Dmaven.repo.local=$Repo" '-o'
    if ($LASTEXITCODE -ne 0) { throw "构建失败：$name" }
}

function Ensure-Dir($p) { if (-not (Test-Path $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null } }

function Prune-OldArchives($dir, $prefix) {
    $olds = Get-ChildItem -Path $dir -Directory -Filter "$prefix*" -ErrorAction SilentlyContinue | Sort-Object Name -Descending
    if ($olds.Count -gt 1) {
        $archiveRoot = Join-Path $Root 'dist_prev_archives'
        Ensure-Dir $archiveRoot
        $olds | Select-Object -Skip 1 | ForEach-Object {
            $target = Join-Path $archiveRoot ("$($_.Parent.Name)_" + $_.Name + '_' + (Get-Date -Format 'HHmmss'))
            Log "移出旧归档：$($_.FullName) -> $target"
            Move-Item $_.FullName $target -Force -ErrorAction SilentlyContinue
        }
    }
}

function Copy-To($src, $dst) {
    if (-not (Test-Path $src)) { Log "跳过（不存在）：$src"; return }
    if (Test-Path $dst) {
        $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        Move-Item $dst "$dst.old_$stamp"
        Prune-OldArchives (Split-Path $dst -Parent) ((Split-Path $dst -Leaf) + '.old_')
    }
    Ensure-Dir $dst
    Copy-Item "$src\*" $dst -Recurse -Force
}

function Stage-App {
    $p = $Projects.app
    if (-not $SkipBuild) { Build-Maven $p 'sjsj' }
    $out = Join-Path $Dist 'app'; Ensure-Dir $out
    Copy-Item "$p\target\sjsj-*.jar" "$out\sjsj.jar" -Force
    Copy-Item "$p\src\main\resources\application*.yaml" $out -Force
    Copy-Item (Join-Path $Root 'docs\deploy\sjsj\dockerfile') "$out\Dockerfile" -Force -ErrorAction SilentlyContinue
    Copy-Item (Join-Path $Root 'docs\deploy\sjsj\docker-compose-cloud.yml') "$out\docker-compose.yml" -Force -ErrorAction SilentlyContinue
    # 作业图/转换图中文字体：随部署物料上传，Dockerfile 的 COPY fonts/ 依赖此目录
    Copy-To (Join-Path $Root 'docs\deploy\sjsj\fonts') (Join-Path $out 'fonts')
    if (Test-Path "$out\lib") {
        $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'; Move-Item "$out\lib" "$out\lib.old_$stamp"; Prune-OldArchives $out 'lib.old_'
    }
    if (Test-Path "$p\target\ext-lib") { Copy-Item "$p\target\ext-lib" "$out\lib" -Recurse -Force }
    Log "已归档 app -> $out"
}

function Stage-Gateway {
    $p = $Projects.gateway
    if (-not $SkipBuild) { Build-Maven $p 'sjsj-gateway' }
    $out = Join-Path $Dist 'gateway'; Ensure-Dir $out
    Copy-Item "$p\target\sjsj-gateway-*.jar" "$out\sjsj-gateway.jar" -Force
    Copy-Item "$p\Dockerfile","$p\docker-compose.yml" $out -Force -ErrorAction SilentlyContinue
    Log "已归档 gateway -> $out"
}

function Stage-Admin {
    $p = $Projects.admin
    if (-not $SkipBuild) { Build-Maven $p 'sjsj-admin' }
    $out = Join-Path $Dist 'admin'; Ensure-Dir $out
    Copy-Item "$p\target\sjsj-admin-*.jar" "$out\sjsj-admin.jar" -Force
    Copy-Item "$p\Dockerfile","$p\docker-compose.yml" $out -Force -ErrorAction SilentlyContinue
    Log "已归档 admin -> $out"
}

function Stage-Web {
    if ($SkipWeb) { return }
    $p = $Projects.web
    if (-not (Test-Path $p)) { Log "未找到前端项目，跳过"; return }
    if (-not $SkipBuild) {
        Log '构建前端（pnpm）'
        Push-Location $p
        try {
            if (-not (Test-Path (Join-Path $p 'node_modules'))) { pnpm install; if ($LASTEXITCODE -ne 0) { throw '前端依赖安装失败' } }
            pnpm build; if ($LASTEXITCODE -ne 0) { throw '前端构建失败' }
        } finally { Pop-Location }
    }
    $out = Join-Path $Dist 'web'; Ensure-Dir $out
    if (Test-Path "$out\dist") {
        $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'; Move-Item "$out\dist" "$out\dist.old_$stamp"; Prune-OldArchives $out 'dist.old_'
    }
    Ensure-Dir "$out\dist"
    Copy-Item "$p\dist\*" "$out\dist" -Recurse -Force
    Copy-Item "$p\deploy\nginx.conf" $out -Force -ErrorAction SilentlyContinue
    Copy-Item "$p\deploy\docker-compose.yml" $out -Force -ErrorAction SilentlyContinue

    $mp = $Projects.mobile
    if (Test-Path $mp) {
        if (-not $SkipBuild) {
            Log '构建移动 H5（uni-app）'
            Push-Location $mp
            try {
                if (-not (Test-Path (Join-Path $mp 'node_modules'))) { npm install --no-audit --no-fund; if ($LASTEXITCODE -ne 0) { throw '移动 H5 依赖安装失败' } }
                npm run build:h5; if ($LASTEXITCODE -ne 0) { throw '移动 H5 构建失败' }
            } finally { Pop-Location }
        }
        $h5 = Join-Path $mp 'dist\build\h5'
        if (Test-Path $h5) { Ensure-Dir "$out\dist\mobile"; Copy-Item "$h5\*" "$out\dist\mobile" -Recurse -Force; Log '已归档 mobile H5 -> web/dist/mobile' }
    }
    Log "已归档 web -> $out"
}

function Stage-Statics {
    foreach ($name in $Statics.Keys) { Copy-To $Statics[$name] (Join-Path $Dist $name) }
    Copy-To (Join-Path $Root 'docs\dev\学习') (Join-Path $Dist 'docs')
    $scripts = Join-Path $Dist 'scripts'; Ensure-Dir $scripts
    Copy-Item (Join-Path $PSScriptRoot 'deploy.sh') (Join-Path $scripts 'deploy.sh') -Force
    Copy-Item (Join-Path $PSScriptRoot 'deploy.sh') (Join-Path $Dist 'deploy.sh') -Force
    Log '已归档 infra / monitor / seata / kafka / docs / scripts'
}

function Stage-Selected {
    $t = $Target.Split(',') | ForEach-Object { $_.Trim().ToLower() }
    Ensure-Dir $Dist
    if ($t -contains 'all' -or $t -contains 'app')     { Stage-App }
    if ($t -contains 'all' -or $t -contains 'gateway') { Stage-Gateway }
    if ($t -contains 'all' -or $t -contains 'admin')   { Stage-Admin }
    if ($t -contains 'all' -or $t -contains 'web')     { Stage-Web }
    if ($t -contains 'all') { Stage-Statics }
}

function Upload-Component($name) {
    $src = Join-Path $Dist $name
    if (-not (Test-Path $src)) { Log "跳过 $name（$src 不存在，先执行 -Action stage）"; return }
    $remote = "$RemoteRoot/$name"
    Log "上传 $name -> ${User}@${Server}:$remote"
    ssh "${User}@${Server}" "mkdir -p $remote"
    if ($name -eq 'web') { ssh "${User}@${Server}" "rm -rf $remote/dist" }
    if ($name -eq 'app') { ssh "${User}@${Server}" "rm -rf $remote/lib" }
    scp -r "$src\*" "${User}@${Server}:$remote/"
}

function Upload-Selected {
    if ($Target -match 'all') {
        foreach ($n in @('app','gateway','admin','web','infra','monitor','seata','kafka','docs','scripts')) { Upload-Component $n }
    } else {
        foreach ($n in ($Target.Split(',') | ForEach-Object { $_.Trim().ToLower() })) { Upload-Component $n }
    }
    # .gitattributes 保证 checkout 的 shell 脚本已是 LF，直接上传，无需手工转换
    scp (Join-Path $PSScriptRoot 'deploy.sh') "${User}@${Server}:$RemoteRoot/deploy.sh"
    ssh "${User}@${Server}" "chmod +x $RemoteRoot/deploy.sh"
    # 上传编排文件：默认标准 compose；my 模式额外上传独立 my compose（容器名/端口隔离）
    scp (Join-Path $PSScriptRoot 'docker-compose.yml') "${User}@${Server}:$RemoteRoot/docker-compose.yml"
    if ($Env -eq 'my') {
        scp (Join-Path $PSScriptRoot 'docker-compose-my.yml') "${User}@${Server}:$RemoteRoot/docker-compose-my.yml"
    }
}

function Invoke-Remote($remoteAction, $remoteTarget) {
    $cmd = "bash $RemoteRoot/deploy.sh $remoteAction $remoteTarget"
    Log "远端执行：$cmd"
    ssh "${User}@${Server}" $cmd
}

function Invoke-DeployTests {
    $baseUrl = if ($TestBaseUrl) { $TestBaseUrl } else { $env:SJSJ_TEST_BASE_URL }
    $testUser = if ($TestUser) { $TestUser } else { $env:SJSJ_TEST_USER }
    $testPassword = if ($TestPassword) { $TestPassword } else { $env:SJSJ_TEST_PASSWORD }
    $testCaptcha = if ($TestCaptcha) { $TestCaptcha } else { $env:SJSJ_TEST_CAPTCHA }
    $frontUrl = if ($TestFrontUrl) { $TestFrontUrl } else { $env:SJSJ_TEST_FRONT_URL }
    if (-not $baseUrl) {
        $baseUrl = if ($RemoteRoot -match 'my') { 'http://192.168.1.25:8191/sjds-ht' } else { 'http://192.168.1.25:8091/sjds-ht' }
    }
    if (-not $testUser -or -not $testPassword) {
        Log "未配置测试账号（SJSJ_TEST_USER/SJSJ_TEST_PASSWORD），部署测试将按框架约定跳过；正式发布请提供临时账号"
    }
    Log "部署冒烟测试：$baseUrl"
    $env:JAVA_HOME = $JDK
    $env:PATH = "$JDK\bin;$env:PATH"
    # 系统化回归：DeploySmokeTest(核心链路) + SystematicSmokeTest(测试点表格全覆盖,数据驱动32+用例)
    & $Maven -f "$Root\pom.xml" -o -ntp -pl services/sjsj "-Dmaven.repo.local=$Repo" '-Dtest=DeploySmokeTest,SystematicSmokeTest' "-Dsjsj.test.base-url=$baseUrl" "-Dsjsj.test.front-url=$frontUrl" "-Dsjsj.test.user=$testUser" "-Dsjsj.test.password=$testPassword" "-Dsjsj.test.captcha=$testCaptcha" test
    if ($LASTEXITCODE -ne 0) { throw "部署后测试失败" }
}

function Pack-Dist {
    Ensure-Dir $Packages
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $file = Join-Path $Packages "sjsj-cloud-$stamp.tar.gz"
    Log "打包离线部署包：$file"
    tar -czf $file --exclude '_packages' --exclude '*.old_*' --exclude '*_prev_*' -C $Dist .
    if ($LASTEXITCODE -ne 0) { throw '打包失败' }
    Log "完成，大小 $([math]::Round((Get-Item $file).Length / 1MB, 1)) MB"
}

function Do-Bbqh {
    if (-not $OldVersion -or -not $NewVersion) { throw 'bbqh 需要 -OldVersion 和 -NewVersion' }
    Log "版本切换 $OldVersion -> $NewVersion"
    $poms = @('my-parent','myutils','myutils-kettle','myutils-spring-boot-starter','sjsj') | ForEach-Object { Join-Path $Root "$_\pom.xml" }
    foreach ($f in @((Join-Path $PSScriptRoot 'deploy.ps1'),(Join-Path $PSScriptRoot 'deploy.sh')) + $poms) {
        if (Test-Path $f) { (Get-Content $f -Raw) -replace [regex]::Escape($OldVersion), $NewVersion | Set-Content $f -NoNewline }
    }
}

function Do-Zip {
    $out = Join-Path $Root 'target\sjsj.zip'; Ensure-Dir (Split-Path $out)
    Log "打包部署物料到 $out"
    $stageDir = Join-Path $Root 'docs\deploy'
    tar -czf $out -C $stageDir docker-compose.yml .env.example deploy.sh 部署手册.md
    Log "完成：$out"
}

switch ($Action) {
    'stage'  { $SkipBuild = $true; Stage-Selected }
    'build'  { Stage-Selected }
    'clean'  { if (Test-Path $Dist) { Remove-Item $Dist -Recurse -Force }; Log '已清空本地 dist' }
    'pack'   { Stage-Selected; Pack-Dist }
    'upload' { Stage-Selected; Upload-Selected }
    'deploy' { Stage-Selected; Upload-Selected; Invoke-Remote 'oneclick' $Env; Invoke-DeployTests }
    'verify' { Invoke-DeployTests; Invoke-Remote 'verify' $Target }
    'bbqh'   { Do-Bbqh }
    'zip'    { Do-Zip }
    'start'  { Invoke-Remote $Action $Env }
    'restart'{ Invoke-Remote $Action $Env }
    default  { Invoke-Remote $Action $Target }
}
Log '完成'

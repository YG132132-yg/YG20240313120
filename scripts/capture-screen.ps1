# 用法：
# 1. 在 DevEco Studio 中启动模拟器/真机并运行《雾港灯塔》
# 2. 手动操作到目标界面后执行：
#    powershell -ExecutionPolicy Bypass -File scripts\capture-screen.ps1 -Name 02-story
# 截图会保存到 docs\screenshots\<Name>.png
param(
    [Parameter(Mandatory = $true)]
    [string]$Name
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$hdc = "D:\DevEco\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
$outDir = Join-Path $repoRoot "docs\screenshots"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

if (-not (Test-Path $hdc)) {
    throw "未找到 hdc.exe，请检查 DevEco SDK 路径：$hdc"
}

$targets = & $hdc list targets
if ($targets -match "\[Empty\]" -or $targets.Trim().Length -eq 0) {
    throw "当前没有已连接的 HarmonyOS 设备或模拟器，请先在 DevEco Studio 中启动设备。"
}

$safeName = ($Name -replace '[^a-zA-Z0-9_\-]', '_')
$remotePath = "/data/local/tmp/$safeName.jpeg"
$localPath = Join-Path $outDir "$safeName.jpg"

& $hdc shell "snapshot_display -f $remotePath"
if ($LASTEXITCODE -ne 0) {
    throw "截图命令执行失败，请确认应用已在设备前台运行。"
}

& $hdc file recv $remotePath $localPath
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $localPath)) {
    throw "截图文件拉取失败：$remotePath"
}

Write-Host "SAVED $localPath"

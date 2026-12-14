# 启动 Web 预览（热重载）
# 用法：在 apps\memo_flutter 目录下执行  .\preview.ps1
# 起来后浏览器打开 http://localhost:8080
# 改完代码在这个终端里按 r 热重载、按 R 重启、按 q 退出

$ErrorActionPreference = "Stop"
$OutputEncoding = [Console]::OutputEncoding = [Text.Encoding]::UTF8

$env:JAVA_HOME = "E:\devkit\jdk17"
$env:ANDROID_HOME = "E:\devkit\android-sdk"
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"

Set-Location $PSScriptRoot

Write-Host "预览地址 http://localhost:8080" -ForegroundColor Cyan
Write-Host "浏览器里按 F12 → 点手机图标 → 选 430 x 932 看移动端效果" -ForegroundColor Cyan
Write-Host "改完代码在这个窗口按 r 热重载" -ForegroundColor Cyan
Write-Host ""

& "E:\devkit\flutter\bin\flutter.bat" run -d web-server --web-port 8080 --web-hostname 127.0.0.1

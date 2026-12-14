# 一键打出签名 APK（Windows PowerShell）
# 用法：先在当前 shell 设置 $env:DEEPSEEK_API_KEY，再在 apps\memo_flutter 目录下执行 .\build.ps1
# 密钥只从环境变量注入，不要写进本脚本或任何仓库文件。
# 产物：build\app\outputs\flutter-apk\app-arm64-v8a-release.apk（主流手机用这个）

$ErrorActionPreference = "Stop"
$OutputEncoding = [Console]::OutputEncoding = [Text.Encoding]::UTF8

$env:JAVA_HOME = "E:\devkit\jdk17"
$env:ANDROID_HOME = "E:\devkit\android-sdk"
$env:ANDROID_SDK_ROOT = "E:\devkit\android-sdk"
$env:GRADLE_USER_HOME = "E:\devkit\gradle-home"
$env:PUB_HOSTED_URL = "https://pub.flutter-io.cn"
$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"

Set-Location $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($env:DEEPSEEK_API_KEY)) {
    Write-Host "缺少 DEEPSEEK_API_KEY 环境变量；请先在当前 shell 设置后再构建（不要把 Key 写进脚本或仓库）。" -ForegroundColor Red
    exit 1
}

# 仓库里的 wrapper 指向官方 https 地址（CI 用）；本机有离线包时临时换回 file://，构建完还原
$wrapperProps = Join-Path $PSScriptRoot "android\gradle\wrapper\gradle-wrapper.properties"
$offlineZip = "E:\devkit\downloads\gradle-9.5.0-all.zip"
$originalWrapper = $null
if ((Test-Path $offlineZip) -and (Test-Path $wrapperProps)) {
    $originalWrapper = [IO.File]::ReadAllText($wrapperProps)
    if ($originalWrapper -match "services\.gradle\.org") {
        $patched = [Text.RegularExpressions.Regex]::Replace(
            $originalWrapper,
            "distributionUrl=.*",
            "distributionUrl=file\:///E:/devkit/downloads/gradle-9.5.0-all.zip"
        )
        [IO.File]::WriteAllText($wrapperProps, $patched, (New-Object Text.ASCIIEncoding))
    } else {
        $originalWrapper = $null
    }
}

try {
    & "E:\devkit\flutter\bin\flutter.bat" pub get
    & "E:\devkit\flutter\bin\flutter.bat" build apk --release --split-per-abi --dart-define="DEEPSEEK_API_KEY=$($env:DEEPSEEK_API_KEY)"
    $code = $LASTEXITCODE
} finally {
    if ($null -ne $originalWrapper) {
        [IO.File]::WriteAllText($wrapperProps, $originalWrapper, (New-Object Text.ASCIIEncoding))
    }
}

if ($code -ne 0) {
    Write-Host "构建失败" -ForegroundColor Red
    exit $code
}

$dir = Join-Path $PSScriptRoot "build\app\outputs\flutter-apk"
Get-ChildItem $dir -Filter "*.apk" | ForEach-Object {
    Write-Host ("{0,-40} {1,7:N2} MB" -f $_.Name, ($_.Length / 1MB)) -ForegroundColor Green
}

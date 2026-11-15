# setup_octave.ps1 - Windows 一键准备 GNU Octave 环境
#
# 用法 (由 AI 用 PowerShell 工具调用, 或在用户自己的终端里跑):
#   powershell -ExecutionPolicy Bypass -File setup_octave.ps1 -Check
#   powershell -ExecutionPolicy Bypass -File setup_octave.ps1 -Apply
#   powershell -ExecutionPolicy Bypass -File setup_octave.ps1 -Apply -Mirror
#
# 注意: Windows 默认执行策略会禁止直接运行 .ps1,
#       必须带 -ExecutionPolicy Bypass(不改系统策略, 仅本次生效)。
#
# 设计原则:
#   1) 默认只读(-Check), 绝不擅自下载/安装/改 PATH
#   2) -Apply 才动系统, 且先打印将要执行的命令再执行
#   3) 安装耗时可能超过 10 分钟(包体 ~526MB), 若 AI 的执行环境有超时限制,
#      改用 -Check 生成命令后交给用户在自己的终端执行
#
# 合规: GNU Octave 为 GPLv3 开源软件, 本脚本只调用官方/镜像下载地址,
#       不打包也不分发 Octave 二进制。MATLAB 为商业软件, 本脚本不涉及。

param(
    [switch]$Check,
    [switch]$Apply,
    [switch]$Mirror
)

# 未给任何开关时默认走 Check (只读安全)
if (-not $Check -and -not $Apply) { $Check = $true }

$ErrorActionPreference = 'Continue'
$TUNA = 'https://mirrors.tuna.tsinghua.edu.cn/gnu/octave/windows/'
$OFFICIAL = 'https://ftp.gnu.org/gnu/octave/windows/'

function Write-Section($t) {
    Write-Host ""
    Write-Host "======== $t ========"
}

function Test-Octave {
    # 1) PATH
    $cmd = Get-Command octave-cli -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command octave -ErrorAction SilentlyContinue }
    if ($cmd) {
        Write-Host "[OK]   found via PATH: $($cmd.Source)"
        try {
            $v = & $cmd.Source --version 2>$null | Select-Object -First 1
            Write-Host "[OK]   version: $v"
        } catch { Write-Host "[WARN] version probe failed" }
        return @{ ok = $true; bin = $cmd.Source; how = 'PATH' }
    }

    # 2) 已知安装位置扫描(很多用户装了但没加 PATH, 实测常见)
    $pats = @()
    $pats += "$env:ProgramFiles\GNU Octave\Octave-*\mingw64\bin\octave-cli.exe"
    $pats += "${env:ProgramFiles(x86)}\GNU Octave\Octave-*\mingw64\bin\octave-cli.exe"
    foreach ($d in @('C','D','E','F')) {
        $pats += "$d`:\opt\Octave\*\mingw64\bin\octave-cli.exe"
        $pats += "$d`:\Octave\*\mingw64\bin\octave-cli.exe"
        $pats += "$d`:\octave\*\mingw64\bin\octave-cli.exe"
    }
    foreach ($p in $pats) {
        if ([string]::IsNullOrWhiteSpace($p)) { continue }
        $hit = Get-Item -Path $p -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) {
            Write-Host "[OK]   found via SCAN: $($hit.FullName)"
            try {
                $v = & $hit.FullName --version 2>$null | Select-Object -First 1
                Write-Host "[OK]   version: $v"
            } catch { Write-Host "[WARN] version probe failed" }
            return @{ ok = $true; bin = $hit.FullName; how = 'SCAN' }
        }
    }

    Write-Host "[MISS] octave not found (neither in PATH nor in known install locations)"
    return @{ ok = $false; bin = ''; how = '' }
}

Write-Section "Octave environment check (Windows)"

$r = Test-Octave

if ($r.ok) {
    Write-Host ""
    if ($r.how -eq 'SCAN') {
        Write-Host "[TIP]  Octave installed but NOT on PATH - no config needed."
        Write-Host "       AI can call it directly via the absolute path below."
        Write-Host "ABSPATH=$($r.bin)"
    }
    Write-Host "RESULT: Octave already available."
    Write-Host "NEXT  : run setup_env.m inside Octave for a full health check:"
    Write-Host "        & `"$($r.bin)`" --eval `"setup_env()`""
    if ($Check) { exit 0 }
    Write-Host "(already installed, nothing to apply)"
    exit 0
}

# ---- 未安装 ----
Write-Host ""
Write-Host "Octave is NOT installed. Plan:"

if (Get-Command winget -ErrorAction SilentlyContinue) {
    Write-Host "  1) winget install GNU.Octave   (recommended, ~526MB download)"
    $plan = 'winget'
} else {
    Write-Host "  1) winget NOT available -> fall back to manual download"
    $plan = 'manual'
}

if ($Mirror -or $plan -eq 'manual') {
    Write-Host "     China mirror (faster): $TUNA"
    Write-Host "     Official            : $OFFICIAL"
} else {
    Write-Host "  (add -Mirror to use a China mirror if download is slow)"
}

if ($Check) {
    Write-Host ""
    Write-Host "RESULT: dry-run only, nothing changed."
    Write-Host "TO APPLY (user runs in own terminal, or AI with -Apply):"
    if ($plan -eq 'winget') {
        Write-Host "  winget install --id GNU.Octave -e --accept-source-agreements --accept-package-agreements"
    }
    Write-Host "  manual: download from $TUNA then run the installer"
    Write-Host ""
    Write-Host "NOTE: winget may report exit code 2 on some systems."
    Write-Host "      If that happens, download manually from the mirror above."
    exit 1
}

# ---- Apply ----
Write-Host ""
Write-Host ">>> Applying. This downloads ~526MB and may take 5-15 minutes."
Write-Host ">>> If this shell has a timeout, run the command below in your own terminal instead."
Write-Host ""

if ($plan -eq 'winget') {
    Write-Host "EXEC: winget install --id GNU.Octave -e --accept-source-agreements --accept-package-agreements"
    & winget install --id GNU.Octave -e --accept-source-agreements --accept-package-agreements
    $code = $LASTEXITCODE
    Write-Host "winget exit code: $code"
    if ($code -ne 0) {
        Write-Host "[WARN] winget failed (exit $code). Download manually:"
        Write-Host "       $TUNA"
        Write-Host "       (pick the newest octave-*-w64-installer.exe)"
        exit 2
    }
} else {
    Write-Host "winget unavailable. Download manually from:"
    Write-Host "  $TUNA"
    exit 2
}

Write-Host ""
Write-Host "Install finished. Verifying..."
$has2 = Test-Octave
if ($has2) {
    Write-Host "RESULT: OK. If 'octave-cli' is still not found, open a NEW terminal (PATH refresh)."
    exit 0
} else {
    Write-Host "RESULT: installed but not on PATH yet. Open a NEW terminal, or add manually:"
    Write-Host "        C:\\Program Files\\GNU Octave\\Octave-*\\mingw64\\bin"
    exit 3
}

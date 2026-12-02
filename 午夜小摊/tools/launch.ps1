# 统一启动脚本：run.bat / editor.bat / test.bat 都调用这里。
# 用法：
#   powershell -ExecutionPolicy Bypass -File tools\launch.ps1 -Mode game
#   -Mode editor      打开 Godot 编辑器
#   -Mode game        直接运行游戏
#   -Mode smoke       跑冒烟测试（需要带控制台的 Godot 才能看到输出）
#   -Mode screenshot  截一张当前主场景的图

param(
    [ValidateSet("game", "editor", "smoke", "screenshot")]
    [string]$Mode = "game",
    [string]$Out = ""
)

$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot

function Find-Godot {
    param([bool]$PreferConsole)

    $found = @()
    if ($env:GODOT -and (Test-Path $env:GODOT)) { $found += $env:GODOT }

    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($cmd) { $found += $cmd.Source }

    $local = Join-Path $project "Godot.exe"
    if (Test-Path $local) { $found += $local }

    foreach ($dir in @("$env:USERPROFILE\Desktop", "$env:USERPROFILE\Downloads", "$env:USERPROFILE\Godot", "C:\Program Files", "C:\Program Files (x86)")) {
        if (Test-Path $dir) {
            $found += Get-ChildItem $dir -Filter "Godot*.exe" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
        }
    }

    if ($found.Count -eq 0) {
        throw "找不到 Godot。请把环境变量 GODOT 指向 godot.exe，或把 Godot.exe 放到项目根目录。"
    }

    if ($PreferConsole) {
        $console = $found | Where-Object { $_ -match "_console\.exe$" } | Select-Object -First 1
        if ($console) { return $console }
    }
    $windowed = $found | Where-Object { $_ -notmatch "_console\.exe$" } | Select-Object -First 1
    if ($windowed) { return $windowed }
    return $found[0]
}

$preferConsole = ($Mode -eq "smoke")
$godot = Find-Godot -PreferConsole $preferConsole
Write-Host "Godot: $godot" -ForegroundColor DarkGray

switch ($Mode) {
    "game" {
        & $godot --path $project
    }
    "editor" {
        & $godot --path $project --editor
    }
    "smoke" {
        & $godot --path $project -s "res://tools/smoke_test.gd"
        if ($LASTEXITCODE -ne 0) {
            Write-Host "冒烟测试失败，退出码 $LASTEXITCODE" -ForegroundColor Red
            exit $LASTEXITCODE
        }
        Write-Host "`n--- 界面流程测试 ---" -ForegroundColor DarkGray
        & $godot --path $project -s "res://tools/flow_test.gd"
        if ($LASTEXITCODE -ne 0) {
            Write-Host "界面流程测试失败，退出码 $LASTEXITCODE" -ForegroundColor Red
            exit $LASTEXITCODE
        }
    }
    "screenshot" {
        if (-not $Out) { $Out = "user://shots/screenshot.png" }
        & $godot --path $project -s "res://tools/screenshot.gd" -- $Out
    }
}
param(
    [string]$GodotPath = ""
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$logRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("misterknight-quality-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
New-Item -ItemType Directory -Path $logRoot | Out-Null

if ([string]::IsNullOrWhiteSpace($GodotPath)) {
    $candidate = Get-Command godot, godot4 -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($candidate) {
        $GodotPath = $candidate.Source
    }
}

if ([string]::IsNullOrWhiteSpace($GodotPath) -or -not (Test-Path -LiteralPath $GodotPath)) {
    $GodotPath = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot_v4.8-stable_win64.exe" -File -Recurse -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}

if ([string]::IsNullOrWhiteSpace($GodotPath) -or -not (Test-Path -LiteralPath $GodotPath)) {
    throw "Godot 4.8 não foi encontrado. Informe -GodotPath."
}

function Invoke-GodotCheck {
    param(
        [string]$Name,
        [string[]]$Arguments
    )

    $logPath = Join-Path $logRoot "$Name.log"
    Write-Host "[quality] $Name"
    & $GodotPath @Arguments 2>&1 | Tee-Object -FilePath $logPath
    if ($LASTEXITCODE -ne 0) {
        throw "[$Name] falhou com código $LASTEXITCODE. Log: $logPath"
    }
}

Push-Location $repoRoot
try {
    Invoke-GodotCheck -Name "editor" -Arguments @("--headless", "--path", ".", "--editor", "--quit")
    Invoke-GodotCheck -Name "smoke" -Arguments @("--headless", "--path", ".", "res://tests/smoke_test.tscn")
    Invoke-GodotCheck -Name "integration-flow" -Arguments @("--headless", "--path", ".", "res://tests/integration_flow.tscn")
    Write-Host "[quality] OK — logs em $logRoot"
}
finally {
    Pop-Location
}

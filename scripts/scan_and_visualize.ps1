param(
    [Parameter(Mandatory = $true)][string]$Root,
    [double]$MinFileGB = 0.5,
    [int]$Top = 50,
    [string]$OutputDir = (Join-Path $env:TEMP 'disk_dashboard'),
    [switch]$NoOpen
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}

$ts = Get-Date -Format 'yyyyMMdd_HHmmss'
$driveTag = ($Root -replace '[:\\/]', '') -replace '\s+', '_'
if (-not $driveTag) { $driveTag = 'root' }

$jsonPath = Join-Path $OutputDir "scan_${driveTag}_${ts}.json"
$htmlPath = Join-Path $OutputDir "dashboard_${driveTag}_${ts}.html"

Write-Host "[1/3] Scanning $Root (MinFileGB=$MinFileGB, Top=$Top) ..." -ForegroundColor Cyan
$json = & "$PSScriptRoot\analyze_disk.ps1" -Root $Root -MinFileGB $MinFileGB -Top $Top
$json | Out-File -FilePath $jsonPath -Encoding utf8
Write-Host "      JSON saved: $jsonPath" -ForegroundColor DarkGray

Write-Host "[2/3] Generating dashboard ..." -ForegroundColor Cyan
& "$PSScriptRoot\generate_dashboard.ps1" -JsonPath $jsonPath -OutputPath $htmlPath | Out-Null
Write-Host "      HTML saved: $htmlPath" -ForegroundColor DarkGray

if (-not $NoOpen) {
    Write-Host "[3/3] Opening dashboard in default browser ..." -ForegroundColor Cyan
    Start-Process $htmlPath
} else {
    Write-Host "[3/3] Skipped opening (--NoOpen)" -ForegroundColor DarkGray
}

[pscustomobject]@{
    Root     = $Root
    JsonPath = $jsonPath
    HtmlPath = $htmlPath
}

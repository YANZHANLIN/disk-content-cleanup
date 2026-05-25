param(
    [Parameter(Mandatory = $true)][string]$JsonPath,
    [Parameter(Mandatory = $true)][string]$OutputPath,
    [string]$TemplatePath
)

$ErrorActionPreference = 'Stop'

if (-not $TemplatePath) {
    $TemplatePath = Join-Path (Split-Path $PSScriptRoot -Parent) 'assets\dashboard_template.html'
}

if (-not (Test-Path -LiteralPath $TemplatePath)) {
    throw "Template not found: $TemplatePath"
}

$scan = Get-Content -LiteralPath $JsonPath -Raw -Encoding UTF8 | ConvertFrom-Json

# Risk codes: 'low' | 'med' | 'high' | 'forbid'
# (translated to Chinese in the HTML template's JS layer)
function Get-FileRisk {
    param([string]$Path, [string]$Ext)
    $p = $Path.ToLower()
    $e = if ($Ext) { $Ext.ToLower() } else { '' }

    $forbidPatterns = @('recycle.bin', 'system volume information', '\windows\', '\program files', 'pagefile.sys', 'hiberfil.sys')
    foreach ($pat in $forbidPatterns) {
        if ($p -like "*$pat*") { return 'forbid' }
    }

    $highExts = @('.psd', '.psb', '.ai', '.3dm', '.blend', '.db', '.sqlite', '.dbf', '.shp', '.safetensors', '.ckpt', '.onnx', '.engine')
    if ($highExts -contains $e) { return 'high' }
    if ($p -like '*\.git\*') { return 'high' }
    if ($e -eq '.pdf' -and ($p -match 'portfolio|thesis')) { return 'high' }

    $lowExts = @('.crdownload', '.part', '.tmp', '.exe', '.msi', '.dmg', '.pkg', '.3dmbak', '.bak', '.old')
    if ($lowExts -contains $e) { return 'low' }

    return 'med'
}

$largeFilesWithRisk = @($scan.LargeFiles | ForEach-Object {
    [pscustomobject]@{
        sizeGB        = $_.SizeGB
        lastWriteTime = $_.LastWriteTime
        extension     = $_.Extension
        fullName      = $_.FullName
        risk          = Get-FileRisk -Path $_.FullName -Ext $_.Extension
    }
})

$fileTypes = @($largeFilesWithRisk | Group-Object extension | ForEach-Object {
    $extLabel = if ($_.Name) { $_.Name } else { '(none)' }
    [pscustomobject]@{
        ext    = $extLabel
        sizeGB = [math]::Round((($_.Group | Measure-Object sizeGB -Sum).Sum), 2)
        count  = $_.Count
    }
} | Sort-Object sizeGB -Descending)

$yearDist = @($largeFilesWithRisk | ForEach-Object {
    $y = if ($_.lastWriteTime -and $_.lastWriteTime.Length -ge 4) { $_.lastWriteTime.Substring(0, 4) } else { '?' }
    [pscustomobject]@{ year = $y; sizeGB = $_.sizeGB }
} | Group-Object year | ForEach-Object {
    [pscustomobject]@{
        year   = $_.Name
        sizeGB = [math]::Round((($_.Group | Measure-Object sizeGB -Sum).Sum), 2)
    }
} | Sort-Object year)

$riskDist = @($largeFilesWithRisk | Group-Object risk | ForEach-Object {
    [pscustomobject]@{
        level  = $_.Name
        sizeGB = [math]::Round((($_.Group | Measure-Object sizeGB -Sum).Sum), 2)
    }
})

$topDirs = @($scan.TopDirectories | ForEach-Object {
    [pscustomobject]@{
        name     = Split-Path $_.FullName -Leaf
        sizeGB   = $_.SizeGB
        fullName = $_.FullName
    }
})

$dups = @($scan.DuplicateCandidates | ForEach-Object {
    [pscustomobject]@{
        sizeGB = $_.SizeGB
        count  = $_.Count
        files  = @($_.Files | ForEach-Object {
            [pscustomobject]@{
                fullName      = $_.FullName
                lastWriteTime = $_.LastWriteTime
            }
        })
    }
})

$drive = $scan.Drive
$totalGB = if ($drive -and $drive.TotalGB) { $drive.TotalGB } else { 0 }
$freeGB  = if ($drive -and $drive.FreeGB)  { $drive.FreeGB }  else { 0 }
$usedPct = if ($totalGB -gt 0) { [math]::Round((($totalGB - $freeGB) / $totalGB) * 100, 1) } else { 0 }

$payload = [pscustomobject]@{
    meta = [pscustomobject]@{
        root        = $scan.Root
        generatedAt = $scan.GeneratedAt
        totalGB     = $totalGB
        freeGB      = $freeGB
        usedPct     = $usedPct
        minFileGB   = $scan.MinFileGB
    }
    topDirectories      = $topDirs
    largeFiles          = $largeFilesWithRisk
    fileTypes           = $fileTypes
    yearDistribution    = $yearDist
    riskDistribution    = $riskDist
    duplicateCandidates = $dups
} | ConvertTo-Json -Depth 10 -Compress

$template = Get-Content -LiteralPath $TemplatePath -Raw -Encoding UTF8

$html = $template.
    Replace('{ROOT}',     [string]$scan.Root).
    Replace('{TOTAL}',    [string]$totalGB).
    Replace('{FREE}',     [string]$freeGB).
    Replace('{USED_PCT}', [string]$usedPct).
    Replace('{TIME}',     [string]$scan.GeneratedAt).
    Replace('__DATA__',   $payload)

$html | Out-File -LiteralPath $OutputPath -Encoding utf8

Write-Output $OutputPath

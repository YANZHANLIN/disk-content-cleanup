param(
    [Parameter(Mandatory = $true)]
    [string]$Root,

    [double]$MinFileGB = 0.5,

    [int]$Top = 50
)

$ErrorActionPreference = "SilentlyContinue"

function ConvertTo-GB {
    param([Nullable[long]]$Bytes)
    if ($null -eq $Bytes) { return 0 }
    return [math]::Round(($Bytes / 1GB), 2)
}

function Get-DirectoryFileSize {
    param([string]$Path)
    $sum = (Get-ChildItem -LiteralPath $Path -Recurse -Force -File -ErrorAction SilentlyContinue |
        Measure-Object Length -Sum).Sum
    if ($null -eq $sum) { return 0 }
    return [long]$sum
}

$resolvedRoot = (Resolve-Path -LiteralPath $Root -ErrorAction Stop).Path
$driveRoot = [System.IO.Path]::GetPathRoot($resolvedRoot)
$driveInfo = [System.IO.DriveInfo]::GetDrives() | Where-Object { $_.Name -eq $driveRoot } | Select-Object -First 1

$driveSummary = $null
if ($driveInfo) {
    $driveSummary = [pscustomobject]@{
        Name    = $driveInfo.Name
        Format  = $driveInfo.DriveFormat
        Type    = $driveInfo.DriveType.ToString()
        TotalGB = ConvertTo-GB $driveInfo.TotalSize
        FreeGB  = ConvertTo-GB $driveInfo.AvailableFreeSpace
    }
}

$topDirectories = Get-ChildItem -LiteralPath $resolvedRoot -Force -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notin @('System Volume Information', '$RECYCLE.BIN') } |
    ForEach-Object {
        $size = Get-DirectoryFileSize $_.FullName
        [pscustomobject]@{
            SizeGB        = ConvertTo-GB $size
            LastWriteTime = $_.LastWriteTime.ToString("yyyy-MM-dd HH:mm:ss")
            FullName      = $_.FullName
        }
    } |
    Sort-Object SizeGB -Descending |
    Select-Object -First $Top

$minBytes = [long]($MinFileGB * 1GB)
$largeFiles = Get-ChildItem -LiteralPath $resolvedRoot -Recurse -Force -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Length -ge $minBytes } |
    Sort-Object Length -Descending |
    Select-Object -First $Top `
        @{Name='SizeGB';Expression={ConvertTo-GB $_.Length}},
        @{Name='LastWriteTime';Expression={$_.LastWriteTime.ToString("yyyy-MM-dd HH:mm:ss")}},
        Extension,
        FullName

$duplicateCandidates = Get-ChildItem -LiteralPath $resolvedRoot -Recurse -Force -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Length -ge $minBytes } |
    Group-Object Length |
    Where-Object { $_.Count -gt 1 } |
    ForEach-Object {
        [pscustomobject]@{
            SizeGB = ConvertTo-GB ([long]$_.Name)
            Count  = $_.Count
            Files  = @($_.Group | Select-Object @{Name='LastWriteTime';Expression={$_.LastWriteTime.ToString("yyyy-MM-dd HH:mm:ss")}}, FullName)
        }
    } |
    Sort-Object SizeGB -Descending |
    Select-Object -First $Top

[pscustomobject]@{
    Root                = $resolvedRoot
    GeneratedAt         = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    MinFileGB           = $MinFileGB
    Drive               = $driveSummary
    TopDirectories      = @($topDirectories)
    LargeFiles          = @($largeFiles)
    DuplicateCandidates = @($duplicateCandidates)
} | ConvertTo-Json -Depth 8

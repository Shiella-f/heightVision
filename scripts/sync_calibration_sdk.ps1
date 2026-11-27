param(
    [string]$BuildDirectory,
    [string]$ConsumerRoot = 'D:\lightburn\heightVision_mainwindow',
    [ValidateSet('Debug','Release')][string[]]$Configurations = @('Debug','Release')
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$taskRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
if (-not $BuildDirectory) { $BuildDirectory = Join-Path $taskRoot 'build\roi-build' }
$taskBuild = (Resolve-Path -LiteralPath $BuildDirectory).Path
$taskConsumer = (Resolve-Path -LiteralPath $ConsumerRoot).Path
$taskLibraries = @('CalibPlugin.dll','CalibPlugin.lib','TemplateMatchPlugin.dll','TemplateMatchPlugin.lib','HeightMeaturePlugin.dll','HeightMeaturePlugin.lib','GuiCommon.lib')
$taskHeaders = @{
    'MirrorCalibPort.h' = 'src\plugins\Calib\Mirrorcalib\Function\MirrorCalibPort.h'
    'CameraCalibPort.h' = 'src\plugins\Calib\CameraCalib\Function\CameraCalibPort.h'
    'CameraWarptivePort.h' = 'src\plugins\Calib\CameraWarperspect\Function\CameraWarptivePort.h'
    'PlaneCalibrationPort.h' = 'src\plugins\Calib\PlaneCalibrationPort.h'
    'PostPerspectiveRoiPort.h' = 'src\plugins\Calib\PostPerspectiveRoiPort.h'
    'BoardConfigurationPort.h' = 'src\plugins\Calib\BoardConfigurationPort.h'
}
foreach ($taskCfg in $Configurations) {
    foreach ($taskName in $taskLibraries) {
        if (-not (Test-Path -LiteralPath (Join-Path $taskBuild "$taskCfg\$taskName"))) { throw "Missing $taskCfg/$taskName; build both configurations first." }
    }
}
foreach ($taskHeader in $taskHeaders.Values) {
    if (-not (Test-Path -LiteralPath (Join-Path $taskRoot $taskHeader))) { throw "Missing header: $taskHeader" }
}
$taskRecords = @()
foreach ($taskCfg in $Configurations) {
    foreach ($taskDestination in @((Join-Path $taskRoot "Heightvision\bin\$taskCfg"),(Join-Path $taskConsumer "src\Heightvision\$taskCfg\libs"))) {
        New-Item -ItemType Directory -Force -Path $taskDestination | Out-Null
        foreach ($taskName in $taskLibraries) { Copy-Item -LiteralPath (Join-Path $taskBuild "$taskCfg\$taskName") -Destination (Join-Path $taskDestination $taskName) -Force }
    }
    foreach ($taskName in $taskLibraries) {
        $taskFile = Join-Path $taskBuild "$taskCfg\$taskName"
        $taskRecords += [ordered]@{configuration=$taskCfg; file=$taskName; sha256=(Get-FileHash -LiteralPath $taskFile).Hash}
    }
}
foreach ($taskHeader in $taskHeaders.Keys) {
    $taskSource = Join-Path $taskRoot $taskHeaders[$taskHeader]
    foreach ($taskDestination in @((Join-Path $taskRoot 'Heightvision\include'),(Join-Path $taskConsumer 'src\Heightvision\headers'))) {
        New-Item -ItemType Directory -Force -Path $taskDestination | Out-Null
        Copy-Item -LiteralPath $taskSource -Destination (Join-Path $taskDestination $taskHeader) -Force
    }
}
$taskManifest = Join-Path $taskBuild 'SDK_SYNC.json'
$taskRecords | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $taskManifest -Encoding UTF8
Write-Output "Synced $($Configurations -join '/') libraries and public headers. Manifest: $taskManifest"

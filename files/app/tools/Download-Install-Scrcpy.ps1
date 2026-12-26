# Download official Scrcpy v5.2 Windows x64 release, verify SHA256, then install.
param([Parameter(Mandatory=$true)][string]$InstallPath,[string]$TabletHost='redmi-pad-2-pro.home',[string]$ConnectionPort='39815')
$ErrorActionPreference='Stop'
$url='https://github.com/Genymobile/scrcpy/releases/download/v5.2/scrcpy-win64-v5.2.zip'
$expected='f5f70ed1f7fa09577f1b6d79743623bfd52f325c5e4d3c37eec6771d8234e0fa'
$tmp=Join-Path $env:TEMP ('stage-scrcpy-'+[guid]::NewGuid().ToString('N')+'.zip')
try {
    [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
    Write-Output 'Downloading official Scrcpy v5.2 from GitHub...'
    $wc=New-Object Net.WebClient
    try { $wc.DownloadFile($url,$tmp) } finally { $wc.Dispose() }
    $hash=(Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash.ToLowerInvariant()
    if($hash -ne $expected){throw ('SHA256 mismatch. Expected '+$expected+', received '+$hash)}
    Write-Output 'SHA256 verified.'
    & (Join-Path $PSScriptRoot 'Install-Scrcpy.ps1') -InstallPath $InstallPath -Source $tmp -TabletHost $TabletHost -ConnectionPort $ConnectionPort
} finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }

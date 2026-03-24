param(
    [Parameter(Mandatory = $true)]
    [string]$InputPath,
    [Parameter(Mandatory = $true)]
    [ValidateSet("ward-round", "outpatient", "internal-medicine-procedure", "surgery")]
    [string]$ReportType
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$modulePath = Join-Path $PSScriptRoot "src\ReportGenerator.psm1"
Import-Module $modulePath -Force

if (-not (Test-Path -LiteralPath $InputPath)) {
    throw "입력 파일이 존재하지 않음: $InputPath"
}

$raw = Get-Content -LiteralPath $InputPath -Raw -Encoding UTF8
$emr = $raw | ConvertFrom-Json

$report = New-ObservationReport -Emr $emr -ReportType $ReportType
Write-Output $report

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $root "src\ReportGenerator.psm1") -Force

function Assert-True {
    param(
        [Parameter(Mandatory = $true)]
        [bool]$Condition,
        [Parameter(Mandatory = $true)]
        [string]$Message
    )

    if (-not $Condition) {
        throw $Message
    }
}

$wardEmr = Get-Content -LiteralPath (Join-Path $root "samples\ward-round.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$wardReport = New-ObservationReport -Emr $wardEmr -ReportType "ward-round"
Assert-True ($wardReport.Length -le 500) "병동 회진 보고서가 500자를 초과함."
Assert-True ($wardReport -match "감별진단: Pseudogout, Rheumatic arthritis") "병동 회진 보고서에 감별진단이 누락됨."

$outpatientEmr = Get-Content -LiteralPath (Join-Path $root "samples\outpatient.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$outpatientReport = New-ObservationReport -Emr $outpatientEmr -ReportType "outpatient"
Assert-True ($outpatientReport.Length -le 500) "외래 보고서가 500자를 초과함."
Assert-True ($outpatientReport -match "관련 위험인자는 고요산혈증 임") "외래 보고서에 위험인자가 누락됨."

$procedureEmr = Get-Content -LiteralPath (Join-Path $root "samples\procedure.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$procedureReport = New-ObservationReport -Emr $procedureEmr -ReportType "internal-medicine-procedure"
Assert-True ($procedureReport.Length -le 500) "시술/검사 보고서가 500자를 초과함."
Assert-True ($procedureReport -match "금기증: 절대적 금기증은 없음.") "시술/검사 보고서에 금기증이 누락됨."

$surgeryEmr = Get-Content -LiteralPath (Join-Path $root "samples\surgery.json") -Raw -Encoding UTF8 | ConvertFrom-Json
$surgeryReport = New-ObservationReport -Emr $surgeryEmr -ReportType "surgery"
Assert-True ($surgeryReport -match "수술명: Left total mastectomy") "외과 수술 보고서에 수술명이 누락됨."

Write-Output "All tests passed."

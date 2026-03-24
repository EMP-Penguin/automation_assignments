Set-StrictMode -Version Latest

function Get-ObjectPropertyValue {
    param(
        [Parameter(Mandatory = $false)]
        $Object,
        [Parameter(Mandatory = $true)]
        [string]$PropertyName
    )

    if ($null -eq $Object) {
        return $null
    }

    $property = $Object.PSObject.Properties[$PropertyName]
    if ($null -eq $property) {
        return $null
    }

    return $property.Value
}

function Get-SafeValue {
    param(
        [Parameter(Mandatory = $false)]
        $Value
    )

    if ($null -eq $Value) {
        return "없음"
    }

    if ($Value -is [string]) {
        if ([string]::IsNullOrWhiteSpace($Value)) {
            return "없음"
        }

        return $Value.Trim()
    }

    if ($Value -is [System.Collections.IEnumerable] -and -not ($Value -is [string])) {
        $items = @($Value | Where-Object { $null -ne $_ -and -not [string]::IsNullOrWhiteSpace([string]$_) } | ForEach-Object { ([string]$_).Trim() })
        if ($items.Count -eq 0) {
            return "없음"
        }

        return ($items -join ", ")
    }

    return ([string]$Value).Trim()
}

function Get-Diagnosis {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Emr
    )

    $finalDiagnosis = Get-ObjectPropertyValue -Object $Emr -PropertyName "finalDiagnosis"
    if (-not [string]::IsNullOrWhiteSpace($finalDiagnosis)) {
        return $finalDiagnosis.Trim()
    }

    $primaryDiagnosis = Get-ObjectPropertyValue -Object $Emr -PropertyName "primaryDiagnosis"
    if (-not [string]::IsNullOrWhiteSpace($primaryDiagnosis)) {
        return $primaryDiagnosis.Trim()
    }

    return "없음"
}

function Get-PatientInfoText {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Emr
    )

    $patient = Get-ObjectPropertyValue -Object $Emr -PropertyName "patient"
    $name = Get-SafeValue (Get-ObjectPropertyValue -Object $patient -PropertyName "name")
    $sex = Get-SafeValue (Get-ObjectPropertyValue -Object $patient -PropertyName "sex")
    $age = Get-SafeValue (Get-ObjectPropertyValue -Object $patient -PropertyName "age")
    return "$sex/$age, $name"
}

function Get-DifferentialDiagnosesText {
    param(
        [Parameter(Mandatory = $false)]
        $Diagnoses
    )

    $items = @()
    if ($null -ne $Diagnoses) {
        $items = @($Diagnoses | Where-Object { $null -ne $_ -and -not [string]::IsNullOrWhiteSpace([string]$_) } | ForEach-Object { ([string]$_).Trim() })
    }

    while ($items.Count -lt 2) {
        $items += "없음"
    }

    return ($items[0..1] -join ", ")
}

function Normalize-ToLimit {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Text,
        [Parameter(Mandatory = $true)]
        [int]$MaxLength
    )

    if ($Text.Length -le $MaxLength) {
        return $Text
    }

    if ($MaxLength -le 1) {
        return $Text.Substring(0, $MaxLength)
    }

    return ($Text.Substring(0, $MaxLength - 1) + "…")
}

function New-WardRoundReport {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Emr
    )

    $patient = Get-PatientInfoText $Emr
    $diagnosis = Get-Diagnosis $Emr
    $symptoms = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "symptoms")
    $exam = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "physicalExamPositive")
    $labs = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "positiveLabs")
    $ddx = Get-DifferentialDiagnosesText (Get-ObjectPropertyValue -Object $Emr -PropertyName "differentialDiagnoses")

    $text = @(
        "환자 정보: $patient"
        "진단명: $diagnosis"
        "증상 및 근거: 증상은 $symptoms 임. 신체검진상 양성 소견은 $exam 임. 혈액검사상 양성 소견은 $labs 임."
        "감별진단: $ddx"
    ) -join "`n"

    return Normalize-ToLimit -Text $text -MaxLength 500
}

function New-OutpatientReport {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Emr
    )

    $patient = Get-PatientInfoText $Emr
    $diagnosis = Get-Diagnosis $Emr
    $symptoms = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "symptoms")
    $exam = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "physicalExamPositive")
    $riskFactors = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "riskFactors")
    $history = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "history")
    $ddx = Get-DifferentialDiagnosesText (Get-ObjectPropertyValue -Object $Emr -PropertyName "differentialDiagnoses")

    $text = @(
        "환자 정보: $patient"
        "진단명: $diagnosis"
        "증상 및 근거: 증상은 $symptoms 임. 신체검진상 양성 소견은 $exam 임. 관련 위험인자는 $riskFactors 임. 관련 병력은 $history 임."
        "감별진단: $ddx"
    ) -join "`n"

    return Normalize-ToLimit -Text $text -MaxLength 500
}

function New-InternalMedicineProcedureReport {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Emr
    )

    $patient = Get-PatientInfoText $Emr
    $allIndications = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "procedureIndicationsAll")
    $patientIndications = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "procedureIndicationsForPatient")
    $contra = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "procedureContraindications")
    $complications = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "procedureComplications")

    $text = @(
        "환자 정보: $patient"
        "적응증: $allIndications"
        "이 환자에 해당하는 적응증: $patientIndications"
        "금기증: $contra"
        "합병증: $complications"
    ) -join "`n"

    return Normalize-ToLimit -Text $text -MaxLength 500
}

function New-SurgeryObservationReport {
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Emr
    )

    $patient = Get-PatientInfoText $Emr
    $diagnosis = Get-Diagnosis $Emr
    $surgeryName = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "surgeryName")
    $purpose = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "surgeryPurposeOrPrecautions")
    $teaching = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "professorTeaching")
    $reflection = Get-SafeValue (Get-ObjectPropertyValue -Object $Emr -PropertyName "studentReflection")

    return @(
        "1. 환자 정보 (이름, 나이, 진단명, 수술명)"
        "$patient"
        "진단명: $diagnosis"
        "수술명: $surgeryName"
        ""
        "2. 수술의 목적 또는 수술 시 고려해야 할 주의사항"
        $purpose
        ""
        "3. 수술실에서 교수님이 시행한 설명 또는 교수님과 질의응답 내용"
        $teaching
        ""
        "4. 수술을 보면서 학생이 느낀 점"
        $reflection
    ) -join "`n"
}

function New-ObservationReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject]$Emr,
        [Parameter(Mandatory = $true)]
        [ValidateSet("ward-round", "outpatient", "internal-medicine-procedure", "surgery")]
        [string]$ReportType
    )

    switch ($ReportType) {
        "ward-round" { return New-WardRoundReport -Emr $Emr }
        "outpatient" { return New-OutpatientReport -Emr $Emr }
        "internal-medicine-procedure" { return New-InternalMedicineProcedureReport -Emr $Emr }
        "surgery" { return New-SurgeryObservationReport -Emr $Emr }
    }
}

Export-ModuleMember -Function New-ObservationReport

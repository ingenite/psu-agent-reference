Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# PSU loads this companion in app execution contexts, including deferred callbacks.
foreach ($implementation in 'ParITInternalCommands.psm1', 'ParITInternalUserLookup.psm1') {
    $importParameters = @{
        Name = Join-Path $PSScriptRoot $implementation
        Prefix = 'PITI'
        Scope = 'Local'
        ErrorAction = 'Stop'
    }
    Import-Module @importParameters
}

Export-ModuleMember -Function @(
    'Get-PITIDeviceAssignmentSnapshot'
    'New-PITIDeviceAssignmentState'
    'Get-PITIDeviceInvestigation'
    'ConvertTo-PITIDeviceAssignmentRow'
    'Show-PITIDeviceInvestigationDialog'
    'Get-PITIAssignmentReasonText'
    'Get-PITIAssignmentOutcomeText'
    'New-PITIEvidenceTable'
    'New-PITIEntraEvidence'
    'New-PITIAssignmentSummary'
    'Get-PITIUserLookupSnapshot'
    'New-PITIUserLookupState'
    'Find-PITIUserLookupPerson'
    'Get-PITIUserLookupProfile'
    'Format-PITIUserLookupValue'
    'New-PITIUserLookupProfileView'
)

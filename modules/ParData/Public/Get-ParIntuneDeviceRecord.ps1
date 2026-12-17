function Get-ParIntuneDeviceRecord {
    <#
    .SYNOPSIS
    Returns Intune managed devices as plain Graph-shaped records from the configured offline fixture.
    .DESCRIPTION
    Uses the IntuneDeviceRecord fixture path selected when ParData was imported: explicit
    -ArgumentList paths override global PAR_FixturePaths, then the repository
    default data/intune-device-records.json. Reads the current UTF-8 file on each call and creates or
    modifies no files. No authentication or external requests are performed.

    Each record uses Microsoft Graph managedDevice property names, such as deviceName,
    complianceState and lastSyncDateTime, as a plain object. Unlike Get-ParIntuneDevice,
    it builds no SDK models and needs no Graph modules. The fixture repeats every
    intune-devices.csv device with the same values and adds more properties and devices.

    The file must hold a JSON array of objects. Each object must have id, deviceName, userPrincipalName, serialNumber;
    values are not otherwise validated. Order and duplicate records are preserved.
    ISO 8601 timestamps become DateTime values, as ConvertFrom-Json converts them.
    Zero-byte, whitespace-only, and empty-array files return no objects. Missing or
    unreadable files, malformed JSON, and records that are not objects or lack a
    required property terminate before any record is emitted.
    .INPUTS
    None

    Pipeline input is not accepted.
    .OUTPUTS
    System.Management.Automation.PSCustomObject

    Zero or more plain Intune device record objects. Wrap the call in @() for an array.
    .EXAMPLE
    Import-Module ./modules/ParData/ParData.psd1
    $devices = @(Get-ParIntuneDeviceRecord)
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $readParameters = @{
        Path = $script:SourceFixturePaths.IntuneDeviceRecord
        SourceDescription = 'Intune device record'
        RequiredProperty = @('id', 'deviceName', 'userPrincipalName', 'serialNumber')
    }
    Read-ParFixtureJson @readParameters
}

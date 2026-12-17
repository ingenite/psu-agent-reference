function Get-ParJamfComputer {
    <#
    .SYNOPSIS
    Returns Jamf Pro computer inventory records from the configured offline fixture.
    .DESCRIPTION
    Uses the JamfComputer fixture path selected when ParData was imported: explicit
    -ArgumentList paths override global PAR_FixturePaths, then the repository
    default data/jamf-computers.json. Reads the current UTF-8 file on each call and creates or
    modifies no files. No authentication or external requests are performed.

    Each record follows the Jamf Pro computers-inventory shape: id and udid, with
    general, hardware, operatingSystem and userAndLocation section objects. Only a few
    fields of each section are present. No Jamf Pro server is contacted.

    The file must hold a JSON array of objects. Each object must have id, general, hardware, operatingSystem, userAndLocation;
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

    Zero or more plain Jamf computer objects. Wrap the call in @() for an array.
    .EXAMPLE
    Import-Module ./modules/ParData/ParData.psd1
    $computers = @(Get-ParJamfComputer)
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $readParameters = @{
        Path = $script:SourceFixturePaths.JamfComputer
        SourceDescription = 'Jamf computer'
        RequiredProperty = @('id', 'general', 'hardware', 'operatingSystem', 'userAndLocation')
    }
    Read-ParFixtureJson @readParameters
}

function Get-ParEntraUserRecord {
    <#
    .SYNOPSIS
    Returns Entra users as plain Graph-shaped records from the configured offline fixture.
    .DESCRIPTION
    Uses the EntraUserRecord fixture path selected when ParData was imported: explicit
    -ArgumentList paths override global PAR_FixturePaths, then the repository
    default data/entra-user-records.json. Reads the current UTF-8 file on each call and creates or
    modifies no files. No authentication or external requests are performed.

    Each record uses Microsoft Graph user property names, such as userPrincipalName,
    onPremisesSyncEnabled and signInActivity, as a plain object. Unlike Get-ParEntraUser,
    it builds no SDK models and needs no Graph modules. The fixture repeats every
    entra-users.csv user with the same values and adds more properties and people.

    The file must hold a JSON array of objects. Each object must have id, displayName, userPrincipalName, accountEnabled;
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

    Zero or more plain Entra user record objects. Wrap the call in @() for an array.
    .EXAMPLE
    Import-Module ./modules/ParData/ParData.psd1
    $users = @(Get-ParEntraUserRecord)
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $readParameters = @{
        Path = $script:SourceFixturePaths.EntraUserRecord
        SourceDescription = 'Entra user record'
        RequiredProperty = @('id', 'displayName', 'userPrincipalName', 'accountEnabled')
    }
    Read-ParFixtureJson @readParameters
}

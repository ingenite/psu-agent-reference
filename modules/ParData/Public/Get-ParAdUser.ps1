function Get-ParAdUser {
    <#
    .SYNOPSIS
    Returns Active Directory users from the configured offline fixture.
    .DESCRIPTION
    Uses the AdUser fixture path selected when ParData was imported: explicit
    -ArgumentList paths override global PAR_FixturePaths, then the repository
    default data/ad-users.json. Reads the current UTF-8 file on each call and creates or
    modifies no files. No authentication or external requests are performed.

    Each record uses the property names Get-ADUser returns with -Properties, such as
    GivenName, Surname, EmailAddress, MemberOf, LockedOut and PasswordLastSet, as a plain
    object. The ActiveDirectory module is not required and no directory is queried.

    The file must hold a JSON array of objects. Each object must have DistinguishedName, SamAccountName, UserPrincipalName, Name, Enabled;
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

    Zero or more plain Active Directory user objects. Wrap the call in @() for an array.
    .EXAMPLE
    Import-Module ./modules/ParData/ParData.psd1
    $users = @(Get-ParAdUser)
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $readParameters = @{
        Path = $script:SourceFixturePaths.AdUser
        SourceDescription = 'Active Directory user'
        RequiredProperty = @('DistinguishedName', 'SamAccountName', 'UserPrincipalName', 'Name', 'Enabled')
    }
    Read-ParFixtureJson @readParameters
}

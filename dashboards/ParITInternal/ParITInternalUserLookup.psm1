Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-LookupValue {
    # Reads a dotted property path without failing under strict mode when a level is missing or null.
    param([AllowNull()] $InputObject, [string] $Path)

    $value = $InputObject
    foreach ($name in $Path -split '\.') {
        if ($null -eq $value) { return $null }
        $property = $value.PSObject.Properties[$name]
        if ($null -eq $property) { return $null }
        $value = $property.Value
    }
    $value
}

function Get-LookupText {
    param([AllowNull()] $InputObject, [string] $Path)

    ([string] (Get-LookupValue -InputObject $InputObject -Path $Path)).Trim()
}

function Select-LookupText {
    # Returns the first nonblank text, so a summary can prefer one source and fall back to another.
    param([AllowEmptyCollection()] [object[]] $Value)

    foreach ($item in $Value) {
        $text = ([string] $item).Trim()
        if ($text -ne '') { return $text }
    }
    ''
}

function Test-LookupText {
    param(
        [AllowEmptyCollection()] [object[]] $Contains,
        [AllowEmptyCollection()] [object[]] $StartsWith,
        [string] $Needle
    )

    foreach ($value in $Contains) {
        if (([string] $value).ToLowerInvariant().Contains($Needle)) { return $true }
    }
    foreach ($value in $StartsWith) {
        if (([string] $value).Trim().ToLowerInvariant().StartsWith($Needle)) { return $true }
    }
    $false
}

function Get-AdUserLookupKey {
    param($User)

    $upn = Get-LookupText $User 'UserPrincipalName'
    if ($upn -ne '') { return "upn:$($upn.ToLowerInvariant())" }
    "ad:$((Get-LookupText $User 'DistinguishedName').ToLowerInvariant())"
}

function Get-EntraUserLookupKey {
    param($User)

    $upn = Get-LookupText $User 'userPrincipalName'
    if ($upn -ne '') { return "upn:$($upn.ToLowerInvariant())" }
    "entra:$((Get-LookupText $User 'id').ToLowerInvariant())"
}

function New-LookupPersonSummary {
    param(
        [string] $Key,
        [AllowEmptyCollection()] [object[]] $AdUsers,
        [AllowEmptyCollection()] [object[]] $EntraUsers
    )

    $sources = @(
        if ($AdUsers.Count -eq 1) { 'Active Directory' }
        elseif ($AdUsers.Count -gt 1) { "Active Directory ($($AdUsers.Count))" }
        if ($EntraUsers.Count -eq 1) { 'Entra ID' }
        elseif ($EntraUsers.Count -gt 1) { "Entra ID ($($EntraUsers.Count))" }
    )
    [pscustomobject][ordered]@{
        Key = $Key
        DisplayName = Select-LookupText @(
            $AdUsers | ForEach-Object { Get-LookupValue $_ 'DisplayName'; Get-LookupValue $_ 'Name' }
            $EntraUsers | ForEach-Object { Get-LookupValue $_ 'displayName' }
        )
        UserPrincipalName = Select-LookupText @(
            $AdUsers | ForEach-Object { Get-LookupValue $_ 'UserPrincipalName' }
            $EntraUsers | ForEach-Object { Get-LookupValue $_ 'userPrincipalName' }
        )
        SamAccountName = Select-LookupText @(
            $AdUsers | ForEach-Object { Get-LookupValue $_ 'SamAccountName' }
            $EntraUsers | ForEach-Object { Get-LookupValue $_ 'onPremisesSamAccountName' }
        )
        Mail = Select-LookupText @(
            $AdUsers | ForEach-Object { Get-LookupValue $_ 'EmailAddress' }
            $EntraUsers | ForEach-Object { Get-LookupValue $_ 'mail' }
        )
        Department = Select-LookupText @(
            $AdUsers | ForEach-Object { Get-LookupValue $_ 'Department' }
            $EntraUsers | ForEach-Object { Get-LookupValue $_ 'department' }
        )
        Sources = $sources -join ', '
        AdAccountCount = $AdUsers.Count
        EntraAccountCount = $EntraUsers.Count
    }
}

function New-LookupAccount {
    # Summary fields for one account. Lockout, password expiry and manager exist only in AD.
    param($AdUser, $EntraUser, [AllowEmptyCollection()] [object[]] $EntraUsers = @())

    if ($null -ne $AdUser) {
        return [pscustomobject][ordered]@{
            Source = 'ActiveDirectory'
            DisplayName = Select-LookupText @((Get-LookupValue $AdUser 'DisplayName'), (Get-LookupValue $AdUser 'Name'))
            UserPrincipalName = Get-LookupText $AdUser 'UserPrincipalName'
            SamAccountName = Get-LookupText $AdUser 'SamAccountName'
            Mail = Get-LookupText $AdUser 'EmailAddress'
            Title = Get-LookupText $AdUser 'Title'
            Department = Get-LookupText $AdUser 'Department'
            Manager = Get-UserLookupCommonName (Get-LookupText $AdUser 'Manager')
            Enabled = Get-LookupValue $AdUser 'Enabled'
            LockedOut = Get-LookupValue $AdUser 'LockedOut'
            PasswordExpired = Get-LookupValue $AdUser 'PasswordExpired'
            PasswordLastSet = Get-LookupValue $AdUser 'PasswordLastSet'
            SyncedToEntra = @($EntraUsers | Where-Object { Get-LookupValue $_ 'onPremisesSyncEnabled' }).Count -gt 0
        }
    }
    [pscustomobject][ordered]@{
        Source = 'Entra'
        DisplayName = Get-LookupText $EntraUser 'displayName'
        UserPrincipalName = Get-LookupText $EntraUser 'userPrincipalName'
        SamAccountName = Get-LookupText $EntraUser 'onPremisesSamAccountName'
        Mail = Get-LookupText $EntraUser 'mail'
        Title = Get-LookupText $EntraUser 'jobTitle'
        Department = Get-LookupText $EntraUser 'department'
        Manager = ''
        Enabled = Get-LookupValue $EntraUser 'accountEnabled'
        LockedOut = $null
        PasswordExpired = $null
        PasswordLastSet = Get-LookupValue $EntraUser 'lastPasswordChangeDateTime'
        SyncedToEntra = $false
    }
}

function Get-UserLookupSnapshot {
    <#
    .SYNOPSIS
    Retrieves every user-lookup source once, keeping each source's success or failure.
    .DESCRIPTION
    App-specific composition for the PAR IT Internal User lookup page, callable
    outside PSU. Imports ParData by its repository-relative path, keeping any existing
    ParData configuration, and reads Active Directory users, Entra user records,
    Intune device records, Jamf computers, CMDB assets, CMDB person mappings and Jira
    issues once each.

    Each source succeeds or fails on its own, so one unavailable system does not hide
    the others. A failed source keeps no records, even if it emitted some before
    failing, and writes a warning naming the source for the app log. Nonterminating
    errors fail the source, even if the caller requests silent errors. Successfully
    empty sources are Ready with no records. No live requests or source changes occur.
    .INPUTS
    None

    Pipeline input is not accepted.
    .OUTPUTS
    System.Management.Automation.PSCustomObject

    One object with ActiveDirectory, Entra, Intune, Jamf, CmdbAsset,
    CmdbPersonMapping and Jira properties. Each has Status (Ready or Failed) and
    Records, always an array. Records are references to the source objects; treat
    them as read-only.
    .EXAMPLE
    Import-Module ./dashboards/ParITInternal/ParITInternal.psm1
    $snapshot = Get-PITIUserLookupSnapshot
    $snapshot.Jira.Status
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $ErrorActionPreference = 'Stop'
    Import-Module (Join-Path $PSScriptRoot '../../modules/ParData/ParData.psd1') -ErrorAction Stop

    $retrievals = [ordered]@{
        ActiveDirectory = { ParData\Get-ParAdUser -ErrorAction Stop }
        Entra = { ParData\Get-ParEntraUserRecord -ErrorAction Stop }
        Intune = { ParData\Get-ParIntuneDeviceRecord -ErrorAction Stop }
        Jamf = { ParData\Get-ParJamfComputer -ErrorAction Stop }
        CmdbAsset = { ParData\Get-ParCmdbAsset -ErrorAction Stop }
        CmdbPersonMapping = { ParData\Get-ParCmdbPersonMapping -ErrorAction Stop }
        Jira = { ParData\Get-ParJiraIssue -ErrorAction Stop }
    }
    $sources = [ordered]@{}
    foreach ($retrieval in $retrievals.GetEnumerator()) {
        try {
            $records = @(& $retrieval.Value)
            $sources[$retrieval.Key] = [pscustomobject]@{ Status = 'Ready'; Records = $records }
        }
        catch {
            Write-Warning "User lookup source $($retrieval.Key) failed: $($_.Exception.Message)"
            $sources[$retrieval.Key] = [pscustomobject]@{ Status = 'Failed'; Records = @() }
        }
    }
    [pscustomobject] $sources
}

function New-UserLookupState {
    <#
    .SYNOPSIS
    Loads a user-lookup state with a new identity, or a failure state with no data.
    .DESCRIPTION
    Calls Get-UserLookupSnapshot once. Success receives a new opaque snapshot ID and
    load timestamp, even when some sources failed; their failures stay in the
    snapshot. If the snapshot itself cannot be built, for example because ParData
    cannot be imported, emits a warning and returns Failed with no snapshot. The
    caller replaces its session state with this object. Renders no UI.
    .OUTPUTS
    System.Management.Automation.PSCustomObject

    Status (Ready or Failed), Snapshot, SnapshotId and LoadedAt.
    .EXAMPLE
    $state = New-PITIUserLookupState
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    try {
        $snapshot = Get-UserLookupSnapshot -ErrorAction Stop
        [pscustomobject]@{
            Status = 'Ready'
            Snapshot = $snapshot
            SnapshotId = [string] (New-Guid)
            LoadedAt = Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'
        }
    }
    catch {
        Write-Warning "User lookup refresh failed: $($_.Exception.Message)"
        [pscustomobject]@{
            Status = 'Failed'
            Snapshot = $null
            SnapshotId = $null
            LoadedAt = $null
        }
    }
}

function Find-UserLookupPerson {
    <#
    .SYNOPSIS
    Finds people whose Active Directory or Entra accounts match a search.
    .DESCRIPTION
    Searches the retained snapshot only; it never reads sources. The query is trimmed
    and must have at least 2 characters. Matching is case-insensitive and literal: the
    query matches anywhere in a display name, given name, surname or AD Name, and
    from the start of a UPN, email address or SAM account name (Entra's
    onPremisesSamAccountName). Wildcards and regular-expression characters have no
    special meaning.

    Accounts are grouped into people by UPN, compared trimmed and case-insensitively,
    so an AD account and an Entra account with the same UPN form one person, and two
    Entra accounts whose UPNs differ only by case also form one person. An account
    with no UPN is a person of its own. A matched person includes every account that
    shares its UPN, even ones the query did not match. Results are sorted by display
    name and contain no duplicates.
    .PARAMETER State
    State returned by New-PITIUserLookupState, or null before loading.
    .PARAMETER Query
    Text typed by the user.
    .OUTPUTS
    System.Management.Automation.PSCustomObject

    Query (trimmed), Status, UnavailableSources and People. Status is Ready,
    TooShort (fewer than 2 characters) or Unavailable (no state, a failed state, or
    both AD and Entra failed). UnavailableSources names failed search sources
    (ActiveDirectory, Entra), so a partial search is never shown as complete. Each
    person has Key, DisplayName, UserPrincipalName, SamAccountName, Mail,
    Department, Sources, AdAccountCount and EntraAccountCount.
    .EXAMPLE
    (Find-PITIUserLookupPerson -State $state -Query 'riley').People | Select-Object DisplayName, Key
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()] $State,
        [AllowNull()] [string] $Query
    )

    $text = ([string] $Query).Trim()
    $searchSourceNames = @('ActiveDirectory', 'Entra')
    $result = [pscustomobject][ordered]@{
        Query = $text
        Status = 'Ready'
        UnavailableSources = @()
        People = @()
    }
    if ($null -eq $State -or $State.Status -ne 'Ready') {
        $result.Status = 'Unavailable'
        $result.UnavailableSources = $searchSourceNames
        return $result
    }
    $sources = $State.Snapshot
    $result.UnavailableSources = @($searchSourceNames | Where-Object { $sources.$_.Status -ne 'Ready' })
    if ($text.Length -lt 2) {
        $result.Status = 'TooShort'
        return $result
    }
    if ($result.UnavailableSources.Count -eq $searchSourceNames.Count) {
        $result.Status = 'Unavailable'
        return $result
    }

    $needle = $text.ToLowerInvariant()
    $adEntries = @(foreach ($user in $sources.ActiveDirectory.Records) { [pscustomobject]@{ Key = Get-AdUserLookupKey $user; Record = $user } })
    $entraEntries = @(foreach ($user in $sources.Entra.Records) { [pscustomobject]@{ Key = Get-EntraUserLookupKey $user; Record = $user } })
    $matchedKeys = [ordered]@{}
    foreach ($entry in $adEntries) {
        $user = $entry.Record
        $testParameters = @{
            Contains = @('DisplayName', 'GivenName', 'Surname', 'Name' | ForEach-Object { Get-LookupValue $user $_ })
            StartsWith = @('UserPrincipalName', 'EmailAddress', 'SamAccountName' | ForEach-Object { Get-LookupValue $user $_ })
            Needle = $needle
        }
        if (Test-LookupText @testParameters) { $matchedKeys[$entry.Key] = $true }
    }
    foreach ($entry in $entraEntries) {
        $user = $entry.Record
        $testParameters = @{
            Contains = @('displayName', 'givenName', 'surname' | ForEach-Object { Get-LookupValue $user $_ })
            StartsWith = @('userPrincipalName', 'mail', 'onPremisesSamAccountName' | ForEach-Object { Get-LookupValue $user $_ })
            Needle = $needle
        }
        if (Test-LookupText @testParameters) { $matchedKeys[$entry.Key] = $true }
    }

    $people = @(
        foreach ($key in $matchedKeys.Keys) {
            $summaryParameters = @{
                Key = $key
                AdUsers = @($adEntries | Where-Object Key -CEQ $key | ForEach-Object Record)
                EntraUsers = @($entraEntries | Where-Object Key -CEQ $key | ForEach-Object Record)
            }
            New-LookupPersonSummary @summaryParameters
        }
    )
    $result.People = @($people | Sort-Object -Property DisplayName, Key)
    $result
}

function Get-UserLookupProfile {
    <#
    .SYNOPSIS
    Joins one person's accounts, devices, assets and tickets from the retained snapshot.
    .DESCRIPTION
    Returns no result when the state is missing, failed or replaced (the snapshot ID
    differs) or when no AD or Entra account has the person key. Never reads sources.

    Every join uses the person's UPN, trimmed and case-insensitive: Intune
    userPrincipalName, Jamf userAndLocation.username, CMDB person mappings'
    userPrincipalName (then the assets whose assignedUserReference matches a mapped
    reference) and Jira reporter emailAddress. A person without a UPN has no joins.
    Jira issues whose reporter email is null, as Jira's privacy settings can return,
    never match. Multiple AD or Entra accounts sharing the UPN are all kept; none is
    selected. A CMDB reference with more than one mapping is kept with its count.
    Jira issues are sorted with open issues first, then by most recently updated.
    .PARAMETER State
    Current state returned by New-PITIUserLookupState, or null before loading.
    .PARAMETER SnapshotId
    Snapshot identity the caller expects.
    .PARAMETER PersonKey
    Key of a person returned by Find-PITIUserLookupPerson.
    .OUTPUTS
    System.Management.Automation.PSCustomObject

    Key, SnapshotId, LoadedAt, Person (as returned by Find-PITIUserLookupPerson),
    Accounts, and ActiveDirectory, Entra, Intune, Jamf, Cmdb and Jira sections.

    Accounts has one summary per AD account, or per Entra account when the person has
    no AD account: Source (ActiveDirectory or Entra), DisplayName, UserPrincipalName,
    SamAccountName, Mail, Title, Department, Manager, Enabled, LockedOut,
    PasswordExpired, PasswordLastSet and SyncedToEntra. LockedOut and PasswordExpired
    are null for Entra accounts, which have neither. Each section
    has Status and Records, always an array. Status is Ready or Failed; joined
    sections may also be NoUserPrincipalName. Cmdb records have Asset,
    PersonReference and MappingCount.
    .EXAMPLE
    $person = (Find-PITIUserLookupPerson -State $state -Query 'jordan').People[0]
    Get-PITIUserLookupProfile -State $state -SnapshotId $state.SnapshotId -PersonKey $person.Key
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [AllowNull()] $State,
        [string] $SnapshotId,
        [string] $PersonKey
    )

    if ($null -eq $State -or $State.Status -ne 'Ready' -or $SnapshotId -cne $State.SnapshotId) { return }
    $sources = $State.Snapshot
    $adUsers = @($sources.ActiveDirectory.Records | Where-Object { (Get-AdUserLookupKey $_) -ceq $PersonKey })
    $entraUsers = @($sources.Entra.Records | Where-Object { (Get-EntraUserLookupKey $_) -ceq $PersonKey })
    if ($adUsers.Count + $entraUsers.Count -eq 0) { return }

    $upn = ''
    if ($PersonKey.StartsWith('upn:')) { $upn = $PersonKey.Substring(4) }

    function New-JoinedSection {
        param([string[]] $SourceName, [scriptblock] $Join)

        if (@($SourceName | Where-Object { $sources.$_.Status -ne 'Ready' }).Count -gt 0) {
            return [pscustomobject]@{ Status = 'Failed'; Records = @() }
        }
        if ($upn -eq '') {
            return [pscustomobject]@{ Status = 'NoUserPrincipalName'; Records = @() }
        }
        [pscustomobject]@{ Status = 'Ready'; Records = @(& $Join) }
    }

    $intune = New-JoinedSection -SourceName Intune -Join {
        $sources.Intune.Records | Where-Object { (Get-LookupText $_ 'userPrincipalName') -ieq $upn }
    }
    $jamf = New-JoinedSection -SourceName Jamf -Join {
        $sources.Jamf.Records | Where-Object { (Get-LookupText $_ 'userAndLocation.username') -ieq $upn }
    }
    $cmdb = New-JoinedSection -SourceName CmdbAsset, CmdbPersonMapping -Join {
        $mappings = @($sources.CmdbPersonMapping.Records)
        $references = @(
            $mappings |
                Where-Object { (Get-LookupText $_ 'userPrincipalName') -ieq $upn } |
                ForEach-Object { Get-LookupText $_ 'personReference' } |
                Where-Object { $_ -ne '' }
        )
        foreach ($asset in $sources.CmdbAsset.Records) {
            $reference = Get-LookupText $asset 'assignedUserReference'
            if ($reference -ne '' -and $references -icontains $reference) {
                [pscustomobject][ordered]@{
                    Asset = $asset
                    PersonReference = $reference
                    MappingCount = @($mappings | Where-Object { (Get-LookupText $_ 'personReference') -ieq $reference }).Count
                }
            }
        }
    }
    $jira = New-JoinedSection -SourceName Jira -Join {
        $sortProperties = @(
            @{ Expression = { (Get-LookupText $_ 'fields.status.statusCategory.key') -eq 'done' } }
            @{ Expression = { Get-LookupValue $_ 'fields.updated' }; Descending = $true }
        )
        $sources.Jira.Records |
            Where-Object { (Get-LookupText $_ 'fields.reporter.emailAddress') -ieq $upn } |
            Sort-Object -Property $sortProperties
    }

    # AD is synchronized to Entra ID, so AD is the account of record; Entra-only accounts stand alone.
    $accounts = @(
        if ($adUsers.Count -gt 0) {
            foreach ($user in $adUsers) { New-LookupAccount -AdUser $user -EntraUsers $entraUsers }
        }
        else {
            foreach ($user in $entraUsers) { New-LookupAccount -EntraUser $user }
        }
    )

    [pscustomobject][ordered]@{
        Key = $PersonKey
        SnapshotId = $State.SnapshotId
        LoadedAt = $State.LoadedAt
        Person = New-LookupPersonSummary -Key $PersonKey -AdUsers $adUsers -EntraUsers $entraUsers
        Accounts = $accounts
        ActiveDirectory = [pscustomobject]@{ Status = $sources.ActiveDirectory.Status; Records = $adUsers }
        Entra = [pscustomobject]@{ Status = $sources.Entra.Status; Records = $entraUsers }
        Intune = $intune
        Jamf = $jamf
        Cmdb = $cmdb
        Jira = $jira
    }
}

function Format-UserLookupValue {
    <#
    .SYNOPSIS
    Formats a source value for display on the User lookup page.
    .DESCRIPTION
    Blank values become the supplied fallback ('Not recorded' by default). Booleans
    become Yes or No, timestamps become UTC 'yyyy-MM-dd HH:mm UTC', and arrays are
    joined with commas. Other values are shown as text.
    .EXAMPLE
    Format-PITIUserLookupValue -Value $true
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [AllowNull()] $Value,
        [string] $Fallback = 'Not recorded'
    )

    if ($Value -is [bool]) { return $(if ($Value) { 'Yes' } else { 'No' }) }
    if ($Value -is [datetime]) { return "$($Value.ToUniversalTime().ToString('yyyy-MM-dd HH:mm')) UTC" }
    $text = (@($Value) | ForEach-Object { ([string] $_).Trim() } | Where-Object { $_ -ne '' }) -join ', '
    if ($text -eq '') { $Fallback } else { $text }
}

function Get-UserLookupCommonName {
    # Shows the CN of a distinguished name, such as a manager or group, unescaping commas.
    param([AllowNull()] [string] $DistinguishedName)

    if ($DistinguishedName -match '^CN=((?:\\.|[^,\\])+)') { return $Matches[1] -replace '\\(.)', '$1' }
    $DistinguishedName
}

function Get-UserLookupStatusText {
    param([string] $Value)

    $labels = @{
        compliant = 'Compliant'
        noncompliant = 'Not compliant'
        inGracePeriod = 'In grace period'
        conflict = 'Conflict'
        error = 'Error'
        unknown = 'Unknown'
        configManager = 'Configuration Manager'
        ALL_ENCRYPTED = 'Encrypted'
        BOOT_ENCRYPTED = 'Boot volume only'
        SOME_ENCRYPTED = 'Partly encrypted'
        NOT_ENCRYPTED = 'Not encrypted'
        NOT_APPLICABLE = 'Not applicable'
        company = 'Company'
        personal = 'Personal'
    }
    if ($labels.ContainsKey($Value)) { $labels[$Value] } else { Format-UserLookupValue $Value }
}

function New-LookupStatusChip {
    # Writes the state out so meaning never depends on color alone. Problems are filled.
    param([string] $Label, [string] $Color = 'default', [string] $Icon, [switch] $Outlined)

    $chip = @{ Label = $Label; Color = $Color; Size = 'small' }
    if ($Outlined) { $chip.Variant = 'outlined' }
    if ($Icon) { $chip.Icon = New-UDIcon -Icon $Icon }
    New-UDChip @chip
}

function New-LookupFlagChip {
    # Yes or No for an account flag; $null means the flag exists only in AD and this is an Entra account.
    param([AllowNull()] $Value, [switch] $ProblemWhenTrue, [string] $ProblemColor = 'error', [string] $ProblemIcon)

    if ($null -eq $Value) { return New-LookupStatusChip -Label 'AD only' -Outlined }
    $isProblem = [bool] $Value -eq [bool] $ProblemWhenTrue
    $label = Format-UserLookupValue ([bool] $Value)
    if ($isProblem) { return New-LookupStatusChip -Label $label -Color $ProblemColor -Icon $ProblemIcon }
    New-LookupStatusChip -Label $label -Color success -Icon 'CircleCheck' -Outlined
}

function New-LookupField {
    # A caption label over its value. Phones fit flags three across and short values two across.
    param([string] $Label, [scriptblock] $Value, [int] $ExtraSmallSize = 12)

    $smallSize = if ($ExtraSmallSize -lt 6) { $ExtraSmallSize } else { 6 }
    New-UDGrid -Version 2 -Item -ExtraSmallSize $ExtraSmallSize -SmallSize $smallSize -MediumSize 4 -Children {
        # flex-start keeps a chip at its own width instead of stretching across the column.
        New-UDStack -Direction column -Spacing 0.5 -AlignItems flex-start -Children {
            New-UDTypography -Text $Label -Variant caption
            & $Value
        }
    }
}

function New-LookupAccountCard {
    param($Account)

    $roles = @($Account.Title, $Account.Department) | Where-Object { $_ -ne '' }
    $subHeader = if ($roles) { $roles -join ' · ' } else { 'No title or department recorded' }
    $source = switch ($Account.Source) {
        'ActiveDirectory' {
            if ($Account.SyncedToEntra) { 'From Active Directory, synced to Entra ID.' }
            else { 'From Active Directory. No synced Entra ID account was found.' }
        }
        default { 'From Entra ID. There is no Active Directory account, so lockout, password expiry and manager are not available.' }
    }

    $avatar = New-UDAvatar -Children { New-UDIcon -Icon 'User' }
    $header = New-UDCardHeader -Title (Format-UserLookupValue $Account.DisplayName) -SubHeader $subHeader -Avatar $avatar
    $body = New-UDCardBody -Content {
        New-UDStack -Direction column -Spacing 2 -Children {
            # A div takes the Stack's spacing margin, so the Grid keeps the negative margins it aligns with.
            New-UDElement -Tag div -Content {
                New-UDGrid -Version 2 -Container -Spacing 2 -Children {
                    New-LookupField -Label 'Enabled' -ExtraSmallSize 4 -Value { New-LookupFlagChip -Value $Account.Enabled -ProblemIcon 'CircleXmark' }
                    New-LookupField -Label 'Locked out' -ExtraSmallSize 4 -Value { New-LookupFlagChip -Value $Account.LockedOut -ProblemWhenTrue -ProblemIcon 'Lock' }
                    New-LookupField -Label 'Password expired' -ExtraSmallSize 4 -Value { New-LookupFlagChip -Value $Account.PasswordExpired -ProblemWhenTrue -ProblemColor warning -ProblemIcon 'TriangleExclamation' }
                    New-LookupField -Label 'UPN' -Value { New-UDTypography -Text (Format-UserLookupValue $Account.UserPrincipalName) -Variant body1 }
                    New-LookupField -Label 'Email' -Value { New-UDTypography -Text (Format-UserLookupValue $Account.Mail) -Variant body1 }
                    New-LookupField -Label 'SAM account name' -ExtraSmallSize 6 -Value { New-UDTypography -Text (Format-UserLookupValue $Account.SamAccountName) -Variant body1 }
                    New-LookupField -Label 'Manager' -ExtraSmallSize 6 -Value { New-UDTypography -Text (Format-UserLookupValue $Account.Manager) -Variant body1 }
                    New-LookupField -Label 'Password last set' -Value { New-UDTypography -Text (Format-UserLookupValue $Account.PasswordLastSet -Fallback 'Never set') -Variant body1 }
                }
            }
            New-UDTypography -Text $source -Variant caption
        }
    }
    New-UDCard -Header $header -Body $body -RemoveMargin
}

function New-LookupSectionNotice {
    # Says why a card has no rows: a failed source, no UPN to join on, or no matches.
    param([System.Collections.Specialized.OrderedDictionary] $Section, [string] $EmptyText)

    $recordCount = 0
    $hasFailure = $false
    $hasNoUpn = $false
    foreach ($entry in $Section.GetEnumerator()) {
        if ($entry.Value.Status -eq 'Failed') {
            $hasFailure = $true
            New-UDAlert -Severity error -Text "$($entry.Key) could not be loaded. Use Refresh data to retry."
        }
        if ($entry.Value.Status -eq 'NoUserPrincipalName') { $hasNoUpn = $true }
        $recordCount += $entry.Value.Records.Count
    }
    if ($hasNoUpn) {
        New-UDAlert -Severity info -Text 'This account has no UPN, so nothing can be matched to it.'
    }
    elseif (-not $hasFailure -and $recordCount -eq 0) {
        New-UDTypography -Text $EmptyText -Variant body2
    }
}

function New-LookupListCard {
    # A card whose header carries the count and, on the right, a one-chip summary.
    param([string] $Title, [string] $Icon, [int] $Count, $Action, [scriptblock] $Content)

    $avatar = New-UDAvatar -Children { New-UDIcon -Icon $Icon }
    $headerParameters = @{ Title = $Title; SubHeader = "$Count found"; Avatar = $avatar }
    if ($null -ne $Action) { $headerParameters.Action = $Action }
    $header = New-UDCardHeader @headerParameters
    $body = New-UDCardBody -Content $Content
    New-UDCard -Header $header -Body $body -RemoveMargin
}

function New-LookupList {
    param([object[]] $Item)

    if ($Item.Count -eq 0) { return }
    New-UDList -Dense -Children {
        foreach ($entry in $Item) {
            New-UDListItem -Label $entry.Label -SubTitle $entry.SubTitle -Icon (New-UDIcon -Icon $entry.Icon)
        }
    }
}

function New-UserLookupProfileView {
    <#
    .SYNOPSIS
    Renders one person's User lookup profile.
    .DESCRIPTION
    Renders PSU components for a profile returned by Get-PITIUserLookupProfile: one
    account card per account, then devices (Intune and Jamf), CMDB assets and Jira
    issues as short lists. Each list card's header shows what needs attention.
    Failed, unmatched and empty sources each say so. Several accounts sharing a UPN
    are shown one after another with a warning; none is selected. Reads no sources
    and no session state.
    .PARAMETER UserProfile
    Profile returned by Get-PITIUserLookupProfile.
    .EXAMPLE
    New-PITIUserLookupProfileView -UserProfile $userProfile
    #>
    [CmdletBinding()]
    param([Parameter(Mandatory)] $UserProfile)

    $accounts = @($UserProfile.Accounts)
    $deviceItems = @(
        foreach ($device in $UserProfile.Intune.Records) {
            $operatingSystem = Get-LookupText $device 'operatingSystem'
            $details = @(
                Get-UserLookupStatusText (Get-LookupText $device 'complianceState')
                "$operatingSystem $(Get-LookupText $device 'osVersion')".Trim()
                "Intune sync $(Format-UserLookupValue (Get-LookupValue $device 'lastSyncDateTime'))"
            )
            [pscustomobject]@{
                Label = Format-UserLookupValue (Get-LookupValue $device 'deviceName')
                SubTitle = $details -join ' · '
                Icon = if ($operatingSystem -in 'iOS', 'iPadOS', 'Android') { 'MobileScreen' } else { 'Laptop' }
                Problem = (Get-LookupText $device 'complianceState') -ne 'compliant'
            }
        }
        foreach ($computer in $UserProfile.Jamf.Records) {
            $fileVault = Get-LookupText $computer 'operatingSystem.fileVault2Status'
            $details = @(
                "FileVault $((Get-UserLookupStatusText $fileVault).ToLowerInvariant())"
                "$(Get-LookupText $computer 'operatingSystem.name') $(Get-LookupText $computer 'operatingSystem.version')".Trim()
                "Jamf contact $(Format-UserLookupValue (Get-LookupValue $computer 'general.lastContact'))"
            )
            [pscustomobject]@{
                Label = Format-UserLookupValue (Get-LookupValue $computer 'general.name')
                SubTitle = $details -join ' · '
                Icon = 'Laptop'
                Problem = $fileVault -notin 'ALL_ENCRYPTED', 'NOT_APPLICABLE'
            }
        }
    )
    $assetItems = @(
        foreach ($assignment in $UserProfile.Cmdb.Records) {
            $details = @(
                "Serial $(Format-UserLookupValue (Get-LookupValue $assignment.Asset 'serialNumber'))"
                $assignment.PersonReference
                if ($assignment.MappingCount -gt 1) { "Shared by $($assignment.MappingCount) mappings" }
            )
            [pscustomobject]@{
                Label = "$(Format-UserLookupValue (Get-LookupValue $assignment.Asset 'assetTag')) · $(Format-UserLookupValue (Get-LookupValue $assignment.Asset 'deviceName'))"
                SubTitle = $details -join ' · '
                Icon = 'Tag'
                Problem = $assignment.MappingCount -gt 1
            }
        }
    )
    $issueItems = @(
        foreach ($issue in $UserProfile.Jira.Records) {
            $details = @(
                Format-UserLookupValue (Get-LookupValue $issue 'fields.status.name')
                Format-UserLookupValue (Get-LookupValue $issue 'fields.priority.name')
                Format-UserLookupValue (Get-LookupValue $issue 'fields.assignee.displayName') -Fallback 'Unassigned'
                "Updated $(Format-UserLookupValue (Get-LookupValue $issue 'fields.updated'))"
            )
            [pscustomobject]@{
                Label = "$(Get-LookupText $issue 'key') · $(Format-UserLookupValue (Get-LookupValue $issue 'fields.summary'))"
                SubTitle = $details -join ' · '
                Icon = 'Ticket'
                Problem = (Get-LookupText $issue 'fields.status.statusCategory.key') -ne 'done'
            }
        }
    )

    $deviceProblems = @($deviceItems | Where-Object Problem).Count
    $deviceAction = if ($deviceProblems -gt 0) {
        New-LookupStatusChip -Label "$deviceProblems need attention" -Color warning -Icon 'TriangleExclamation'
    }
    elseif ($deviceItems.Count -gt 0) {
        New-LookupStatusChip -Label 'All healthy' -Color success -Icon 'CircleCheck' -Outlined
    }
    $sharedAssets = @($assetItems | Where-Object Problem).Count
    $assetAction = if ($sharedAssets -gt 0) {
        New-LookupStatusChip -Label "$sharedAssets shared" -Color warning -Icon 'TriangleExclamation'
    }
    $openIssues = @($issueItems | Where-Object Problem).Count
    $issueAction = if ($openIssues -gt 0) {
        New-LookupStatusChip -Label "$openIssues open" -Color info
    }

    New-UDStack -Direction column -Spacing 3 -Children {
        if ($UserProfile.ActiveDirectory.Status -eq 'Failed') {
            New-UDAlert -Severity warning -Text 'Active Directory could not be loaded, so the account shows Entra ID values. Use Refresh data to retry.'
        }
        if ($accounts.Count -gt 1) {
            New-UDAlert -Severity warning -Title "$($accounts.Count) accounts share this UPN" -Text 'None is selected. Check each one before acting.'
        }
        foreach ($account in $accounts) {
            New-LookupAccountCard -Account $account
        }

        New-UDElement -Tag div -Content {
            New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-LookupListCard -Title 'Devices' -Icon 'Laptop' -Count $deviceItems.Count -Action $deviceAction -Content {
                        New-LookupSectionNotice -Section ([ordered]@{ Intune = $UserProfile.Intune; Jamf = $UserProfile.Jamf }) -EmptyText 'No Intune or Jamf devices are assigned to this person.'
                        New-LookupList -Item $deviceItems
                    }
                }
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-LookupListCard -Title 'CMDB assets' -Icon 'Tag' -Count $assetItems.Count -Action $assetAction -Content {
                        New-LookupSectionNotice -Section ([ordered]@{ CMDB = $UserProfile.Cmdb }) -EmptyText 'No CMDB assets are assigned to this person.'
                        New-LookupList -Item $assetItems
                    }
                }
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -Children {
                    New-LookupListCard -Title 'Jira issues' -Icon 'Ticket' -Count $issueItems.Count -Action $issueAction -Content {
                        New-LookupSectionNotice -Section ([ordered]@{ Jira = $UserProfile.Jira }) -EmptyText 'No Jira issues were reported with this email address.'
                        New-LookupList -Item $issueItems
                    }
                }
            }
        }
        New-UDTypography -Text "Updated $($UserProfile.LoadedAt) · Demo · Synthetic data" -Variant caption
    }
}

# The companion applies PITI and re-exports these commands for PSU callbacks.
Export-ModuleMember -Function @(
    'Get-UserLookupSnapshot'
    'New-UserLookupState'
    'Find-UserLookupPerson'
    'Get-UserLookupProfile'
    'Format-UserLookupValue'
    'New-UserLookupProfileView'
)

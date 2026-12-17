BeforeDiscovery {
    $sourceCommands = @(
        @{ Source = 'ActiveDirectory'; Command = 'Get-ParAdUser' }
        @{ Source = 'Entra'; Command = 'Get-ParEntraUserRecord' }
        @{ Source = 'Intune'; Command = 'Get-ParIntuneDeviceRecord' }
        @{ Source = 'Jamf'; Command = 'Get-ParJamfComputer' }
        @{ Source = 'CmdbAsset'; Command = 'Get-ParCmdbAsset' }
        @{ Source = 'CmdbPersonMapping'; Command = 'Get-ParCmdbPersonMapping' }
        @{ Source = 'Jira'; Command = 'Get-ParJiraIssue' }
    )
}

# Describe -ForEach carries the discovery-time source list into the run phase.
Describe 'PAR IT Internal user lookup' -ForEach @(@{ SourceCommands = $sourceCommands }) {
    BeforeAll {
        $dataModulePath = Join-Path $PSScriptRoot '../../modules/ParData/ParData.psd1'
        $appModulePath = Join-Path $PSScriptRoot 'ParITInternal.psm1'
        $existingFixtureVariable = Get-Variable -Name PAR_FixturePaths -Scope Global -ErrorAction SilentlyContinue

        function Get-TestProfile {
            param($State, [string] $PersonKey)

            Get-PITIUserLookupProfile -State $State -SnapshotId $State.SnapshotId -PersonKey $PersonKey
        }
    }

    BeforeEach {
        Remove-Variable -Name PAR_FixturePaths -Scope Global -ErrorAction SilentlyContinue
        Remove-Module ParData -ErrorAction SilentlyContinue
        Import-Module $dataModulePath -Force
        Import-Module $appModulePath -Force
        $state = New-PITIUserLookupState
    }

    AfterAll {
        Remove-Module ParITInternal, ParITInternalCommands, ParITInternalUserLookup, ParData -ErrorAction SilentlyContinue
        Remove-Variable -Name PAR_FixturePaths -Scope Global -ErrorAction SilentlyContinue
        if ($null -ne $existingFixtureVariable) {
            Set-Variable -Name PAR_FixturePaths -Scope Global -Value $existingFixtureVariable.Value
        }
    }

    Context 'Source retrieval' {
        It 'loads every source from the shared data without Graph modules' {
            Mock Import-Module -ModuleName ParData { throw 'No SDK module should be imported.' }

            $snapshot = Get-PITIUserLookupSnapshot

            foreach ($entry in $sourceCommands) {
                $snapshot.($entry.Source).Status | Should -BeExactly 'Ready'
                $snapshot.($entry.Source).Records.Count | Should -BeGreaterThan 0
            }
            $snapshot.ActiveDirectory.Records | Should -HaveCount 7
            $snapshot.Entra.Records | Should -HaveCount 8
        }

        It 'keeps the other sources when <Source> fails, and names it in a warning' -ForEach $sourceCommands {
            Mock $Command -ModuleName ParITInternalUserLookup { [pscustomobject]@{ id = 'partial' }; throw 'Synthetic source failure.' }

            $snapshot = Get-PITIUserLookupSnapshot -WarningVariable warnings -WarningAction SilentlyContinue

            $snapshot.$Source.Status | Should -BeExactly 'Failed'
            $snapshot.$Source.Records | Should -HaveCount 0
            $warnings | Should -HaveCount 1
            "$warnings" | Should -BeLike "*User lookup source $Source failed: Synthetic source failure.*"
            foreach ($other in $sourceCommands | Where-Object Source -NE $Source) {
                $snapshot.($other.Source).Status | Should -BeExactly 'Ready'
            }
        }

        It 'fails a source on a nonterminating error even when the caller asks for silence' {
            # Use a real advanced function: Pester mock bodies do not inherit the caller's error preference.
            InModuleScope ParData {
                Set-Item -LiteralPath 'Function:script:Get-ParJiraIssue' -Value {
                    [CmdletBinding()]
                    param()
                    [pscustomobject]@{ id = 'partial' }
                    Write-Error 'Synthetic nonterminating failure.'
                }
                $snapshot = Get-PITIUserLookupSnapshot -ErrorAction SilentlyContinue -WarningAction SilentlyContinue

                $snapshot.Jira.Status | Should -BeExactly 'Failed'
                $snapshot.Jira.Records | Should -HaveCount 0
            }
        }

        It 'treats an empty source as Ready' {
            Mock Get-ParJamfComputer -ModuleName ParITInternalUserLookup { }

            $snapshot = Get-PITIUserLookupSnapshot

            $snapshot.Jamf.Status | Should -BeExactly 'Ready'
            , $snapshot.Jamf.Records | Should -BeOfType [object[]]
            $snapshot.Jamf.Records | Should -HaveCount 0
        }
    }

    Context 'State' {
        It 'gives each load a new identity' {
            $next = New-PITIUserLookupState

            $state.Status | Should -BeExactly 'Ready'
            $next.SnapshotId | Should -Not -BeExactly $state.SnapshotId
            $state.LoadedAt | Should -Not -BeNullOrEmpty
        }

        It 'returns a failure state with no data when the snapshot cannot be built' {
            Mock Get-UserLookupSnapshot -ModuleName ParITInternalUserLookup { throw 'ParData unavailable.' }

            $failed = New-PITIUserLookupState -WarningAction SilentlyContinue

            $failed.Status | Should -BeExactly 'Failed'
            $failed.Snapshot | Should -BeNullOrEmpty
            $failed.SnapshotId | Should -BeNullOrEmpty
        }
    }

    Context 'Search' {
        It 'matches <Query> to <Expected>' -ForEach @(
            @{ Query = 'riley'; Expected = @('Riley Brooks', 'Riley Chen') }
            @{ Query = '  RIVERA '; Expected = @('Jordan Rivera') }
            @{ Query = 'jordan.riv'; Expected = @('Jordan Rivera') }
            @{ Query = 'jriv'; Expected = @('Jordan Rivera') }
            @{ Query = 'MORGAN.LEE@'; Expected = @('Morgan Lee') }
            @{ Query = 'svc'; Expected = @('Print service') }
            @{ Query = 'staylor'; Expected = @('Sam Taylor') }
        ) {
            $result = Find-PITIUserLookupPerson -State $state -Query $Query

            $result.Status | Should -BeExactly 'Ready'
            $result.People.DisplayName | Should -Be $Expected
        }

        It 'matches identifiers only from the start and treats <Query> literally' -ForEach @(
            @{ Query = 'rivera@' }
            @{ Query = 'example.invalid' }
            @{ Query = '**' }
            @{ Query = '[a' }
            @{ Query = '.*' }
        ) {
            $result = Find-PITIUserLookupPerson -State $state -Query $Query

            $result.Status | Should -BeExactly 'Ready'
            $result.People | Should -HaveCount 0
        }

        It 'requires at least 2 characters after trimming' {
            (Find-PITIUserLookupPerson -State $state -Query ' a ').Status | Should -BeExactly 'TooShort'
            (Find-PITIUserLookupPerson -State $state -Query $null).Status | Should -BeExactly 'TooShort'
        }

        It 'groups AD and Entra accounts that share a UPN into one person' {
            $people = @((Find-PITIUserLookupPerson -State $state -Query 'jordan').People)

            $people | Should -HaveCount 1
            $people[0].Key | Should -BeExactly 'upn:jordan.rivera@example.invalid'
            $people[0].AdAccountCount | Should -Be 1
            $people[0].EntraAccountCount | Should -Be 1
            $people[0].Sources | Should -BeExactly 'Active Directory, Entra ID'
            $people[0].SamAccountName | Should -BeExactly 'jrivera'
        }

        It 'keeps both Entra accounts whose UPNs differ only by case as one ambiguous person' {
            $people = @((Find-PITIUserLookupPerson -State $state -Query 'duplicate one').People)

            $people | Should -HaveCount 1
            $people[0].EntraAccountCount | Should -Be 2
            $people[0].Sources | Should -BeExactly 'Entra ID (2)'
        }

        It 'keeps an account without a UPN as a person of its own' {
            $person = (Find-PITIUserLookupPerson -State $state -Query 'print').People[0]

            $person.Key | Should -BeLike 'ad:cn=svc-print,*'
            $person.UserPrincipalName | Should -BeExactly ''
        }

        It 'reports a partial search when one search source failed' {
            Mock Get-ParAdUser -ModuleName ParITInternalUserLookup { throw 'AD unavailable.' }
            $partial = New-PITIUserLookupState -WarningAction SilentlyContinue

            $adOnly = Find-PITIUserLookupPerson -State $partial -Query 'sam taylor'
            $synced = Find-PITIUserLookupPerson -State $partial -Query 'jordan'

            $adOnly.Status | Should -BeExactly 'Ready'
            $adOnly.UnavailableSources | Should -Be @('ActiveDirectory')
            $adOnly.People | Should -HaveCount 0
            $synced.People.DisplayName | Should -BeExactly 'Jordan Rivera'
            $synced.People[0].Sources | Should -BeExactly 'Entra ID'
        }

        It 'is unavailable when <Name>' -ForEach @(
            @{ Name = 'no state is loaded'; Failed = @(); NoState = $true }
            @{ Name = 'both search sources failed'; Failed = @('Get-ParAdUser', 'Get-ParEntraUserRecord'); NoState = $false }
        ) {
            foreach ($command in $Failed) {
                Mock $command -ModuleName ParITInternalUserLookup { throw 'Unavailable.' }
            }
            $searchState = if ($NoState) { $null } else { New-PITIUserLookupState -WarningAction SilentlyContinue }

            $result = Find-PITIUserLookupPerson -State $searchState -Query 'jordan'

            $result.Status | Should -BeExactly 'Unavailable'
            $result.UnavailableSources | Should -Be @('ActiveDirectory', 'Entra')
            $result.People | Should -HaveCount 0
        }
    }

    Context 'Profile' {
        It 'joins devices, assets and issues by UPN, ignoring case' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:jordan.rivera@example.invalid'

            $userProfile.Person.DisplayName | Should -BeExactly 'Jordan Rivera'
            $userProfile.ActiveDirectory.Records.LockedOut | Should -BeTrue
            $userProfile.Intune.Records.deviceName | Should -BeExactly 'SYNTH-LOOKUP-JRIVERA-LT'
            $userProfile.Jamf.Records.general.name | Should -BeExactly 'SYNTH-LOOKUP-JRIVERA-MAC'
            $userProfile.Cmdb.Records.Asset.assetId | Should -Be @('LOOKUP-ASSET-001', 'LOOKUP-ASSET-101')
            $userProfile.Cmdb.Records.MappingCount | Should -Be @(1, 1)
        }

        It 'summarizes a synced person from their AD account' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:jordan.rivera@example.invalid'
            $account = $userProfile.Accounts

            $account | Should -HaveCount 1
            $account.Source | Should -BeExactly 'ActiveDirectory'
            $account.DisplayName | Should -BeExactly 'Jordan Rivera'
            $account.SamAccountName | Should -BeExactly 'jrivera'
            $account.Manager | Should -BeExactly 'Casey Park'
            $account.Enabled | Should -BeTrue
            $account.LockedOut | Should -BeTrue
            $account.PasswordExpired | Should -BeFalse
            $account.PasswordLastSet | Should -BeOfType [datetime]
            $account.SyncedToEntra | Should -BeTrue
        }

        It 'summarizes a cloud-only person from Entra, without AD-only flags' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:morgan.lee@example.invalid'
            $account = $userProfile.Accounts

            $account | Should -HaveCount 1
            $account.Source | Should -BeExactly 'Entra'
            $account.Mail | Should -BeExactly 'morgan.lee@example.invalid'
            $account.Title | Should -BeExactly 'Designer'
            $account.Manager | Should -BeExactly ''
            $account.LockedOut | Should -BeNullOrEmpty
            $account.PasswordExpired | Should -BeNullOrEmpty
            $account.PasswordLastSet | Should -BeOfType [datetime]
        }

        It 'summarizes each Entra account that shares a UPN' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:duplicate@example.invalid'

            $userProfile.Accounts.DisplayName | Should -Be @('Duplicate One', 'Duplicate Two')
            $userProfile.Accounts.Enabled | Should -Be @($true, $false)
        }

        It 'lists open Jira issues first, most recently updated first, including case-different emails' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:jordan.rivera@example.invalid'

            $userProfile.Jira.Records.key | Should -Be @('PSD-1201', 'PSD-1188', 'PSD-1102')
        }

        It 'never matches a Jira issue whose reporter email is hidden' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:morgan.lee@example.invalid'

            $userProfile.Jira.Records.key | Should -BeExactly 'PSD-1207'
        }

        It 'keeps a CMDB assignment whose person reference has several mappings, with its count' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:alex@example.invalid'
            $ambiguous = @($userProfile.Cmdb.Records | Where-Object MappingCount -GT 1)

            $userProfile.Intune.Records | Should -HaveCount 6
            $ambiguous | Should -HaveCount 1
            $ambiguous[0].PersonReference | Should -BeExactly 'COMPARE-PERSON-DUPLICATE'
            $ambiguous[0].MappingCount | Should -Be 2
        }

        It 'keeps every Entra account that shares the UPN' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:duplicate@example.invalid'

            $userProfile.Entra.Records.displayName | Should -Be @('Duplicate One', 'Duplicate Two')
            $userProfile.ActiveDirectory.Records | Should -HaveCount 0
        }

        It 'shows empty joined sections as Ready for a new starter with no devices' {
            $userProfile = Get-TestProfile -State $state -PersonKey 'upn:riley.brooks@example.invalid'

            foreach ($section in 'Intune', 'Jamf', 'Cmdb') {
                $userProfile.$section.Status | Should -BeExactly 'Ready'
                $userProfile.$section.Records | Should -HaveCount 0
            }
            $userProfile.Jira.Records.key | Should -BeExactly 'PSD-1210'
        }

        It 'marks every joined section NoUserPrincipalName for an account without a UPN' {
            $key = (Find-PITIUserLookupPerson -State $state -Query 'svc').People[0].Key

            $userProfile = Get-TestProfile -State $state -PersonKey $key

            $userProfile.ActiveDirectory.Records.SamAccountName | Should -BeExactly 'svc-print'
            foreach ($section in 'Intune', 'Jamf', 'Cmdb', 'Jira') {
                $userProfile.$section.Status | Should -BeExactly 'NoUserPrincipalName'
                $userProfile.$section.Records | Should -HaveCount 0
            }
        }

        It 'marks the <Section> section Failed when <Command> failed' -ForEach @(
            @{ Section = 'Intune'; Command = 'Get-ParIntuneDeviceRecord' }
            @{ Section = 'Jamf'; Command = 'Get-ParJamfComputer' }
            @{ Section = 'Cmdb'; Command = 'Get-ParCmdbAsset' }
            @{ Section = 'Cmdb'; Command = 'Get-ParCmdbPersonMapping' }
            @{ Section = 'Jira'; Command = 'Get-ParJiraIssue' }
        ) {
            Mock $Command -ModuleName ParITInternalUserLookup { throw 'Unavailable.' }
            $partial = New-PITIUserLookupState -WarningAction SilentlyContinue

            $userProfile = Get-TestProfile -State $partial -PersonKey 'upn:jordan.rivera@example.invalid'

            $userProfile.$Section.Status | Should -BeExactly 'Failed'
            $userProfile.$Section.Records | Should -HaveCount 0
            $userProfile.ActiveDirectory.Status | Should -BeExactly 'Ready'
        }

        It 'returns nothing for <Name>' -ForEach @(
            @{ Name = 'a replaced snapshot'; SnapshotId = 'old'; PersonKey = 'upn:jordan.rivera@example.invalid' }
            @{ Name = 'an unknown person'; SnapshotId = $null; PersonKey = 'upn:nobody@example.invalid' }
            @{ Name = 'a key with different case'; SnapshotId = $null; PersonKey = 'UPN:JORDAN.RIVERA@EXAMPLE.INVALID' }
        ) {
            $id = if ($SnapshotId) { $SnapshotId } else { $state.SnapshotId }

            Get-PITIUserLookupProfile -State $state -SnapshotId $id -PersonKey $PersonKey | Should -BeNullOrEmpty
            Get-PITIUserLookupProfile -State $null -SnapshotId $id -PersonKey $PersonKey | Should -BeNullOrEmpty
        }

        It 'never reads sources again after the state is loaded' {
            foreach ($entry in $sourceCommands) {
                Mock $entry.Command -ModuleName ParITInternalUserLookup { throw 'Sources must not be read again.' }
            }

            $person = (Find-PITIUserLookupPerson -State $state -Query 'jordan').People[0]
            $userProfile = Get-TestProfile -State $state -PersonKey $person.Key

            $userProfile.Jira.Records | Should -HaveCount 3
            foreach ($entry in $sourceCommands) {
                Should -Invoke $entry.Command -ModuleName ParITInternalUserLookup -Times 0 -Exactly
            }
        }
    }

    Context 'Sample people' {
        It 'finds someone for every sample the page offers' {
            $pagePath = Join-Path $PSScriptRoot 'pages/UserLookup.ps1'
            $queries = @(Select-String -Path $pagePath -Pattern "Query = '([^']+)'" | ForEach-Object { $_.Matches[0].Groups[1].Value })

            $queries | Should -HaveCount 6
            foreach ($query in $queries) {
                $result = Find-PITIUserLookupPerson -State $state -Query $query
                $result.Status | Should -BeExactly 'Ready' -Because "sample '$query' must search"
                $result.People.Count | Should -BeGreaterThan 0 -Because "sample '$query' must find someone"
            }
            (Find-PITIUserLookupPerson -State $state -Query 'riley').People | Should -HaveCount 2
        }
    }

    Context 'Display values' {
        It 'formats <Name>' -ForEach @(
            @{ Name = 'true'; Value = $true; Expected = 'Yes' }
            @{ Name = 'false'; Value = $false; Expected = 'No' }
            @{ Name = 'a UTC timestamp'; Value = [datetime] '2026-12-16T08:20:00Z'; Expected = '2026-12-16 08:20 UTC' }
            @{ Name = 'an array'; Value = @('a', '', 'b'); Expected = 'a, b' }
            @{ Name = 'null'; Value = $null; Expected = 'Not recorded' }
            @{ Name = 'blank text'; Value = '  '; Expected = 'Not recorded' }
        ) {
            Format-PITIUserLookupValue -Value $Value | Should -BeExactly $Expected
        }

        It 'uses the supplied fallback for blank values' {
            Format-PITIUserLookupValue -Value $null -Fallback 'Never' | Should -BeExactly 'Never'
        }
    }
}

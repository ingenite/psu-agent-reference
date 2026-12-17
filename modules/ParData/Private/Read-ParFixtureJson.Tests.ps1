Describe 'ParData JSON lookup sources' {
    BeforeAll {
        $modulePath = Join-Path $PSScriptRoot '../ParData.psd1'
        $dataDirectory = Join-Path $PSScriptRoot '../../../data'
        $existingFixtureVariable = Get-Variable -Name 'PAR_FixturePaths' -Scope Global -ErrorAction SilentlyContinue

        function Import-TestParData {
            param([hashtable] $FixturePaths = @{})

            Remove-Module ParData -ErrorAction SilentlyContinue
            Import-Module $modulePath -ArgumentList $FixturePaths -Force
        }
    }

    BeforeEach {
        Remove-Variable -Name 'PAR_FixturePaths' -Scope Global -ErrorAction SilentlyContinue
        $fixturePath = Join-Path $TestDrive 'issues.json'
        Import-TestParData -FixturePaths @{ JiraIssue = $fixturePath }
    }

    AfterAll {
        Remove-Module ParData -ErrorAction SilentlyContinue
        Remove-Variable -Name 'PAR_FixturePaths' -Scope Global -ErrorAction SilentlyContinue
        if ($null -ne $existingFixtureVariable) {
            Set-Variable -Name 'PAR_FixturePaths' -Scope Global -Value $existingFixtureVariable.Value
        }
    }

    Context 'Repository defaults' {
        It 'reads <Command> from data/<File> as plain objects without Graph modules' -ForEach @(
            @{ Command = 'Get-ParAdUser'; File = 'ad-users.json'; Property = 'SamAccountName' }
            @{ Command = 'Get-ParEntraUserRecord'; File = 'entra-user-records.json'; Property = 'userPrincipalName' }
            @{ Command = 'Get-ParIntuneDeviceRecord'; File = 'intune-device-records.json'; Property = 'deviceName' }
            @{ Command = 'Get-ParJamfComputer'; File = 'jamf-computers.json'; Property = 'udid' }
            @{ Command = 'Get-ParJiraIssue'; File = 'jira-issues.json'; Property = 'key' }
        ) {
            Import-TestParData
            Mock Import-Module -ModuleName ParData { throw 'No module should be imported.' }
            $expected = @(Get-Content -LiteralPath (Join-Path $dataDirectory $File) -Raw | ConvertFrom-Json)

            $records = @(& $Command)

            $records | Should -HaveCount $expected.Count
            $records[0] | Should -BeOfType [System.Management.Automation.PSCustomObject]
            $records.$Property | Should -Be $expected.$Property
        }

        It 'accepts the new source names through PAR_FixturePaths JSON' {
            $sharedPath = Join-Path $TestDrive 'shared-ad.json'
            Set-Content -LiteralPath $sharedPath -Value '[{"DistinguishedName":"CN=A","SamAccountName":"a","UserPrincipalName":null,"Name":"A","Enabled":true}]'
            Set-Variable -Name 'PAR_FixturePaths' -Scope Global -Value (@{ AdUser = $sharedPath } | ConvertTo-Json -Compress)
            Import-TestParData

            (Get-ParAdUser).SamAccountName | Should -BeExactly 'a'
        }
    }

    Context 'Shared JSON reader contract' {
        It 'returns no records for <Name> files' -ForEach @(
            @{ Name = 'zero-byte'; Content = '' }
            @{ Name = 'whitespace-only'; Content = "  `r`n  " }
            @{ Name = 'empty-array'; Content = '[]' }
        ) {
            Set-Content -LiteralPath $fixturePath -Value $Content -NoNewline

            @(Get-ParJiraIssue) | Should -HaveCount 0
        }

        It 'preserves order, duplicates, nested objects and null values' {
            $issues = '[{"id":"2","key":"B-2","fields":{"reporter":{"emailAddress":null}}},{"id":"1","key":"A-1","fields":{}},{"id":"1","key":"A-1","fields":{}}]'
            Set-Content -LiteralPath $fixturePath -Value $issues

            $records = @(Get-ParJiraIssue)

            $records.key | Should -Be @('B-2', 'A-1', 'A-1')
            $records[0].fields.reporter.PSObject.Properties.Name | Should -Contain 'emailAddress'
            $records[0].fields.reporter.emailAddress | Should -BeNullOrEmpty
        }

        It 'converts ISO 8601 timestamps, including Jira offsets, to DateTime' {
            Set-Content -LiteralPath $fixturePath -Value '[{"id":"1","key":"A-1","fields":{"created":"2026-12-16T08:20:00.000+0000"}}]'

            $created = (Get-ParJiraIssue).fields.created

            $created | Should -BeOfType [datetime]
            $created.ToUniversalTime().ToString('o') | Should -BeExactly '2026-12-16T08:20:00.0000000Z'
        }

        It 'rejects <Name> before emitting any record' -ForEach @(
            @{ Name = 'malformed JSON'; Content = '[{"id":"1",'; Message = '*Invalid Jira issue fixture*' }
            @{ Name = 'a top-level object'; Content = '{"id":"1","key":"A-1","fields":{}}'; Message = '*expected a JSON array*' }
            @{ Name = 'a record that is not an object'; Content = '[{"id":"1","key":"A-1","fields":{}},"text"]'; Message = '*record 2: expected a JSON object*' }
            @{ Name = 'a record missing a required property'; Content = '[{"id":"1","key":"A-1","fields":{}},{"id":"2","Key":"B-2","fields":{}}]'; Message = '*record 2: missing key*' }
        ) {
            Set-Content -LiteralPath $fixturePath -Value $Content
            $received = @()
            $failure = $null

            try {
                Get-ParJiraIssue | ForEach-Object { $received += $_ }
            }
            catch {
                $failure = $_
            }

            $failure.Exception.Message | Should -BeLike $Message
            $received | Should -HaveCount 0
        }

        It 'names the path when the file is missing' {
            $missingPath = Join-Path $TestDrive 'missing-issues.json'
            Import-TestParData -FixturePaths @{ JiraIssue = $missingPath }

            { Get-ParJiraIssue } | Should -Throw -ExpectedMessage "*Cannot read Jira issue fixture '$missingPath'*"
        }
    }

    Context 'Shared demonstration dataset' {
        BeforeAll {
            $entraRecords = @(Get-Content -LiteralPath (Join-Path $dataDirectory 'entra-user-records.json') -Raw | ConvertFrom-Json)
            $intuneRecords = @(Get-Content -LiteralPath (Join-Path $dataDirectory 'intune-device-records.json') -Raw | ConvertFrom-Json)
        }

        It 'repeats every entra-users.csv user with the same values' {
            foreach ($row in Import-Csv -LiteralPath (Join-Path $dataDirectory 'entra-users.csv')) {
                $record = @($entraRecords | Where-Object id -CEQ $row.id)
                $record | Should -HaveCount 1
                $record[0].displayName | Should -BeExactly $row.displayName
                $record[0].userPrincipalName | Should -BeExactly $row.userPrincipalName
                [string] $record[0].mail | Should -BeExactly $row.mail
                [string] $record[0].accountEnabled | Should -BeExactly $row.accountEnabled
            }
        }

        It 'repeats every intune-devices.csv device with the same values' {
            $dateColumns = @('enrolledDateTime', 'lastSyncDateTime')
            foreach ($row in Import-Csv -LiteralPath (Join-Path $dataDirectory 'intune-devices.csv')) {
                $record = @($intuneRecords | Where-Object id -CEQ $row.id)
                $record | Should -HaveCount 1
                foreach ($property in $row.PSObject.Properties) {
                    if ($property.Name -in $dateColumns) {
                        $record[0].($property.Name).ToUniversalTime() | Should -Be ([datetime] $property.Value).ToUniversalTime()
                    }
                    else {
                        [string] $record[0].($property.Name) | Should -BeExactly $property.Value
                    }
                }
            }
        }
    }
}

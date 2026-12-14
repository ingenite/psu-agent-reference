Describe 'Component Guide' {
    BeforeAll {
        # Stand-ins capture registrations, navigation and pages, and skip rendering; the real cmdlets need a PSU host.
        function New-PSUApp {
            param($Name, $FilePath, $BaseUrl, $Environment, [switch] $AutoDeploy)
            [pscustomobject]@{ Name = $Name; FilePath = $FilePath; BaseUrl = $BaseUrl }
        }
        function New-UDListItem {
            param($Label, $Href)
            [pscustomobject]@{ Label = $Label; Href = $Href }
        }
        function New-UDPage {
            param($Name, $Url, [switch] $DefaultHomePage, [switch] $AutoInclude, $Content)
            [pscustomobject]@{ Name = $Name; Url = $Url; IsHome = $DefaultHomePage.IsPresent; Content = $Content }
        }
        function New-UDApp { }
        function New-UDContainer { param($Children) }

        $registrations = @(. (Join-Path $PSScriptRoot '../../.universal/dashboards.ps1'))
        . (Join-Path $PSScriptRoot 'ComponentGuide.ps1')
        $pageFiles = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'pages') -Filter '*.ps1')
        $pages = @($pageFiles | ForEach-Object { . $_.FullName })
    }

    It 'is registered at /component-guide' {
        $registration = @($registrations | Where-Object FilePath -eq 'dashboards/ComponentGuide/ComponentGuide.ps1')
        $registration | Should -HaveCount 1
        $registration.BaseUrl | Should -BeExactly '/component-guide'
    }

    It 'lists every page in the navigation and nothing else' {
        ($Navigation.Href | Sort-Object) | Should -Be ($pages.Url | Sort-Object)
    }

    It 'opens on Start here, which links to every other page' {
        $homePage = @($pages | Where-Object IsHome)
        $homePage | Should -HaveCount 1
        $homePage.Url | Should -BeExactly '/start-here'

        # Dot-sourcing the page content defines its $sections without rendering it.
        . $homePage[0].Content
        $otherPageLinks = $pages | Where-Object { -not $_.IsHome } | ForEach-Object { "/component-guide$($_.Url)" }
        ($sections.Href | Sort-Object) | Should -Be ($otherPageLinks | Sort-Object)
    }

    It 'leaves styling to the theme and component parameters outside the CSS and JavaScript page' {
        $nativeFiles = @(Get-Item -Path (Join-Path $PSScriptRoot 'ComponentGuide.ps1')) + @($pageFiles | Where-Object Name -ne 'CssAndJavaScript.ps1')
        $stylingPattern = '-Style\b|-Sx\b|-ClassName\b|New-UDStyle|New-UDHtml|New-UDElement|Invoke-UDJavaScript'
        Select-String -Path $nativeFiles.FullName -Pattern $stylingPattern | Should -BeNullOrEmpty
    }

    It 'calculates every accent in Theme.psd1 from the canvas hue' {
        $themePage = @($pages | Where-Object Url -eq '/theme')
        $themePage | Should -HaveCount 1
        $Repository = (Resolve-Path -Path (Join-Path $PSScriptRoot '../..')).Path

        # Dot-sourcing the page content runs its calculations; the New-UDContainer stand-in skips rendering.
        . $themePage[0].Content
        $derivations.Results | Should -HaveCount 12
        foreach ($result in $derivations.Results) {
            $result.Matches | Should -BeTrue -Because "the calculated $($result.Mode) color is $($result.Color)"
        }
    }

    It 'keeps text and accents at 4.5:1 or more in both modes' {
        $themePage = @($pages | Where-Object Url -eq '/theme')
        $Repository = (Resolve-Path -Path (Join-Path $PSScriptRoot '../..')).Path
        . $themePage[0].Content
        $measured = @($groups.Rows.Values | Where-Object { $null -ne $_.Ratio })
        $measured | Should -HaveCount 24
        foreach ($value in $measured) {
            $value.Ratio | Should -BeGreaterOrEqual 4.5 -Because "$($value.Mode) $($value.Value) is text or an accent"
        }
    }

    It 'records the owner approval directly before each .NET math call' {
        $guideFiles = Get-ChildItem -Path $PSScriptRoot -Filter '*.ps1' -Recurse
        $uses = @(Select-String -Path $guideFiles.FullName -Pattern '\[math\]::\w+\(' -Context 1, 0)
        $uses | Should -Not -BeNullOrEmpty
        foreach ($use in $uses) {
            $use.Filename | Should -BeExactly 'Theme.ps1'
            $use.Context.PreContext[0] | Should -Match '^\s*# ADR-0004 file exception, owner-approved:' -Because "line $($use.LineNumber) calls .NET"
        }
    }

    It 'records the owner approval directly before each CSS or JavaScript use' {
        # ADR-0004 file-scope exceptions need the approval comment on the line before the use.
        $exceptionPath = Join-Path $PSScriptRoot 'pages/CssAndJavaScript.ps1'
        $uses = @(Select-String -Path $exceptionPath -Pattern '^\s*New-UDStyle\b|Invoke-UDJavaScript -JavaScript|\s-(Sx|Style) @\{' -Context 1, 0)
        $uses | Should -Not -BeNullOrEmpty
        foreach ($use in $uses) {
            $use.Context.PreContext[0] | Should -Match '^\s*# ADR-0004 file exception, owner-approved:' -Because "line $($use.LineNumber) uses CSS or JavaScript"
        }
    }
}

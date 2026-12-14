New-UDPage -Name 'Theme' -Url '/theme' -AutoInclude -Content {
    function ConvertFrom-HexColor {
        param([string] $Color)
        foreach ($offset in 1, 3, 5) {
            [int] "0x$($Color.Substring($offset, 2))"
        }
    }

    function Get-RelativeLuminance {
        param([string] $Color)
        $channels = foreach ($channel in ConvertFrom-HexColor -Color $Color) {
            $value = $channel / 255
            if ($value -le 0.04045) {
                $value / 12.92
            }
            else {
                # ADR-0004 file exception, owner-approved: [math]::Pow, because PowerShell has no power operator.
                [math]::Pow(($value + 0.055) / 1.055, 2.4)
            }
        }
        0.2126 * $channels[0] + 0.7152 * $channels[1] + 0.0722 * $channels[2]
    }

    function Get-ContrastRatio {
        param([string] $Foreground, [string] $Background)
        $luminances = @(
            Get-RelativeLuminance -Color $Foreground
            Get-RelativeLuminance -Color $Background
        ) | Sort-Object -Descending
        ($luminances[0] + 0.05) / ($luminances[1] + 0.05)
    }

    function ConvertTo-HslColor {
        param([string] $Color)
        $red, $green, $blue = ConvertFrom-HexColor -Color $Color | ForEach-Object { $_ / 255 }
        $measure = $red, $green, $blue | Measure-Object -Maximum -Minimum
        $range = $measure.Maximum - $measure.Minimum
        $lightness = ($measure.Maximum + $measure.Minimum) / 2
        $hue = 0
        $saturation = 0
        if ($range -gt 0) {
            $saturation = if ($lightness -le 0.5) { $range / ($measure.Maximum + $measure.Minimum) } else { $range / (2 - $measure.Maximum - $measure.Minimum) }
            $sector = if ($measure.Maximum -eq $red) { ($green - $blue) / $range } elseif ($measure.Maximum -eq $green) { 2 + ($blue - $red) / $range } else { 4 + ($red - $green) / $range }
            $hue = ($sector * 60 + 360) % 360
        }
        [pscustomobject]@{ Hue = $hue; Saturation = $saturation * 100; Lightness = $lightness * 100 }
    }

    function ConvertFrom-HslColor {
        param([double] $Hue, [double] $Saturation, [double] $Lightness)
        $hueFraction = $Hue / 360
        $saturationFraction = $Saturation / 100
        $lightnessFraction = $Lightness / 100
        $upper = if ($lightnessFraction -le 0.5) { $lightnessFraction * (1 + $saturationFraction) } else { $lightnessFraction + $saturationFraction - $lightnessFraction * $saturationFraction }
        $lower = 2 * $lightnessFraction - $upper
        $channels = foreach ($offset in (1 / 3), 0, (-1 / 3)) {
            $position = ($hueFraction + $offset) % 1
            if ($position -lt 0) {
                $position += 1
            }
            $value = if ($position -lt 1 / 6) { $lower + ($upper - $lower) * $position * 6 } elseif ($position -lt 1 / 2) { $upper } elseif ($position -lt 2 / 3) { $lower + ($upper - $lower) * (2 / 3 - $position) * 6 } else { $lower }
            [int] ($value * 255)
        }
        '#{0:X2}{1:X2}{2:X2}' -f $channels[0], $channels[1], $channels[2]
    }

    function Find-ReadableColor {
        param(
            [double] $Hue,
            [double] $Saturation,
            [string[]] $Background,
            [ValidateSet('Lighter', 'Darker')] [string] $Direction,
            [double] $Minimum = 4.5
        )
        $lightnesses = if ($Direction -eq 'Lighter') { 50..95 } else { 50..6 }
        foreach ($lightness in $lightnesses) {
            $color = ConvertFrom-HslColor -Hue $Hue -Saturation $Saturation -Lightness $lightness
            $ratios = foreach ($surface in $Background) {
                Get-ContrastRatio -Foreground $color -Background $surface
            }
            $lowest = ($ratios | Measure-Object -Minimum).Minimum
            if ($lowest -ge $Minimum) {
                return [pscustomobject]@{ Color = $color; Lightness = $lightness; Ratio = $lowest }
            }
        }
    }

    function Get-ThemeValue {
        param([hashtable] $Section, [string] $Path)
        $value = $Section
        foreach ($key in $Path -split '\.') {
            $value = $value[$key]
        }
        $value
    }

    $theme = Import-PowerShellDataFile -Path (Join-Path $Repository 'dashboards/ComponentGuide/Theme.psd1')
    $modes = @(
        @{ Name = 'Light'; Section = $theme.light; Direction = 'Darker' }
        @{ Name = 'Dark'; Section = $theme.dark; Direction = 'Lighter' }
    )
    $darkCanvas = $theme.dark.palette.background.default
    $canvasHue = (ConvertTo-HslColor -Color $darkCanvas).Hue
    $complementHue = ($canvasHue + 180) % 360

    $canvasNotes = @{
        '#28282D' = 'The darkest, and nearly neutral with a faint violet cast. With so little color, its complement says little.'
        '#2F3437' = 'A cool blue-gray. Dark enough for a lighter paper surface on top, light enough not to read as black.'
        '#373F43' = 'The lightest. A paper surface one step lighter would leave secondary text close to the 4.5:1 line.'
    }
    $canvases = foreach ($color in '#28282D', '#2F3437', '#373F43') {
        $hsl = ConvertTo-HslColor -Color $color
        [pscustomobject]@{
            Color = $color
            Summary = 'Hue {0:N1}°, saturation {1:N1}%, lightness {2:N1}%' -f $hsl.Hue, $hsl.Saturation, $hsl.Lightness
            WhiteText = 'White text: {0:N1}:1' -f (Get-ContrastRatio -Foreground '#FFFFFF' -Background $color)
            Note = $canvasNotes[$color]
            IsChosen = $color -eq $darkCanvas
        }
    }

    $exampleText = $theme.dark.palette.text.secondary
    $examplePaper = $theme.dark.palette.background.paper
    $exampleSteps = @(
        @{ Label = "Relative luminance of $exampleText"; Value = '{0:N4}' -f (Get-RelativeLuminance -Color $exampleText) }
        @{ Label = "Relative luminance of $examplePaper"; Value = '{0:N4}' -f (Get-RelativeLuminance -Color $examplePaper) }
        @{ Label = '(lighter + 0.05) / (darker + 0.05)'; Value = '{0:N2}:1, above 4.5:1' -f (Get-ContrastRatio -Foreground $exampleText -Background $examplePaper) }
    )
    $codeFunctions = 'Get-RelativeLuminance', 'Get-ContrastRatio', 'Find-ReadableColor'
    $code = ($codeFunctions | ForEach-Object { "function $_ {$((Get-Command -Name $_).Definition)}" -replace '(?m)^ {4}', '' }) -join "`n`n"

    $accents = @(
        @{ Role = 'primary'; Hue = $complementHue; Saturation = 65; Reason = 'The complement of the canvas: copper against blue-gray. Buttons, links, focus and the light app bar.' }
        @{ Role = 'secondary'; Hue = $canvasHue; Saturation = 40; Reason = 'The canvas hue itself with more saturation, so it belongs with the grays.' }
        @{ Role = 'error'; Hue = 356; Saturation = 80; Reason = 'A red held well away from the copper primary.' }
        @{ Role = 'warning'; Hue = 45; Saturation = 90; Reason = 'Gold rather than orange, so a warning is not mistaken for an action.' }
        @{ Role = 'info'; Hue = 215; Saturation = 65; Reason = 'A clearer blue than secondary.' }
        @{ Role = 'success'; Hue = 130; Saturation = 50; Reason = 'A green that stays green in both modes.' }
    )
    $derivations = foreach ($accent in $accents) {
        $results = foreach ($mode in $modes) {
            $palette = $mode.Section.palette
            $found = Find-ReadableColor -Hue $accent.Hue -Saturation $accent.Saturation -Background $palette.background.default, $palette.background.paper -Direction $mode.Direction
            [pscustomobject]@{
                Mode = $mode.Name
                Color = $found.Color
                Detail = 'Lightness {0}%, {1:N1}:1' -f $found.Lightness, $found.Ratio
                Matches = $found.Color -eq $palette[$accent.Role].main
            }
        }
        [pscustomobject]@{
            Role = $accent.Role
            Inputs = 'Hue {0:N1}°, saturation {1}%' -f $accent.Hue, $accent.Saturation
            Reason = $accent.Reason
            Results = $results
        }
    }

    $surfaces = 'palette.background.default', 'palette.background.paper'
    $propertyGroups = @(
        @{
            Title = 'Canvas and surfaces'
            Properties = @(
                @{ Path = 'palette.mode'; Purpose = 'Tells MUI which derived colors to build, such as hover tints and the dark app bar.' }
                @{ Path = 'palette.background.default'; Purpose = 'The page canvas. The ratio is text.primary on it.'; Against = @('palette.text.primary') }
                @{ Path = 'palette.background.paper'; Purpose = 'Cards, tables, menus and dialogs. One lightness step from the canvas, so edges show without shadows.'; Against = @('palette.text.primary') }
            )
        }
        @{
            Title = 'Text and lines'
            Properties = @(
                @{ Path = 'palette.text.primary'; Purpose = 'Body text and headings. The ratio is the lower of canvas and paper.'; Against = $surfaces }
                @{ Path = 'palette.text.secondary'; Purpose = 'Subheaders, captions and list subtitles. Still body text, so still 4.5:1.'; Against = $surfaces }
                @{ Path = 'palette.text.disabled'; Purpose = 'Disabled labels. WCAG sets no minimum for inactive controls; this one stays visible but quiet.' }
                @{ Path = 'palette.divider'; Purpose = 'Dividers and outlined card edges. Decorative, so no minimum applies.' }
            )
        }
        @{
            Title = 'Accents'
            Properties = @(
                @{ Path = 'palette.primary.main'; Purpose = 'The action color. The ratio is the lower of canvas and paper.'; Against = $surfaces }
                @{ Path = 'palette.primary.contrastText'; Purpose = 'Text on a filled primary button. Dark mode uses the anthracite canvas.'; Against = @('palette.primary.main') }
                @{ Path = 'palette.secondary.main'; Purpose = 'The second accent, for secondary buttons and chips.'; Against = $surfaces }
                @{ Path = 'palette.secondary.contrastText'; Purpose = 'Text on a filled secondary button.'; Against = @('palette.secondary.main') }
                @{ Path = 'palette.contrastThreshold'; Purpose = 'Where no contrastText is set, MUI picks black or white text. Its default, 3, accepts 3:1; 4.5 asks for the body-text minimum.' }
            )
        }
        @{
            Title = 'Status colors'
            Properties = @(
                @{ Path = 'palette.error.main'; Purpose = 'Failed states, error alerts and chips.'; Against = $surfaces }
                @{ Path = 'palette.warning.main'; Purpose = 'Pending or risky states.'; Against = $surfaces }
                @{ Path = 'palette.info.main'; Purpose = 'Neutral notices, such as the synthetic-data alert.'; Against = $surfaces }
                @{ Path = 'palette.success.main'; Purpose = 'Completed and healthy states.'; Against = $surfaces }
            )
        }
        @{
            Title = 'Type, shape and component defaults'
            Properties = @(
                @{ Path = 'typography.fontFamily'; Purpose = 'Roboto, then the platform font. Listed in full so the fallback is a choice, not an accident.' }
                @{ Path = 'typography.fontSize'; Purpose = 'The base size in pixels that every variant scales from. 14 is the MUI default, set here to show where it lives.' }
                @{ Path = 'typography.button.textTransform'; Purpose = 'Buttons keep sentence case instead of capitals, so labels read like the text around them.' }
                @{ Path = 'typography.button.fontWeight'; Purpose = 'Medium weight keeps sentence-case labels looking like buttons.' }
                @{ Path = 'shape.borderRadius'; Purpose = 'Corner radius in pixels for cards, buttons, inputs and alerts.' }
                @{ Path = 'props.MuiStack.useFlexGap'; Purpose = 'Stacks space children with a flex gap, which still works when they wrap.' }
                @{ Path = 'props.MuiCard.variant'; Purpose = 'Every card is outlined, so no page has to say so.' }
                @{ Path = 'props.MuiCard.elevation'; Purpose = 'No shadow under outlined cards.' }
            )
        }
    )
    $groups = foreach ($group in $propertyGroups) {
        $rows = foreach ($property in $group.Properties) {
            $values = foreach ($mode in $modes) {
                $value = "$(Get-ThemeValue -Section $mode.Section -Path $property.Path)"
                $ratio = $null
                if ($property.Against) {
                    $ratios = foreach ($againstPath in $property.Against) {
                        Get-ContrastRatio -Foreground $value -Background (Get-ThemeValue -Section $mode.Section -Path $againstPath)
                    }
                    $ratio = ($ratios | Measure-Object -Minimum).Minimum
                }
                [pscustomobject]@{
                    Mode = $mode.Name
                    Value = $value
                    IsColor = $value -like '#*'
                    Ratio = $ratio
                    Detail = if ($null -ne $ratio) { '{0:N1}:1' -f $ratio } else { '' }
                }
            }
            [pscustomobject]@{ Path = $property.Path; Purpose = $property.Purpose; Values = $values }
        }
        [pscustomobject]@{ Title = $group.Title; Rows = $rows }
    }

    $defaults = @(
        @{ Label = 'spacing'; SubTitle = 'One unit is 8 pixels. -Spacing 2 on a Stack or Grid means 16 pixels.' }
        @{ Label = 'breakpoints'; SubTitle = 'xs, sm, md, lg and xl stay at MUI widths, so -MediumSize and New-UDHidden mean the same thing in every app.' }
        @{ Label = 'palette.tonalOffset'; SubTitle = 'MUI derives the light and dark shade of each accent, used for hover, by this amount (0.2).' }
        @{ Label = 'overrides and globalStyle'; SubTitle = 'Both accept CSS. They belong with the approved exceptions on the CSS and JavaScript page, not in this theme.' }
    )

    $components = @(
        @{ Name = 'Theme.psd1'; Why = 'Not a component: the theme as a data file. New-UDApp -Theme takes the hashtable Import-PowerShellDataFile returns, with light and dark sections.' }
        @{ Name = 'New-UDIcon'; Why = '-Color takes any hex value, and -Solid fills the icon, which makes a square a color swatch with no CSS. -Border keeps it visible on a surface of the same color.' }
        @{ Name = 'New-UDSyntaxHighlighter'; Why = 'Shows code with highlighting. Here it shows the source of the functions this page runs, read with Get-Command.' }
        @{ Name = 'New-UDGrid'; Why = 'Nested grids put the light and dark value side by side, each -ExtraSmallSize 6, even on a phone.' }
        @{ Name = 'New-UDCard'; Why = 'One card per canvas, accent and property group, so each can be read on its own.' }
        @{ Name = 'New-UDChip'; Why = 'Marks the chosen canvas, and whether each calculated accent matches the theme file.' }
        @{ Name = 'New-UDButton, New-UDSwitch, New-UDProgress, New-UDAlert'; Why = 'Samples that take their colors from the theme. A switch defaults to -Color default, a gray; -Color primary gives it the accent. Switch modes to see the other palette.' }
    )

    function New-ColorSample {
        param([string] $Label, [string] $Value, [string] $Detail, [switch] $IsColor)
        New-UDStack -Direction column -Spacing 0 -Children {
            New-UDTypography -Text $Label -Variant caption
            New-UDStack -Direction row -Spacing 1 -AlignItems center -Children {
                if ($IsColor) {
                    New-UDIcon -Icon 'Square' -Solid -Color $Value -Size lg -Border
                }
                New-UDTypography -Text $Value -Variant body2
            }
            if ($Detail) {
                New-UDTypography -Text $Detail -Variant caption
            }
        }
    }

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '08 / THEME' -Variant overline
                New-UDTypography -Text 'One palette, two canvases.' -Variant h4
                New-UDTypography -Text 'This guide ships its own theme in Theme.psd1, a data file the app loads with Import-PowerShellDataFile. No color in it was picked by eye. Start from a dark canvas, measure contrast, then turn the canvas hue around to get the accents. This page runs the same calculations and checks them against the file.' -Variant body1
            }
            New-UDAlert -Severity info -Title 'An approved exception, for this page only' -Text 'Contrast needs a power of 2.4, and PowerShell has no power operator. This page and its tests use [math]::Pow from .NET, with the owner''s approval. Everything else is plain PowerShell.'

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text '1. Choose the canvas' -Variant h5
                New-UDTypography -Text 'The dark canvas is anthracite gray. Three were candidates; the numbers below are calculated as the page loads.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    foreach ($canvas in $canvases) {
                        New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                            $header = New-UDCardHeader -Title $canvas.Color -SubHeader $canvas.Summary
                            $body = New-UDCardBody -Content {
                                New-UDStack -Direction column -Spacing 2 -AlignItems flex-start -Children {
                                    New-UDStack -Direction row -Spacing 2 -AlignItems center -Children {
                                        New-UDIcon -Icon 'Square' -Solid -Color $canvas.Color -Size '2x' -Border
                                        New-UDTypography -Text $canvas.WhiteText -Variant body2
                                    }
                                    New-UDTypography -Text $canvas.Note -Variant body2
                                    if ($canvas.IsChosen) {
                                        New-UDChip -Label 'Chosen' -Color primary -Size small
                                    }
                                }
                            }
                            New-UDCard -Header $header -Body $body -RemoveMargin
                        }
                    }
                }
            }

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text '2. Measure contrast' -Variant h5
                New-UDTypography -Text 'WCAG compares relative luminance: how bright a color looks once each sRGB channel is converted to linear light. The ratio runs from 1:1 to 21:1. Body text needs 4.5:1; large text and the edges of controls need 3:1.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 7 -Children {
                        $header = New-UDCardHeader -Title 'The functions this page runs' -SubHeader 'Read from the page itself with Get-Command'
                        $body = New-UDCardBody -Content {
                            New-UDSyntaxHighlighter -Code $code -Language powershell
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 5 -Children {
                        $header = New-UDCardHeader -Title 'Worked example' -SubHeader 'Dark text.secondary on dark paper'
                        $body = New-UDCardBody -Content {
                            New-UDList -Dense -Children {
                                foreach ($step in $exampleSteps) {
                                    New-UDListItem -Label $step.Value -SubTitle $step.Label
                                }
                            }
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                }
            }

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text '3. Turn the hue around' -Variant h5
                New-UDTypography -Text ('The canvas hue is {0:N1}°. Adding 180° gives its complement, {1:N1}°: a copper that stands apart from blue-gray in either mode. Each accent then keeps its hue and saturation, and only its lightness moves. For the dark canvas Find-ReadableColor steps lighter from 50% until the color reaches 4.5:1 on both canvas and paper; for the light canvas it steps darker. The same copper becomes a light tint at night and a deep shade by day.' -f $canvasHue, $complementHue) -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    foreach ($derivation in $derivations) {
                        New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -SmallSize 6 -MediumSize 4 -Children {
                            $header = New-UDCardHeader -Title $derivation.Role -SubHeader $derivation.Inputs
                            $body = New-UDCardBody -Content {
                                New-UDStack -Direction column -Spacing 2 -AlignItems flex-start -Children {
                                    New-UDTypography -Text $derivation.Reason -Variant body2
                                    New-UDGrid -Version 2 -Container -Spacing 2 -Children {
                                        foreach ($result in $derivation.Results) {
                                            New-UDGrid -Version 2 -Item -ExtraSmallSize 6 -Children {
                                                New-ColorSample -Label $result.Mode -Value $result.Color -Detail $result.Detail -IsColor
                                            }
                                        }
                                    }
                                    if (@($derivation.Results | Where-Object { -not $_.Matches }).Count -eq 0) {
                                        New-UDChip -Label 'Matches Theme.psd1' -Color success -Size small
                                    }
                                    else {
                                        New-UDChip -Label 'Differs from Theme.psd1' -Color error -Size small
                                    }
                                }
                            }
                            New-UDCard -Header $header -Body $body -RemoveMargin
                        }
                    }
                }
            }

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text '4. Every property in Theme.psd1' -Variant h5
                New-UDTypography -Text ('Neutrals swap roles between modes. The dark canvas, {0}, is the light theme''s text.primary and the text on dark-mode primary buttons. Ratios are measured against the property named in each description.' -f $darkCanvas) -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    foreach ($group in $groups) {
                        New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                            $header = New-UDCardHeader -Title $group.Title
                            $body = New-UDCardBody -Content {
                                New-UDStack -Direction column -Spacing 2 -Divider { New-UDDivider } -Children {
                                    foreach ($row in $group.Rows) {
                                        New-UDStack -Direction column -Spacing 1 -Children {
                                            New-UDTypography -Text $row.Path -Variant subtitle2
                                            New-UDTypography -Text $row.Purpose -Variant body2
                                            New-UDGrid -Version 2 -Container -Spacing 2 -Children {
                                                foreach ($value in $row.Values) {
                                                    New-UDGrid -Version 2 -Item -ExtraSmallSize 6 -Children {
                                                        New-ColorSample -Label $value.Mode -Value $value.Value -Detail $value.Detail -IsColor:$value.IsColor
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            New-UDCard -Header $header -Body $body -RemoveMargin
                        }
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $header = New-UDCardHeader -Title 'Left at the MUI default' -SubHeader 'Not in Theme.psd1, on purpose'
                        $body = New-UDCardBody -Content {
                            New-UDList -Dense -Children {
                                foreach ($default in $defaults) {
                                    New-UDListItem -Label $default.Label -SubTitle $default.SubTitle
                                }
                            }
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                }
            }

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text '5. See it in this mode' -Variant h5
                New-UDTypography -Text 'These samples set only a color name such as primary or warning; the theme supplies the rest. Use the toggle in the app bar to see the other palette.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $header = New-UDCardHeader -Title 'Actions' -SubHeader 'primary, secondary and text.disabled'
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 2 -AlignItems flex-start -Children {
                                New-UDButton -Text 'Approve ring 2' -Variant contained -Color primary -OnClick {
                                    Show-UDToast -Message 'Preview only: nothing was approved.' -Duration 3000
                                }
                                New-UDButton -Text 'Schedule later' -Variant outlined -Color secondary -OnClick {
                                    Show-UDToast -Message 'Preview only: nothing was scheduled.' -Duration 3000
                                }
                                New-UDButton -Text 'Roll back' -Variant contained -Disabled
                                New-UDSwitch -Id 'guide-theme-switch' -Label 'Notify owners' -Checked $true -Color primary
                                New-UDProgress -PercentComplete 65
                            }
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $header = New-UDCardHeader -Title 'Status' -SubHeader 'Chip text chosen by contrastThreshold'
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 2 -Children {
                                New-UDStack -Direction row -Spacing 1 -Children {
                                    New-UDChip -Label 'Failed' -Color error -Size small
                                    New-UDChip -Label 'Pending' -Color warning -Size small
                                    New-UDChip -Label 'Info' -Color info -Size small
                                    New-UDChip -Label 'Patched' -Color success -Size small
                                }
                                New-UDAlert -Severity warning -Text 'Ring 2 waits for approval.'
                                New-UDAlert -Severity success -Text 'Ring 1 finished without errors.'
                            }
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                }
            }

            $componentHeader = New-UDCardHeader -Title 'Components on this page' -SubHeader 'Read the page source alongside this list.'
            $componentBody = New-UDCardBody -Content {
                New-UDList -Dense -Children {
                    foreach ($component in $components) {
                        New-UDListItem -Label $component.Name -SubTitle $component.Why
                    }
                }
            }
            New-UDCard -Header $componentHeader -Body $componentBody -RemoveMargin
        }
    }
}

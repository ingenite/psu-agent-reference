New-UDPage -Name 'Layout' -Url '/layout' -AutoInclude -Content {
    $roles = @(
        @{ Title = 'Container'; Text = 'Centers the page and keeps it from stretching across a very wide screen. It adds side gutters only, never top or bottom space.' }
        @{ Title = 'Stack'; Text = 'Lines its children up in one direction, a column or a row, with equal spacing. It never wraps, so a long row runs off a narrow screen.' }
        @{ Title = 'Grid'; Text = 'Divides the width into 12 columns. Each item says how many it takes at each screen size, so items wrap onto new rows when space runs out.' }
    )
    $stats = @(
        @{ Value = '42'; Label = 'Servers' }
        @{ Value = '3'; Label = 'Pending' }
        @{ Value = '98%'; Label = 'Patched' }
    )
    $typeScale = @(
        @{ Variant = 'overline'; Role = 'Section label above a heading' }
        @{ Variant = 'h4'; Role = 'Page title' }
        @{ Variant = 'h6'; Role = 'Section heading' }
        @{ Variant = 'subtitle1'; Role = 'Short emphasized line' }
        @{ Variant = 'body1'; Role = 'Paragraph text' }
        @{ Variant = 'body2'; Role = 'Secondary or supporting text' }
        @{ Variant = 'caption'; Role = 'Footnotes and fine print' }
    )
    $skeleton = @'
New-UDContainer -Children {
    New-UDStack -Direction column -Spacing 4 -Children {
        New-UDTypography -Text 'Page title' -Variant h4
        New-UDGrid -Version 2 -Container -Spacing 3 -Children {
            New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                New-UDCard -Title 'One of three'
            }
        }
    }
}
'@
    $components = @(
        @{ Name = 'New-UDContainer'; Why = 'Outermost wrapper. Centers content and caps its width.' }
        @{ Name = 'New-UDStack'; Why = 'Vertical rhythm for the page and short rows such as the stats strip and toolbar. -Divider adds lines between children.' }
        @{ Name = 'New-UDGrid'; Why = '-Container holds items; each -Item sets column counts with -ExtraSmallSize, -SmallSize, -MediumSize and -LargeSize. -Version 2 selects the current MUI grid.' }
        @{ Name = 'New-UDHidden'; Why = 'Shows a different hint on narrow and wide screens. -Up hides at that size and wider; -Down hides at that size and narrower.' }
        @{ Name = 'New-UDDivider'; Why = 'Separates sections, or stack children when passed to -Divider with -Orientation vertical and -FlexItem.' }
        @{ Name = 'New-UDTypography'; Why = 'All text on the page. -Variant sets its role and size.' }
        @{ Name = 'New-UDSyntaxHighlighter'; Why = 'Displays read-only code with colors and line numbers.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '01 / LAYOUT' -Variant overline
                New-UDTypography -Text 'Three layout components, three jobs.' -Variant h4
                New-UDTypography -Text 'Container sets the page width, Stack spaces things along one line, and Grid makes columns that respond to the screen. Most pages need all three, nested in that order.' -Variant body1
            }
            New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                foreach ($role in $roles) {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 1 -Children {
                                New-UDTypography -Text $role.Title -Variant h6
                                New-UDTypography -Text $role.Text -Variant body2
                            }
                        }
                        New-UDCard -Body $body -RemoveMargin
                    }
                }
            }
            New-UDHidden -Up md -Children {
                New-UDAlert -Severity info -Text 'Narrow screen: each card above takes all 12 columns (-ExtraSmallSize 12), so they stack. Widen the window to see them share a row.'
            }
            New-UDHidden -Down sm -Children {
                New-UDAlert -Severity info -Text 'Wide screen: each card above takes 4 of 12 columns (-MediumSize 4), so three share a row. Narrow the window to see them stack.'
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Stack: one direction, even spacing' -Variant h6
                New-UDTypography -Text 'A row Stack with a vertical divider makes a compact strip of figures. Keep a row to a few short items: it does not wrap, so anything longer belongs in a Grid.' -Variant body1
                New-UDStack -Direction row -Spacing 3 -Divider { New-UDDivider -Orientation vertical -FlexItem } -Children {
                    foreach ($stat in $stats) {
                        New-UDStack -Direction column -Children {
                            New-UDTypography -Text $stat.Value -Variant h5
                            New-UDTypography -Text $stat.Label -Variant caption
                        }
                    }
                }
                New-UDTypography -Text 'A row Stack with -JustifyContent space-between pushes its first and last children to opposite edges, which is the usual title-and-action toolbar.' -Variant body1
                New-UDStack -Direction row -JustifyContent space-between -AlignItems center -Children {
                    New-UDTypography -Text 'Weekly patch report' -Variant subtitle1
                    New-UDButton -Text 'Preview' -Variant outlined -Size small -OnClick {
                        Show-UDToast -Message 'Preview only. No report was generated.' -Duration 4000
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Typography: choose a variant by role' -Variant h6
                New-UDTypography -Text 'Pick the variant that matches what the text does, not how big you want it. Consistent roles make pages easy to scan.' -Variant body1
                New-UDStack -Direction column -Spacing 2 -Children {
                    foreach ($style in $typeScale) {
                        New-UDStack -Direction column -Children {
                            New-UDTypography -Text "-Variant $($style.Variant)" -Variant caption
                            New-UDTypography -Text $style.Role -Variant $style.Variant
                        }
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'The usual nesting' -Variant h6
                New-UDTypography -Text 'Container, then a column Stack for the page, then a Grid wherever content should sit side by side.' -Variant body1
                New-UDSyntaxHighlighter -Language powershell -Code $skeleton -ShowLineNumbers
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

New-UDPage -Name 'CSS and JavaScript' -Url '/css-and-javascript' -AutoInclude -Content {
    $servers = @(
        @{ Name = 'APP-01'; Color = 'success' }
        @{ Name = 'APP-02'; Color = 'warning' }
        @{ Name = 'APP-03'; Color = 'success' }
        @{ Name = 'APP-07'; Color = 'error' }
        @{ Name = 'DB-01'; Color = 'warning' }
        @{ Name = 'DB-02'; Color = 'success' }
        @{ Name = 'FS-01'; Color = 'warning' }
        @{ Name = 'WEB-01'; Color = 'success' }
    )
    $milestones = @(
        @{ Day = 'Day 1'; Title = 'Request reviewed'; Detail = 'The lab owner checks the name and role.'; Color = 'success' }
        @{ Day = 'Day 2'; Title = 'Image prepared'; Detail = 'The base image and chosen software are staged.'; Color = 'success' }
        @{ Day = 'Day 3'; Title = 'Delivered'; Detail = 'The workstation is handed over with a short checklist.'; Color = 'primary' }
    )
    $windowStart = Get-Date -Date '2026-12-19T22:00:00Z'
    $components = @(
        @{ Name = 'New-UDStyle'; Why = 'Wraps components in a styled container. -Sx takes theme-aware properties; -Style takes a CSS string. Selectors such as & .MuiFormControl-root reach the parts inside.' }
        @{ Name = '-Sx'; Why = 'Theme-aware styles on components that offer it, such as New-UDTimeline and New-UDCard. Accepts palette names, spacing units and breakpoint keys.' }
        @{ Name = '-Style'; Why = 'Literal CSS properties as a hashtable. Values are used as written, so colors do not follow light and dark mode.' }
        @{ Name = 'Invoke-UDJavaScript'; Why = 'Runs a JavaScript string in the browser with eval and returns its result unless -IgnoreResult is set.' }
        @{ Name = 'New-UDDateTime'; Why = 'Formats a date in the browser, in the reader''s locale and time zone, with no JavaScript of your own.' }
        @{ Name = 'New-UDTimeline'; Why = 'Shown twice so the -Sx version can be compared with the parameters-only version.' }
        @{ Name = 'New-UDCard'; Why = 'Each example sits in a card; the warning card also carries an -Sx accent.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '07 / CSS AND JAVASCRIPT' -Variant overline
                New-UDTypography -Text 'When the parameters run out.' -Variant h4
                New-UDTypography -Text 'Every other page uses PowerShell parameters only. This page uses CSS to fix gaps found while building them, and JavaScript to reach the browser itself. Each fix sits beside the parameters-only version so you can weigh the gain against the upkeep.' -Variant body1
            }
            New-UDAlert -Severity warning -Title 'An approved exception, for this page only' -Text 'CSS selectors name internal MUI classes that can change when PSU upgrades, and JavaScript runs with eval in the reader''s browser. Check the theme, the component''s parameters and New-UDHidden first.'

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'CSS: reach what the parameters cannot' -Variant h6
                New-UDTypography -Text 'Prefer -Sx over -Style. It resolves theme names such as text.secondary and warning.main, spacing units and screen-size breakpoints, so one value works in light mode, dark mode and on a phone.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $header = New-UDCardHeader -Title 'Let a row wrap' -SubHeader 'New-UDStyle as a flex container'
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 2 -Children {
                                New-UDTypography -Text 'A row Stack never wraps, so eight chips run off a phone screen. Here the styled container wraps them onto more lines instead. Narrow the window to watch.' -Variant body2
                                # ADR-0004 file exception, owner-approved: -Sx flex wrapping, which New-UDStack cannot do.
                                New-UDStyle -Sx @{ display = 'flex'; flexWrap = 'wrap'; gap = 1 } -Content {
                                    foreach ($server in $servers) {
                                        New-UDChip -Label $server.Name -Color $server.Color -Size small
                                    }
                                }
                            }
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $header = New-UDCardHeader -Title 'Fill the width' -SubHeader 'New-UDStyle with a class selector'
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 2 -Children {
                                New-UDTypography -Text 'Date pickers keep their natural width and offer no width parameter. A selector inside New-UDStyle stretches the field to match the inputs around it.' -Variant body2
                                New-UDTypography -Text 'Parameters only' -Variant caption
                                New-UDDatePicker -Id 'guide-css-date-native' -Label 'Window start'
                                New-UDTypography -Text 'With New-UDStyle' -Variant caption
                                # ADR-0004 file exception, owner-approved: -Sx class selector to stretch the picker field.
                                New-UDStyle -Sx @{ '& .MuiFormControl-root' = @{ width = '100%' } } -Content {
                                    New-UDDatePicker -Id 'guide-css-date-styled' -Label 'Window start'
                                }
                            }
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $header = New-UDCardHeader -Title 'Colors that follow the theme' -SubHeader '-Style compared with -Sx'
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 2 -Children {
                                New-UDTypography -Text 'Both lines below ask for gray secondary text. Switch to dark mode with the toggle in the app bar to compare them.' -Variant body2
                                # ADR-0004 file exception, owner-approved: -Style with a fixed color, kept to show why -Sx is preferred.
                                New-UDTypography -Text 'Fixed color with -Style: fades into a dark background.' -Variant body1 -Style @{ color = 'rgba(0, 0, 0, 0.6)' }
                                # ADR-0004 file exception, owner-approved: -Sx theme color for comparison.
                                New-UDTypography -Text 'Theme color with -Sx: readable in both modes.' -Variant body1 -Sx @{ color = 'text.secondary' }
                            }
                        }
                        New-UDCard -Header $header -Body $body -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $header = New-UDCardHeader -Title 'Ring 2 needs approval' -SubHeader 'A status accent with -Sx'
                        $body = New-UDCardBody -Content {
                            New-UDTypography -Text 'The left border marks this card as needing attention. Its color comes from the theme name warning.main, so it shifts with dark mode like the rest of the page. Set the width and color as separate properties: a hashtable does not keep its key order, and a border shorthand applied last resets the color.' -Variant body2
                        }
                        # Hashtables do not keep key order, so a border shorthand could reset the color; set width and color separately.
                        # ADR-0004 file exception, owner-approved: -Sx border accent in a theme color.
                        New-UDCard -Header $header -Body $body -RemoveMargin -Sx @{ borderLeftWidth = 4; borderLeftColor = 'warning.main' }
                    }
                }
            }

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'A timeline that fits a phone' -Variant h6
                New-UDTypography -Text 'The timeline gives the day labels and the events equal halves. On a phone that squeezes the events into a narrow column, as on the Guided steps page. Breakpoint keys in -Sx size the label column to its text on small screens and leave the halves on wide ones.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        New-UDTypography -Text 'Parameters only' -Variant caption
                        New-UDTimeline -Children {
                            foreach ($milestone in $milestones) {
                                New-UDTimelineItem -OppositeContent { $milestone.Day } -Color $milestone.Color -Content {
                                    New-UDTypography -Text $milestone.Title -Variant subtitle2
                                    New-UDTypography -Text $milestone.Detail -Variant body2
                                }
                            }
                        }
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        New-UDTypography -Text 'With -Sx' -Variant caption
                        # ADR-0004 file exception, owner-approved: -Sx breakpoints narrow the label column on phones.
                        New-UDTimeline -Sx @{ '& .MuiTimelineOppositeContent-root' = @{ flex = @{ xs = '0 0 auto'; md = '1' } } } -Children {
                            foreach ($milestone in $milestones) {
                                New-UDTimelineItem -OppositeContent { $milestone.Day } -Color $milestone.Color -Content {
                                    New-UDTypography -Text $milestone.Title -Variant subtitle2
                                    New-UDTypography -Text $milestone.Detail -Variant body2
                                }
                            }
                        }
                    }
                }
            }

            New-UDDivider

            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'JavaScript: reach the browser' -Variant h6
                New-UDTypography -Text 'Page scripts run on the server, so they cannot see the reader''s browser. Invoke-UDJavaScript sends a script to the browser and, unless you add -IgnoreResult, returns what it evaluates to. Keep each script a fixed string; never build one from $EventData or other reader input.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                        $header = New-UDCardHeader -Title 'Ask the browser' -SubHeader 'A value returned to PowerShell'
                        $body = New-UDCardBody -Content {
                            New-UDTypography -Text 'The server knows its own time zone, not the reader''s. The browser reports it, and the script receives it as a string.' -Variant body2
                        }
                        $footer = New-UDCardFooter -Content {
                            New-UDButton -Text 'Show my time zone' -Variant text -OnClick {
                                # ADR-0004 file exception, owner-approved: JavaScript reads the browser time zone.
                                $timeZone = Invoke-UDJavaScript -JavaScript 'Intl.DateTimeFormat().resolvedOptions().timeZone'
                                Show-UDToast -Message "Your browser reports the time zone $timeZone." -Duration 4000
                            }
                        }
                        New-UDCard -Header $header -Body $body -Footer $footer -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                        $header = New-UDCardHeader -Title 'Name the tab' -SubHeader 'A change with no result'
                        $body = New-UDCardBody -Content {
                            New-UDTypography -Text 'A status in the browser tab title stays visible while the reader works in other tabs. PSU sets the title again on the next page change.' -Variant body2
                        }
                        $footer = New-UDCardFooter -Content {
                            New-UDButton -Text 'Rename this tab' -Variant text -OnClick {
                                # ADR-0004 file exception, owner-approved: JavaScript sets the document title.
                                Invoke-UDJavaScript -JavaScript "document.title = 'Ring 2: 3 pending | Component Guide'" -IgnoreResult
                            }
                        }
                        New-UDCard -Header $header -Body $body -Footer $footer -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                        $header = New-UDCardHeader -Title 'Jump to a section' -SubHeader 'Smooth scrolling by Id'
                        $body = New-UDCardBody -Content {
                            New-UDTypography -Text 'Select-UDElement moves focus to an input, but nothing native scrolls to a card. The component -Id becomes the element id the script looks up.' -Variant body2
                        }
                        $footer = New-UDCardFooter -Content {
                            New-UDButton -Text 'Go to the component list' -Variant text -OnClick {
                                # ADR-0004 file exception, owner-approved: JavaScript scrolls to a card by its Id.
                                Invoke-UDJavaScript -JavaScript "document.getElementById('guide-css-components').scrollIntoView({ behavior: 'smooth' })" -IgnoreResult
                            }
                        }
                        New-UDCard -Header $header -Body $body -Footer $footer -RemoveMargin
                    }
                }
            }

            New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDTypography -Text 'Native first' -Variant h6
                        New-UDTypography -Text 'Several browser tasks already have commands, with no script to maintain. The ring 2 window below is stored in UTC and shown by New-UDDateTime in your own time zone.' -Variant body2
                        New-UDPaper -Elevation 1 -Children {
                            New-UDList -Dense -Children {
                                New-UDListItem -Label { New-UDDateTime -InputObject $windowStart -LocalizedFormat 'LLLL' } -SubTitle 'Ring 2 window start, in your time zone (New-UDDateTime)'
                                New-UDListItem -Label 'Set-UDClipboard' -SubTitle 'Copies text to the reader''s clipboard.'
                                New-UDListItem -Label 'Select-UDElement' -SubTitle 'Moves focus to an input by Id.'
                                New-UDListItem -Label 'Invoke-UDRedirect' -SubTitle 'Sends the reader to another page or site.'
                                New-UDListItem -Label 'Start-UDDownload' -SubTitle 'Downloads text or a file.'
                                New-UDListItem -Label 'Set-UDLocalStorage' -SubTitle 'Keeps a value in the browser between visits.'
                            }
                        }
                    }
                }
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDTypography -Text 'Before you add CSS or JavaScript' -Variant h6
                        New-UDList -Dense -Children {
                            New-UDListItem -Label 'Look for a parameter' -SubTitle 'Variants, sizes, colors and spacing cover most needs. Get-Help lists them.'
                            New-UDListItem -Label 'Set it once in the theme' -SubTitle 'Default props in the app theme change every instance, as this guide does for cards.'
                            New-UDListItem -Label 'Use layout for screen sizes' -SubTitle 'Grid sizes and New-UDHidden handle most phone layouts.'
                            New-UDListItem -Label 'Expect upkeep' -SubTitle 'Selectors such as .MuiFormControl-root are internal names. Recheck them after each PSU upgrade.'
                            New-UDListItem -Label 'Keep scripts fixed' -SubTitle 'Never place reader input inside -JavaScript. eval runs whatever the string contains.'
                        }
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
            New-UDCard -Id 'guide-css-components' -Header $componentHeader -Body $componentBody -RemoveMargin
        }
    }
}

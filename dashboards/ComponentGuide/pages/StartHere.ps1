New-UDPage -Name 'Start here' -Url '/start-here' -DefaultHomePage -AutoInclude -Content {
    $sections = @(
        @{ Title = 'Layout'; Href = '/component-guide/layout'; Summary = 'Container, Stack and Grid. Which one positions things, and why a row Stack never wraps.' }
        @{ Title = 'Surfaces'; Href = '/component-guide/surfaces'; Summary = 'Paper, Card and expansion panels. What each surface adds, and what it leaves to you.' }
        @{ Title = 'Feedback'; Href = '/component-guide/feedback'; Summary = 'Alerts, chips, progress, toasts, snackbars and modals, ordered from quiet to interrupting.' }
        @{ Title = 'Inputs'; Href = '/component-guide/inputs'; Summary = 'A request form, and inputs that react on their own. Which input suits which kind of answer.' }
        @{ Title = 'Guided steps'; Href = '/component-guide/guided-steps'; Summary = 'A stepper that checks each answer, breadcrumbs, and a timeline of what happens next.' }
        @{ Title = 'Data'; Href = '/component-guide/data'; Summary = 'The same inventory in a Table and a DataGrid, and a tree for nested data.' }
        @{ Title = 'CSS and JavaScript'; Href = '/component-guide/css-and-javascript'; Summary = 'What styles and browser scripts can fix or add, beside the parameters-only version, and what they cost.' }
        @{ Title = 'Theme'; Href = '/component-guide/theme'; Summary = 'The anthracite theme this guide ships, every property in it, and how its contrasting colors were calculated.' }
    )
    $components = @(
        @{ Name = 'New-UDContainer'; Why = 'Centers the page and adds side gutters. Use one per page, outermost.' }
        @{ Name = 'New-UDStack'; Why = 'Puts the heading, alert, cards and notes in one column with even spacing.' }
        @{ Name = 'New-UDGrid'; Why = 'Places the section cards in columns that wrap on narrow screens.' }
        @{ Name = 'New-UDCard'; Why = 'Gives each section a header, a short description and one action.' }
        @{ Name = 'New-UDAlert'; Why = 'States a fact the reader must not miss: the content is synthetic.' }
        @{ Name = 'New-UDList'; Why = 'Lists short, parallel items such as these notes. Each New-UDListItem has a label and a subtitle.' }
        @{ Name = 'New-UDButton'; Why = 'Navigates with -Href. Text variant for secondary actions, outlined or contained for primary ones.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '00 / START HERE' -Variant overline
                New-UDTypography -Text 'Readable code, visible results.' -Variant h4
                New-UDTypography -Text 'Each page in this guide uses a few native PowerShell Universal components together, the way a real page would. Only the CSS and JavaScript page adds styles and scripts; the Theme page explains the colors every page uses. Open the page source beside the browser to see how each part is built.' -Variant body1
            }
            New-UDAlert -Severity info -Title 'Everything here is synthetic' -Text 'Names, numbers and statuses are filler. Buttons show previews only; nothing is saved, sent or run.'
            New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                foreach ($section in $sections) {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                        $header = New-UDCardHeader -Title $section.Title
                        $body = New-UDCardBody -Content {
                            New-UDTypography -Text $section.Summary -Variant body2
                        }
                        $footer = New-UDCardFooter -Content {
                            New-UDButton -Text "Open $($section.Title)" -Variant text -Href $section.Href
                        }
                        New-UDCard -Header $header -Body $body -Footer $footer -RemoveMargin
                    }
                }
            }
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text 'How each page is organized' -Variant h6
                New-UDList -Children {
                    New-UDListItem -Label 'A short introduction' -SubTitle 'What problem the components on the page solve.'
                    New-UDListItem -Label 'Working examples' -SubTitle 'Components used together, with the reason for each choice beside them.'
                    New-UDListItem -Label 'Components on this page' -SubTitle 'A closing list of every cmdlet used, so you can find it in the source.'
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

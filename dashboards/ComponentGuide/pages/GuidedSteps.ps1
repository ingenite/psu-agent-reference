New-UDPage -Name 'Guided steps' -Url '/guided-steps' -AutoInclude -Content {
    $software = @(
        @{ Id = 'browser'; Label = 'Web browser' }
        @{ Id = 'office'; Label = 'Office suite' }
        @{ Id = 'editor'; Label = 'Code editor' }
        @{ Id = 'remote'; Label = 'Remote support tools' }
    )
    $afterwards = @(
        @{ When = 'Day 1'; Title = 'Request reviewed'; Text = 'The lab owner checks the name and role.'; Color = 'success'; Icon = 'CircleCheck' }
        @{ When = 'Day 2'; Title = 'Image prepared'; Text = 'The base image and chosen software are staged.'; Color = 'success'; Icon = 'CircleCheck' }
        @{ When = 'Day 3'; Title = 'Delivered'; Text = 'The workstation is handed over with a short checklist.'; Color = 'primary'; Icon = 'Laptop' }
        @{ When = 'Day 10'; Title = 'Follow-up'; Text = 'A quick check that everything works as expected.'; Color = 'grey'; Icon = 'Clock' }
    )
    $components = @(
        @{ Name = 'New-UDBreadcrumbs'; Why = 'Shows where the page sits. Earlier levels are links; the current page is plain text. Without -MaxItems, three levels collapsed to an ellipsis.' }
        @{ Name = 'New-UDLink'; Why = 'A text link that follows the theme, for navigation inside sentences and breadcrumbs.' }
        @{ Name = 'New-UDStepper'; Why = 'Splits a task into ordered steps with Back and Next. -OnValidateStep can stop the reader on a step; -OnFinish replaces the stepper with its output.' }
        @{ Name = 'New-UDStep'; Why = 'One step. Its -OnLoad script receives earlier answers in $EventData.Context, so inputs can keep their values when the reader goes back.' }
        @{ Name = 'New-UDValidationResult'; Why = 'Returned from -OnValidateStep. -ValidationError marks the step label red and shows the message.' }
        @{ Name = 'New-UDTimeline'; Why = 'Events in order. Each New-UDTimelineItem has -Content, optional -OppositeContent such as a time, and a colored dot or -Icon.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDBreadcrumbs -MaxItems 4 -Children {
                New-UDLink -Text 'Component Guide' -Url '/component-guide/start-here'
                New-UDLink -Text 'Inputs' -Url '/component-guide/inputs'
                New-UDTypography -Text 'Guided steps' -Variant body2
            }
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '05 / GUIDED STEPS' -Variant overline
                New-UDTypography -Text 'Break a long task into short steps.' -Variant h4
                New-UDTypography -Text 'A stepper asks a few questions at a time and checks each answer before moving on. It suits requests with an order to them, where one long form would overwhelm.' -Variant body1
            }
            $header = New-UDCardHeader -Title 'Request a lab workstation' -SubHeader 'A preview wizard. Nothing is requested.'
            $body = New-UDCardBody -Content {
                New-UDStepper -Id 'guide-workstation-stepper' -Children {
                    New-UDStep -Label 'Name and role' -OnLoad {
                        $role = if ($EventData.Context.role) { $EventData.Context.role } else { 'Analyst' }
                        New-UDStack -Direction column -Spacing 3 -Children {
                            New-UDTypography -Text 'Lab workstation names follow the pattern LAB-00. Try another name to see validation stop the step.' -Variant body2
                            New-UDTextbox -Id 'hostname' -Label 'Workstation name' -Value $EventData.Context.hostname -Placeholder 'LAB-07' -Variant outlined -FullWidth
                            New-UDSelect -Id 'role' -Label 'Role' -DefaultValue $role -Variant outlined -FullWidth -Option {
                                New-UDSelectOption -Name 'Analyst' -Value 'Analyst'
                                New-UDSelectOption -Name 'Developer' -Value 'Developer'
                                New-UDSelectOption -Name 'Kiosk' -Value 'Kiosk'
                            }
                        }
                    }
                    New-UDStep -Label 'Software' -OnLoad {
                        New-UDStack -Direction column -Spacing 1 -Children {
                            New-UDTypography -Text 'Choose what to install. The base image already includes security tools.' -Variant body2
                            foreach ($item in $software) {
                                New-UDCheckBox -Id $item.Id -Label $item.Label -Checked ([bool] $EventData.Context.($item.Id))
                            }
                        }
                    }
                    New-UDStep -Label 'Review' -OnLoad {
                        $chosen = @($software | Where-Object { $EventData.Context.($_.Id) } | ForEach-Object Label)
                        $softwareSummary = if ($chosen) { $chosen -join ', ' } else { 'Base image only' }
                        New-UDStack -Direction column -Spacing 1 -Children {
                            New-UDTypography -Text 'Check the request before you finish.' -Variant body2
                            New-UDList -Dense -Children {
                                New-UDListItem -Label 'Workstation name' -SubTitle $EventData.Context.hostname
                                New-UDListItem -Label 'Role' -SubTitle $EventData.Context.role
                                New-UDListItem -Label 'Software' -SubTitle $softwareSummary
                            }
                        }
                    }
                } -OnValidateStep {
                    if ($EventData.CurrentStep -eq 0 -and "$($EventData.Context.hostname)" -notmatch '^LAB-\d{2}$') {
                        New-UDValidationResult -ValidationError 'Use the pattern LAB-00, for example LAB-07.'
                    }
                    else {
                        New-UDValidationResult -Valid
                    }
                } -OnFinish {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDAlert -Severity success -Title 'Preview complete' -Text "$($EventData.Context.hostname) was not requested; this guide only shows the steps."
                        New-UDStack -Direction row -Children {
                            New-UDButton -Text 'Start again' -Variant text -Href '/component-guide/guided-steps'
                        }
                    }
                }
            }
            New-UDCard -Header $header -Body $body -RemoveMargin
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'What happens after a request' -Variant h6
                New-UDTypography -Text 'A timeline shows events in order. Here the opposite side carries the day, so the sequence is easy to scan.' -Variant body1
                New-UDTimeline -Children {
                    foreach ($milestone in $afterwards) {
                        New-UDTimelineItem -Color $milestone.Color -Icon (New-UDIcon -Icon $milestone.Icon) -OppositeContent {
                            New-UDTypography -Text $milestone.When -Variant body2
                        } -Content {
                            New-UDTypography -Text $milestone.Title -Variant subtitle2
                            New-UDTypography -Text $milestone.Text -Variant body2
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
            New-UDCard -Header $componentHeader -Body $componentBody -RemoveMargin
        }
    }
}

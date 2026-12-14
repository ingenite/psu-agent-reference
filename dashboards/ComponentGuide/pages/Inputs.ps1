New-UDPage -Name 'Inputs' -Url '/inputs' -AutoInclude -Content {
    $servers = 'APP-01', 'APP-02', 'APP-03', 'DB-01', 'DB-02', 'FS-01', 'WEB-01', 'WEB-02'
    $components = @(
        @{ Name = 'New-UDForm'; Why = 'Collects every input with an -Id and passes the values to -OnSubmit as $EventData. -OnValidate decides whether the submit button is enabled.' }
        @{ Name = 'New-UDTextbox'; Why = 'Free text. -Multiline and -Rows make a text area; -HelperText explains what to enter.' }
        @{ Name = 'New-UDSelect'; Why = 'One choice from a short, fixed list of New-UDSelectOption items.' }
        @{ Name = 'New-UDAutocomplete'; Why = 'One choice from a longer list the reader can filter by typing.' }
        @{ Name = 'New-UDDatePicker'; Why = 'A calendar for choosing a date.' }
        @{ Name = 'New-UDTimePicker'; Why = 'A clock for choosing a time.' }
        @{ Name = 'New-UDSlider'; Why = 'A number within a small range. -ValueLabelDisplay on keeps the value visible; the default shows it only while dragging.' }
        @{ Name = 'New-UDRadioGroup'; Why = 'One choice from two to five options that should all stay visible. Each option is a New-UDRadio.' }
        @{ Name = 'New-UDCheckBox'; Why = 'Agree or opt in to one thing. Used on its own here: inside a form with -OnValidate it stopped validation in PSU 2026.3.0.' }
        @{ Name = 'New-UDSwitch'; Why = 'Turn a setting on or off.' }
        @{ Name = 'New-UDToggleButtonGroup'; Why = 'Pick a view or mode with buttons. -OnChange receives the -Id of the selected New-UDToggleButton as JSON text.' }
        @{ Name = 'New-UDTransferList'; Why = 'Move items between an available list and a chosen list.' }
        @{ Name = 'New-UDRating'; Why = 'A score out of a few stars.' }
        @{ Name = 'New-UDValidationResult'; Why = 'Returned from -OnValidate: -Valid, or -ValidationError with a message.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '04 / INPUTS' -Variant overline
                New-UDTypography -Text 'Ask for what you need, in the shape you need it.' -Variant h4
                New-UDTypography -Text 'Each input suits one kind of answer. Inside a form, inputs report their values when the form is submitted. Outside a form, each input reports its own changes through -OnChange.' -Variant body1
            }
            New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 8 -Children {
                    $header = New-UDCardHeader -Title 'Request a maintenance window' -SubHeader 'A preview form. Nothing is saved or sent.'
                    $body = New-UDCardBody -Content {
                        New-UDForm -Id 'guide-maintenance-request' -SubmitText 'Preview request' -ButtonVariant contained -DisableSubmitOnEnter -Children {
                            New-UDStack -Direction column -Spacing 3 -Children {
                                New-UDTextbox -Id 'title' -Label 'Change title (required)' -HelperText 'A few words a reviewer will recognize.' -Variant outlined -FullWidth
                                New-UDTextbox -Id 'reason' -Label 'Reason (required)' -HelperText 'What the change fixes or improves.' -Variant outlined -Multiline -Rows 3 -FullWidth
                                New-UDGrid -Version 2 -Container -Spacing 2 -Children {
                                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -SmallSize 6 -Children {
                                        New-UDSelect -Id 'environment' -Label 'Environment' -DefaultValue 'Staging' -Variant outlined -FullWidth -Option {
                                            New-UDSelectOption -Name 'Lab' -Value 'Lab'
                                            New-UDSelectOption -Name 'Staging' -Value 'Staging'
                                            New-UDSelectOption -Name 'Production' -Value 'Production'
                                        }
                                    }
                                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -SmallSize 6 -Children {
                                        New-UDAutocomplete -Id 'server' -Label 'Affected server' -Options $servers -Variant outlined -FullWidth
                                    }
                                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -SmallSize 6 -Children {
                                        New-UDDatePicker -Id 'startDate' -Label 'Start date'
                                    }
                                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -SmallSize 6 -Children {
                                        New-UDTimePicker -Id 'startTime' -Label 'Start time'
                                    }
                                }
                                # The value label sits above the thumb, so the wider spacing keeps it off the caption.
                                New-UDStack -Direction column -Spacing 4 -Children {
                                    New-UDTypography -Text 'Expected duration, in hours' -Variant body2
                                    New-UDSlider -Id 'duration' -Value 2 -Minimum 1 -Maximum 8 -Marks -ValueLabelDisplay on
                                }
                                New-UDRadioGroup -Id 'impact' -Label 'Impact on users' -DefaultValue 'Low' -Children {
                                    New-UDRadio -Label 'Low: no one should notice' -Value 'Low'
                                    New-UDRadio -Label 'Medium: brief interruptions' -Value 'Medium'
                                    New-UDRadio -Label 'High: service unavailable' -Value 'High'
                                }
                                New-UDSwitch -Id 'restart' -Label 'Requires a restart' -Color primary
                                # A New-UDCheckBox here stopped -OnValidate from running in PSU 2026.3.0.
                                New-UDSwitch -Id 'notify' -Label 'Notify the service desk' -Color primary
                            }
                        } -OnValidate {
                            if (-not "$($EventData.title)".Trim() -or -not "$($EventData.reason)".Trim()) {
                                New-UDValidationResult -ValidationError 'Add a title and a reason to preview the request.'
                            }
                            else {
                                New-UDValidationResult -Valid
                            }
                        } -OnSubmit {
                            New-UDStack -Direction column -Spacing 2 -Children {
                                New-UDAlert -Severity success -Title 'Preview ready' -Text 'These are the values the form received. Nothing was saved or sent.'
                                New-UDList -Dense -Children {
                                    foreach ($field in 'title', 'reason', 'environment', 'server', 'startDate', 'startTime', 'duration', 'impact', 'restart', 'notify') {
                                        New-UDListItem -Label $field -SubTitle "$($EventData.$field)"
                                    }
                                }
                                New-UDStack -Direction row -Children {
                                    New-UDButton -Text 'Start again' -Variant text -Href '/component-guide/inputs'
                                }
                            }
                        }
                    }
                    New-UDCard -Header $header -Body $body -RemoveMargin
                }
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDTypography -Text 'Why these inputs' -Variant h6
                        New-UDTypography -Text 'Environment has three fixed options, so a select keeps the form short. The server list is longer, so an autocomplete lets the reader type to filter it.' -Variant body2
                        New-UDTypography -Text 'Impact uses radio buttons because comparing all three options is part of the decision. A select would hide them.' -Variant body2
                        New-UDTypography -Text 'Switches report $true or $false. A checkbox would usually suit an opt-in such as notifying the service desk, but in PSU 2026.3.0 a checkbox inside a form stops -OnValidate from running, so the submit button never enables. The checkbox appears below, outside the form.' -Variant body2
                        New-UDTypography -Text 'The submit button stays disabled until -OnValidate returns -Valid. The form does not display the -ValidationError text, so the labels say which fields are required.' -Variant body2
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Inputs on their own' -Variant h6
                New-UDTypography -Text 'Outside a form there is no submit button, so each input reacts through -OnChange and receives its new value in $EventData. These show the value in a toast.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        New-UDStack -Direction column -Spacing 1 -AlignItems flex-start -Children {
                            New-UDTypography -Text 'Show servers by' -Variant subtitle2
                            New-UDToggleButtonGroup -Exclusive -Children {
                                New-UDToggleButton -Id 'by-environment' -Children { 'Environment' }
                                New-UDToggleButton -Id 'by-owner' -Children { 'Owner' }
                                New-UDToggleButton -Id 'by-ring' -Children { 'Patch ring' }
                            } -OnChange {
                                # $EventData arrives as JSON text, such as "by-ring" with quotes.
                                $grouping = $EventData | ConvertFrom-Json
                                Show-UDToast -Message "Grouping by: $grouping (preview only)" -Duration 3000
                            }
                        }
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 3 -Children {
                        New-UDStack -Direction column -Spacing 1 -AlignItems flex-start -Children {
                            New-UDTypography -Text 'List options' -Variant subtitle2
                            New-UDCheckBox -Label 'Include retired servers' -OnChange {
                                Show-UDToast -Message "Include retired servers: $EventData (preview only)" -Duration 3000
                            }
                        }
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 3 -Children {
                        New-UDStack -Direction column -Spacing 1 -AlignItems flex-start -Children {
                            New-UDTypography -Text 'How useful was this page?' -Variant subtitle2
                            New-UDRating -Max 5 -OnChange {
                                Show-UDToast -Message "Rated $EventData of 5. Thank you (nothing was recorded)." -Duration 3000
                            }
                        }
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Transfer list: move items between two lists' -Variant h6
                New-UDTypography -Text 'Choose servers for patch ring 2. Check servers on either side, then use the arrow buttons between the lists to move them. -OnChange receives the values now in the right-hand list.' -Variant body1
                New-UDTransferList -LeftTitle 'Available' -RightTitle 'In ring 2' -Item {
                    foreach ($server in $servers) {
                        New-UDTransferListItem -Name $server -Value $server
                    }
                } -OnChange {
                    Show-UDToast -Message "Servers in ring 2: $(@($EventData).Count) (preview only)." -Duration 3000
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

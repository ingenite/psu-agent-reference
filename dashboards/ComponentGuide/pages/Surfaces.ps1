New-UDPage -Name 'Surfaces' -Url '/surfaces' -AutoInclude -Content {
    $contacts = @(
        @{ Name = 'Avery Brooks'; Role = 'Primary on call · Storage' }
        @{ Name = 'Riley Chen'; Role = 'Secondary on call · Network' }
        @{ Name = 'Morgan Diaz'; Role = 'Escalation · Infrastructure lead' }
    )
    $questions = @(
        @{ Title = 'Should I use a Card or a Paper?'; Icon = 'CircleQuestion'; Text = 'Use a Card when the content is one self-contained thing with a title and perhaps actions: a server, a job, a request. Use a Paper when you only need a surface to set content apart, such as a list, tabs or a table, and that content already brings its own spacing.' }
        @{ Title = 'Why do my cards have uneven gaps in a grid?'; Icon = 'TableCellsLarge'; Text = 'New-UDCard adds its own outer margin by default. Inside a Grid or Stack that margin stacks on top of -Spacing. Add -RemoveMargin so the layout component alone controls the gaps.' }
        @{ Title = 'Why are the cards in this guide outlined?'; Icon = 'Palette'; Text = 'The app theme sets outlined as the default Card variant, so every card gets a thin border instead of a shadow. A theme default keeps pages consistent without repeating -Variant on every card.' }
        @{ Title = 'When is an expansion panel better than tabs?'; Icon = 'BarsStaggered'; Text = 'Expansion panels suit optional detail that readers open one item at a time, such as these questions. Tabs suit a few peer views of the same subject that readers switch between.' }
    )
    $components = @(
        @{ Name = 'New-UDPaper'; Why = 'A plain surface with a background and -Elevation. It adds no padding, so it suits content with its own spacing, like the contact list.' }
        @{ Name = 'New-UDList'; Why = 'Items with -Icon at the start and -SecondaryAction at the end. New-UDListItem also accepts -AvatarType, which is undocumented and hid the icon in testing.' }
        @{ Name = 'New-UDCard'; Why = 'A structured surface. -Header, -Body, -Expand and -Footer take the parts built by the four commands below.' }
        @{ Name = 'New-UDCardHeader'; Why = 'Title, subheader, an -Avatar on the left and an -Action on the right.' }
        @{ Name = 'New-UDCardBody'; Why = 'The padded main content of a card.' }
        @{ Name = 'New-UDCardExpand'; Why = 'Extra detail hidden behind an expand button in the card footer. It adds no padding, so wrap its content in New-UDCardBody.' }
        @{ Name = 'New-UDCardFooter'; Why = 'The action row at the bottom of a card.' }
        @{ Name = 'New-UDAvatar'; Why = 'A small circle that identifies a person or object, here holding an icon.' }
        @{ Name = 'New-UDIcon'; Why = 'Font Awesome icons by name. Find-UDIcon searches the available names.' }
        @{ Name = 'New-UDIconButton'; Why = 'A compact, icon-only action. Pair it with a tooltip so its purpose is clear.' }
        @{ Name = 'New-UDTooltip'; Why = 'Explains a control on hover. -TooltipContent is the popup; -Content is the control it describes.' }
        @{ Name = 'New-UDChip'; Why = 'A compact status label inside the card body.' }
        @{ Name = 'New-UDExpansionPanelGroup'; Why = 'Groups New-UDExpansionPanel items; -Type Accordion keeps only one open at a time.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '02 / SURFACES' -Variant overline
                New-UDTypography -Text 'Choose a surface by what it holds.' -Variant h4
                New-UDTypography -Text 'Paper and Card both lift content off the page background. Paper is a blank sheet; Card is a sheet with labeled sections for a header, body and actions.' -Variant body1
            }
            New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDTypography -Text 'Paper around a list' -Variant h6
                        New-UDTypography -Text 'A list brings its own padding, so a plain Paper is enough to set it apart. Text placed straight into a Paper would touch its edges.' -Variant body2
                        New-UDPaper -Elevation 1 -Children {
                            New-UDList -SubHeader 'On call this week' -Children {
                                foreach ($contact in $contacts) {
                                    New-UDListItem -Label $contact.Name -SubTitle $contact.Role -Icon (New-UDIcon -Icon 'User') -SecondaryAction {
                                        New-UDIconButton -Icon (New-UDIcon -Icon 'Phone') -OnClick {
                                            Show-UDToast -Message 'Preview only. No call was placed.' -Duration 4000
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDTypography -Text 'Card with every part' -Variant h6
                        New-UDTypography -Text 'One backup job, described by a header, a body, optional detail and actions. Expand the card for its schedule.' -Variant body2
                        $avatar = New-UDAvatar -Children { New-UDIcon -Icon 'Server' }
                        $action = New-UDTooltip -TooltipContent { 'More actions (preview)' } -Content {
                            New-UDIconButton -Icon (New-UDIcon -Icon 'EllipsisVertical') -OnClick {
                                Show-UDToast -Message 'Preview only. A real card might open a menu here.' -Duration 4000
                            }
                        }
                        $header = New-UDCardHeader -Title 'Nightly backup · FS-01' -SubHeader 'File server, synthetic' -Avatar $avatar -Action $action
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 2 -Children {
                                New-UDStack -Direction row -Spacing 1 -Children {
                                    New-UDChip -Label 'Succeeded' -Color success -Size small
                                    New-UDChip -Label '1.2 TB' -Variant outlined -Size small
                                }
                                New-UDTypography -Text 'Last run finished at 02:14 and copied 1.2 TB to the secondary site.' -Variant body2
                            }
                        }
                        # Like Paper, the expand area adds no padding; a card body inside it does.
                        $expand = New-UDCardExpand -Content {
                            New-UDCardBody -Content {
                                New-UDStack -Direction column -Spacing 1 -Children {
                                    New-UDTypography -Text 'Schedule' -Variant subtitle2
                                    New-UDTypography -Text 'Every night at 01:00. Seven daily and four weekly copies are kept.' -Variant body2
                                }
                            }
                        }
                        $footer = New-UDCardFooter -Content {
                            New-UDButton -Text 'View log' -Variant text -OnClick {
                                Show-UDToast -Message 'Preview only. No log exists for this synthetic job.' -Duration 4000
                            }
                        }
                        New-UDCard -Header $header -Body $body -Expand $expand -Footer $footer -RemoveMargin
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Common questions' -Variant h6
                New-UDTypography -Text 'Expansion panels keep optional detail out of the way until a reader asks for it. Only one answer stays open at a time.' -Variant body1
                New-UDExpansionPanelGroup -Type Accordion -Children {
                    foreach ($question in $questions) {
                        New-UDExpansionPanel -Title $question.Title -Icon (New-UDIcon -Icon $question.Icon) -Children {
                            New-UDTypography -Text $question.Text -Variant body1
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

New-UDPage -Name 'Feedback' -Url '/feedback' -AutoInclude -Content {
    $alerts = @(
        @{ Severity = 'success'; Title = 'Ring 1 complete'; Text = 'All 8 pilot servers restarted and reported healthy.' }
        @{ Severity = 'info'; Title = 'Next window'; Text = 'Ring 2 starts Saturday at 22:00 and is expected to take two hours.' }
        @{ Severity = 'warning'; Title = 'Approval needed'; Text = 'Two servers in ring 2 have no owner approval yet.' }
        @{ Severity = 'error'; Title = 'Restart failed'; Text = 'APP-07 did not come back within 15 minutes. It is excluded from ring 2.' }
    )
    $approvers = 'AB', 'RC', 'MD', 'JL', 'SK'
    $components = @(
        @{ Name = 'New-UDChip'; Why = 'A short status that sits in a row or table cell. Write the status out so meaning does not depend on color.' }
        @{ Name = 'New-UDBadge'; Why = 'A count pinned to the corner of another component. -BadgeContent is the count; -Children is what it decorates.' }
        @{ Name = 'New-UDAvatarGroup'; Why = 'Overlaps avatars and replaces the rest with +N. -Maximum counts the +N circle, so five avatars with -Maximum 3 show two and +3.' }
        @{ Name = 'New-UDAlert'; Why = 'A message that stays on the page. -Severity sets color and icon; -Title adds a bold first line.' }
        @{ Name = 'New-UDProgress'; Why = '-PercentComplete draws a bar that fills; without it the bar or -Circular spinner animates without an end.' }
        @{ Name = 'New-UDSkeleton'; Why = 'Gray placeholder shapes in the layout of content that is still loading.' }
        @{ Name = 'New-UDDynamic'; Why = 'A region whose -Content script runs on load and again on Sync-UDElement. -LoadingComponent shows while it runs.' }
        @{ Name = 'Show-UDSnackbar'; Why = 'A brief, single-line confirmation. It appears top left unless -AnchorVertical and -AnchorHorizontal say otherwise.' }
        @{ Name = 'Show-UDToast'; Why = 'A notification with a title and message that can stack and be dismissed.' }
        @{ Name = 'Show-UDModal'; Why = 'A dialog that blocks the page until the reader responds. Close it with Hide-UDModal.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '03 / FEEDBACK' -Variant overline
                New-UDTypography -Text 'Match the signal to the moment.' -Variant h4
                New-UDTypography -Text 'A synthetic patch rollout, told with feedback components from quietest to most interrupting: status labels, alerts, progress, then messages that appear and disappear.' -Variant body1
            }
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Status at rest' -Variant h6
                New-UDTypography -Text 'Chips, badges and avatar groups answer "what is the state?" without asking for attention.' -Variant body1
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 4 -Children {
                        New-UDStack -Direction column -Spacing 1 -Children {
                            New-UDTypography -Text 'Server state' -Variant caption
                            New-UDStack -Direction row -Spacing 1 -Children {
                                New-UDChip -Label 'Healthy' -Color success -Icon (New-UDIcon -Icon 'CircleCheck')
                                New-UDChip -Label 'Pending' -Color warning -Variant outlined
                                New-UDChip -Label 'Failed' -Color error -Variant outlined
                            }
                        }
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 6 -MediumSize 4 -Children {
                        New-UDStack -Direction column -Spacing 1 -AlignItems flex-start -Children {
                            New-UDTypography -Text 'Approvals waiting' -Variant caption
                            New-UDTooltip -TooltipContent { '3 approvals waiting' } -Content {
                                New-UDBadge -BadgeContent { 3 } -Color error -Children {
                                    New-UDIcon -Icon 'Bell' -Size lg
                                }
                            }
                        }
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 6 -MediumSize 4 -Children {
                        # AlignItems flex-start keeps the group at its natural width; it right-aligns when stretched.
                        New-UDStack -Direction column -Spacing 1 -AlignItems flex-start -Children {
                            New-UDTypography -Text 'Approvers' -Variant caption
                            New-UDAvatarGroup -Maximum 3 -Children {
                                foreach ($approver in $approvers) {
                                    New-UDAvatar -Alt $approver -Children { $approver }
                                }
                            }
                        }
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Alerts: messages that stay' -Variant h6
                New-UDTypography -Text 'Use an alert when the reader should see a message every time they open the page, until the situation changes.' -Variant body1
                New-UDStack -Direction column -Spacing 1 -Children {
                    foreach ($alert in $alerts) {
                        New-UDAlert -Severity $alert.Severity -Title $alert.Title -Text $alert.Text
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Progress: known and unknown length' -Variant h6
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction column -Spacing 2 -Children {
                                New-UDTypography -Text 'Ring 2 rollout' -Variant subtitle1
                                New-UDProgress -PercentComplete 65
                                New-UDTypography -Text '13 of 20 servers patched. A determinate bar fits when you can count the work.' -Variant body2
                            }
                        }
                        New-UDCard -Body $body -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $body = New-UDCardBody -Content {
                            New-UDStack -Direction row -Spacing 2 -AlignItems center -Children {
                                New-UDProgress -Circular
                                New-UDStack -Direction column -Children {
                                    New-UDTypography -Text 'Waiting for APP-03' -Variant subtitle1
                                    New-UDTypography -Text 'An indeterminate spinner fits when you cannot say how long.' -Variant body2
                                }
                            }
                        }
                        New-UDCard -Body $body -RemoveMargin
                    }
                }
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Loading: hold the shape' -Variant h6
                New-UDTypography -Text 'Skeletons reserve the space content will fill, so the page does not jump when it arrives. Refresh to watch them; the two-second wait is artificial.' -Variant body1
                $body = New-UDCardBody -Content {
                    New-UDDynamic -Id 'guide-feedback-summary' -Content {
                        # Demonstration delay: replace with your data retrieval.
                        Start-Sleep -Seconds 2
                        New-UDStack -Direction column -Spacing 1 -Children {
                            New-UDTypography -Text 'Ring 2 summary' -Variant subtitle1
                            New-UDTypography -Text '13 patched, 5 waiting, 1 excluded, 1 failed.' -Variant body1
                            New-UDTypography -Text "Checked at $(Get-Date -Format 'HH:mm:ss')" -Variant caption
                        }
                    } -LoadingComponent {
                        New-UDStack -Direction column -Spacing 1 -Children {
                            New-UDSkeleton -Variant text -Width 160
                            New-UDSkeleton -Variant text
                            New-UDSkeleton -Variant text -Width 120
                        }
                    }
                }
                $footer = New-UDCardFooter -Content {
                    New-UDButton -Text 'Refresh summary' -Variant outlined -OnClick {
                        Sync-UDElement -Id 'guide-feedback-summary'
                    }
                }
                New-UDCard -Body $body -Footer $footer -RemoveMargin
            }
            New-UDDivider
            New-UDStack -Direction column -Spacing 2 -Children {
                New-UDTypography -Text 'Messages that come and go' -Variant h6
                New-UDTypography -Text 'A snackbar confirms quietly, a toast notifies with more detail, and a modal stops the reader until they choose. Use the least interrupting one that will be noticed.' -Variant body1
                New-UDStack -Direction row -Spacing 1 -Children {
                    New-UDButton -Text 'Snackbar' -Variant outlined -OnClick {
                        Show-UDSnackbar -Message 'Ring 2 schedule saved (preview only).' -Variant success -AnchorVertical bottom -AnchorHorizontal left -AutoHideDuration 4000
                    }
                    New-UDButton -Text 'Toast' -Variant outlined -OnClick {
                        Show-UDToast -Title 'Approval requested' -Message 'Two owners were asked to approve ring 2 (preview only).' -Duration 6000 -CloseOnClick
                    }
                    New-UDButton -Text 'Modal' -Variant contained -OnClick {
                        Show-UDModal -MaxWidth sm -FullWidth -Header {
                            New-UDTypography -Text 'Exclude APP-07 from ring 2?' -Variant h6
                        } -Content {
                            New-UDTypography -Text 'Its last restart failed. Excluding it keeps the rest of the ring on schedule. This preview changes nothing.' -Variant body1
                        } -Footer {
                            New-UDButton -Text 'Cancel' -Variant text -OnClick { Hide-UDModal }
                            New-UDButton -Text 'Exclude' -Variant contained -OnClick {
                                Hide-UDModal
                                Show-UDSnackbar -Message 'APP-07 excluded (preview only).' -AnchorVertical bottom -AnchorHorizontal left -AutoHideDuration 4000
                            }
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

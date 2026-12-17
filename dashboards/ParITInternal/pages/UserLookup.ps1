New-UDPage -Name 'User lookup' -Url '/user-lookup' -AutoInclude -Content {
    # Demo data only: each sample shows a case a Service Desk rep meets. Tests check each one.
    $samples = @(
        @{ Query = 'jordan'; Case = 'Locked out, with a laptop that is not compliant' }
        @{ Query = 'riley'; Case = 'Two people match, so you choose one' }
        @{ Query = 'blair'; Case = 'Disabled account' }
        @{ Query = 'rbrooks'; Case = 'Password expired, no devices (SAM account name)' }
        @{ Query = 'morgan.lee'; Case = 'Cloud-only account with an unencrypted Mac (email)' }
        @{ Query = 'duplicate'; Case = 'Two Entra accounts share one UPN' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            # A div takes the Stack's spacing margin, so the Grid keeps the negative margins it aligns with.
            New-UDElement -Tag div -Content {
                New-UDGrid -Version 2 -Container -Spacing 2 -AlignItems flex-end -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -SmallSize 9 -Children {
                        New-UDStack -Direction column -Spacing 1 -Children {
                            New-UDTypography -Text 'SERVICE DESK' -Variant overline
                            New-UDTypography -Text 'User lookup' -Variant h4
                            New-UDTypography -Text 'Find a person, then check their account, devices, assets and tickets in one place.' -Variant body1
                        }
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -SmallSize 3 -Children {
                        New-UDStack -Direction row -JustifyContent flex-end -Children {
                            New-UDButton -Text 'Refresh data' -Variant outlined -ShowLoading -Icon (New-UDIcon -Icon 'ArrowsRotate') -OnClick {
                                $Session:ParUserLookupState = $null
                                Sync-UDElement -Id 'user-lookup-results'
                            }
                        }
                    }
                }
            }

            New-UDElement -Tag div -Content {
                New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $searchAvatar = New-UDAvatar -Children { New-UDIcon -Icon 'MagnifyingGlass' }
                        $searchHeader = New-UDCardHeader -Title 'Find a person' -SubHeader 'Searches Active Directory and Entra ID' -Avatar $searchAvatar
                        $searchBody = New-UDCardBody -Content {
                            # Returning nothing from -OnSubmit keeps the form on the page for the next search.
                            # No -OnValidate: in PSU 2026.3.0 it disabled Search after each keystroke until the
                            # server answered, so a quick Enter was dropped. Short queries are reported below.
                            # Enter within about 0.3 s of the last keystroke still sent the previous text, as did
                            # -OnEnter and Get-UDElement, so every result names the query it answers.
                            New-UDForm -Id 'user-lookup-search' -SubmitText 'Search' -ButtonVariant contained -Children {
                                New-UDTextbox -Id 'query' -Label 'Name, email, UPN or SAM account name' -HelperText 'At least 2 characters. Names match anywhere; email, UPN and SAM match from the start.' -Variant outlined -FullWidth
                            } -OnSubmit {
                                # Page scope keeps each browser tab's search and selection separate.
                                $Page:ParUserLookupQuery = "$($EventData.query)".Trim()
                                $Page:ParUserLookupPersonKey = $null
                                Sync-UDElement -Id 'user-lookup-results'
                            }
                        }
                        New-UDCard -Header $searchHeader -Body $searchBody -RemoveMargin
                    }
                    New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                        $sampleAvatar = New-UDAvatar -Children { New-UDIcon -Icon 'CircleInfo' }
                        $sampleHeader = New-UDCardHeader -Title 'Sample people' -SubHeader 'Synthetic demo data. Select one to search for it.' -Avatar $sampleAvatar
                        $sampleBody = New-UDCardBody -Content {
                            New-UDList -Dense -Children {
                                foreach ($sample in $samples) {
                                    New-UDListItem -Label $sample.Query -SubTitle $sample.Case -Icon (New-UDIcon -Icon 'MagnifyingGlass') -OnClick {
                                        Set-UDElement -Id 'query' -Properties @{ value = $sample.Query }
                                        $Page:ParUserLookupQuery = $sample.Query
                                        $Page:ParUserLookupPersonKey = $null
                                        Sync-UDElement -Id 'user-lookup-results'
                                    }
                                }
                            }
                        }
                        New-UDCard -Header $sampleHeader -Body $sampleBody -RemoveMargin
                    }
                }
            }

            New-UDDynamic -Id 'user-lookup-results' -LoadingComponent {
                New-UDStack -Direction column -Spacing 1 -Children {
                    New-UDSkeleton -Variant text -Width 200
                    New-UDSkeleton -Variant rect -Height 160
                }
            } -Content {
                if ($null -eq $Session:ParUserLookupState) {
                    $Session:ParUserLookupState = New-PITIUserLookupState
                }
                $state = $Session:ParUserLookupState
                if ($state.Status -eq 'Failed') {
                    New-UDAlert -Severity error -Title 'Data could not be loaded' -Text 'The lookup sources could not be read. Use Refresh data to retry.'
                    return
                }
                $query = $Page:ParUserLookupQuery
                if (-not "$query".Trim()) {
                    New-UDTypography -Text "Search, or select a sample person. Data loaded $($state.LoadedAt)." -Variant body2
                    return
                }

                $result = Find-PITIUserLookupPerson -State $state -Query $query
                if ($result.Status -eq 'TooShort') {
                    New-UDAlert -Severity info -Text 'Enter at least 2 characters to search.'
                    return
                }
                if ($result.Status -eq 'Unavailable') {
                    New-UDAlert -Severity error -Title 'Search unavailable' -Text 'Neither Active Directory nor Entra ID could be loaded, so no one can be found. Use Refresh data to retry.'
                    return
                }
                New-UDStack -Direction column -Spacing 3 -Children {
                    if ($result.UnavailableSources.Count -gt 0) {
                        $sourceNames = @($result.UnavailableSources -replace '^ActiveDirectory$', 'Active Directory' -replace '^Entra$', 'Entra ID') -join ' and '
                        New-UDAlert -Severity warning -Title 'Results may be incomplete' -Text "$sourceNames could not be loaded, so people only in that source are missing."
                    }
                    $people = @($result.People)
                    if ($people.Count -eq 0) {
                        New-UDAlert -Severity info -Title 'No matches' -Text "No one matches '$($result.Query)'. Check the spelling, or search by email or SAM account name."
                        return
                    }

                    $selectedKey = $Page:ParUserLookupPersonKey
                    if ($people.Count -eq 1) {
                        New-UDTypography -Text "1 person matches '$($result.Query)'." -Variant body2
                        $selectedKey = $people[0].Key
                    }
                    else {
                        # A list brings its own padding, so a plain Paper is enough to set it apart.
                        New-UDPaper -Elevation 1 -Children {
                            New-UDList -SubHeader "$($people.Count) people match '$($result.Query)'. Choose one." -Children {
                                foreach ($person in $people) {
                                    $details = @($person.UserPrincipalName, $person.SamAccountName, $person.Department) | Where-Object { $_ -ne '' }
                                    New-UDListItem -Label $person.DisplayName -SubTitle ($details -join ' · ') -Icon (New-UDIcon -Icon 'User') -OnClick {
                                        $Page:ParUserLookupPersonKey = $person.Key
                                        Sync-UDElement -Id 'user-lookup-results'
                                    }
                                }
                            }
                        }
                    }
                    if ($selectedKey) {
                        $userProfile = Get-PITIUserLookupProfile -State $state -SnapshotId $state.SnapshotId -PersonKey $selectedKey
                        if ($null -eq $userProfile) {
                            New-UDAlert -Severity warning -Title 'Person unavailable' -Text 'The loaded data has changed. Search again and choose the person.'
                        }
                        else {
                            New-PITIUserLookupProfileView -UserProfile $userProfile
                        }
                    }
                }
            }
        }
    }
}

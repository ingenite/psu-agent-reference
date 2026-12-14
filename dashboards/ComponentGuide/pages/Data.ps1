New-UDPage -Name 'Data' -Url '/data' -AutoInclude -Content {
    $servers = @(
        @{ Name = 'APP-01'; Role = 'Application'; Environment = 'Production'; Owner = 'Avery Brooks'; Ring = 2; Status = 'Patched'; StatusColor = 'success'; Note = 'Restarted cleanly after the last update.' }
        @{ Name = 'APP-02'; Role = 'Application'; Environment = 'Production'; Owner = 'Avery Brooks'; Ring = 2; Status = 'Pending'; StatusColor = 'warning'; Note = 'Waiting for the Saturday window.' }
        @{ Name = 'APP-03'; Role = 'Application'; Environment = 'Staging'; Owner = 'Riley Chen'; Ring = 1; Status = 'Patched'; StatusColor = 'success'; Note = 'Pilot server for application updates.' }
        @{ Name = 'APP-07'; Role = 'Application'; Environment = 'Production'; Owner = 'Riley Chen'; Ring = 2; Status = 'Failed'; StatusColor = 'error'; Note = 'Did not come back within 15 minutes; excluded from ring 2.' }
        @{ Name = 'DB-01'; Role = 'Database'; Environment = 'Production'; Owner = 'Morgan Diaz'; Ring = 3; Status = 'Pending'; StatusColor = 'warning'; Note = 'Patched last, after a backup completes.' }
        @{ Name = 'DB-02'; Role = 'Database'; Environment = 'Staging'; Owner = 'Morgan Diaz'; Ring = 1; Status = 'Patched'; StatusColor = 'success'; Note = 'Mirror of DB-01 used for testing.' }
        @{ Name = 'FS-01'; Role = 'File server'; Environment = 'Production'; Owner = 'Jordan Lee'; Ring = 3; Status = 'Pending'; StatusColor = 'warning'; Note = 'Scheduled after the nightly backup.' }
        @{ Name = 'LAB-04'; Role = 'Workstation'; Environment = 'Lab'; Owner = 'Sam Kim'; Ring = 1; Status = 'Patched'; StatusColor = 'success'; Note = 'Used to test new images.' }
        @{ Name = 'WEB-01'; Role = 'Web'; Environment = 'Production'; Owner = 'Jordan Lee'; Ring = 2; Status = 'Patched'; StatusColor = 'success'; Note = 'Behind the load balancer; drained before restart.' }
        @{ Name = 'WEB-02'; Role = 'Web'; Environment = 'Production'; Owner = 'Jordan Lee'; Ring = 2; Status = 'Excluded'; StatusColor = 'default'; Note = 'Excluded while a certificate is renewed.' }
    )
    $tableColumns = @(
        New-UDTableColumn -Property Name -Title 'Server' -ShowSort -IncludeInSearch
        New-UDTableColumn -Property Owner -Title 'Owner' -ShowSort -IncludeInSearch
        New-UDTableColumn -Property Status -Title 'Status' -ShowFilter -FilterType select -Options @('Patched', 'Pending', 'Failed', 'Excluded') -OnRender {
            New-UDChip -Label $EventData.Status -Color $EventData.StatusColor -Size small
        }
    )
    $gridColumns = @(
        New-UDDataGridColumn -Field Name -HeaderName 'Server' -Flex 1
        New-UDDataGridColumn -Field Environment -HeaderName 'Environment' -Flex 1
        New-UDDataGridColumn -Field Ring -HeaderName 'Ring' -Type number -Width 90
        New-UDDataGridColumn -Field Status -HeaderName 'Status' -Flex 1 -Render {
            New-UDChip -Label $EventData.Status -Color $EventData.StatusColor -Size small
        }
    )
    $components = @(
        @{ Name = 'New-UDTable'; Why = 'The simpler table. Takes -Data directly; adds search, sort, filters, paging and -OnRowExpand detail with switches. Keep columns few; on a phone, extra columns scroll sideways out of view.' }
        @{ Name = 'New-UDTableColumn'; Why = '-Property picks the value, -OnRender replaces it with components but cannot read page variables, so each row carries its StatusColor. -ShowFilter with -FilterType adds a filter.' }
        @{ Name = 'New-UDDataGrid'; Why = 'The heavier grid. Rows come from -LoadRows; columns can be resized, hidden and filtered from their menus; -CheckboxSelection adds row selection. -OnSelectionChange receives the selected -IdentityColumn values as JSON text.' }
        @{ Name = 'New-UDDataGridColumn'; Why = '-Field picks the value, -Flex shares the free width, -Render replaces the value with components.' }
        @{ Name = 'Out-UDDataGridData'; Why = 'Applies the grid''s paging, sorting and filtering to rows you already have.' }
        @{ Name = 'New-UDTreeView'; Why = 'Nested data that readers open level by level. Each New-UDTreeNode can hold more nodes; -OnNodeClicked receives the node.' }
        @{ Name = 'New-UDTabs'; Why = 'Switches between the two tables without stacking both on the page. Each New-UDTab holds one view.' }
    )

    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text '06 / DATA' -Variant overline
                New-UDTypography -Text 'Two tables, one inventory.' -Variant h4
                New-UDTypography -Text 'The same ten synthetic servers appear in a Table and a DataGrid. Both sort, filter and page. Choose the Table for short lists with expandable detail, and the DataGrid for longer lists that readers explore and select from.' -Variant body1
            }
            New-UDTabs -Id 'guide-data-tabs' -Variant fullWidth -Tabs {
                New-UDTab -Text 'Table' -Content {
                    $textOptions = New-UDTableTextOption -Search 'Search servers' -NoData 'No matching servers. Clear the search or the status filter.'
                    New-UDTable -Id 'guide-data-table' -Data $servers -Columns $tableColumns -TextOption $textOptions -Dense -ShowSearch -ShowSort -ShowFilter -ShowPagination -PageSize 5 -PageSizeOptions @(5, 10) -RemoveCard -OnRowExpand {
                        New-UDTypography -Text $EventData.Note -Variant body2
                    }
                }
                New-UDTab -Text 'DataGrid' -Content {
                    New-UDDataGrid -Id 'guide-data-grid' -Columns $gridColumns -IdentityColumn Name -PageSize 5 -RowsPerPageOptions @(5, 10) -ShowPagination -ShowQuickFilter -CheckboxSelection -AutoHeight $true -Density compact -LoadRows {
                        $servers | Out-UDDataGridData -Context $EventData
                    } -OnSelectionChange {
                        # $EventData arrives as JSON text of the selected identities, such as ["APP-01","APP-02"].
                        $selectedNames = @($EventData | ConvertFrom-Json)
                        if ($selectedNames.Count -eq 0) {
                            Show-UDToast -Message 'No servers selected.' -Duration 3000
                        }
                        else {
                            Show-UDToast -Message "Selected: $($selectedNames -join ', ') (preview only)." -Duration 3000
                        }
                    }
                }
            }
            New-UDGrid -Version 2 -Container -Spacing 3 -Children {
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDTypography -Text 'Where the servers live' -Variant h6
                        New-UDTypography -Text 'A tree suits data with a natural hierarchy, such as sites, racks and servers. Readers open only the branch they care about. Select a server to see what -OnNodeClicked receives.' -Variant body2
                        New-UDTreeView -Node {
                            New-UDTreeNode -Name 'Main site' -Id 'site-main' -Children {
                                New-UDTreeNode -Name 'Rack A' -Id 'rack-a' -Children {
                                    New-UDTreeNode -Name 'APP-01' -Id 'APP-01' -Leaf
                                    New-UDTreeNode -Name 'APP-02' -Id 'APP-02' -Leaf
                                    New-UDTreeNode -Name 'DB-01' -Id 'DB-01' -Leaf
                                }
                                New-UDTreeNode -Name 'Rack B' -Id 'rack-b' -Children {
                                    New-UDTreeNode -Name 'WEB-01' -Id 'WEB-01' -Leaf
                                    New-UDTreeNode -Name 'WEB-02' -Id 'WEB-02' -Leaf
                                    New-UDTreeNode -Name 'FS-01' -Id 'FS-01' -Leaf
                                }
                            }
                            New-UDTreeNode -Name 'Test site' -Id 'site-test' -Children {
                                New-UDTreeNode -Name 'APP-03' -Id 'APP-03' -Leaf
                                New-UDTreeNode -Name 'DB-02' -Id 'DB-02' -Leaf
                                New-UDTreeNode -Name 'LAB-04' -Id 'LAB-04' -Leaf
                            }
                        } -OnNodeClicked {
                            Show-UDToast -Message "Selected node: $($EventData.Name) (Id $($EventData.Id))" -Duration 3000
                        }
                    }
                }
                New-UDGrid -Version 2 -Item -ExtraSmallSize 12 -MediumSize 6 -Children {
                    New-UDStack -Direction column -Spacing 2 -Children {
                        New-UDTypography -Text 'Table or DataGrid?' -Variant h6
                        New-UDList -Dense -Children {
                            New-UDListItem -Label 'Rows in hand, a few dozen at most' -SubTitle 'Table. Pass -Data and you are done.'
                            New-UDListItem -Label 'Detail per row' -SubTitle 'Table. -OnRowExpand shows more without leaving the list.'
                            New-UDListItem -Label 'Hundreds of rows or more' -SubTitle 'DataGrid. -LoadRows can fetch one page at a time.'
                            New-UDListItem -Label 'Readers pick rows to act on' -SubTitle 'DataGrid. -CheckboxSelection and -OnSelectionChange.'
                            New-UDListItem -Label 'Readers rearrange columns' -SubTitle 'DataGrid. Column menus resize, hide and filter.'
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

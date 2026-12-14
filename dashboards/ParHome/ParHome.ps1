$Apps = @(
    @{
        Name = 'PAR IT Internal'
        Icon = 'LaptopCode'
        Href = '/par-it-internal'
        Description = 'Reports that compare synthetic Intune, Entra ID, and CMDB records.'
    }
    @{
        Name = 'Simple Templates'
        Icon = 'TableColumns'
        Href = '/simple-templates'
        Description = 'Workspace page templates built from native components with light theming.'
    }
    @{
        Name = 'Material Templates'
        Icon = 'Palette'
        Href = '/material-templates'
        Description = 'The same page templates styled with a Material Design theme.'
    }
    @{
        Name = 'Component Guide'
        Icon = 'Shapes'
        Href = '/component-guide'
        Description = 'Native components used together, with the reason for each choice on the page.'
    }
)

$RepositoryUrl = 'https://github.com/ingenite/psu-agent-reference'

$Content = {
    New-UDContainer -Children {
        New-UDStack -Direction column -Spacing 4 -Children {
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text 'PowerShell Universal Agent Reference' -Variant h4
                New-UDTypography -Text 'Example apps from a reference PowerShell Universal instance. Every name and record is synthetic.' -Variant body1
            }
            New-UDList -Children {
                foreach ($app in $Apps) {
                    # -Href on a list item stays inside this app; -Native leaves it for another app.
                    New-UDListItem -Label $app.Name -SubTitle $app.Description -Icon (New-UDIcon -Icon $app.Icon -Size lg) -OnClick {
                        Invoke-UDRedirect -Url $app.Href -Native
                    }
                }
            }
            New-UDStack -Direction column -Spacing 1 -Children {
                New-UDTypography -Text 'Source, documentation, and agent prompts live in the GitHub project.' -Variant body1
                New-UDStack -Direction row -Children {
                    New-UDButton -Text 'View on GitHub' -Variant contained -Href $RepositoryUrl
                }
            }
        }
    }
}

New-UDApp -Title 'PowerShell Universal Agent Reference' -Content $Content -HideNavigation -HideUserName

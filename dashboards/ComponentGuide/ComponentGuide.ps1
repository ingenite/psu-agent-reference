$Navigation = @(
    New-UDListItem -Label 'Start here' -Href '/start-here'
    New-UDListItem -Label 'Layout' -Href '/layout'
    New-UDListItem -Label 'Surfaces' -Href '/surfaces'
    New-UDListItem -Label 'Feedback' -Href '/feedback'
    New-UDListItem -Label 'Inputs' -Href '/inputs'
    New-UDListItem -Label 'Guided steps' -Href '/guided-steps'
    New-UDListItem -Label 'Data' -Href '/data'
    New-UDListItem -Label 'CSS and JavaScript' -Href '/css-and-javascript'
    New-UDListItem -Label 'Theme' -Href '/theme'
)

$Theme = Import-PowerShellDataFile -Path (Join-Path $PSScriptRoot 'Theme.psd1')

$HeaderContent = {
    # On phones the page title already fills the app bar.
    New-UDHidden -Down sm -Children {
        New-UDTypography -Text 'Component Guide' -Variant h6
    }
}
New-UDApp -Title 'Component Guide' -Navigation $Navigation -Theme $Theme -HeaderContent $HeaderContent -HideUserName

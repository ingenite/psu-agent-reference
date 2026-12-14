@{
    light = @{
        palette = @{
            mode = 'light'
            contrastThreshold = 4.5
            background = @{ default = '#F4F5F6'; paper = '#FFFFFF' }
            text = @{ primary = '#2F3437'; secondary = '#535E65'; disabled = '#98A0A4' }
            divider = '#D7DCE0'
            primary = @{ main = '#AD5825'; contrastText = '#FFFFFF' }
            secondary = @{ main = '#407696'; contrastText = '#FFFFFF' }
            error = @{ main = '#DC1826' }
            warning = @{ main = '#8D6B07' }
            info = @{ main = '#2C6FCE' }
            success = @{ main = '#2A7E38' }
        }
        typography = @{
            fontFamily = 'Roboto, "Segoe UI", "Helvetica Neue", Arial, sans-serif'
            fontSize = 14
            button = @{ textTransform = 'none'; fontWeight = 500 }
        }
        shape = @{ borderRadius = 8 }
        # Component default props, not CSS. useFlexGap keeps Stack spacing as a flex gap.
        props = @{
            MuiStack = @{ useFlexGap = $true }
            MuiCard = @{ variant = 'outlined'; elevation = 0 }
        }
    }
    dark = @{
        palette = @{
            mode = 'dark'
            contrastThreshold = 4.5
            background = @{ default = '#2F3437'; paper = '#383E42' }
            text = @{ primary = '#EAEEF0'; secondary = '#B0B9BF'; disabled = '#7D868C' }
            divider = '#4D565B'
            primary = @{ main = '#E0976C'; contrastText = '#2F3437' }
            secondary = @{ main = '#82AFC9'; contrastText = '#2F3437' }
            error = @{ main = '#F28C93' }
            warning = @{ main = '#F2B90D' }
            info = @{ main = '#81AAE4' }
            success = @{ main = '#40BF55' }
        }
        typography = @{
            fontFamily = 'Roboto, "Segoe UI", "Helvetica Neue", Arial, sans-serif'
            fontSize = 14
            button = @{ textTransform = 'none'; fontWeight = 500 }
        }
        shape = @{ borderRadius = 8 }
        # Component default props, not CSS. useFlexGap keeps Stack spacing as a flex gap.
        props = @{
            MuiStack = @{ useFlexGap = $true }
            MuiCard = @{ variant = 'outlined'; elevation = 0 }
        }
    }
}

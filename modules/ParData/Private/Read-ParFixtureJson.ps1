function Read-ParFixtureJson {
    [CmdletBinding()]
    param(
        [string] $Path,
        [string] $SourceDescription,
        [string[]] $RequiredProperty
    )

    try {
        $json = Get-Content -LiteralPath $Path -Raw -Encoding utf8 -ErrorAction Stop
    }
    catch {
        throw "Cannot read $SourceDescription fixture '$Path': $($_.Exception.Message)"
    }
    if ($null -eq $json -or $json.Trim() -eq '') {
        return
    }

    try {
        $records = ConvertFrom-Json -InputObject $json -NoEnumerate -ErrorAction Stop
    }
    catch {
        throw "Invalid $SourceDescription fixture '$Path': $($_.Exception.Message)"
    }
    if ($records -isnot [array]) {
        throw "Invalid $SourceDescription fixture '$Path': expected a JSON array of records."
    }

    $recordNumber = 0
    foreach ($record in $records) {
        $recordNumber++
        if ($record -isnot [System.Management.Automation.PSCustomObject]) {
            throw "Invalid $SourceDescription fixture '$Path', record ${recordNumber}: expected a JSON object."
        }
        $missingProperties = @($RequiredProperty | Where-Object { $_ -cnotin $record.PSObject.Properties.Name })
        if ($missingProperties.Count -gt 0) {
            throw "Invalid $SourceDescription fixture '$Path', record ${recordNumber}: missing $($missingProperties -join ', ')."
        }
    }

    # Validate every record before emitting any, so a bad file never yields a partial source.
    $records
}

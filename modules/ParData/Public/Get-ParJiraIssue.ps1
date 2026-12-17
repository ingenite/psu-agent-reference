function Get-ParJiraIssue {
    <#
    .SYNOPSIS
    Returns Jira Cloud issues from the configured offline fixture.
    .DESCRIPTION
    Uses the JiraIssue fixture path selected when ParData was imported: explicit
    -ArgumentList paths override global PAR_FixturePaths, then the repository
    default data/jira-issues.json. Reads the current UTF-8 file on each call and creates or
    modifies no files. No authentication or external requests are performed.

    Each record follows the Jira Cloud REST API v3 issue shape: id, key, self and a
    fields object with summary, status, priority, issuetype, reporter, assignee, created
    and updated. A reporter's emailAddress may be null, as Jira returns it when the
    user's privacy settings hide it. No Jira site is contacted.

    The file must hold a JSON array of objects. Each object must have id, key, fields;
    values are not otherwise validated. Order and duplicate records are preserved.
    ISO 8601 timestamps become DateTime values, as ConvertFrom-Json converts them.
    Zero-byte, whitespace-only, and empty-array files return no objects. Missing or
    unreadable files, malformed JSON, and records that are not objects or lack a
    required property terminate before any record is emitted.
    .INPUTS
    None

    Pipeline input is not accepted.
    .OUTPUTS
    System.Management.Automation.PSCustomObject

    Zero or more plain Jira issue objects. Wrap the call in @() for an array.
    .EXAMPLE
    Import-Module ./modules/ParData/ParData.psd1
    $issues = @(Get-ParJiraIssue)
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $readParameters = @{
        Path = $script:SourceFixturePaths.JiraIssue
        SourceDescription = 'Jira issue'
        RequiredProperty = @('id', 'key', 'fields')
    }
    Read-ParFixtureJson @readParameters
}

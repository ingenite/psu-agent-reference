# PAR IT Internal

The reports live at `/par-it-internal/reports`. This app shows administrators the
evidence behind device-assignment results instead of making them join exports by
hand. The rules belong to `ParReports` (`Get-Help Compare-ParDeviceAssignedUser
-Full`); this app composes and displays them.

## Constraints and why

- **Each result starts from an Intune record.** Intune records are never merged by
  serial number, and CMDB-only reconciliation is deferred. Every row then maps to
  one device an administrator can act on.
- **One snapshot per refresh.** `Get-PITIDeviceAssignmentSnapshot` retrieves every
  input once; investigations reuse it rather than reading sources again. Rows and
  details therefore can't disagree. This doesn't mean separate live sources were
  read atomically.
- **A failure is never shown as an empty result.** If a required source fails, the
  previous results are hidden until a retry succeeds, so a partial comparison
  can't look complete.
- **Ambiguity stays visible.** Multiple CMDB candidates or identity mappings are
  shown per candidate; the outcome remains `Unresolved`.
- **The companion module re-exports `ParITInternalCommands.psm1` and
  `ParITInternalUserLookup.psm1` under the `PITI` prefix.** Import the companion
  without adding another prefix.
- PSU must inject `PAR_FixturePaths` (or `*`) into the app's environment. Restart
  the app after changing modules or paths.
- The PSU server needs the Graph SDK modules listed in the root README. Without
  them, every refresh shows the source-failure alert. The app log warning
  `Device assignment refresh failed` names the missing module.

## Acceptance scenarios

- A mismatch shows both the Intune primary user and the CMDB assigned user, with
  their Entra records where available.
- A missing-primary-user row opens the same investigation, including for
  intentionally userless devices.
- Multiple CMDB candidates stay visible and unresolved, with evidence for each.
- Missing or ambiguous mappings explain why identity is incomplete; they are not
  labelled as an absent assignment.
- Empty results and a source failure look different.

`ParITInternal.Tests.ps1` covers these offline. PSU rendering was checked by hand;
see the errata for gaps.

## User lookup

`/par-it-internal/user-lookup` lets Service Desk reps find a person by name, email,
UPN or SAM account name, then see their account, Intune and Jamf devices, CMDB
assets and Jira issues together. Search and join rules are in
`Get-Help Find-PITIUserLookupPerson -Full` and `Get-Help Get-PITIUserLookupProfile -Full`.

- **One account card, with only what a rep checks first.** AD is assumed to sync
  to Entra ID, so the card shows AD's values and only notes the sync. A person
  with no AD account shows Entra's values, and the flags only AD has read
  "AD only". Devices, assets and issues are short lists whose card headers flag
  what needs attention.
- **Sample people are listed on the page** so visitors can try the demo without
  reading the data files. A test checks that each sample still finds someone.
- **Grids sit inside a plain `div` when a Stack spaces them.** Without the
  theme's `useFlexGap`, Stack spacing replaces the Grid's negative margins and
  shifts its content sideways.

- **Sources are plain objects shaped like each vendor's output.** AD records use
  `Get-ADUser` property names, Entra and Intune use Graph names, and Jamf and Jira
  follow their REST shapes. Nothing is built as an SDK model, so the page doesn't
  need the Graph modules. Replace a `ParData` command to use a real source or a
  synced database.
- **The Entra and Intune record files repeat the CSV users and devices.** They add
  properties and people the device-assignment reports don't use. A test keeps the
  shared values in step.
- **Each source loads and fails on its own.** One unavailable system shows a
  per-section error, not an empty section, and the other sections still show.
  If AD or Entra failed, the results say they may be incomplete.
- **Everything joins on UPN, and ambiguity stays visible.** Accounts that share a
  UPN (ignoring case) are one person and are all shown; none is chosen. A CMDB
  reference with several mappings is flagged as shared. Accounts without a UPN
  can be found but join nothing.
- **Search state is per tab, data per session.** The query and chosen person use
  `$Page:` scope, so two tabs can look up different people; the loaded sources
  use `$Session:` scope and reload only on Refresh data.

# Bifröst CSP

**App name:** Bifrost CSP
**Publisher:** Origo — **Version:** 28.0.0.0 — **Target:** Cloud (BC 28.0, runtime 17.0)
**App ID:** `8f42bceb-ae75-4611-b786-3775d870a86c` — **Test app ID:** `70caae4d-a6b2-4d94-9145-1440168ae2c0`
**Object ID range:** 73741100–73741199 (tests 98400–98499) — **Namespace:** `Origo.Bifrost.CSP`

Bifrost CSP brings partner support and Microsoft Cloud Solution Provider (CSP) work into Bifröst message types,
together with the approvals that support and CSP requests need. Approvals live in this app, not in Bifröst
Foundation, and are not added to general data or to posting and statements.

**Status:** CSP change requests with staged change confirmation (including CSP.ChangeRequest.Get to read a request's status), the Support/CSP access gate, permission diagnostics, database-lock diagnostics, and CSP.Sessions.Get, which lists active sessions for a Support/CSP user. Further message types are built from stories in this repository.

Foundation discovers this app on **Bifrost Setup** through its application registry. Assign `BIFROST CSP ori`,
`BIFROST CSPFull ori` or `BIFROST CSPRead ori` directly. The Foundation Full and Read roles do not include them.
Holding `BIFROST CSP ori` or `BIFROST CSPFull ori` makes the user a Support/CSP user. A user holding `SUPER` for all companies is a Support/CSP user too (a company-limited `SUPER` and `SUPER (DATA)` are not). In SaaS, delegated admins normally arrive with `SUPER`; Helpdesk-plan users do not. The gate only allows staging and reading; applying a change still needs the applier's own permissions, and the audit row records the route (`CSP set` or `SUPER`). `BIFROST CSPRead ori` can read
change requests only and does not include `BIFROST CSP ori`. Prepare and confirm, including the confirmation page,
are granted by `BIFROST CSP ori`, which `BIFROST CSPFull ori` includes.
Help: https://docs.bifrost.origo.is/en-us/csp/. The object allocation is
recorded in [.claude/CLAUDE.md](.claude/CLAUDE.md).

## Open the CSP pages

Open the **Bifröst** page and choose **CSP** in the menu bar. The group has **CSP Change Requests**, **CSP Elevated Access**
and **CSP Role Templates**. The same actions are under **Apps** > **CSP**. Only CSP Change Requests can also be found in search.
A user without a CSP permission set does not see the actions.

## Read environment diagnostics

```json
{"type":"CSP.Apps.List","data":{"top":20}}
```

The environment reads use `CSP Gate ori` and the caller's permissions. No target records, settings, permissions or licenses are changed. Catalogue descriptions, help labels, errors and nextStep support English (1033) and Icelandic (1039). Contract chapters follow Foundation's canonical English policy (core #777/#1239), including requests with LCID 1039, as accepted for issue #22 AC1.

| Message | Read result |
| --- | --- |
| `CSP.Environment.Get` | Hosting, tenant identifier, versions and session locale/time zone |
| `CSP.Apps.List` | Installed apps, dependencies/dependents and deployment status |
| `CSP.Companies.List` | Company name, display name and evaluation flag |
| `CSP.Features.List` | Feature enablement and per-company data update status |
| `CSP.RetentionPolicies.List` | Enabled policy setup and retention period codes |
| `CSP.TableSizes.Get` | Explicit `NotExposedToCloudAL` availability result |
| `CSP.License.Get` | Plans and assigned user counts |

Use `top` (1–100, default 20), `offset` (0–100000), `nameFilter` (BC filter syntax), and `company` (defaults to current company). `nameFilter` searches one field per collection: app name (`items`) and description (`operations`) in `CSP.Apps.List`, company name in `CSP.Companies.List`, feature ID in `CSP.Features.List`, table name in `CSP.RetentionPolicies.List` and plan name in `CSP.License.Get`. `CSP.TableSizes.Get` always returns an empty list: it accepts and validates all four keys, but none has an effect. `CSP.License.Get` accepts and validates `company`, but plans are the same for all companies, so it has no effect. Text without wildcards must match the whole value, and a leading `@` ignores case, for example `@*accel*`. `CSP.Environment.Get` returns one object: it accepts and validates these four keys, but they have no effect on it, and the `top`, `offset` and `hasMore` fields of its answer do not apply. These are observations, not a transactionally consistent snapshot.

Check `partial` and `notAvailable` before interpreting an empty result. Cloud AL cannot reference the raw Table Information table, published-but-uninstalled apps, or retention log internals. Those values are explicitly unavailable. Admin Center-only region, tenant display name, database size and license limits are outside scope.

Example error: `{"status":"Error","code":"InvalidParameter"}` for `{"top":0}`. A user who does not pass the shared gate receives `PermissionDenied`. Related reads for sessions, locks and missing indexes are tracked separately and are not duplicated here.

## CSP.PermissionSets.Find (work in progress, #37)

```json
{"type":"CSP.PermissionSets.Find","version":"1.0","data":{"objectType":"TableData","objectId":18,"permission":["read"],"take":20}}
```

Finds permission sets for an object and required operations. Supply a positive `objectId` or an exact, unambiguous
`objectName` with `objectType`; alternatively supply an English or Icelandic `errorText`, such as
`You do not have the following permissions on TableData 18 Customer: Read` or
`Þú hefur ekki eftirfarandi heimildir fyrir TableData 18 Viðskiptamaður: Lesa`. The Icelandic insert right is
`Setja inn`; several rights are separated by commas, for example `Lesa, Setja inn`.
`permission` and `objectType` are required without `errorText`. A missing `objectType`, object or `permission` returns
`MissingParameter`; unrecognized text or an invalid value returns `InvalidParameter`.

`permissionSets` contains direct candidates; `indirectPermissionSets` separates grants that require authorized code.
Each candidate includes role, scope, app, raw granting entries with include/exclude paths, effective rights,
object-count indicator and a broad-set warning. SUPER/SECURITY rank last. Matching requested operations precedes
extra rights, then object count and preference for the object's own app. Wildcards count as grants; excluded
candidates are identified, not presented as usable direct access. Check `partial` and `notAvailable` before
interpreting an empty response. Security-filter values and business records are not returned.

Optional filters are `scope` (`system`, `extension`, `tenant`) and exact `appId`; `take` is 1–100 (default 20)
and `skip` is 0–1000000 (default 0). Pagination applies to both candidate collections together.
All reads pass through the CSP gate and retain the caller's source permissions. Help, errors and catalogue text
support 1033 and 1039. Use `Help.Implementation.Get` with subject `CSP.PermissionSets.Find` for the calling contract.

With `user` (user name or security id) and optional `company` (default: current company) the answer adds
`user`, `allowed`, `diagnosis` (one `CSP.EffectivePermissions.Check` result per requested permission: effective right,
granting sources, reasons such as Exclude, SecurityFilter or Entitlement), `missingReasons`, and `alreadyAssigned`
on every candidate. When access is missing, `proposal` holds a ready `CSP.AccessControl.Prepare` request for the best
ranked direct candidate that is not excluded, not SUPER/SECURITY and not already assigned. Nothing is staged or written.

## CSP.UserPermissions.Get

```json
{"type":"CSP.UserPermissions.Get","version":"1.0","subject":"CSP-DEMO","data":{"objectType":0,"objectId":18}}
```

Reads a user's effective permissions in the current company. Supply `data.userSecurityId` (GUID),
`data.userName`, or `subject` (user name or GUID), in that order of precedence. An invalid supplied
identifier never falls back to another identifier. `companyName` selects an existing company.

A positive `objectId` requires `objectType` and returns the object's effective R/I/M/D/X rights plus
permission-set, security-group, inherent and entitlement sources exposed by Microsoft. Rights use the
stable tokens `None`, `Yes`, and `Indirect`. SaaS entitlement sources can reduce the effective rights.

Omit `objectId` to list objects in type/ID order, including objects with no permissions. Use `top`
(default 100, range 1–500) and `skip` (default 0, range 0–1000000); `hasMore` and `nextSkip` indicate
continuation. List results omit sources. Object type codes are 0 TableData, 1 Table, 3 Report,
5 Codeunit, 6 XMLport, 7 MenuSuite, 8 Page, 9 Query, and 10 System; -1 means all types.

The caller must pass `CSP Gate ori`. Microsoft also requires administrative permission to read
another user's permissions. This type does not modify users, assignments, change requests or audits.
Read the full contract with `Help.Implementation.Get`, subject `CSP.UserPermissions.Get`.
## CSP.DatabaseLocks.Get

```json
{"type":"CSP.DatabaseLocks.Get","data":{"maxCount":100}}
```

Reads the public `Database Locks` virtual table immediately, under the calling user's permissions.
It never changes business data, releases locks, ends sessions or stages a change request.
Use `Help.Implementation.Get` with subject `CSP.DatabaseLocks.Get` for the full contract and examples.
Descriptions, refusal messages and runtime help support English (1033) and Icelandic (1039).

- `maxCount` is optional (default 100), and must be a JSON integer from 1 to 1000.
- `locks` contains `transactionId`, `objectName`, `resourceType`, `requestMode`, `requestStatus`,
  `userName`, `sqlSessionId`, `sessionId`, `alObjectId`, `alObjectName` and `waitDurationMs`.
- `count` is the number of returned locks. `truncated` is true if more rows existed than the limit.
  Every call is a fresh snapshot; there is no paging or historical comparison.
- Transaction IDs are strings to preserve 64-bit precision. Lock mode/status names are language-neutral.
- BC's public table has no per-lock wait duration: `waitDurationMs` is null and
  `waitDurationAvailable` is false. Unavailable user/session fields may be blank or zero.
- The shared CSP gate controls discovery and direct calls. Reading diagnostics also requires the
  caller's platform permissions. `BIFROST CSP ori` grants execution, without elevating table access.
- A refused gate/read permission returns `PermissionDenied`; invalid limits return `InvalidParameter`.
  A platform that cannot expose the snapshot returns `PreconditionFailed` with recovery guidance.
- SQL statements and locked record values are never returned. An empty snapshot is a valid success.

The same public virtual-table route applies to SaaS and on-premises. Actual availability is enforced
by the platform; this app does not substitute cumulative wait statistics for a live lock wait duration.

## User reads (issue #16, draft)

```json
{"type":"CSP.Users.List","data":{"search":"demo","state":"Disabled","top":20}}
{"type":"CSP.Users.Get","data":{"userName":"DEMO"}}
{"type":"CSP.DormantUsers.Get","data":{"days":90}}
```

All three reads use the shared CSP gate and existing source permissions. `CSP.Users.Get` requires `userName` or `userSecurityId`; without both it answers `MissingParameter`. When nobody matches the selector and every other filter sent (`isSuper`, `company` and `plan` included), it answers `RecordNotFound`. Only when the User table or a sent filter cannot be read, and no other filter rules the user out, it answers `Success` with an empty list, `partial: true` and the source in `notAvailable`. Follow `nextCursor` with unchanged filters; it is an exclusive user security GUID in the server's primary-key order, not a snapshot. User names are exact matches; search and fullName are literal case-insensitive substrings. Plan filtering uses a GUID and the public local assignment API. Company filtering uses direct assignments for that company or all companies, not group-derived effective access. Session details remain in `CSP.Sessions.Get` with `userId`.

The detail response includes user settings, direct permission assignments, recognized plan IDs, current session count, approval references. `partial` and `notAvailable` name sources that cannot be read. Missing data must not be treated as an empty source.

Historical dormancy remains unfinished: the public Cloud AL login API exposes penultimate login for another user, not their latest login. The draft returns unknown history and no dormant classifications. It does not substitute penultimate login or an active-session timestamp. Application/group/device/agent and identifiable system accounts are excluded before activity reads. Full plan enumeration/names and security-group memberships are explicitly unavailable; no external identity lookups occur. The API's local contract descriptions are translated into Icelandic; Foundation controls the language policy of rendered help chapters.


## Record a user's permission needs (#38)

```json
{"type":"CSP.PermissionRecording.Prepare","data":{"userName":"DEMO","task":"Open the customer list"}}
```

1. Support prepares the task with a CSP role. Assign `BIFROST CSPRec ori` to the recording user through the existing reviewed permission process; this set does not grant the CSP gate or general permission administration. The user also needs a licence that allows the page. When the user cannot record in the requested company, `Prepare` still succeeds and adds `warnings`: `RecordingPermissionMissing` (add the set with `CSP.AccessControl.Prepare`), `RecordingLicenceLimited` (check the licence) or `RecordingPermissionNotChecked` (the caller may not view the user's rights). The same rights from `SUPER`, a security group or another permission set give no warning.
2. The requested user opens `recordingUrl` in the requested company, chooses **Start recording**, performs the task in that session, then searches for **CSP Permission Recording** to come back and chooses **Stop recording**. Search keeps the session; opening `recordingUrl` again starts a new one, where the recording cannot be stopped. From search, the page opens on the running recording, otherwise on the user's newest one. A different user cannot record on their behalf. A recording whose browser session is lost can only be discarded and requires a new request; its partial buffer is not reused. The recorded user or a Support/CSP user can choose **Discard** from any session and company, in the states `requested`, `recording` and `recorded`. In the session that records, Discard stops the recorder and drops what was captured. Entries that are already saved are kept.
3. `CSP.PermissionRecording.Get` with `recordingId` returns the state and object permissions. Without an ID it lists headers (`limit` 1–500, `offset` ≥ 0). **Stop recording** saves these entries only; it creates no permission set. If the save fails, choose **Stop recording** again in the same session. `draftRoleId` is the preferred ID for the permission set in the proposal, not a set that exists. No business record values are recorded.
4. Support calls `CSP.PermissionRecording.Analyse` with `recordingId`, reviews `missing`, `unusedSets`, `standardCover`, `fallbackPermissions` and `proposal`, then uses **Prepare proposal** on the recording page. That action recomputes the analysis and stages one existing atomic bundle. The administrator reviews and chooses **Apply** on **CSP Change Confirmation**. Create and assign happen in that transaction; the permission set does not exist before that. It gets the ID in `draftRoleId` when no permission set, assignment or other recording uses that ID, otherwise the next free one; `proposal.steps` shows the ID used. Draft permission sets left by 28.0.1 are not changed.
5. Prepare a second recording of the same task to verify the resulting access. Unused means unobserved in this task, not safe to revoke. Removals require a separate, explicit request through the existing permission workflow.

`Prepare` accepts exactly one of `userSecurityId` / `userName`, optional `companyName` (current company by default), and `task` (1–250 characters). Unknown properties, invalid users/companies, invalid states and incomplete permission sources are refused. All three messages are gated and have English/Icelandic contracts.

The native recorder supplies direct and indirect rights. Analysis preserves that distinction, compares each right with the target's effective rights, and reuses `CSP.PermissionSets.Find`'s native expansion. Within the complete candidate pool it checks every one-set and two-set combination: maximize covered missing rights, then minimize the sum of native object counts, then prefer one set on ties. Existing Find ordering breaks remaining ties. This is the documented bounded cover metric, not a claim to solve an unrestricted minimum-set problem. Uncovered rights are combined by object into a tenant set with only the missing R/I/M/D/X entries. `proposal.messages` supplies the existing Prepare contracts; use the page to stage dependent create/assign steps atomically rather than sending them independently before the new set exists.

SUPER/SECURITY, CSP operator sets, wildcard TableData access and sets granting writes to User, Access Control or tenant-permission administration are never proposed, including aliases with those effective rights. No proposal contains automatic removals. Analysis refuses incomplete metadata, more than 100 missing object rights or more than 200 candidate sets; recording is bounded to 2000 objects. Record smaller tasks instead of accepting a truncated proposal.

Framework exclusions are read-only TableData access to `AllObj`, `AllObjWithCaption`, `Field`, `CSP Recording ori` and `CSP Recording Entry ori`. Their writes are not excluded. Already granted Foundation permissions disappear through the effective-right comparison; Foundation ranges are not blindly ignored. The exclusion list never changes the original evidence.

### Skrá heimildaþörf notanda

```json
{"type":"CSP.PermissionRecording.Analyse","data":{"recordingId":"11111111-1111-4111-8111-111111111111"}}
```

Stoðþjónusta undirbýr verkefnið. Ef umbeðinn notandi getur ekki tekið upp í umbeðnu fyrirtæki heppnast `Prepare` samt og skilar `warnings` sem segir hvað vantar: heimildasamstæðuna `BIFROST CSPRec ori`, leyfi, eða að ekki var hægt að athuga heimildirnar. Umbeðinn notandi með `BIFROST CSPRec ori` opnar tengilinn í réttu fyrirtæki, velur **Hefja upptöku**, framkvæmir verkefnið í sömu setu, leitar að **CSP heimildaupptaka** til að komast aftur á síðuna og velur **Stöðva upptöku**. Ef tengillinn er opnaður aftur hefst ný seta og þar er ekki hægt að stöðva upptökuna, aðeins hafna henni. Notandinn sem upptakan er fyrir eða CSP-notandi getur valið **Hafna** úr hvaða setu og fyrirtæki sem er. Aðeins hlutir og heimildir eru skráð; engin heimildasamstæða er stofnuð. Ef vistun mistekst skal velja **Stöðva upptöku** aftur í sömu setu. `Get` birtir gögnin og `Analyse` ber þau saman við virkar heimildir, finnur þröngar staðlaðar samstæður og leggur annars til lágmarksheimildasamstæðu. Beinum og óbeinum heimildum er haldið aðgreindum.

Veldu **Undirbúa tillögu** eftir yfirferð. Stjórnandi staðfestir síðan breytinguna sérstaklega á CSP staðfestingarsíðunni. Upptaka eða skilaboð beita aldrei úthlutun. Heimildasamstæðan í tillögunni er aðeins stofnuð þegar stjórnandi beitir tillögunni. Taktu verkefnið upp aftur til að sannreyna niðurstöðuna. Ónotaðar samstæður eru aðeins tillögur til skoðunar; engar heimildir eru fjarlægðar sjálfvirkt og SUPER/SECURITY eru aldrei lögð til. Greining hafnar ófullnægjandi lýsigögnum og verkefnum yfir skjalfestum mörkum; taka þarf upp minna verkefni.

## Stage an update of users from Microsoft 365

```json
{"type":"CSP.Users.SyncFromM365","version":"1.0","data":{}}
```

Returns `requestId`, `requestStatus`, `confirmUrl` and `expiresAt`. Requires the Support/CSP gate and Business Central online. No users, permissions, plans or licences change during staging. Read the contract with `Help.Implementation.Get`, subject `CSP.Users.SyncFromM365` (canonical English chapters at every LCID).

Open **CSP Change Requests** or the returned review link within 24 hours and choose **Apply**. Microsoft's **Update users from Microsoft 365** wizard displays its own changes and checks the applying user's permissions. There is no agent Apply and no duplicated preview list. Cancel remains available to the requester.

The request and audit retain total/enabled user counts before and after, plus the last applying user and time. `-1` means a count was unavailable. Applied requires a successful wizard return and readable counts that differ. Unchanged counts (including names-only or plan-only updates), errors and unreadable counts leave Pending; retry or cancel after checking users. Changes already made in Microsoft's wizard are not rolled back. Each attempt overwrites its four-count snapshot and adds a new audit observation, including unavailable counts.

For local UI verification, test-app page **X M365 sync UI fixtures** opens each real review page with a same-session mock. The mock stages before opening the page, scripts counts 10/8 to 12/10, never calls a provider and removes its own request/audit rows when closed. Live SaaS wizard checks require the owner-run UAT check permitted by issue #6; mock results do not claim a live sync.

## Change request writes

`CSP.ChangeRequest.Preview` and `CSP.ChangeRequest.Cancel` are Inbound write messages.
Use the write invocation path for both. Preview updates the stored request status and adds an audit row;
repeating it adds another audit row, so it is not idempotent. Cancel marks the caller's open request
Cancelled and adds an audit row. Neither message applies target data.
`CSP.ChangeRequest.Get`, `CSP.ChangeRequests.List` and `CSP.ChangeAudit.Get` remain Outbound reads.

## CSP.EffectivePermissions.Check: object types (#133)

```json
{"type":"CSP.EffectivePermissions.Check","version":"1.0","data":{"userName":"CSP-DEMO","objectType":"TableData","objectId":18,"permission":"read"}}
```

Replace `CSP-DEMO` with an existing demo user. `objectType: 0` checks the same object.
Accepted names are TableData (0), Table (1), Report (3), Codeunit (5), XMLport (6),
Page (8), Query (9) and System (10). MenuSuite (7) accepts the number only.
Names are case-insensitive and use the same parser and aliases as `CSP.PermissionSets.Find`
in both English and Icelandic calls. The response always returns the numeric `objectType`.
An unknown name or unsupported number returns `InvalidParameterFormat`, `parameter: objectType`,
and translated `expected` guidance listing the accepted numbers and canonical names.
The help keeps its integer parameter declaration and numeric allowed list, and shows both forms.

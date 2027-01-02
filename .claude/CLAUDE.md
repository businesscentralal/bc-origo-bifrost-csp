# Extension: Bifrost CSP

## Customer
Origo / AppSource

## Prefix
(none - objects use raw names with the mandatory `ori` suffix inside the `Origo.Bifrost.CSP` namespace)

## Namespace
Origo.Bifrost.CSP (tests: Origo.Bifrost.CSP.Test)

## Object ID Range
App:   73741100-73741199 (100 IDs from Origo's public range 73741100-73741299; 73741100-73741149 assigned 01.12.2026, extended upward 04.12.2026. CSP grows up from the bottom of the block; ODBC holds the top, 73741260-73741299)
Tests: 98400-98499

| Type | ID | Name |
| --- | --- | --- |
| Codeunit / message value | 73741101 | CSP Users List Impl ori / CSP.Users.List |
| Codeunit / message value | 73741102 | CSP Users Get Impl ori / CSP.Users.Get |
| Codeunit / message value | 73741103 | CSP Dormant Users Impl ori / CSP.DormantUsers.Get |
| Codeunit | 73741104 | CSP User Reader ori |
| Codeunit | 73741105 | CSP User Contract ori |
| Test codeunit | 98416 | CSP User Reads Tst ori |
| Test permission set | 98416 | CSP User Exec ori (execute only; no table data) |
| Test permission set | 98417 | CSP User Read ori (User read only) |
| Codeunit | 73741100 | CSP Registration ori |
| Codeunit | 73741153 | CSP Permission Find Impl ori (CSP.PermissionSets.Find, message value 73741106; issue #37; AC3 reuses CSP Eff Perm Check ori.Diagnose) |
| Codeunit | 73741150 | CSP Permission Find Input ori |
| Codeunit | 73741151 | CSP Permission Find Reader ori |
| Codeunit | 73741152 | CSP Permission Find Help ori |
| Table | 73741101 | CSP Permission Candidate ori (temporary) |
| Test codeunit | 98413 | CSP Permission Find Tst ori |
| Test permission sets | 98441–98444 | XPF Narrow/Include/Indirect/Wildcard ori (installed MCP fixtures) |
| Permission set | 73741101 | BIFROST CSP ori |
| Permission set | 73741102 | BIFROST CSPFull ori |
| Permission set | 73741103 | BIFROST CSPRead ori |
| Enum extension | 73741106 | CSP Message Type ori |
| Codeunit | 73741107 | CSP Gate ori |
| Enum | 73741107 | CSP Change Type ori |
| Enum | 73741108 | CSP Request Status ori |
| Table | 73741109 | CSP Change Request ori |
| Table | 73741110 | CSP Change Audit ori |
| Table | 73741111 | CSP Change Line ori (temporary) |
| Codeunit | 73741112 | CSP Change Request Mgt ori |
| Enum | 73741111 | CSP Result Kind ori (#189) |
| Codeunit | 73741133 | CSP Result Text ori (#189; every text the app stores in Result Text is rendered here in the reader's language) |
| Test codeunit | 98426 | CSP Result Text Tst ori (#189) |
| Codeunit | 73741113 | CSP AccessControl Applier ori |
| Page | 73741114 | CSP Change Confirm ori |
| Page | 73741115 | CSP Change Lines ori |
| Enum | 73741116 | CSP Audit Event ori |
| Codeunit | 73741117 | CSP Change Confirm Runner ori |
| Codeunit | 73741122 | CSP Bundle Step Tracker ori |
| Codeunit | 73741123 | CSP Bundle Applier ori |
| Page | 73741120 | CSP Change Requests ori |
| Codeunit | 73741121 | CSP AccessCtrl Prepare ori (CSP.AccessControl.Prepare; enum value 73741121) |
| Codeunit | 73741138 | CSP Missing Indexes Get ori (CSP.MissingIndexes.Get, enum value 73741138) |
| Codeunit | 73741149 | CSP Gate Session ori (internal; unset means the signed-in user) |
| Codeunit | 73741118 | CSP Request Get Impl ori (`UserDisplayName` is the only lookup of a display name; #135, #190) |
| Codeunit / message value | 73741174 | CSP Requests List Impl ori / CSP.ChangeRequests.List (#53) |
| Codeunit / message value | 73741175 | CSP Request Preview Impl ori / CSP.ChangeRequest.Preview (#53) |
| Codeunit / message value | 73741176 | CSP Request Cancel Impl ori / CSP.ChangeRequest.Cancel (#53) |
| Codeunit / message value | 73741177 | CSP Audit Get Impl ori / CSP.ChangeAudit.Get (#53) |
| Codeunit | 73741178 | CSP Staging Write Guard ori (#53) |
| Codeunit | 73741179 | CSP App Status ori (#66; answers Foundation OnGetAppStatus for this app only: ready, no setup) |
| Test codeunit | 98470 | CSP App Status Tst ori (#66) |
| PermissionSetExtension | 73741174 | CSP Stg Read ori (extends BIFROST Read ori, #53) |
| PermissionSetExtension | 73741175 | CSP Stg Full ori (extends BIFROST Full ori, #53) |
| Codeunit | 73741119 | CSP Sessions Get Impl ori |
| Codeunit / message value | 73741139 | CSP Database Locks Impl ori / CSP.DatabaseLocks.Get |
| Test codeunit | 98439 | CSP Database Locks Tst ori |
| Interface | - | CSP Change Applier ori |
| Codeunit | 73741144 | CSP Environment Impl ori |
| Codeunit | 73741131 | CSP Apps Impl ori |
| Codeunit | 73741132 | CSP Companies Impl ori |
| Codeunit | 73741145 | CSP Features Impl ori |
| Codeunit | 73741146 | CSP Retention Impl ori |
| Codeunit | 73741147 | CSP Table Sizes Impl ori |
| Codeunit | 73741120 | CSP License Impl ori (CSP.License.Get, enum value 73741120) |
| Codeunit | 73741148 | CSP Environment Reader ori |
| Codeunit | 73741140 | CSP Environment Contract ori |
| Test codeunit | 98423 | CSP Environment Tst ori |
| Codeunit | 73741135 | CSP User Helper ori |
| Codeunit | 73741136 | CSP User State Applier ori |
| Codeunit | 73741137 | CSP User Settings Applier ori |
| Codeunit | 73741143 | CSP User Copy Applier ori |
| Table | 73741140 | CSP Change Step ori |
| Codeunit | 73741141 | CSP User Bulk Applier ori |
| Codeunit | 73741142 | CSP Msg Users Prepare ori |
| Test codeunit | 98431 | CSP User Mgmt Tst ori |
| Test codeunit | 98400 | CSP Scaffold Tst ori |
| Test permission set | 98401 | CSP Setup Test ori |
| Test codeunit | 98402 | CSP Gate Tst ori |
| Test enum extension | 98402 | CSP Test Change Type Tst ori |
| Test enum extension | 98403 | CSP Test Message Type ori |
| Test codeunit | 98403 | CSP Test State Tst ori |
| Test codeunit | 98404 | CSP Test Probe Impl ori |
| Test codeunit | 98405 | CSP Change Request Tst ori |
| Test codeunit | 98406 | CSP AccessControl Tst ori |
| Test codeunit | 98407 | CSP Test Applier Tst ori |
| Test codeunit | 98421 | CSP AccessCtrl Prepare Tst ori |
| Test codeunit | 98422 | CSP AccessCtrl NoSuper Tst ori (non-CSP scenarios, SUPER removed and restored) |
| Test codeunit | 98438 | CSP Missing Indexes Tst ori |
| Test codeunit | 98408 | CSP Test Gate User ori |
| Test codeunit | 98409 | CSP Request Get Tst ori |
| Test codeunit / test message value | 98410 | CSP Test Request Get Probe ori / Test.CSP.ChangeRequest.Get |
| Test codeunit | 98465 | CSP Write Direction Tst ori (#63) |
| Test codeunit | 98414 | CSP Staging Msg Tst ori (#53) |
| Test permission set | 98414 | CSP Stg Msg Test ori (#53) |
| Test codeunit / test message values | 98415 | CSP Test Staging Probe ori / Test.CSP.ChangeRequests.List (98414), .ChangeRequest.Preview (98415), .ChangeRequest.Cancel (98419), .ChangeAudit.Get (98420) |
| Test codeunit | 98411 | CSP Sessions Get Tst ori |
| Codeunit | 73741130 | CSP User Permissions Get ori |
| Test codeunit | 98430 | CSP User Permissions Tst ori |
| Codeunit / message value | 73741129 (codeunit), 73741126 (message value) | CSP Eff Perm Check ori / CSP.EffectivePermissions.Check (#19) |
| Test codeunit | 98443 | CSP Eff Perm Check Tst ori |
| Codeunit | 73741170 | CSP Perm Read Helper ori (#52) |
| Codeunit / message value | 73741171 (codeunit and message value) | CSP Perm Sets List ori / CSP.PermissionSets.List (#52) |
| Codeunit / message value | 73741172 (codeunit and message value) | CSP Perm Assign List ori / CSP.PermissionSetAssignments.List (#52) |
| Codeunit / message value | 73741173 (codeunit and message value) | CSP Perm Diff Get ori / CSP.PermissionDiff.Get (#52) |
| Test codeunit | 98463 | CSP Perm Reads Tst ori |
| Codeunit | 73741154 | CSP Super Users Get ori (CSP.SuperUsers.Get #19, enum value 73741125) |
| Test codeunit | 98445 | CSP Super Users Tst ori |
| Test codeunit | 98444 | CSP Super Group Mock ori (manual directory mock) |
| Test codeunit | 98425 | CSP Login Mock ori (manual login-date mock, #72) |
| Test table | 98408 | CSP Test Target Tst ori |
| Test codeunit | 98412 | CSP Staging Tst ori |
| Test permission set | 98410 | CSP Read Test ori |
| Codeunit / message value | 73741124 | CSP Maintenance Prepare ori / CSP.Maintenance.Prepare |
| Codeunit | 73741125 | CSP Retention Applier ori (change type RetentionPolicy, value 20) |
| Codeunit | 73741126 | CSP Feature Applier ori (change type FeatureToggle, value 21) |
| Codeunit | 73741127 | CSP Maintenance Helper ori (internal) |
| Codeunit | 73741128 | CSP Retention Count Task ori (page background task, internal, CSP#162) |
| Page | 73741101 | CSP Typed Confirm ori |
| Test codeunit | 98440 | CSP Maintenance Tst ori |
| Test codeunit | 98441 | CSP Maintenance Msg Tst ori |
| Table | 73741100 | CSP Elevated Access ori (time-bound elevated access ledger, CSP#21) |
| Page | 73741100 | CSP Elevated Access ori |
| Page extension | 73741100 | Bifrost CSP ori (extends Bifrost ori: the CSP group with the three CSP lists, CSP#195) |
| Test codeunit | 98427 | CSP Bifrost Page Tst ori (CSP#195) |
| Enum | 73741109 | CSP Elevation Status ori (Active, Expired, Revoked, Extended) |
| Codeunit | 73741114 | CSP Elevation Mgt ori (injected clock, validation, grant/extend/revoke records, auto-revoke) |
| Codeunit / message value | 73741115 (codeunit), 73741149 (message value) | CSP Msg ElevAccess List ori / CSP.ElevatedAccess.List |
| Codeunit | 73741116 | CSP Elevation Expiry ori (job queue entry point of the auto-revoke) |
| Test codeunit | 98424 | CSP Elevation Tst ori |
| Codeunit / message value | 73741156 | CSP Msg PermSets Prepare ori / CSP.PermissionSets.Prepare (#20) |
| Codeunit | 73741157 | CSP PermSet Applier ori (change type TenantPermissionSet, value 40) |
| Test codeunit | 98450 | CSP PermSet Prepare Tst ori |
| Table / page | 73741156 | CSP Role Template ori / CSP Role Templates ori (#20 AC3) |
| Table / page | 73741157 | CSP Role Template Line ori / CSP Role Template Lines ori (ListPart) |
| Codeunit | 73741158 | CSP Role Template Mgt ori (template + users to UserBulk steps) |

| Codeunit / message value | 73741165 | CSP M365 Sync Prepare ori / CSP.Users.SyncFromM365 (#6) |
| Codeunit | 73741166 | CSP M365 Sync Applier ori |
| Codeunit | 73741167 | CSP M365 Sync Impl ori (public Microsoft wizard adapter) |
| Codeunit | 73741168 | CSP M365 Sync Session ori (internal session seam) |
| Interface | no numeric ID | CSP M365 Sync Seam ori |
| Enum value | 73741107 / 15 | UserSyncM365 |
| Table fields | 73741109 / 20–25 | Four counts (-1 unavailable), Last Apply By/At |
| Test codeunit | 98446 | CSP M365 Sync Tst ori |
| Test mock codeunit | 98447 | CSP M365 Sync Mock ori |
| Test UI runner codeunit | 98448 | CSP M365 UI Runner ori (Codeunit.Run error boundary) |
| Test page | 98448 | CSP M365 Sync UI ori (same-session safe UI launcher) |
| Codeunit / message value | 73741190 | CSP Usage Limit Get ori / CSP.UsageLimit.Get (#50) |
| Codeunit / message value | 73741191 | CSP Usage Limit Prepare ori / CSP.UsageLimit.Prepare (#50) |
| Codeunit | 73741192 | CSP Usage Limit Applier ori (change type UsageLimit, value 22, #50) |
| Test codeunit | 98471 | CSP Usage Limit Tst ori (#50) |
| Test codeunit | 98475 | CSP Guard Rights Tst ori (#180) |
| Test codeunit | 98476 | CSP No Right Probe ori (#180, control without inherent execute) |
| Test codeunit | 98480 | CSP Help Shape Tst ori (served help compared with real answers, #203) |
| Test permission sets | 98475–98476 | CSP Guard Excl / Guard Caller ori (#180) |
| Test codeunit | 98481 | CSP Help Compare ori (#206; compares the response help of a type with its answers: path, JSON type, description) |
| Test permission set | 98481 | CSP Help No AC ori (#206; caller without read of Access Control) |

Every new object is added to this table in the same PR. The ranges are registered in the object-range workbook
(`origo_cloudevents_object_ranges.xlsx`, sheets Solution Allocations and Test App Ranges).

## Permission recording objects (#38)

| Type | ID | Name |
| --- | --- | --- |
| Codeunit / message value | 73741180–73741182 | CSP Recording Prepare / Get / Analyse ori |
| Codeunit | 73741183–73741189 | CSP Recording Mgt / Analysis / Contract ori; CSP Recorder Session / Events ori; CSP Recording API / Proposal ori |
| Codeunit | 73741193 | CSP Recording Access ori (rights of the requested user, owner check, #187) |
| Table | 73741180–73741181 | CSP Recording ori; CSP Recording Entry ori (cross-company, object-only evidence) |
| Enum | 73741180 | CSP Recording Status ori |
| Page | 73741180–73741181 | CSP Recording ori; CSP Recording Entries ori |
| Permission set | 73741180 | BIFROST CSPRec ori (own recording only, no CSP gate) |
| Test codeunit | 98464 | CSP Recording Tst ori |
| Test codeunit / test permission set | 98478 | CSP Recording Access Tst ori / XREC Page Only ori (#187) |
| Test table | 98464–98466 | XREC Standard / Fallback / Second Tst ori |
| Test page | 98465 | XREC Fallback Tst ori (task page for the second-user recording test, #185) |
| Test codeunit | 98477 | XREC Save Failure ori (manual subscriber, failed save of a recording, #185) |
| Test permission set | 98464–98468 | XREC Narrow / Broad / Indirect / SecAlias / Insert ori |

## Product scope (Gunnar, 01.12.2026)
- A separate AppSource app focused on support and CSP (Microsoft Cloud Solution Provider) work.
- **The approval part lives in this app, not in Bifröst Foundation.** Approvals are not added to general data or to
  posting/statements.
- The stories are written by the Bifröst architect; do not design beyond an open story.

## Setup Notifications
Setup notifications live **only** on Bifröst Foundation's `Setup ori` page. This app never raises a `Notification` of its own.
It registers with Foundation through `App Registry ori.OnRegisterApps` (`app/src/Common/CSPRegistration.Codeunit.al`).
If the app gets a setup page, pass its id to `AddApp` and add a Related link on the Bifröst page, as Bifrost Warehouse does.

## Target BC Version
28.0 (application 28.0.0.0, platform 28.0.0.0, runtime 17.0)

## Supported Locales
- en-US
- is-IS

## Source Control
Platform: GitHub
Organization: businesscentralal
Repository: bc-origo-bifrost-csp
Default branch: main

## Dependencies
- Bifrost Foundation (`7505e808-6e52-4b96-a328-82573391297a`, 28.0.26.0)

App ID `8f42bceb-ae75-4611-b786-3775d870a86c`, test app ID `70caae4d-a6b2-4d94-9145-1440168ae2c0`.

## Build
- AL-Go for GitHub with COSMO Alpaca, type AppSource App, artifact BC 28.5 w1. CodeCop, UICop and AppSourceCop run on
  app and test app with `failOn: warning`.
- CI probes the Foundation `main` build `1.0.23.1024`; the AppSource build gate (`tools/AppSourceBuildGate.md`) approves exactly
  Foundation 28.0.26.1024 (core commit `3b0cf3e`). Moving the Foundation input means updating the pins in
  `tools/appsource_gate.py`, `tools/stage_foundation_inputs.py` and `tools/check_build_inputs.py` together.
- `deliverToAppSource.productId` is empty until the AppSource offer exists.

## Deviations from Origo Standards
- No setup table or install codeunit in the scaffold: Bifröst feature apps keep setup in Foundation.
- No `.objidconfig`: object IDs are tracked in the table above, as in the other Bifröst apps.

## Naming Rules
- Every object carries the `ori` suffix (AppSource mandatory affix), max 30 characters; permission set names max 20.
- Message type names have three parts: `Domain.Entity.Action` (`tools/Test-MessageTypeNames.ps1`).
- Icelandic captions use "Bifröst".

## Development Standards
This project follows the **Origo BC Development Standards** (https://github.com/OrigoSoftwareSolutions/bc-dev-standards).
Before writing any AL code, load `origo-bc-al-coding-standards`, `origo-bc-test-writer`, `origo-bc-documentation-writer`.
- Namespace at the top of every file; XML documentation on every object and non-local procedure
- Bilingual captions (en-US + is-IS) via `Comment = 'is-IS=...'`; regenerate `app/Translations/Bifrost CSP.is-IS.xlf` with `tools/Update-IcelandicXlf.ps1`; no en-US XLF
- Implementation = code + tests + documentation (contract chapters of `Msg Contract ori`)
- A codeunit with an automatic subscriber on Foundation's `Message Argument ori` needs `InherentPermissions = X` and `InherentEntitlements = X`: the events run in the caller's session (#180, checked by test codeunit 98475)

## Message Type Conventions
- One enum extension of Foundation's `Message Type ori` (`CSP Message Type ori`); keys are the published API contract and are never renamed.
- Each type has an Impl codeunit implementing `Msg Interface ori`, `Msg Discovery ori` and `Msg Contract ori`.
- Help text is public: no customer names, tenant ids, internal hosts or credentials.

## Test App Rules
- Unit tests never need credentials.
- Every message type is tested in languages 1033 and 1039.

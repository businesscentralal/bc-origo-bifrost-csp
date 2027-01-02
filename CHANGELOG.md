# Changelog

All notable changes to Bifrost CSP are documented here.

## [Unreleased]

### Fixed — CSP#212: a wrong elevation value or bulk step is refused with a text that names it

- `CSP.PermissionSets.Prepare` (Compare, ApplyTemplate) and `CSP.Users.Prepare` (UserCopy, UserBulk): when SUPER or SECURITY would be added and `approveAutoRevoke` or `reminderMinutes` cannot be read, the refusal names the member and what it takes, in English and Icelandic. It was an English platform text.
- `CSP.Users.Prepare` UserBulk: a step without a `payload` object, and a step that is not an object, are refused with a text that says what the step must contain.
- The code (`InvalidParameter`), `nextStep`, the order of the checks and the accepted values are unchanged. The help of both types lists these refusals.
- Changed: codeunits 73741114, 73741141, 73741142 and 73741156; tests in 98424, 98431 and 98450. New object IDs: none.

### Fixed — CSP#206: the help of ten types describes every field they answer

- The response chapter of `CSP.Users.List`, `CSP.Users.Get`, `CSP.DormantUsers.Get`, `CSP.PermissionSets.Find`, `CSP.PermissionDiff.Get`, `CSP.Environment.Get`, `CSP.Apps.List`, `CSP.RetentionPolicies.List`, `CSP.TableSizes.Get` and `CSP.License.Get` names each answered field at its path (`children`), with its JSON type, what it holds and when it is absent. The texts are English in both languages.
- Removed from the help, because the type never returns them: `settings`, `currentSessionsCount`, `approvalSetup`, `loginHistoryKnown`, `licenseCostHint` and `days` in `CSP.Users.List`; `days` and `nextCursor` in `CSP.Users.Get`.
- The help says that `items` in `CSP.TableSizes.Get` and `logs` in `CSP.RetentionPolicies.List` are currently always empty. No answer changes.
- `CSP.Companies.List` and `CSP.Features.List` share the new texts for the paging fields, `partial` and `notAvailable`.
- Changed: codeunits 73741105, 73741140, 73741152 and 73741173 (help only). New test objects: codeunit 98481 `CSP Help Compare ori`, permission set 98481 `CSP Help No AC ori`; tests in 98413, 98416, 98423 and 98463.

### Fixed — CSP#203: the help of five types lists the response fields where they are

- The response help of `CSP.Maintenance.Prepare`, `CSP.PermissionSets.Prepare`, `CSP.UsageLimit.Get` and `CSP.UsageLimit.Prepare` said that the answer is under `data` (`payloadPath`). The fields are at the top level, and the help no longer says otherwise.
- The example answers of `CSP.PermissionSets.Prepare`, `CSP.UsageLimit.Get`, `CSP.UsageLimit.Prepare` and `CSP.SuperUsers.Get` show the fields at the top level. The examples of `CSP.UsageLimit.Prepare`, `CSP.SuperUsers.Get` and the feature example of `CSP.Maintenance.Prepare` now show every field of the answer, for example `requestId`.
- The answers and refusals are unchanged. `CSP.AccessControl.Prepare` and `CSP.ElevatedAccess.List` do answer under `data`, and their help still says so.
- Changed codeunits 73741124, 73741154, 73741156, 73741190 and 73741191. New test codeunit: 98480 `CSP Help Shape Tst ori`.

### Fixed — CSP#204: the help of seven types lists every refusal, and `objects` says which numbers it takes

- The errors chapter of `CSP.AccessControl.Prepare`, `CSP.Maintenance.Prepare`, `CSP.PermissionSets.Prepare`, `CSP.Users.Prepare` and `CSP.Users.SyncFromM365` lists `UnknownParameter`.
- The errors chapter of `CSP.PermissionSets.Find` lists `RecordNotFound` (the user or the company does not exist) and the Microsoft admin permission error (the caller cannot manage users and asks about another user).
- The help of `objects` in `CSP.PermissionDiff.Get` lists the object type numbers, says that names are not accepted and that each entry needs `objectType` and `objectId`. A new example sends `objects`.
- Help only: no answer changes.
- Changed: codeunits 73741121, 73741124, 73741142, 73741152, 73741156, 73741165 and 73741173; tests in 98413, 98431, 98450, 98463 and 98472. New object IDs: none.

### Fixed — CSP#202: CSP.Users.Get answers RecordNotFound when isSuper, company or plan does not match

- `CSP.Users.Get` answered `Success` with an empty list when the user existed but `isSuper`, `company` or `plan` did not match. It now answers `RecordNotFound`, as the help says and as `state` and `licenseType` did already.
- When the User table or a sent filter cannot be read, the answer is still `Success` with an empty list, `partial: true` and the source in `notAvailable`. If another sent filter was read and does not match, the answer is `RecordNotFound`, whatever the order.
- The text and `nextStep` of the refusal are new in English and Icelandic, and the same whether no user has the selector or only a filter does not match. The help tells the caller to check the filters too.
- `CSP.Users.List` and `CSP.DormantUsers.Get` answer as before.
- Changed: codeunits 73741104 and 73741105; tests in 98416. New test objects: codeunit 98479 `CSP Plan Mock ori`, permission set 98479 `CSP No AC Read ori`. No new app object.
### Fixed — CSP#205: a refused time-bound access says what to correct, and the help describes the values that are accepted

- `CSP.AccessControl.Prepare`: when `validUntil`, `reason`, `approveAutoRevoke` or `reminderMinutes` is refused with `PreconditionFailed`, `nextStep` now says what to correct in that parameter, for Add and Extend, in English and Icelandic. A refusal about the assignment itself (parameter `action`) keeps its text. Code, error text and parameter are unchanged.
- The help now says what the calls have always done: a JSON number with decimals in `limit` and `expiringWithinMinutes` (`CSP.ElevatedAccess.List`) and `reminderMinutes` is rounded to a whole number; a number or boolean in `reason` and `ticketReference` is stored as its text; `reason`, `ticketReference`, `reminderMinutes` and `approveAutoRevoke` are read only when the request is time-bound.
- No call that was accepted is refused, and no refused call is accepted.
- Changed: codeunits 73741115 and 73741121; tests in 98421 and 98424. New object IDs: none.

### Fixed — CSP#200: an empty or null requestId is refused as missing

- `CSP.ChangeRequest.Get`, `CSP.ChangeRequest.Preview`, `CSP.ChangeRequest.Cancel` and `CSP.ChangeAudit.Get` answered a platform error (`BusinessCentralError`) when `requestId` was empty or null. They now answer `MissingParameter` for `requestId`, as when it is left out, in English and Icelandic. Nothing is written.
- For a `requestId` that is not a GUID, `nextStep` now says to send the id that was returned when the change was prepared, as the help does. The code is still `InvalidParameterFormat`.
- The help of the four types says that `requestId` is missing, empty or null. Valid ids, with or without braces, work as before.
- Changed: codeunits 73741118, 73741175, 73741176 and 73741177; tests in 98414. New object IDs: none.

### Added — CSP#187: Prepare warns when the requested user cannot record, and the page names the missing permission set

- `CSP.PermissionRecording.Prepare` still succeeds, and adds `warnings` (`code`, `message`, `parameter`, `nextStep`) when the requested user cannot record in the requested company. The array is absent when there is nothing to warn about. No new parameter.
- `RecordingPermissionMissing`: one or more of the rights in `BIFROST CSPRec ori` are missing. `nextStep` gives the values for `CSP.AccessControl.Prepare`. `RecordingLicenceLimited`: the permission sets give the rights, but the licence limits them. `RecordingPermissionNotChecked`: the caller may not view the rights of the user, or they could not be read; no missing right is claimed.
- The check reads effective rights in the requested company, so `SUPER`, a security group or another permission set with the same rights gives no warning.
- On CSP Permission Recording, the requested user without the rights gets an error that names `BIFROST CSPRec ori` and the company, when the page opens or when **Start recording** is chosen. For another user's recording, and for one that does not exist, the error is unchanged and gives no details.
- Notes, preconditions, workflow and response fields in the help say what the user needs.
- New objects: codeunit 73741193 `CSP Recording Access ori` (internal), test codeunit 98478 `CSP Recording Access Tst ori`, test permission set 98478 `XREC Page Only ori`. Changed: page 73741180, codeunits 73741185 and 73741188, permission sets `BIFROST CSP ori` and `BIFROST CSPRead ori` (execute on the new codeunit).

### Fixed — CSP#184: CSP.Sessions.Get accepts the session ID of web service calls, and the help explains them

- Business Central gives web service sessions a negative session ID. `CSP.Sessions.Get` listed that ID but refused it as `sessionId`. Now every whole number except zero is accepted. The text, `expected` and `nextStep` of the refusal of zero are new in English and Icelandic.
- The help says that Business Central does not list the session of a web service call on its own: the calls of a user share one row with client type Web Service, and `companyName` is null on that row.
- Tests: the refusal of `CSP.ChangeRequest.Preview` for an expired request and for a request stored as Expired is checked with text and `nextStep` in 1033 and 1039 (98414); negative and zero `sessionId` and the help notes (98411).
- Changed: codeunit 73741119. New object IDs: none.

### Changed — CSP#186: a running permission recording is found again in search, and a stuck one can be discarded

- **CSP Permission Recording** is in search (`UsageCategory = Tasks`). Search keeps the session, so the user can come back and stop. From search, the page opens on the recording of this session, then the user's own running recording (current company first), then the user's own newest one. A CSP user without own recordings sees the newest of all. A link still opens its own recording.
- A message after **Start recording** and the guidance on the page say how to come back.
- **Discard** also works in the state `recording`, from any session and company, for the recorded user and for a CSP user (`BIFROST CSP ori`, `BIFROST CSPFull ori` or `SUPER` for all companies). Everyone else is refused. The page asks first, names the user and the task, and the default answer is No.
- In the session that records, Discard stops the recorder and drops what was captured. A new recording can then start in the same session. When a recording is discarded in another session, the next Stop, Start or opening of the page in the recording session does the same, and Stop saves nothing.
- A recording that was started in another session, also one left by 28.0.1, says so and offers only **Discard**. Otherwise, only the actions that fit the state are shown.
- New field **User** on the page. `BIFROST CSPRec ori` gets indirect read on `User` for the name.
- Changed: page 73741180, codeunits 73741183 and 73741186, permission set 73741180; tests in 98464. New object IDs: none.

### Changed — CSP#195: only CSP Change Requests is in search; the CSP lists open from the Bifröst page

- CSP Elevated Access and CSP Role Templates are no longer found in search (`UsageCategory = None`). CSP Change Requests stays in search.
- The Bifröst page has a new group **CSP**, under **Apps** and in the menu bar, with CSP Change Requests, CSP Elevated Access and CSP Role Templates.
- An action is shown only to a user who has the right to the page and can read its list. `BIFROST CSPRead ori`, `BIFROST CSP ori` and `BIFROST CSPFull ori` give both. No permission set changes.
- Existing links to the pages are unchanged.
- New objects: page extension 73741100 `Bifrost CSP ori`, test codeunit 98427 `CSP Bifrost Page Tst ori`. Changed pages 73741100 and 73741156.

### Fixed — CSP#190: a delegated administrator without a readable name is shown as Delegated administrator

- `requestedByDisplayName` and `confirmedByDisplayName` in `CSP.ChangeRequest.Get` and `CSP.ChangeRequests.List`, `userDisplayName` in `CSP.ChangeAudit.Get`, and the display names on CSP Change Requests and CSP Change Confirmation showed the generated identifier that Business Central stores as the full name of a delegated administrator. They now show `Delegated administrator` (is-IS `Úthlutaður stjórnandi`) in the reader's language.
- For a delegated administrator, a full name is not readable when it is empty, a GUID, equal to the user name, or `User_` and a hexadecimal id. A readable full name is shown as before. The licence plan of the user decides who is a delegated administrator, not the shape of the name; all four delegated partner plans count.
- Any other user with an empty full name, a GUID or `User_` and a hexadecimal id has an empty display name. Every other full name is shown as before.
- Stored identifiers, cancel and the second-person check are unchanged. Nothing new is stored and no `User` permission is added.
- Changed codeunit 73741118; tests in 98409. New object IDs: none.
### Fixed — CSP#189: the result of a change request follows the reader's language

- `resultText` in `CSP.ChangeRequest.Get` and `CSP.ChangeRequests.List`, and **Result** on the pages CSP Change Requests and CSP Change Confirmation, showed the language of the person who carried out the request. The app's own texts are now in the reader's language: applied, rejected, cancelled, expired, state changed, dry-run passed, the summary of a user bulk change and the results of the Microsoft 365 wizard. The expiry time is shown in the reader's format.
- A text from Business Central or a provider is still shown as it was received. Inside a Microsoft 365 text, only the sentence of the app is translated.
- Requests from 28.0.0 and 28.0.1 with one of these texts also follow the reader. Any other text is shown as it was stored. Reading changes nothing, and there is no upgrade code.
- `Result Text` is still stored in the language of the person who acted. The field name, type and place in the answers, the fingerprint and the audit rows are unchanged.
- New objects: enum 73741111 `CSP Result Kind ori` (internal), codeunit 73741133 `CSP Result Text ori` (internal), table 73741109 fields 16 `Result Kind` and 17 `Result Args` (Blob, UTF-8 JSON array of strings). New test object: codeunit 98426 `CSP Result Text Tst ori`. No docs impact: the documentation does not say which language the result is in.
### Fixed — CSP#185: a user with few permissions could not stop a permission recording

- **Stop recording** failed with a missing insert right on table 2000000004 Permission Set, and the recording stayed in the state `recording`. Stop now saves the recorded objects and rights and the state, and creates no draft permission set. The permission set is created only when an administrator applies the proposal.
- If the save fails, the captured entries stay in the session and the user can choose **Stop recording** again. A recording of more than 2000 objects is still refused; the session is then free for a new recording.
- `draftRoleId` is now the preferred ID for the permission set in the proposal. `CSP.PermissionRecording.Analyse` uses it when no permission set, assignment or other recording uses the ID, otherwise the next free ID. An ID that only an old assignment uses is no longer suggested. `retainsRecordingDraft` stays in the answer and is always `false`.
- The list **Recorded Permissions** on the recording page showed "You cannot view this recording." to the recorded user. It now shows the entries of the user's own recordings. Entries of other users stay hidden without a CSP role.
- `BIFROST CSPRec ori` no longer has insert on `Tenant Permission Set` and `Tenant Permission`. Draft permission sets left by 28.0.1 are not changed.
- The field **Recording Draft** is renamed **Proposed Permission Set ID**. The help notes are in English in every language.
- Changed: tables 73741180 and 73741181 (new FlowField `Recording User Security ID`, which filters the recorded entries), pages 73741180 and 73741181, permission set 73741180, codeunits 73741183, 73741184, 73741185 and 73741186; tests in 98464. New test objects: page 98465 `XREC Fallback Tst ori` and codeunit 98477 `XREC Save Failure ori`.

### Fixed — CSP#188: CSP.PermissionDiff.Get no longer proposes SUPER and SECURITY

- With `proposalFor`, `proposal` contained SUPER and SECURITY requests that `CSP.AccessControl.Prepare` always refuses, because they need `reason` and `approveAutoRevoke` true. The two sets are now left out of `proposal`. They still show in `onlyInA` / `onlyInB`.
- When a set was left out, the answer has a new `warnings` array with one entry: `code` (`PrivilegedSetsNotProposed`), `message`, `parameter` (`proposalFor`) and `nextStep`. The message names the sets and says that the access is granted for a limited time. The field is absent when nothing was left out and when `proposalFor` is not sent.
- The help says the same. Changed codeunit 73741173; tests in 98463. New object IDs: none.

### Fixed — CSP#180: users without this app's permission sets can write unrelated tables

- `Data.Records.Set`, and every type that asks whether a table or field can be written, failed on all tables with "Sorry, the current permissions prevented the action" when the user had no execute right on codeunit 73741178 `CSP Staging Write Guard ori`. The codeunit now has inherent execute (`InherentPermissions = X`, `InherentEntitlements = X`), so it runs for every user.
- The change request, audit and change step tables stay closed to generic writes and inserts for every user. The right covers execute only, not data. No permission set changes.
- A test fails if a codeunit of this app with an automatic subscriber on `Message Argument ori` lacks the two properties.
- Changed codeunit 73741178. New test objects: codeunits 98475 `CSP Guard Rights Tst ori` and 98476 `CSP No Right Probe ori`; permission sets 98475 `CSP Guard Excl ori` and 98476 `CSP Guard Caller ori`. No docs impact: the message contract is unchanged.
### Fixed — CSP#164: the help of the CSP.PermissionRecording types lists the fields where they are

- The response help of `CSP.PermissionRecording.Prepare`, `.Get` and `.Analyse` said that the answer is under `data`. It now lists the fields of each type at the top level, with JSON types, nested fields and, for Get, whether the field needs `recordingId` in the request. The field descriptions are in English in every language.
- The Prepare example shows `recordingId` and no longer shows `nextStep`, which was never returned. The Get and Analyse examples send a JSON object, not a text.
- The answers and refusals are unchanged.
- Changed codeunit 73741185; tests in 98464. New object IDs: none. No docs impact: the message contract is unchanged.
### Fixed — CSP#171: the help of CSP.TableSizes.Get and CSP.License.Get says which parameters have no effect

- `top`, `offset`, `nameFilter` and `company` of `CSP.TableSizes.Get`, and `company` of `CSP.License.Get`, are still accepted and validated, as released in 28.0.1. The help now says for each that it has no effect on this type.
- The help example of `CSP.TableSizes.Get` sends no data. No answer or refusal changes.
- Changed codeunit 73741140; tests in 98423. New object IDs: none. No docs impact: the message contract is unchanged.


### Fixed — CSP#159: the help of CSP.ElevatedAccess.List says how limit is capped

- The help of `limit` now says that the default is 100, that a value below 1 is used as 1 and that a value above 500 is used as 500. Before, it said 1 to 500, as if other numbers were refused.
- No answer changes: numbers outside 1 to 500 still answer `Success`, as in 28.0.1, and a `limit` that is not a whole number is still refused with `InvalidParameterFormat`.
- Changed codeunit 73741115; tests in 98424. New object IDs: none. No docs impact: the message contract is unchanged.
### Tests — CSP#168: the CSP gate is proven on three more types

- `CSP.Maintenance.Prepare`, `CSP.PermissionSets.Prepare` and `CSP.DatabaseLocks.Get` are called through the Dispatcher by a user without a CSP permission set and without SUPER for all companies. Each is refused with `PermissionDenied` and the text of the CSP gate, in English and Icelandic. The Prepare types stage nothing and write no audit row; the lock read returns no lock data.
- Six tests in codeunit 98422. New object IDs: none. No product change and no docs impact.

### Fixed — CSP#163: the help of the user types lists the codes they answer

- The errors chapters of `CSP.Users.List`, `CSP.DormantUsers.Get` and `CSP.Users.Get` list `InvalidParameterFormat` and `MissingParameter` (`userSecurityId` sent empty or null); `CSP.Users.Get` also lists `RecordNotFound`.
- `CSP.Users.Prepare` lists `InvalidParameter` beside `PermissionDenied`, describes its response fields, and has search keywords, so that "disable user" finds it. Its help example no longer shows a `nextStep` that the answer does not carry.
- No change to what any request answers. Changed codeunits 73741105 and 73741142 and enum extension value `CSP.Users.Prepare`; tests in 98416. New object IDs: none. No docs impact: the message contract is unchanged.
### Fixed — CSP#165: a missing permission is reported as missing

- `CSP.PermissionSets.Find` answers `MissingParameter` instead of `InvalidParameter` when `objectType`, both `objectId` and `objectName`, or `permission` is not sent and there is no `errorText`. `parameter` names the first missing one, and `expected` and `nextStep` say what to send. A value that is sent but cannot be used is still `InvalidParameter`.
- The help says that `permission` is required without `errorText`, and its errors list `MissingParameter`.
- Changed codeunits 73741150 and 73741152; tests in 98413. New object IDs: none. No docs impact: the accepted requests and the successful answers are unchanged.

### Fixed — CSP#166: the help of nameFilter names the field that each environment read filters

- The parameter help of `CSP.Apps.List`, `CSP.Companies.List`, `CSP.Features.List`, `CSP.RetentionPolicies.List` and `CSP.License.Get` now names the filtered field, for example the feature ID and not the description. It also says what an omitted or empty value does, that text without wildcards must match the whole value, that upper and lower case can matter, and that a leading `@` ignores case.
- The help of `CSP.TableSizes.Get` says that `nameFilter` has no effect on that type. No answer changes: every filter returns the same rows as in 28.0.1.
- Changed codeunit 73741140; tests in 98423. New object IDs: none. No docs impact: the message contract is unchanged.

### Fixed — CSP#158: `CSP.Users.Get` without a selector says what to add

- `CSP.Users.Get` with neither `userName` nor `userSecurityId` answers `MissingParameter` with `parameter` `userName`. The error, `expected` and `nextStep` name both selectors, in English and Icelandic. Before, the answer was `InvalidParameter` with a general text.
- A selector that is sent empty or malformed, an unknown key and any other invalid value keep their answers. `CSP.Users.List` and `CSP.DormantUsers.Get` are unchanged.
- The errors chapter of `CSP.Users.Get` lists `MissingParameter`. Changed codeunits 73741104 and 73741105; tests in 98416. New object IDs: none. No docs impact: the parameters are unchanged.
### Fixed — CSP#167: recorded permissions show the object type by name

- The Object Type column on Recorded Permissions, also inside CSP Permission Recording, shows Table Data, Table, Report, Codeunit, Page and so on instead of a number, in English and Icelandic. A number without a name is still shown as the number. Existing recordings show the names without a new recording.
- The stored value and the answers of `CSP.PermissionRecording.Get` and `CSP.PermissionRecording.Analyse` still hold the number. The column can no longer be sorted or filtered from its header.
- Changed page 73741181; tests in 98464. New object IDs: none. No docs impact: the help text does not describe the number.

### Fixed — CSP#160: the help of CSP.Environment.Get says that its four parameters have no effect

- `top`, `offset`, `nameFilter` and `company` are still accepted and validated, as released in 28.0.1. The help now says for each that it has no effect on this type, and that `top`, `offset` and `hasMore` in the answer do not apply to a single object.
- The help example of this type sends no data. The other six environment reads are unchanged, and so is the answer of this one.
- Changed codeunit 73741140; tests in 98423. New object IDs: none. No docs impact: the message contract is unchanged.

### Fixed — CSP#161: a user quota for a user without Bifrost user setup is refused at once

- `CSP.UsageLimit.Prepare` refuses a `userSecurityId` that has no Bifrost user setup, with `InvalidParameter`, and stages nothing, also when the request names a company or initial-user quota. `nextStep` says to add the user in Bifrost User Setup. Before, the request was staged and failed when a person chose Apply.
- A user whose setup has quota 0 (unlimited) is accepted as before. The same check runs again on Apply, so setup removed after Prepare still ends the request as `Failed`, and nothing is written.
- The help names the requirement in the notes, parameters, errors and preconditions. The notes chapter of this type was always empty in `Help.Implementation.Get`; it is now returned.
- The check uses the new `HasUserSetup` in Foundation `Message Quota ori` (core#2053). CI builds against the exact core `main` build `1.0.23.1024` (package 28.0.26.1024). The Foundation floor stays 28.0.26.0.
- Changed codeunits 73741191 and 73741192; tests in 98471. New object IDs: none. No docs impact: the message contract is unchanged.

### Fixed — CSP#162: the link of a retention policy request opens the request

- The CSP Change Confirmation page and the CSP Change Requests list show a retention policy request at once. They used to count the expired records before they showed anything, which took 24-48 seconds or more for the Change Log (table 405), so the page stayed empty or on "Getting ready...". The count now runs in a page background task.
- While the count runs, the preview says so, the high-risk warning and the text to type are already shown, and Apply is refused with a message. When the count ends, the preview and the warning show the number. When the records cannot be counted, the preview says so, the warning no longer names `-1` records, and Apply works as before.
- `CSP.Maintenance.Prepare`, permissions, expiry, `validFrom`, the stale-state check, the typed confirmation and the audit row are unchanged.
- New object ID: codeunit 73741128 `CSP Retention Count Task ori`. Changed: codeunits 73741112 and 73741125, page 73741114, the request list page, permission set `BIFROST CSP ori`; tests in 98440. No docs impact: same page, actions and message contract.

### Fixed — CSP#153: the user list help says where the app reports its status

- The notes of `CSP.Users.List` now say that Bifrost CSP reports its status through `Help.Apps.Get`, needs no setup and is ready once it is installed. English-only (Locked). The status answer itself is unchanged. Existing codeunit 73741105 and test codeunit 98416 updated; new object IDs: none. No docs impact: help text only.
### Tests — CSP#154: three Target text checks prove what their names say

- Test codeunit 98449: the fractional `validUntil` test also reads the stored payload and `targetSummary` from `CSP.ChangeRequest.Get` and `CSP.ChangeRequests.List`; the rendering test opens the request list and card in 1033 and 1039 and checks for no write, no wizard run and no count read; the row snapshot covers every normal field, the system fields and both Blobs. Mock codeunit 98447 counts reads. No app change; new object IDs: none. No docs impact.

### Fixed — CSP#152: a permission set ID that contains `|` stays whole

- `CSP.PermissionDiff.Get` returns the whole permission set ID in `onlyInA`, `onlyInB`, `inBoth` and the `CSP.AccessControl.Prepare` proposal, and compares the objects of that set. `CSP.PermissionSets.List` with `includeTree` follows such a set and names it in full in `allIncludedSets`. Before, everything after the first `|` in the ID was lost, so the proposal could name a different set.
- IDs without `|` give the same answer as before. Changed codeunits 73741170, 73741171 and 73741173; tests in 98463. New object IDs: none. No docs impact: the response format is unchanged.

### Changed — CSP#150: one Icelandic word for permission set

- Icelandic texts use `heimildasamstæða` for permission set, the word Bifrost Foundation uses. It replaces three older words in 93 captions, tooltips, messages, catalogue texts and keyword lists. English texts, message contracts and behaviour are unchanged.
- Expected Icelandic texts updated in test codeunits 98413, 98421, 98424, 98443, 98449 and 98450. New object IDs: none. Docs site: bifrost#648.

### Fixed — CSP#129: the change-request read describes who closed a request

- `CSP.ChangeRequest.Get` help: `confirmedBy` and `confirmedAt` describe the action that closed the request (applied, rejected, cancelled, expired or failed). Response, workflow, notes and keywords list all seven statuses. The notes are now English-only (Locked). Response fields and values are unchanged. Existing codeunit 73741118 and test codeunit 98409 updated; new object IDs: none. No docs impact: help text only.

### Fixed — CSP#126: requestStatus is the contract name in every language

- `CSP.PermissionSets.Prepare`, `CSP.Maintenance.Prepare`, `CSP.UsageLimit.Prepare` and `CSP.Users.Prepare` answer `requestStatus` = `Pending` in every call language, as their help says. In Icelandic they returned the translated caption. Preview lines, `nextStep` and page captions stay translated.
- Existing codeunits 73741124, 73741142, 73741156 and 73741191 use the shared status name of `CSP.ChangeRequest.Get`; tests in 98431, 98441, 98450 and 98471 assert the exact value in 1033 and 1039. New object IDs: none. No docs impact.

### Fixed — CSP#123: user reads name the refused parameter

- `CSP.Users.List`, `CSP.Users.Get` and `CSP.DormantUsers.Get` return the first refused key in `parameter`, the sent value in `received` and that key's own rule in `expected` (range, boolean or maximum length) instead of `parameter` = `data`. The code `InvalidParameter`, the bounds, the validation order and unknown-key handling are unchanged. Changed objects: codeunit 73741104 `CSP User Reader ori`, test codeunit 98416. New object IDs: none.

### Fixed — CSP#125: a refused access request names the parameter to correct

- `CSP.AccessControl.Prepare` answers `PreconditionFailed` with `parameter` = `reason`, `approveAutoRevoke`, `reminderMinutes` or `validUntil` when that key is refused; it was always `action`. Refusals about the assignment itself (already assigned, not assigned, no active time-bound access, last SUPER) keep `action`. Error code, texts, next step and check order are unchanged.
- Codeunits 73741114 and 73741121, tests in 98424. New object IDs: none. No docs impact.
### Added — CSP#135: display names beside the requester, confirmer and audit user

- `CSP.ChangeRequest.Get` and `CSP.ChangeRequests.List` return `requestedByDisplayName` and `confirmedByDisplayName`; each `CSP.ChangeAudit.Get` entry returns `userDisplayName`. CSP Change Requests and CSP Change Confirmation show the same names.
- The value is the user's full name, read when the answer or page is built and never stored. It is empty when there is no name, no user record or no read access to users. No `User` permission is added. The names are personal data. Stored identifiers, cancel and the second-person check are unchanged. New object IDs: none.
### Fixed — CSP#128: the change request shows which company a permission set covers

- `CSP.ChangeRequest.Preview`, the CSP Change Confirmation page and the CSP Change Requests page show a `Company` line for a permission set Add, Remove or Extend: the company name, or `All companies` (is-IS `Fyrirtæki`, `Öll fyrirtæki`). AccessControl steps in bulk requests and bundles show it too. `lineCount` includes the line; it is not a warning.
- The fingerprint is unchanged, so requests prepared before this version still validate and apply.
- Changed object: codeunit 73741113 `CSP AccessControl Applier ori`; tests in existing codeunits 98406, 98412, 98414 and 98431. New object IDs: none. No docs impact: the response format is unchanged.

### Fixed — CSP#134: access explanations follow the call language

- `CSP.EffectivePermissions.Check` returns the `detail` text of each reason and of the suggested fix in the language of the call (en-US or is-IS); the user diagnosis of `CSP.PermissionSets.Find` does the same. `reason`, `action`, `messageType`, `permission` and `effectiveRight` stay invariant. `detail` is for people and must not be parsed. New object IDs: none.
### Changed — CSP#132: every CSP read type refuses an unknown parameter

- 27 read types, plus ChangeRequest.Preview, a write type that Foundation refuses ([ruling](https://github.com/businesscentralal/bc-origo-bifrost-csp/pull/143#issuecomment-7979241877)). All 28 answer a `data` key they do not declare with `UnknownParameter` (`parameter` = the first unknown key, `expected` = the allowed names, `nextStep`; ChangeRequest.Preview is refused by Foundation as a write type, whose `expected` does not list the names), before anything is read: Environment.Get, Apps.List, Companies.List, Features.List, RetentionPolicies.List, TableSizes.Get, License.Get, Users.List, Users.Get, DormantUsers.Get, UsageLimit.Get, PermissionSets.Find, PermissionSets.List, PermissionSetAssignments.List, UserPermissions.Get, EffectivePermissions.Check, SuperUsers.Get, PermissionDiff.Get, ElevatedAccess.List, PermissionRecording.Get, PermissionRecording.Analyse, ChangeRequests.List, ChangeRequest.Get, ChangeRequest.Preview, ChangeAudit.Get, Sessions.Get, MissingIndexes.Get, DatabaseLocks.Get.
- Callers that sent extra keys (for example `status` to ElevatedAccess.List) were answered before and are now refused. With root `strict: true` Foundation still refuses first. Write types are unchanged.
- Errors chapters name the refusal. New object IDs: test codeunit 98472 only. No docs repository change: the refusal is in the message type help.

### Fixed — CSP#122: environment reads name the refused parameter

- The seven environment reads (`CSP.Environment.Get`, `CSP.Apps.List`, `CSP.Companies.List`, `CSP.Features.List`, `CSP.RetentionPolicies.List`, `CSP.TableSizes.Get`, `CSP.License.Get`) now return the first refused key in `parameter` and the sent value in `received` when they answer `InvalidParameter`. The code, texts, limits and validation order are unchanged. Changed object: codeunit 73741148 `CSP Environment Reader ori`; tests in codeunit 98423. New object IDs: none. No docs impact.
### Fixed — CSP#124: a refused quota names the parameter

- `CSP.UsageLimit.Prepare` answers `InvalidParameter` with `parameter` = the refused key (`companyQuota`, `initialUserQuota`, `userQuota` or `userSecurityId`) and `received` = the sent value, at most 250 characters. The text for a negative quota names the key in English and Icelandic. The CSP check reports only the first failure. An empty request names no key. Foundation refuses undeclared keys before the CSP check, with its own code `UnknownParameter`, and lists every unknown key in `errors[]` ([ruling](https://github.com/businesscentralal/bc-origo-bifrost-csp/pull/138#issuecomment-7984435781)). The errors chapter of the help now has a row for `UnknownParameter`.
- Accepted and refused values, the code `InvalidParameter` and the public `BuildPayload` signature are unchanged. Changed objects: codeunits 73741191 and 73741192; tests in codeunit 98471. New object IDs: none. No docs impact.

### Fixed — CSP#127: the Icelandic right `Setja inn` is read as insert

- `CSP.PermissionSets.Find` reads `Setja inn` in `errorText` and `permission` as insert, the same as `Insert`. An unknown right is still refused with `InvalidParameter`. The `errorText` help gives an insert example.
- Changed codeunits 73741150 and 73741152; tests in codeunit 98413. New object IDs: none.

### Fixed — [28.0.2.0], 2026-12-23: CSP#131 unambiguous maintenance preview dates

- Retention cutoff dates use ISO `YYYY-MM-DD`; maintenance `validFrom` values use ISO 8601 UTC with `Z`. English and Icelandic preview labels remain localized across Prepare, Preview and confirmation.
- Updated codeunits 73741125, 73741127 and tests in 98440. New object IDs: none. No docs impact: existing contracts and labels remain unchanged.

### Changed — [28.0.2.0], 2026-12-22: CSP#133 object type names in effective permission checks

- `CSP.EffectivePermissions.Check` accepts the same case-insensitive object type names and aliases as `CSP.PermissionSets.Find`, in both languages. Numeric inputs and numeric response values remain supported; MenuSuite (7) stays number-only. Invalid object types list the accepted numbers and canonical names in translated `expected` guidance.
- Help retains the numeric example first and adds a named example. Existing codeunits 73741129, 73741150 and test codeunit 98443 updated; new object IDs: none.

### Changed — CSP#119: register that no outbound HTTP is needed

- Bifrost CSP registers with `HttpRequired` = false, so the Bifrost Setup Wizard shows it as Not needed and does not ask for Allow HttpClient Requests. Evidence: no `HttpClient` in `app/src`.
- Foundation floor raised to 28.0.26.0. CI builds against the exact core `main` build `1.0.23.1014` (package 28.0.26.1014) until Foundation 28.0.26 is published. New object IDs: none. No docs impact.

### Fixed — CSP#130: the retention example no longer names a fixed period code

- The `CSP.Maintenance.Prepare` retention example uses `<retention-period-code>`, and the help says that codes are company data and how to find them. Validation is unchanged. New object IDs: none.

### Fixed — CSP#82: validate upgrades after the first AppSource release

- Default builds now validate upgrades against the published release baseline. Both pipeline guards reject Default upgrade skipping; Test keeps its existing upgrade skip. New object IDs: none. No docs impact.

### Fixed — CSP#112: test fixture tolerates pre-existing system-role tenant rows

- CSP#112: the two system-role-ID tenant fixtures in 98450 tolerate a pre-existing empty-App-ID row (test app only).  Review amend: AC02 asserts its exact starting row; AC09 commits its test-owned fixture, reads the source relationships back after the refusal and removes only its own empty-App-ID fixture (AC09 refuses to start on unexpected pre-existing XCSP112-SCOPEMISS rows instead of deleting them). New object IDs: none. No docs impact.
### Fixed — CSP#114: the change-request Target follows the viewer's language

- The Target on CSP Change Confirmation (page 73741114) and CSP Change Requests (page 73741120) is rendered in the viewer's session language from a language-neutral kind and string arguments, for all 17 prepare variants of the six prepare codeunits (Maintenance, Access Control, Permission Sets, Usage Limit, M365 Sync, Users).
- New objects: enum 73741110 `CSP Target Kind ori` (not extensible), codeunit 73741155 `CSP Target Text ori`, table 73741109 fields 14 `Target Kind` and 15 `Target Args` (Blob, UTF-8 JSON array of strings), public overload `Create(ChangeType; Payload; TargetKind; TargetArgs; RequireDifferentConfirmer; var ConfirmUrl)` and public `GetTargetText()`. Tests: codeunit 98449 `CSP Target Text Tst ori`.
- Unchanged: stored Target Summary, the Created audit text, Get/List `targetSummary`, Prepare `summary`, apply payload and fingerprint (access validUntil in the Target uses the normalized payload text). Requests prepared before this version have no kind and keep their stored (prepare-language) text; there is no backfill. Missing, empty, unreadable or invalid display data falls back to the stored text without a write.
- Permissions: execute on codeunit 73741155 in BIFROST CSP, BIFROST CSPRead, CSP Stg Read and CSP Stg Full. is-IS translations regenerated. No docs impact: no message type or contract change.

### Fixed — CSP#109: language-invariant change-request fingerprints

- Retention and Feature requests can be prepared, previewed and confirmed across English and Icelandic sessions. Real intervening changes still fail before any target write.
- Use invariant formatting in Retention (73741125), Feature (73741126), AccessControl (73741113), UserState (73741136), PermSet (73741157), UserSettings (73741137) and UserCopy (73741143) appliers. Add regressions in existing test codeunits 98406, 98431, 98440 and 98450. New object IDs: none.
- Upgrade: only unexpired requests whose stored fingerprint differs from the new invariant text may fail once at preview/confirm and must be prepared again. This can affect Retention, Feature, AccessControl, UserState, PermSet, Settings, Copy and Bundles containing them. Usage Limit, Bulk and M365 Sync requests are unaffected. No migration is needed for the unreleased CSP app.
- No docs impact: existing message contracts are restored; public signatures, payloads, responses and localized captions are unchanged.

- CSP#50: `CSP.UsageLimit.Get` (codeunit 73741190) reads the company quota, the initial-user quota, the company's chargeable count this month, and, when `userSecurityId` is sent, that user's quota and count. `CSP.UsageLimit.Prepare` (codeunit 73741191) stages a change request for one or more of those quotas; applying it (change type UsageLimit, value 22, codeunit 73741192 `CSP Usage Limit Applier ori`) writes through Foundation `Message Quota ori`. 0 means unlimited. Negative values are refused. Both types are chargeable, sit behind `CSP Gate ori`, and are granted by the CSP permission sets (`CSP.UsageLimit.Get` also on `BIFROST CSPRead ori`). New objects: 73741190, 73741191, 73741192. Test codeunit 98471. Foundation dependency floor is 28.0.24.0 in the app, the test app and AGENTS.md.
### Fixed — CSP#102: confirm bulk requests across client languages

- UserBulk requests prepared in English can be confirmed in Icelandic. Fingerprints use ordered canonical change-type names and user security IDs; localized previews and result text remain localized.
- Requests staged before this fix can fail the fingerprint check and must be prepared again. CSP is unreleased, so no migration or bypass is provided.
- Repair 28 language-dependent test scenarios and add fingerprint identity, cross-language confirmation/application and restrictive-permission regressions. Existing Template/Cleanup/Compare confirmation assertions stay strict.
- Changed object: codeunit 73741141 `CSP User Bulk Applier ori`; tests in existing codeunits 98406, 98412, 98424, 98431, 98440 and 98450. New object IDs: none. No docs impact: existing message contracts are restored.

- CSP#104: Help examples for `CSP.Users.Prepare`, `CSP.Maintenance.Prepare`, `CSP.UserPermissions.Get`, `CSP.EffectivePermissions.Check`, `CSP.Sessions.Get`, `CSP.PermissionRecording.Prepare` and `CSP.Users.SyncFromM365` are JSON data objects passed as data at version 1.0. Placeholders name the demo user, reversible feature and UTC time one hour ahead. `CSP.Sessions.Get` no longer shows a `data` wrapper. Runtime validation is unchanged. No new object, message type, page or translation.

- CSP#101: `CSP.Maintenance.Prepare` catalogue description (discovery and help `catalogue.description` / `selectionDescription`) is now a Label with an Icelandic translation, so it is no longer English in 1039. The help `overview` chapter stays English by design. Tests `Scenario_AC01_Description_1039`, `Scenario_AC02_Description_1033`, `Scenario_AC02_Description_ReturnToEnglish` in codeunit 98441. New objects: none.

- CSP#92: User-management tests isolate licence seats and the last enabled SUPER user. Enabling a fixture user frees one other seat when the licence refuses another full user, and self-disable seeds another enabled SUPER when the caller would otherwise be the last one. No product object, message type, page, translation or object ID change.

- CSP#88: Pass the validated baseline product-reuse run ID and SHA from Finalize to the separate Pipeline gate step, using a per-mode sidecar and `GITHUB_ENV`. Pipeline still verifies provenance and the actual package; Signed still requires its current-run product receipt. Added handoff regression coverage. No AL, message type, page, translation or object ID changes.

### CSP#76: SUPER and SECURITY are time-bound on every other grant path
- Bulk steps now require canonical enum names, rejecting caption, numeric and case variants before staging so the four-eyes check cannot be bypassed. The Users.Prepare and PermissionSets.Prepare catalogue descriptions now have Icelandic translations.
- `CSP.Users.Prepare` UserCopy (alone or as a UserBulk step), `CSP.PermissionSets.Prepare` ApplyTemplate and Compare, and caller UserBulk AccessControl steps now grant SUPER or SECURITY only time-bound, with the #70 mechanism: 2 hours after Apply by default, at most 8 hours after the first grant (fixed values). Optional request fields `reason`, `approveAutoRevoke`, `ticketReference`, `reminderMinutes`, `validUntil` are required when SUPER or SECURITY would be added; without them the request is refused with `InvalidParameter` before anything is staged.
- `CSPAccessControlApplier` refuses an AccessControl Add of SUPER or SECURITY that is not time-bound, at Prepare and at confirmation. `CSPUserBulkApplier.Validate` refuses the whole request when a SUPER or SECURITY step is invalid (step index in the message); ordinary invalid steps keep partial validation.
- `CSPUserCopyApplier` validates the elevation fields, records one elevated access record per SUPER or SECURITY row it inserts and shows the "Expires" lines on the confirmation page.
- D3: a UserBulk AccessControl step that adds or removes SUPER or SECURITY now requires a second person. A copy that could grant SUPER or SECURITY prepared by a caller without read access to Access Control and User answers `PermissionDenied` (parameter `payload`).
- Help, notes, `GetErrors` and `Bifrost CSP.is-IS.xlf` updated. Existing grants are not migrated. New objects: none in the app; test permission set 98418 `CSP Setup NoAC ori`.

- CSP#84: Bound CI container readiness waits to 10 minutes in Test (5 minutes without new log lines) and 20 minutes in Default (10 minutes without new log lines). Reused Test containers that answer the live app-info check skip the historical ready-log wait. Ported the Alpaca v2.11 fixture and regression tests from iceland#394. No AL, message type, page, documentation, or object ID changes.

- Removed the unreleased offboarding checklist (Gunnar 09.12.2026).
- Removed all job queue handling before the first release (CSP#80, Gunnar 09.12.2026): message types `CSP.JobQueue.List`, `CSP.JobQueueLog.Get` and `CSP.JobQueue.Prepare`, the change types JobQueueHold, JobQueueReady, JobQueueRestart and JobQueueReassign with the 24-hour job queue expiry branch, the `jobQueueEntriesOwned` field of `CSP.User.Get`, and the job queue grants and tests. Job queue handling belongs to the Orchestrator. Kept: `CSP Elevation Expiry ori` and its `Job Queue Entry` grant (auto-revoke of time-limited SUPER/SECURITY grants). Freed object IDs: codeunits 73741106, 73741108, 73741109, 73741110, 73741111, 73741128, 73741133, 73741134 and test codeunit 98442; message type enum values 73741128, 73741133, 73741134; change type enum values 30-33.

### CSP#70: SUPER and SECURITY grants through CSP.AccessControl.Prepare are time-bound
- Add of SUPER or SECURITY is always time-bound: without `validUntil` the access ends 2 hours after the request is applied (internal payload flag `useDefaultEnd`); `reason` and `approveAutoRevoke: true` are required; a `validUntil` more than 8 hours ahead is refused at Prepare, Preview and Apply.
- Extend of SUPER or SECURITY is refused past 8 hours after the first grant, naming the latest allowed end time. The 2 h / 8 h values are fixed (`CSP Elevation Mgt ori`.`DefaultMinutes` / `MaxMinutes`), not setup fields.
- New field 19 `First Granted At` on table 73741100 (no migration; older records fall back to `Granted At`), shown on page 73741100; `CSP.ElevatedAccess.List` returns `firstGrantedAt` and `latestEnd`.
- The confirmation page shows the effective end ("2 hours after Apply") and the latest possible end. Contract text, notes, captions and `Bifrost CSP.is-IS.xlf` updated. Other grant paths are unchanged (CSP#76). New objects: none.

### CSP#74: context-sensitive help links on the nine CSP pages
- `app/app.json` `contextSensitiveHelpUrl` is now `https://docs.bifrost.origo.is/{0}/help/csp/` (same convention as Foundation's `/{0}/help/foundation/`).
- `ContextSensitiveHelpPage` on the nine CSP pages: 73741120 `CSP Change Requests ori` → `change-requests`, 73741115 `CSP Change Lines ori` → `change-lines`, 73741114 `CSP Change Confirm ori` → `change-confirmation`, 73741101 `CSP Typed Confirm ori` → `typed-confirmation`, 73741100 `CSP Elevated Access ori` → `elevated-access`, 73741180 `CSP Recording ori` → `permission-recording`, 73741181 `CSP Recording Entries ori` → `recorded-permissions`, 73741156 `CSP Role Templates ori` → `role-templates`, 73741157 `CSP Role Template Lines ori` → `role-template-lines`. The help pages themselves are created by businesscentralal/bifrost#315.
- No business logic changes. New objects: none.

### CSP#72: DormantUsers.Get and Users.Get share the SuperUsers.Get login source
- `CSP.Users.Get` and `CSP.DormantUsers.Get` now read the same per-company login date as `CSP.SuperUsers.Get`: the previous recorded sign-in from System Application `User Login Time Tracker` (`IsFirstLogin` + `GetPenultimateLoginDateTime`). Detail reads return `lastLoginDateTime` and `loginHistoryKnown:true`; `lastLogin`/`NotExposedToCloudAL` is no longer listed. No previous recorded sign-in (never signed in, or only one sign-in) counts as dormant, as in SuperUsers.Get. A failed read lists `lastLogin`/`SourceReadFailed`, sets `partial:true` and never classifies the user as dormant.
- `CSP.SuperUsers.Get` uses the same reader helpers instead of `User Settings.GetUserSettings`, which inserted User Personalization / Application User Settings rows during a read. Success output is unchanged; an unreadable login omits the date, sets `dormant:false` and `partial:true`.
- Contract texts (days parameter, notes, `lastLoginDateTime` in the Users schema and the SuperUsers field description) name the shared source; is-IS updated.
- New objects: none in the app. Tests: codeunit 98425 `CSP Login Mock ori` (manual subscriber to the internal `OnAfterReadLastLogin` event); new scenarios in 98416 (AC01-AC12, AC15-AC16, 1033+1039) and 98445 (AC13).
- Amend: `CSP.Users.List` does not publish `lastLoginDateTime` and its notes omit that login guidance. `CSP.Users.Get` and `CSP.DormantUsers.Get` still publish the field. The `CSP.SuperUsers.Get` descriptions of `lastLoginDateTime` and `partial` are bilingual labels.

### Changed - CI probes Foundation 28.0.22

- `.AL-Go/settings.json` probes the published Foundation release `28.0.22` (package 28.0.22.896, source `9c79c86`, CI/CD run 47902459757, released 07.12.2026) instead of `28.0.20`. The AppSource gate approves exactly that package: `FOUNDATION_CANDIDATE` in `tools/appsource_gate.py` and the staging profile `candidate896` in `tools/stage_foundation_inputs.py` pin the package and archive SHA256 values, source commit, build URL and compiler version 18.1.47.61384. Architect post-release probe switch (Gunnar, 07.12.2026); the app.json Foundation floors are unchanged.
### CSP#66: Foundation 28.0.22 floor and Help.Apps.Get status
- Raise the Foundation dependency to 28.0.22.0 in `app/app.json` and `test/app.json` (no BC floor change).
- New subscriber codeunit 73741179 `CSP App Status ori` answers Foundation's `OnGetAppStatus` event for Bifrost CSP only (own app id from `ModuleInfo`). The app has no setup of its own, so it reports ready, names `CSP.Users.List` as the next read message type, and (detail only) adds one note saying there is no setup. Read-only; texts have is-IS translations. Test codeunit 98470.

### CSP#53: staging v2 message surfaces
- Repair full-help assembly with named related entries and translated contract labels. List now refuses malformed optional filters with structured InvalidParameter responses, including null limits and object-valued status filters. Regression tests cover full contracts and malformed filters in both supported sessions. Foundation keeps public contract chapters in English (#777); catalogue and CSP labels support Icelandic.
- Add the four Gunnar-approved (06.12.2026) staging message types: `CSP.ChangeRequests.List` (read; newest first, optional `status`, `requestedBy`, `limit` 1-500), `CSP.ChangeRequest.Preview` (read; runs the existing dry run and writes only the request status and one audit row, never target data), `CSP.ChangeRequest.Cancel` (write; only the user who prepared the request, sets Cancelled and adds one audit row) and `CSP.ChangeAudit.Get` (read; audit rows in Entry No. order). All refusals (RecordNotFound, PreconditionFailed for a request that is not open or is past expiry, PermissionDenied for another user's request or a non-CSP caller, MissingParameter, InvalidParameterFormat, InvalidParameter, UnknownParameter) happen before any write. No Apply or Reject by message type.
- `CSP Staging Write Guard ori` closes `CSP Change Request ori`, `CSP Change Audit ori` and `CSP Change Step ori` to the generic Data.Records write and insert paths (force does not reopen them); generic reads stay open.
- `BIFROST CSP ori` executes all five new codeunits, `BIFROST CSPRead ori` the list, the audit read and the guard. New permission set extensions `CSP Stg Read ori` (extends `BIFROST Read ori`) and `CSP Stg Full ori` (extends `BIFROST Full ori`) hold codeunit execute only; the CSP gate still refuses users without a CSP set.
- New objects: codeunits 73741174 `CSP Requests List Impl ori`, 73741175 `CSP Request Preview Impl ori`, 73741176 `CSP Request Cancel Impl ori`, 73741177 `CSP Audit Get Impl ori`, 73741178 `CSP Staging Write Guard ori`; message enum values 73741174-73741177; permission set extensions 73741174-73741175. Tests: codeunit 98414 `CSP Staging Msg Tst ori`, permission set 98414 `CSP Stg Msg Test ori`, probe codeunit 98415 `CSP Test Staging Probe ori` with test message values 98414, 98415, 98419 and 98420.

### CSP#6: staged Microsoft 365 user update
- Add the gated SaaS-only `CSP.Users.SyncFromM365` write contract. It stages one request for 24 hours and returns its review link, without changing users or returning a per-user preview. Customer-side Apply opens Microsoft's standard wizard under that user's permissions.
- Persist total/enabled user counts before and after every wizard attempt, actor/time and an audit count observation. Only successful wizard return plus readable changed counts marks Applied. Errors, unavailable counts and unchanged counts stay Pending for retry or Cancel; wizard changes are not rolled back. Names-only and plan-only updates cannot be proven from counts. Generic confirmation cannot apply this kind.
- New codeunits/message: 73741165–73741168; interface CSP M365 Sync Seam ori; change enum value 15; request fields 20–25. Tests 98446, mock 98447 and test-only browser launcher page and runner codeunit 98448. Both review pages show the counts and actor/time; Icelandic captions and messages are synchronized.

### CSP#38: user-owned permission recording
- Add the approved `CSP.PermissionRecording.Prepare`, `.Get` and `.Analyse` contracts. The target user starts/stops BC's native recorder in their own session; object-only evidence is retained in an unassigned tenant draft. Analysis compares effective rights, reuses #37's expansion/ranking, selects up to two standard sets and supplies a minimal fallback without promoting indirect rights. Unused assignments are reported but never removed. Proposals exclude SUPER/SECURITY, wildcard table-data access and security-administration grants.
- The recording page stages one existing atomic change-request bundle for separate BC confirmation. `BIFROST CSPRec ori` permits a user to record their own request without granting the CSP gate. All three messages require the CSP gate; no grant is applied by a message or by recording.
- New objects: codeunits 73741180–73741189 (three message implementations, manager, analysis, contract, session recorder, event subscriber, API and proposal); message enum values 73741180–73741182; status enum 73741180; tables 73741180–73741181; pages 73741180–73741181; permission set 73741180. Test codeunit 98464, fixture tables 98464–98466 and permission sets 98464–98468. Bilingual Dispatcher and native page-action tests cover the recording workflow and separately confirmed fallback grants.

- 98442 missing-permission warning test now targets a noncritical codeunit and asserts the specific warning.
### CSP#52: permission reads remaining from #19
- Add `CSP.PermissionSets.List` (system, extension and tenant sets with included sets, optional transitive tree and permission counts), `CSP.PermissionSetAssignments.List` (Access Control rows per user or for all users, per company, Direct or SecurityGroup) and `CSP.PermissionDiff.Get` (sets only in A or B, in both, effective-right differences by object and an optional `CSP.AccessControl.Prepare` proposal). Read only, gated by `CSP Gate ori`, paged (`limit` 1-500, `offset`), no security filter values returned. Codeunits 73741170 (helper), 73741171–73741173; message values 73741171–73741173; test codeunit 98463 (Scenario tests in 1033 and 1039). `CSP.SuperUsers.Get` stays in PR #46. Needs the range extension of #48 (73741199).

### Fixed
- CSP#63: classify `CSP.ChangeRequest.Preview` and `CSP.ChangeRequest.Cancel` as Inbound writes so read tools and read-only gates do not treat staging mutations as reads. Preview declares a non-idempotent write effect because each successful dry run records an audit entry. Existing request/response formats and target-data behavior are unchanged. New regression test codeunit 98465 `CSP Write Direction Tst ori`; no new product objects or translated labels.
- Permission-set preparation tests now require codeunit isolation and omit Dispatcher commits, so their native tenant permission fixtures roll back after the run (#20, PR #57 amendment).
- Permission-set clones are refused if source rights, object identities or security filters change after staging. Tenant sources also fingerprint raw permissions and Include/Exclude relationships recursively, with cycle detection, so same-transaction edits to included tenant sets invalidate the request even when expanded permissions are cached. Included-set edits match the complete scope, app and Include relationship; an existing Exclude is refused explicitly. Clone insertion errors now fail instead of silently dropping a permission (#20, PR #57 amendment).

- Object ID range extended to 73741100–73741199 (was 73741100–73741149, full). CSP grows upward from the bottom of Public 6; ODBC holds the top (73741260–73741299). Gunnar 04.12.2026.

### Added
- CSP#20 (AC2 slice): message type `CSP.PermissionSets.Prepare` (codeunit 73741156, enum value 73741156) and change type `TenantPermissionSet` (value 40, applier codeunit 73741157 `CSP PermSet Applier ori`). Stages a tenant permission set Create, Clone (flat copy of the expanded permissions of any system, extension or tenant set) or Edit (add or replace permission lines, remove lines, add or remove included sets) as a change request; nothing changes until a person with write access to the tenant permission set tables confirms it. System and extension permission sets are never edited: Edit refuses them with a message that says to clone first. Cloning SUPER or SECURITY, or including either set, turns four eyes on. The fingerprint covers the target set's lines and included sets and the clone source's expanded permission contents and raw tenant permission graph. Tests: codeunit 98450. AC1: five per-company and global grant/revoke scenarios (company-only grant, company revoke keeps the global row and the reverse, stale fingerprint, confirmer without Access Control write) added to codeunit 98406; no product change was needed because `CSP.AccessControl.Prepare` already takes `companyName` and `scope`. AC3: role templates. Table 73741156 `CSP Role Template ori` (code, description, version that goes up on every line change) and table 73741157 `CSP Role Template Line ori` (permission set, scope, optional company), list page 73741156 `CSP Role Templates ori` with part 73741157, codeunit 73741158 `CSP Role Template Mgt ori`. `CSP.PermissionSets.Prepare` action `ApplyTemplate` (`template`, `userSecurityIds`) creates one UserBulk request with an Access Control Add per user and set (at most 50 steps); a step that is not valid at confirmation fails alone and is recorded per step; the payload records the template code and version; a template with SUPER or SECURITY needs four eyes. AC4: action `Cleanup` (`assignments` from a read report: `userSecurityId`, `roleId`, optional `appId`, `scope`, `companyName`; a missing `appId` is taken from the user's one matching assignment) creates one UserBulk request with an Access Control Remove per row, so the preview lists exactly the report rows and nothing outside the request changes; removing SUPER or SECURITY needs four eyes and the last-SUPER guard stays. Compare and stage: action `Compare` (`userSecurityId`, `sourceUserSecurityId`, optional `removeExtra`) reads both users' Access Control rows and creates one UserBulk request that adds the missing sets (add-only) or also removes the extra ones; the diff is computed in the action because `CSP.PermissionDiff.Get` is not on main. is-IS in sync. IDs 73741156-73741158 need the range extension in #48.
- CSP#20 AC5: `CSP.PermissionSets.Prepare` declares its contract chapters (parameters, response, errors, write effect, five examples, notes for all six actions). Its notes chapter no longer comes back empty: it read the help through a temporary Message Argument record, whose blob `CalcFields` clears. Test `Scenario_AC05_Contract_ChaptersDeclared` in 98450.
- CSP#21: time-bound elevated access. `CSP.AccessControl.Prepare` takes `validUntil`, `reason`, `ticketReference`, `reminderMinutes` and `approveAutoRevoke` (must be true: the person who applies the request also approves the scheduled revoke, decision D5 option a) and the new action `Extend`. Applying a time-bound Add stores an elevated access record (table 73741100, enum 73741109: Active, Expired, Revoked, Extended); a normal Remove marks it Revoked; Extend closes it as Extended and records a new one. Codeunit 73741114 `CSP Elevation Mgt ori` owns the injected clock, one validator for prepare (`ValidatePrepare`, one error per condition) and a separate approval check at expiry that has no future-time test; a job queue entry (codeunit 73741116) auto-revokes at or after the end time, audited as `auto-revoke by pre-approval`, and never removes the last enabled SUPER user (a finding is recorded once instead). New read message type `CSP.ElevatedAccess.List` (codeunit 73741115, enum value 73741149) behind the CSP gate, page 73741100 `CSP Elevated Access ori`. Reminder before expiry is flagged (`expiring`) in the list and page; a Foundation setup notification is not raised yet. Tests: codeunit 98424. is-IS translations regenerated (BadActionErr now names Extend).
- CSP#37 verification: use the installed XPF Narrow permission fixture for the missing-access proposal tests, avoiding transient native inherent grants after tenant permission inserts. Keep shared Check results and all proposal assertions. Remove stale AC3-pending text from English and Icelandic help.

- CSP#21: time-bound elevated access. `CSP.AccessControl.Prepare` takes `validUntil`, `reason`, `ticketReference`, `reminderMinutes` and `approveAutoRevoke` (must be true: the person who applies the request also approves the scheduled revoke, decision D5 option a) and the new action `Extend`. Applying a time-bound Add stores an elevated access record (table 73741100, enum 73741109: Active, Expired, Revoked, Extended); a normal Remove marks it Revoked; Extend closes it as Extended and records a new one. Codeunit 73741114 `CSP Elevation Mgt ori` owns the injected clock, one validator for prepare (`ValidatePrepare`, one error per condition) and a separate approval check at expiry that has no future-time test; a job queue entry (codeunit 73741116) auto-revokes at or after the end time, audited as `auto-revoke by pre-approval`, and never removes the last enabled SUPER user (a finding is recorded once instead). New read message type `CSP.ElevatedAccess.List` (codeunit 73741115, enum value 73741149) behind the CSP gate, page 73741100 `CSP Elevated Access ori`. Reminder before expiry is flagged (`expiring`) in the list and page; a Foundation setup notification is not raised yet. Tests: codeunit 98424. is-IS translations regenerated.
- CSP#37 AC3: `CSP.PermissionSets.Find` accepts `user` and `company`. It reuses the shared `CSP.EffectivePermissions.Check` diagnosis (new internal `Diagnose` and shared `ValidateCompany` on codeunit `CSP Eff Perm Check ori`, Check output unchanged), marks `alreadyAssigned` candidates and returns `diagnosis`, `missingReasons` and a `CSP.AccessControl.Prepare` `proposal`; nothing is staged. New IDs (Architect allocation 04.12.2026, range 73741100-73741199 as in #48): codeunits 73741150 `CSP Permission Find Input ori`, 73741151 `CSP Permission Find Reader ori`, 73741152 `CSP Permission Find Help ori`, 73741153 `CSP Permission Find Impl ori` (73741116 is taken by open PR #49); test codeunit 98413 `CSP Permission Find Tst ori` (98445 is taken by #46). Table 73741101 and enum value 73741106 unchanged.
- CSP#23: message type `CSP.JobQueue.Prepare` (codeunit 73741128, enum value 73741128) with change types JobQueueHold, JobQueueReady, JobQueueRestart and JobQueueReassign (enum values 30-33; appliers 73741106 and 73741108-73741110, helper 73741111). Prepare stages a request for one or many job queue entries; nothing changes until a person confirms it. Fingerprint covers status, last run, user, start time and attempts; the preview warns about system-critical jobs and about a new owner without Execute permission on the object. Entries are never created or deleted. Tests: codeunit 98442. is-IS in sync.

### Fixed
- PR #40 after main #45: move the unpublished permission lookup codeunits to 73741114 (implementation), 73741115 (input), 73741116 (reader) and 73741129 (help), resolving collisions with the merged job queue appliers. The message value remains 73741106; names, contracts and behavior are unchanged.
- `CSP.JobQueue.Prepare` notes now return the complete help text, including the 24-hour request expiry, through structured MCP help in both call languages (#51). The notes and Markdown response share one renderer; no new objects or IDs.
- Job queue Hold, Ready, Restart and Reassign requests now expire after 24 hours, matching environment setup changes (Gunnar D5; #51). User, permission and bundle requests retain 60 minutes. Updated codeunit 73741112 CSP Change Request Mgt ori; regression tests in 98442 CSP JobQueue Tst ori. Job queue help describes the 24-hour window. No new object IDs or translated labels.
- `CSP.SuperUsers.Get` excludes security groups' backing User rows from the people audited while still expanding their members. Group principals no longer inflate holder counts or dormant/many-user warnings; bilingual Dispatcher tests assert the group is absent and only its member increases the counts (#19, AC4).
- Resolve the merge with CSP#21 (#49): move the unmerged SuperUsers.Get codeunit from 73741114 to 73741154 per the Architect allocation, preserving main's CSP Elevation Mgt ori at 73741114. Message ordinal 73741125, test 98445 and behavior are unchanged; the expanded object range comes from #48.
- After merging CSP#19 slice 1 (#44), retain its EffectivePermissions.Check codeunit 73741129 and test 98443; move the unmerged SuperUsers.Get codeunit to 73741114 and its test to 98445. Message ordinals, behaviors and assertions are unchanged.
- Resolve the CSP#19 / CSP#23 main-merge allocation collisions: EffectivePermissions.Check uses codeunit 73741114 and test codeunit 98445; SuperUsers.Get uses codeunit 73741129. Message names, enum ordinals and behavior are unchanged.
- Merge of main (CSP#23 with CSP#24): test codeunit `CSP JobQueue Tst ori` moved from 98440 to 98442, because main uses 98440 for `CSP Maintenance Tst ori`.
- Merge of main (CSP#23 with CSP#16): job queue appliers moved from 73741101-73741104 to 73741106, 73741108, 73741109 and 73741110, and `CSP JobQ Helper ori` from 73741105 to 73741111, because main uses 73741101-73741105 for the user read codeunits.
- Merge main (#42): move the unpublished permission lookup codeunits to free IDs 73741106, 73741108, 73741109 and 73741110, and its `CSP.PermissionSets.Find` enum value to 73741106. Main keeps the user-read IDs 73741101–73741105. Message names, contracts and behavior are unchanged; both features retain their execute grants.
- `CSP.SuperUsers.Get` now includes group members when the granting security group has its own BC User record (#19, AC4).
- CSP.AccessControl.Prepare (#41, decision D3): adding or removing SUPER or SECURITY always needs a second person. Prepare forces `requireDifferentConfirmer` to true for those two sets whatever the caller sends, and `privileged` is now true for Remove as well as Add. The CSP Change Confirmation page shows a warning line for a privileged Remove too (new label: "WARNING: this removes full control (%1).", is-IS in sync). Other permission sets are unchanged: four eyes stays optional. Contract and notes text updated. Tests: six new scenarios in codeunit 98421 CSP AccessCtrl Prepare Tst ori. No new object IDs.
- `CSP.PermissionSets.Find` uses the BC 28-compatible `AllObjWithCaption."Object Name"` field and canonical request-parameter declarations. Reserved `user`/`company` inputs remain refused pending #19 and are documented explicitly.
- Main merge: environment-read tests moved from codeunit 98422 to free ID 98423; main keeps 98422 for CSP AccessCtrl NoSuper Tst ori.
- CSP Sessions Get tests use codeunit 98411. Codeunit 98408 stays CSP Test Gate User ori. Codeunit 98409 is CSP Request Get Tst ori from main. The non-CSP refusal scenario runs last and clears the caller's all-companies SUPER row, because that row now passes CSP Gate ori. The refusal call omits the dispatcher commit, and EndSessionTest puts the row back before the test runner checks that a NavUserPassword SUPER user still exists.
- Preserve all readers after merging main (#22, #7, #8): move the unpublished `CSP License Impl ori` codeunit and `CSP.License.Get` enum value to free slot 73741120; main keeps 73741138 for `CSP.MissingIndexes.Get` and 73741119 for `CSP.Sessions.Get`. Message names and behavior are unchanged.
- Preserve environment reads alongside merged user-management support (#22): move conflicting unpublished environment codeunits to 73741144–73741148 and the Environment.Get enum value to 73741144; all message names remain unchanged.
- Environment refusal tests (#22) use the real Dispatcher without committing temporary permission assignments, then restore them before native administrator validation. Both languages cover all nine handlers, discovery refusal and no data leakage.
- CSP.MissingIndexes.Get tests no longer treat the runner's all-company SUPER as a non-CSP user. The non-CSP scenarios use a disabled user with no CSP set and no SUPER, and the CSP scenarios assign BIFROST CSP ori or BIFROST CSPFull ori and require the gate route CSP set. The type asks the gate about CSP Gate Session ori, which production leaves unset so a normal call still uses the signed-in user. The gate rules are unchanged.
- Merge of main: test codeunit `CSP User Mgmt Tst ori` moved from 98430 to 98431, because main already uses 98430 for `CSP User Permissions Tst ori`.
- User copy fingerprint lists the missing permission sets (role, company, scope, app) and the setting values that would be copied. Swapping one set for SUPER after prepare makes the request stale, so the requester cannot confirm a privileged grant that four eyes did not cover. A bulk confirmation checks each step with that step's own permission check.
- Align `CSP.UserPermissions.Get` permission help and non-CSP test setup with the all-companies `SUPER` gate added by story #14. Both language tests exclude that assignment before checking refusal.
- Apply on the CSP Change Confirmation page runs under BIFROST CSP ori: that set now grants codeunit 73741117 CSP Change Confirm Runner. BIFROST CSPRead ori does not include BIFROST CSP ori, so it can read change requests but cannot prepare or confirm them. BIFROST CSPFull ori includes both. An Access Control scope is stored as the Access Control Scope option (System or Tenant). Access-control tests create disabled users and roll each test back, so they stay inside the AL-Go container license of 10 full users.

### Added
- CSP.SuperUsers.Get (CSP#19, slice 2, AC4): SUPER audit. Lists every user holding SUPER or SECURITY, directly or through a security group, with company scope, state, last login and a dormant flag (dormantDays, default 90); warns on dormant and on more than 5 holders. Read only, gated by CSP Gate ori. Codeunit 73741129 CSP Super Users Get ori, message value 73741125 (73741125 as codeunit is taken by CSP Retention Applier ori), enum value 73741125, test codeunit 98443. The delegated-admin flag is not returned (no public API).
- CSP.EffectivePermissions.Check (CSP#19, slice 1): explains why a user can or cannot use one object. Input user, company, object type and ID, and permission (read/insert/modify/delete/execute). Output the effective right, the granting sources, the reasons (MissingPermission, ExcludeEntry, SecurityFilter, Entitlement) and a suggested fix (a CSP.AccessControl.Prepare request template; nothing is staged). Security filter values are never returned. Read only, gated by CSP Gate ori. Objects: codeunit 73741114 CSP Eff Perm Check ori, enum value 73741124; test codeunit 98445 CSP Eff Perm Check Tst ori.
- CSP.EffectivePermissions.Check (CSP#19, slice 1): explains why a user can or cannot use one object. Input user, company, object type and ID, and permission (read/insert/modify/delete/execute). Output the effective right, the granting sources, the reasons (MissingPermission, ExcludeEntry, SecurityFilter, Entitlement) and a suggested fix (a CSP.AccessControl.Prepare request template; nothing is staged). Security filter values are never returned. Read only, gated by CSP Gate ori. Objects: codeunit 73741114 CSP Eff Perm Check ori, enum value 73741126; test codeunit 98445 CSP Eff Perm Check Tst ori.
- CSP.EffectivePermissions.Check (CSP#19, slice 1): explains why a user can or cannot use one object. Input user, company, object type and ID, and permission (read/insert/modify/delete/execute). Output the effective right, the granting sources, the reasons (MissingPermission, ExcludeEntry, SecurityFilter, Entitlement) and a suggested fix (a CSP.AccessControl.Prepare request template; nothing is staged). Security filter values are never returned. Read only, gated by CSP Gate ori; the codeunit reads User, Company, Access Control and Tenant Permission for a non-SUPER CSP caller, ReviewEntitlement is suggested only when the licence lowers a granted right (an Indirect-only grant suggests AssignPermissionSet), and partial is true when the Exclude sources cannot be read. Objects: codeunit 73741129 CSP Eff Perm Check ori, enum value 73741126; test codeunit 98443 CSP Eff Perm Check Tst ori.
- Add approved `CSP.Users.List`, `CSP.Users.Get` and `CSP.DormantUsers.Get` contracts, shared CSP gate, literal filters and stable security-ID cursor paging. Codeunits/message values 73741101–73741103; reader 73741104; contract 73741105; test codeunit 98416.
- Read public user fields, settings, direct permission assignments, recognized local plan IDs, current sessions, owned job count and approval references with explicit source availability. No identity-provider calls or source permission elevation.
- Historical dormancy is **not complete**: Cloud AL does not expose another user's latest login through a public API. Unknown history is never classified as dormant. Security-group membership and full plan enumeration/names also remain unavailable. Issue #16 stays open pending source/acceptance clarification.
- `CSP.Maintenance.Prepare` (CSP#24): a Support/CSP user prepares a company maintenance setup change as a change request; nothing is applied by the call. Change types added to enum 73741107: `RetentionPolicy` (20, codeunit 73741125 CSP Retention Applier ori: enable or disable an existing retention policy or change its period; the preview shows the cutoff date and the estimated number of records the next policy run would delete; a change that leaves the policy enabled is high risk and cannot be reversed) and `FeatureToggle` (21, codeunit 73741126 CSP Feature Applier ori: switch a Feature Management feature for all users; refused for a feature that needs a data update, showing its status, and for switching off a one-way feature). Optional `validFrom` makes a request a reminder that can be applied only from that time; it is never applied automatically. Maintenance requests expire after 24 hours (`GetExpiryMinutes(ChangeType)`). Apply checks the setup fingerprint and the applier's own permission (Retention Policy Setup write; Feature Data Update Status write). Every apply writes an audit row with the new event `Changed` (8) and the new fields 8 `Before Value`, 9 `After Value`, 10 `Reversible` and 11 `Expected Count` on table 73741110; the expected count is written before the policy changes. A high-risk retention change needs the table number typed on page 73741101 CSP Typed Confirm ori before Apply on the confirmation page or the Change Requests list. Objects: codeunits 73741124 CSP Maintenance Prepare ori (enum value 73741124), 73741125, 73741126, 73741127 CSP Maintenance Helper ori, page 73741101; BIFROST CSP ori grants them and read on Retention Policy Setup, Retention Period, Feature Key and Feature Data Update Status. Notification and telemetry setup are not change types: AL exposes no plain company setup for them. Tests: codeunits 98440 CSP Maintenance Tst ori and 98441 CSP Maintenance Msg Tst ori (Dispatcher, 1033 and 1039).
- Work in progress for #37: `CSP.PermissionSets.Find` reads permission-set candidates for object operations or English/Icelandic permission errors, with ranking, wildcard/include/exclude sources and separate indirect grants. Reverse include-edge discovery limits expansion to relevant permission trees; unfiltered lookups are covered in both languages. Objects: codeunits 73741101–73741104, temporary table 73741101, enum value 73741101, test codeunit 98440 and permission-set fixtures 98441–98444. User-specific diagnostics and staged proposals (AC3) remain pending the shared `CSP.EffectivePermissions.Check` implementation from #19; `user`/`company` are refused until integrated. This does not close #37.
- CSP.ChangeRequest.Get (CSP#4): a Support/CSP user reads the status of one prepared change request (Pending, Applied, Rejected, Expired or Failed). A pending request past its expiry is reported as Expired and the stored row is not changed. The call writes nothing. It is hidden and refused unless the user holds BIFROST CSP ori or BIFROST CSPFull ori. Object: codeunit 73741118 CSP Request Get Impl. Enum extension 73741106 CSP Message Type gains value 73741118. Test codeunit CSP Request Get Tst ori moved from 98408 to 98409 at the main merge (98408 is CSP Test Gate User ori from story #14). Since story #14 lets SUPER for all companies pass the gate, the implementation has internal overloads `IsEnabled(UserSid)` and `ExecuteBifrostTask(Argument, UserSid)`; the public path still checks `UserSecurityId()`. The non-CSP tests run the real implementation for a disabled user with no CSP set and no SUPER through the test-only type `Test.CSP.ChangeRequest.Get` (test codeunit 98410 CSP Test Request Get Probe ori).
- User management staged writes (CSP#17): message type `CSP.Users.Prepare` (codeunit 73741142 CSP Msg Users Prepare ori) prepares a user change and returns the request id and confirmation link; nothing is applied by the call. Change types added to enum 73741107: UserState (10, codeunit 73741136 CSP User State Applier ori: enable/disable; the last enabled SUPER user and the caller's own account are guarded), UserSettings (11, 73741137 CSP User Settings Applier ori: full name, contact email, language, region, time zone, profile, company), UserCopy (13, 73741143 CSP User Copy Applier ori (ID moved from 73741139, which main took for CSP Database Locks Impl ori): copies the permission sets and settings the target lacks from a template user) and UserBulk (14, 73741141 CSP User Bulk Applier ori: several steps, a failed step is recorded per step in table 73741140 CSP Change Step ori). Shared helper codeunit 73741135 CSP User Helper ori. Four eyes is switched on automatically when a copy would grant SUPER or SECURITY. Security group membership is not a change type: Business Central has no AL API for it (membership lives in Microsoft Entra ID).
- Access gate also allows `SUPER` (story #14): `CSP Gate ori` (73741107) now passes a user holding the `SUPER` permission set for all companies (blank company, scope System), as well as `BIFROST CSP ori` / `BIFROST CSPFull ori`. A company-limited `SUPER` and `SUPER (DATA)` do not pass. New procedure `GetRoute` returns `CSP set` or `SUPER`; new field 7 `Gate Route` on table 73741110 CSP Change Audit records it. The refusal text, expected text and nextStep (1033 and 1039) name all three ways to get access.
- `CSP.AccessControl.Prepare` (CSP#3): prepares a permission set add or remove for a user as a CSP change request and returns `confirmUrl`, the link to the CSP Change Confirmation page. It writes only the request and its audit row; Access Control changes when a person chooses Apply there. Request: `action` (Add/Remove), `userSecurityId` or `userName`, `roleId`, optional `scope`, `appId`, `companyName`, `requireDifferentConfirmer`. Scope and app are resolved from the single matching permission set. Every refusal (PermissionDenied for non-CSP users, MissingParameter, InvalidParameterFormat, RecordNotFound, PreconditionFailed for already assigned, not assigned, last SUPER or ambiguous roleId) is answered before any write. Adding SUPER or SECURITY returns `privileged: true`. Objects: codeunit 73741121 CSP AccessCtrl Prepare ori, enum value 73741121 in CSP Message Type ori, granted by BIFROST CSP ori. `CSP AccessControl Applier ori` now reads Access Control and User through indirect read permissions, so a CSP user without SECURITY can prepare. Tests: codeunit 98421 CSP AccessCtrl Prepare Tst ori (Dispatcher, 1033 and 1039). The non-CSP scenarios (refused user, hidden type) run in test codeunit 98422.
- CSP.Sessions.Get (CSP#8): a Support/CSP user can read active sessions (session ID, user, client type, login time, server instance, and the caller's company on the caller's own session). Optional data keys are sessionId, userId, clientType and includeBackground. A key this type does not declare is refused and nothing is read. A database lock is attached when the platform shows one, without record values or SQL text. The call does not stop a session. Object: codeunit 73741119 CSP Sessions Get Impl ori. Enum value 73741119 on CSP Message Type ori (73741118 is CSP.ChangeRequest.Get on main). Test codeunit 98411 CSP Sessions Get Tst ori. Codeunit 98408 stays CSP Test Gate User ori.
- Environment reads (#22): nine CSP contracts with bilingual help, pagination, availability reasons and read-only access through CSP Gate ori; job queue diagnostics identify possible stalled/missed runs. Added codeunits 73741120, 73741131–73741134 and 73741144–73741147 (message implementations), 73741148 (reader), 73741140 (contract chapters), and test codeunit 98423. Cloud-unavailable table sizes, unpublished installation details and retention logs are reported explicitly; no Admin Center calls.
- `CSP.MissingIndexes.Get` (story #7): read-only message type that returns the SQL missing-index suggestions of the Database Missing Indexes page (virtual table 2000000236), highest estimated benefit first, with optional `tableName`, `extensionId` and `top` (1-1000, default 100). Gated by CSP Gate ori (hidden and refused with PermissionDenied for non-CSP users). Never creates an index. Objects: codeunit 73741138 CSP Missing Indexes Get, enum value 73741138; BIFROST CSPRead ori and BIFROST CSP ori grant the codeunit and read on Database Missing Indexes. Test codeunit 98438 CSP Missing Indexes Tst.
- `CSP.UserPermissions.Get` (#5): read effective permissions for a user and company, with permission-set, security-group, inherent and entitlement sources for a selected object. Preserves the CSP gate and Microsoft's administrator check for viewing another user. Adds bounded object pagination, bilingual discovery/errors and full contract help. Objects: codeunit 73741130 CSP User Permissions Get ori; test codeunit 98430 CSP User Permissions Tst ori.
- Change-request staging v2 (CSP#15, first slice): `Validate` is a dry-run that checks the change and returns the before/after lines without writing to any target table; the request becomes **Validated** (status value 5) and an audit row is written. The person who prepared a request can **Cancel** it (status value 6) while it is open. Pending stays the staged, confirmable state (no published enum key renamed); Pending and Validated are both open. A request whose state changed is marked Failed by Validate, an expired one Expired. **Bundles**: change type `Bundle` (value 1) holds up to 5 steps (`{"steps":[{"type":<ordinal>,"payload":{...}}]}`), checks every step first and applies all steps in one transaction, so a failing step rolls back the others; the Failed result and audit row name the step. New **CSP Change Requests** list (Review & Apply) with filters Waiting for a Decision, My Requests and All, a preview FactBox and Validate / Apply / Reject / Cancel Request; the read role sees the list but every decision action is disabled. Validate and Cancel Request were also added to the CSP Change Confirmation page. Audit rows stay append-only (no modify or delete in any CSP role). Objects: codeunits 73741118 CSP Bundle Step Tracker, 73741119 CSP Bundle Applier, page 73741120 CSP Change Requests; enum values CSP Request Status 5 Validated / 6 Cancelled, CSP Audit Event 6 Validated / 7 Cancelled, CSP Change Type 1 Bundle. Tests: codeunit 98409 CSP Staging Tst, table 98408 CSP Test Target Tst, permission set 98410 CSP Read Test. Foundation is unchanged; no message type in this slice.
- `CSP.DatabaseLocks.Get` (#9): gated, bounded read of the public Database Locks snapshot, with stable lock mode/status names, English/Icelandic help, explicit unavailable wait duration and no business-data writes or permission elevation. Added codeunit/message value 73741139 and test codeunit 98439.
- Change requests for CSP operations (CSP#2): a sensitive change is prepared first and applied only when a person chooses Apply on the confirmation page opened from a link. Objects: table 73741109 CSP Change Request, 73741110 CSP Change Audit, 73741111 CSP Change Line (temporary), enums 73741107 CSP Change Type (extensible), 73741108 CSP Request Status, 73741116 CSP Audit Event, interface CSP Change Applier, codeunits 73741112 CSP Change Request Mgt, 73741113 CSP AccessControl Applier (permission set add/remove with the last-SUPER guard and a SUPER/SECURITY warning), 73741117 CSP Change Confirm Runner, pages 73741114 CSP Change Confirm and 73741115 CSP Change Lines. Requests expire after 60 minutes, are one-time use, check a fingerprint of the current state, and write an audit row per decision. A four-eyes option (confirmer differs from requester) exists and is off by default. No message type yet; Foundation is unchanged.
- Support/CSP user gate (story #1): `CSP Gate ori` (73741107) is the one check every CSP message type uses. `IsEnabled` hides the type from Discovery and `RefuseIfNotCsp` refuses a direct call with PermissionDenied (1033 and 1039 texts) unless the user holds `BIFROST CSP ori` or `BIFROST CSPFull ori`.
- Repository scaffold: app registration with Bifröst Foundation, Bifrost CSP permission sets wired into the Foundation Full and Read roles, an empty message type enum extension, a scaffold test, AL-Go CI/CD with COSMO Alpaca, source guards and the AppSource build gate approving Foundation 28.0.20.865.

### Changed
- Main merge: staging codeunits CSP Bundle Step Tracker and CSP Bundle Applier move from 73741118/73741119 to 73741122/73741123, and CSP Staging Tst moves from 98409 to 98412, resolving collisions with main's request/session readers and request tests. Both behaviours are retained.
- The CSP permission sets are no longer included in the Foundation Full and Read roles (permission set extensions 73741104 and 73741105 removed): ordinary users get no CSP operation.

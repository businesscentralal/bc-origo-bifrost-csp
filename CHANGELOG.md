# Changelog

All notable changes to Bifrost CSP are documented here.

## [Unreleased]

### Fixed
- Apply on the CSP Change Confirmation page runs under BIFROST CSP ori: that set now grants codeunit 73741117 CSP Change Confirm Runner. BIFROST CSPRead ori does not include BIFROST CSP ori, so it can read change requests but cannot prepare or confirm them. BIFROST CSPFull ori includes both. An Access Control scope is stored as the Access Control Scope option (System or Tenant). Access-control tests create disabled users and roll each test back, so they stay inside the AL-Go container license of 10 full users.

### Added
- CSP.ChangeRequest.Get (CSP#4): a Support/CSP user reads the status of one prepared change request (Pending, Applied, Rejected, Expired or Failed). A pending request past its expiry is reported as Expired and the stored row is not changed. The call writes nothing. It is hidden and refused unless the user holds BIFROST CSP ori or BIFROST CSPFull ori. Object: codeunit 73741118 CSP Request Get Impl. Enum extension 73741106 CSP Message Type gains value 73741118. Test codeunit CSP Request Get Tst ori moved from 98408 to 98409 at the main merge (98408 is CSP Test Gate User ori from story #14).
- Access gate also allows `SUPER` (story #14): `CSP Gate ori` (73741107) now passes a user holding the `SUPER` permission set for all companies (blank company, scope System), as well as `BIFROST CSP ori` / `BIFROST CSPFull ori`. A company-limited `SUPER` and `SUPER (DATA)` do not pass. New procedure `GetRoute` returns `CSP set` or `SUPER`; new field 7 `Gate Route` on table 73741110 CSP Change Audit records it. The refusal text, expected text and nextStep (1033 and 1039) name all three ways to get access.
- `CSP.DatabaseLocks.Get` (#9): gated, bounded read of the public Database Locks snapshot, with stable lock mode/status names, English/Icelandic help, explicit unavailable wait duration and no business-data writes or permission elevation. Added codeunit/message value 73741139 and test codeunit 98439.
- Change requests for CSP operations (CSP#2): a sensitive change is prepared first and applied only when a person chooses Apply on the confirmation page opened from a link. Objects: table 73741109 CSP Change Request, 73741110 CSP Change Audit, 73741111 CSP Change Line (temporary), enums 73741107 CSP Change Type (extensible), 73741108 CSP Request Status, 73741116 CSP Audit Event, interface CSP Change Applier, codeunits 73741112 CSP Change Request Mgt, 73741113 CSP AccessControl Applier (permission set add/remove with the last-SUPER guard and a SUPER/SECURITY warning), 73741117 CSP Change Confirm Runner, pages 73741114 CSP Change Confirm and 73741115 CSP Change Lines. Requests expire after 60 minutes, are one-time use, check a fingerprint of the current state, and write an audit row per decision. A four-eyes option (confirmer differs from requester) exists and is off by default. No message type yet; Foundation is unchanged.
- Support/CSP user gate (story #1): `CSP Gate ori` (73741107) is the one check every CSP message type uses. `IsEnabled` hides the type from Discovery and `RefuseIfNotCsp` refuses a direct call with PermissionDenied (1033 and 1039 texts) unless the user holds `BIFROST CSP ori` or `BIFROST CSPFull ori`.
- Repository scaffold: app registration with Bifröst Foundation, Bifrost CSP permission sets wired into the Foundation Full and Read roles, an empty message type enum extension, a scaffold test, AL-Go CI/CD with COSMO Alpaca, source guards and the AppSource build gate approving Foundation 28.0.20.865.

### Changed
- The CSP permission sets are no longer included in the Foundation Full and Read roles (permission set extensions 73741104 and 73741105 removed): ordinary users get no CSP operation.

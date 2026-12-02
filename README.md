# Bifröst CSP

**App name:** Bifrost CSP
**Publisher:** Origo — **Version:** 28.0.0.0 — **Target:** Cloud (BC 28.0, runtime 17.0)
**App ID:** `8f42bceb-ae75-4611-b786-3775d870a86c` — **Test app ID:** `70caae4d-a6b2-4d94-9145-1440168ae2c0`
**Object ID range:** 73741100–73741149 (tests 98400–98499) — **Namespace:** `Origo.Bifrost.CSP`

Bifrost CSP brings partner support and Microsoft Cloud Solution Provider (CSP) work into Bifröst message types,
together with the approvals that support and CSP requests need. Approvals live in this app, not in Bifröst
Foundation, and are not added to general data or to posting and statements.

**Status:** support/CSP access gate, staged change confirmation, and permission diagnostics.

Foundation discovers this app on **Bifrost Setup** through its application registry. Assign `BIFROST CSP ori`,
`BIFROST CSPFull ori` or `BIFROST CSPRead ori` directly. The Foundation Full and Read roles do not include them.
Holding `BIFROST CSP ori` or `BIFROST CSPFull ori` makes the user a Support/CSP user. A user holding `SUPER` for all companies is a Support/CSP user too (a company-limited `SUPER` and `SUPER (DATA)` are not). In SaaS, delegated admins normally arrive with `SUPER`; Helpdesk-plan users do not. The gate only allows staging and reading; applying a change still needs the applier's own permissions, and the audit row records the route (`CSP set` or `SUPER`). `BIFROST CSPRead ori` can read
change requests only and does not include `BIFROST CSP ori`. Prepare and confirm, including the confirmation page,
are granted by `BIFROST CSP ori`, which `BIFROST CSPFull ori` includes.
Help: https://docs.bifrost.origo.is/en-us/csp/. The object allocation is
recorded in [.claude/CLAUDE.md](.claude/CLAUDE.md).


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

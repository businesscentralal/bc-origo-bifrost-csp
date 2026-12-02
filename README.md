# Bifröst CSP

**App name:** Bifrost CSP
**Publisher:** Origo — **Version:** 28.0.0.0 — **Target:** Cloud (BC 28.0, runtime 17.0)
**App ID:** `8f42bceb-ae75-4611-b786-3775d870a86c` — **Test app ID:** `70caae4d-a6b2-4d94-9145-1440168ae2c0`
**Object ID range:** 73741100–73741149 (tests 98400–98499) — **Namespace:** `Origo.Bifrost.CSP`

Bifrost CSP brings partner support and Microsoft Cloud Solution Provider (CSP) work into Bifröst message types,
together with the approvals that support and CSP requests need. Approvals live in this app, not in Bifröst
Foundation, and are not added to general data or to posting and statements.

**Status:** CSP.ChangeRequest.Get reads the status of a prepared change request. Further message types are built from stories in this repository.

Foundation discovers this app on **Bifrost Setup** through its application registry. Assign `BIFROST CSP ori`,
`BIFROST CSPFull ori` or `BIFROST CSPRead ori` directly. The Foundation Full and Read roles do not include them.
Holding `BIFROST CSP ori` or `BIFROST CSPFull ori` makes the user a Support/CSP user. A user holding `SUPER` for all companies is a Support/CSP user too (a company-limited `SUPER` and `SUPER (DATA)` are not). In SaaS, delegated admins normally arrive with `SUPER`; Helpdesk-plan users do not. The gate only allows staging and reading; applying a change still needs the applier's own permissions, and the audit row records the route (`CSP set` or `SUPER`). `BIFROST CSPRead ori` can read
change requests only and does not include `BIFROST CSP ori`. Prepare and confirm, including the confirmation page,
are granted by `BIFROST CSP ori`, which `BIFROST CSPFull ori` includes.
Help: https://docs.bifrost.origo.is/en-us/csp/. The object allocation is
recorded in [.claude/CLAUDE.md](.claude/CLAUDE.md).

# Bifröst CSP

**App name:** Bifrost CSP
**Publisher:** Origo — **Version:** 28.0.0.0 — **Target:** Cloud (BC 28.0, runtime 17.0)
**App ID:** `8f42bceb-ae75-4611-b786-3775d870a86c` — **Test app ID:** `70caae4d-a6b2-4d94-9145-1440168ae2c0`
**Object ID range:** 73741100–73741149 (tests 98400–98499) — **Namespace:** `Origo.Bifrost.CSP`

Bifrost CSP brings partner support and Microsoft Cloud Solution Provider (CSP) work into Bifröst message types,
together with the approvals that support and CSP requests need. Approvals live in this app, not in Bifröst
Foundation, and are not added to general data or to posting and statements.

**Status:** scaffold. The message types are built from stories in this repository.

Foundation discovers this app on **Bifrost Setup** through its application registry. Assign `BIFROST CSP ori`,
`BIFROST CSPFull ori` or `BIFROST CSPRead ori` alongside the appropriate Foundation role; the Foundation Full and
Read roles include the matching CSP set. `BIFROST CSPRead ori` can read change requests only. Prepare and confirm,
including the confirmation page, are granted by `BIFROST CSP ori`, which `BIFROST CSPFull ori` includes.
Help: https://docs.bifrost.origo.is/en-us/csp/. The object allocation is
recorded in [.claude/CLAUDE.md](.claude/CLAUDE.md).

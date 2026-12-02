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
`BIFROST CSPFull ori` or `BIFROST CSPRead ori` directly. The Foundation Full and Read roles do not include them.
Holding `BIFROST CSP ori` or `BIFROST CSPFull ori` makes the user a Support/CSP user. A user holding `SUPER` for all companies is a Support/CSP user too (a company-limited `SUPER` and `SUPER (DATA)` are not). In SaaS, delegated admins normally arrive with `SUPER`; Helpdesk-plan users do not. The gate only allows staging and reading; applying a change still needs the applier's own permissions, and the audit row records the route (`CSP set` or `SUPER`). `BIFROST CSPRead ori` can read
change requests only and does not include `BIFROST CSP ori`. Prepare and confirm, including the confirmation page,
are granted by `BIFROST CSP ori`, which `BIFROST CSPFull ori` includes.
Help: https://docs.bifrost.origo.is/en-us/csp/. The object allocation is
recorded in [.claude/CLAUDE.md](.claude/CLAUDE.md).

## Read environment diagnostics

```json
{"type":"CSP.JobQueue.List","data":{"top":20,"stalledAfterMinutes":30,"missedAfterMinutes":5}}
```

The environment reads use `CSP Gate ori` and the caller's permissions. No target records, settings, permissions or licenses are changed. Descriptions and contract labels are translated into English (1033) and Icelandic (1039). The current Foundation help endpoint deliberately renders contract chapters in English even for LCID 1039; issue #22 AC1 remains pending clarification of this shared behavior.

| Message | Read result |
| --- | --- |
| `CSP.Environment.Get` | Hosting, tenant identifier, versions and session locale/time zone |
| `CSP.Apps.List` | Installed apps, dependencies/dependents and deployment status |
| `CSP.Companies.List` | Company name, display name and evaluation flag |
| `CSP.JobQueue.List` | Jobs, owner, latest run, schedule, errors and warning heuristics |
| `CSP.JobQueueLog.Get` | Recent job log entries and errors |
| `CSP.Features.List` | Feature enablement and per-company data update status |
| `CSP.RetentionPolicies.List` | Enabled policy setup and retention period codes |
| `CSP.TableSizes.Get` | Explicit `NotExposedToCloudAL` availability result |
| `CSP.License.Get` | Plans and assigned user counts |

Use `top` (1–100, default 20), `offset` (0–100000), `nameFilter` (BC filter syntax), and `company` (defaults to current company). Job reads also accept `jobId`. These are observations, not a transactionally consistent snapshot.

Check `partial` and `notAvailable` before interpreting an empty result. Cloud AL cannot reference the raw Table Information table, published-but-uninstalled apps, or retention log internals. Those values are explicitly unavailable. Admin Center-only region, tenant display name, database size and license limits are outside scope. A warning about a potentially stalled job is a heuristic, not proof that its session has stopped.

Example error: `{"status":"Error","code":"InvalidParameter"}` for `{"top":0}`. A user who does not pass the shared gate receives `PermissionDenied`. Related reads for sessions, locks and missing indexes are tracked separately and are not duplicated here.

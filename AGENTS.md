# Bifrost agent instructions

- Namespace: `Origo.Bifrost.CSP` / `Origo.Bifrost.CSP.Test`
- Follow OrigoSoftwareSolutions/bc-dev-standards and `.claude/CLAUDE.md`.
- Permissions: `BIFROST CSP ori` prepares and confirms change requests, including codeunit `CSP Change Confirm Runner ori`.
  Holding `BIFROST CSP ori` or `BIFROST CSPFull ori` makes the user a Support/CSP user for `CSP Gate ori`. A user holding `SUPER` for all companies (Access Control with blank Company Name, scope System) also passes the gate; a company-limited `SUPER` and `SUPER (DATA)` do not (Gunnar D1, 02.12.2026). The gate only lets the user stage and read; apply runs under the applier's own permissions. `CSP Change Audit` records the gate route (`CSP set` or `SUPER`).
  `BIFROST CSPRead ori` is read-only and does not include `BIFROST CSP ori`. `BIFROST CSPFull ori` includes Read and
  `BIFROST CSP ori`. These sets are not included in Foundation's `BIFROST Read ori` or `BIFROST Full ori`. Do not grant
  or read Foundation's `Setup ori` table directly.
- Product and test app Foundation floor is 28.0.26.0 (the `AddApp` overload with `HttpRequired`, CSP#119). CI probes the core `main`
  build `1.0.23.1014` (`latestBuild`), and the AppSource gate approves exactly its package, Foundation 28.0.26.1014. Before the CSP release both go back to the published Foundation 28.0.26.
  `application` floor 28.0.0.0. CodeCop, UICop and AppSourceCop run on app and test app with `failOn: warning`.
- App ID range: `73741100-73741199` (100 IDs; grows upward, ODBC holds 73741260-73741299); test ID range: `98400-98499`.

## Product scope

Support and CSP work, including approvals. The approval part lives in this app, not in Bifröst Foundation; approvals
are not added to general data or to posting/statements. Build only what an open story asks for.

## AppSource build gate

`tools/Assert-AppSourceBuild.ps1` runs from `.AL-Go/PipelineInitialize.ps1`,
`.AL-Go/CompileAppWithBcCompilerFolder.ps1`, `.AL-Go/PostCompileApp.ps1`,
`.AL-Go/PipelineFinalize.ps1` and the Pipeline stage step in `_BuildALGoProject.yaml`. It was
copied from Bifrost Warehouse (ported there from Bifrost Inventory / Bifrost Attachments); see
`tools/AppSourceBuildGate.md`. The Signed stage is deferred (no NAVX trust on hosted runners). Changing the
Foundation floor or the BC artifact needs the pins in `tools/appsource_gate.py`, `tools/stage_foundation_inputs.py`
and `tools/check_build_inputs.py` reviewed together.

## Preserve the Bifrost build pipeline during system updates

Run `tools/Test-BifrostPipeline.ps1` and `tools/Test-SharedAlpacaContainer.ps1` before
opening a pipeline PR; the independent **Bifrost Pipeline Guards** workflow runs both.
AL-Go and Alpaca updates must retain sequential Default/Test builds, filtered container
creation, physical container identity, Test production-app republishing, Default internals
stripping, signing requests, deferred cleanup, merged settings before secrets, and Test-only
upgrade skipping. Keep this repository's app IDs, action versions, dependency settings and
deployment variables. Apply compatible upstream updates and reapply the Bifrost custom blocks
before pushing; do not disable the guard or exclude generated workflows from future updates.

## Message type names

Shipped message type names have exactly three nonempty dot-separated parts: `Domain.Entity.Action`.
Run `tools/Test-MessageTypeNames.ps1 -SelfTest` and `tools/Test-MessageTypeNames.ps1 -AppFolder ./app`.
The shared guard is adopted from Foundation core#1037; test apps are exempt from this naming rule.

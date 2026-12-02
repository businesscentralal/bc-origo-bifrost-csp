namespace Origo.Bifrost.CSP;

using System.Diagnostics;
using System.Environment;

/// <summary>
/// Read-only Bifrost CSP role. It does not include prepare or confirm.
/// Message types add their read permissions here as they are built.
/// </summary>
permissionset 73741103 "BIFROST CSPRead ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP Read', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP (lestur)';
    Permissions =
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = R,
        tabledata "CSP Change Audit ori" = R,
        codeunit "CSP Sessions Get Impl ori" = X,
        tabledata "Active Session" = R,
        tabledata "Database Locks" = R;
}

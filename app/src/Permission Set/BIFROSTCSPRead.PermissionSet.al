namespace Origo.Bifrost.CSP;

using System.Diagnostics;
using System.Environment;

/// <summary>
/// Read-only Bifrost CSP role. It does not include prepare or confirm.
/// CSP.ChangeRequest.Get and CSP.Sessions.Get can be executed, and CSP Gate ori still refuses a caller who does not hold BIFROST CSP ori or BIFROST CSPFull ori.
/// </summary>
permissionset 73741103 "BIFROST CSPRead ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP Read', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP (lestur)';
    Permissions =
        codeunit "CSP Missing Indexes Get ori" = X,
        tabledata "Database Missing Indexes" = R,
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = R,
        tabledata "CSP Change Audit ori" = R,
        codeunit "CSP Sessions Get Impl ori" = X,
        tabledata "Active Session" = R,
        tabledata "Database Locks" = R,
        codeunit "CSP Request Get Impl ori" = X;
}

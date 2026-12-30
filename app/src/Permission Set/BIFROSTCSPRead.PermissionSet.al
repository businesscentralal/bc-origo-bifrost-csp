namespace Origo.Bifrost.CSP;

using System.Diagnostics;
using System.Environment;

/// <summary>
/// Read-only Bifrost CSP role. It can open the CSP Change Requests list, but does not include prepare, validate,
/// confirm or cancel.
/// CSP.ChangeRequest.Get, CSP.ChangeRequests.List, CSP.ChangeAudit.Get and CSP.Sessions.Get can be executed, and CSP Gate ori still refuses a caller who does not hold BIFROST CSP ori or BIFROST CSPFull ori.
/// </summary>
permissionset 73741103 "BIFROST CSPRead ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP Read', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP (lestur)';
    Permissions =
        codeunit "CSP Target Text ori" = X,
        codeunit "CSP Result Text ori" = X,
        codeunit "CSP Recording Get ori" = X,
        codeunit "CSP Recording Analyse ori" = X,
        codeunit "CSP Recording API ori" = X,
        codeunit "CSP Recording Analysis ori" = X,
        codeunit "CSP Recording Contract ori" = X,
        codeunit "CSP Recording Mgt ori" = X,
        codeunit "CSP Recording Access ori" = X,
        tabledata "CSP Recording ori" = R,
        tabledata "CSP Recording Entry ori" = R,
        codeunit "CSP Permission Find Impl ori" = X,
        codeunit "CSP Permission Find Input ori" = X,
        codeunit "CSP Permission Find Reader ori" = X,
        codeunit "CSP Permission Find Help ori" = X,
        table "CSP Permission Candidate ori" = X,
        codeunit "CSP Users List Impl ori" = X,
        codeunit "CSP Perm Sets List ori" = X,
        codeunit "CSP Perm Assign List ori" = X,
        codeunit "CSP Perm Diff Get ori" = X,
        codeunit "CSP Perm Read Helper ori" = X,
        codeunit "CSP Users Get Impl ori" = X,
        codeunit "CSP Dormant Users Impl ori" = X,
        codeunit "CSP User Reader ori" = X,
        codeunit "CSP User Contract ori" = X,
        page "CSP Change Requests ori" = X,
        page "CSP Change Lines ori" = X,
        codeunit "CSP Environment Impl ori" = X,
        codeunit "CSP Apps Impl ori" = X,
        codeunit "CSP Companies Impl ori" = X,
        codeunit "CSP Features Impl ori" = X,
        codeunit "CSP Retention Impl ori" = X,
        codeunit "CSP Table Sizes Impl ori" = X,
        codeunit "CSP License Impl ori" = X,
        codeunit "CSP Usage Limit Get ori" = X,
        codeunit "CSP Environment Reader ori" = X,
        codeunit "CSP Environment Contract ori" = X,
        codeunit "CSP Elevation Mgt ori" = X,
        codeunit "CSP Msg ElevAccess List ori" = X,
        page "CSP Elevated Access ori" = X,
        table "CSP Elevated Access ori" = X,
        tabledata "CSP Elevated Access ori" = R,
        page "CSP Role Templates ori" = X,
        page "CSP Role Template Lines ori" = X,
        tabledata "CSP Role Template ori" = R,
        tabledata "CSP Role Template Line ori" = R,
        codeunit "CSP Missing Indexes Get ori" = X,
        tabledata "Database Missing Indexes" = R,
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = R,
        tabledata "CSP Change Audit ori" = R,
        codeunit "CSP Sessions Get Impl ori" = X,
        tabledata "Active Session" = R,
        tabledata "Database Locks" = R,
        codeunit "CSP Request Get Impl ori" = X,
        codeunit "CSP Requests List Impl ori" = X,
        codeunit "CSP Audit Get Impl ori" = X,
        codeunit "CSP Staging Write Guard ori" = X;
}

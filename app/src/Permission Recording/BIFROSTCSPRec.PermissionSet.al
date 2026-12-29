namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>Allows an ordinary user to record only their own requested task. Does not grant the CSP gate or permission administration.</summary>
permissionset 73741180 "BIFROST CSPRec ori"
{
    Assignable = true;
    Caption = 'Bifrost CSP Recording', MaxLength = 30, Comment = 'is-IS=Bifröst CSP upptaka';
    Permissions =
        table "CSP Recording ori" = X,
        table "CSP Recording Entry ori" = X,
        tabledata "CSP Recording ori" = rim,
        tabledata "CSP Recording Entry ori" = ri,
        tabledata "Tenant Permission Set" = r,
        tabledata "Tenant Permission" = r,
        tabledata "Access Control" = r,
        tabledata User = r,
        codeunit "CSP Recording Mgt ori" = X,
        codeunit "CSP Gate Session ori" = X,
        codeunit "CSP Recorder Session ori" = X,
        codeunit "CSP Recorder Events ori" = X,
        codeunit "Log Activity Permissions" = X,
        page "CSP Recording ori" = X,
        page "CSP Recording Entries ori" = X;
}

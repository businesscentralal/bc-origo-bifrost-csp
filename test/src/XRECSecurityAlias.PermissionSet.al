namespace Origo.Bifrost.CSP.Test;

using System.Security.AccessControl;

/// <summary>Installed permission metadata fixture for recording analysis.</summary>
permissionset 98467 "XREC SecAlias ori"
{
    Assignable = true;
    Caption = 'XREC SecurityAlias', Locked = true;
    Permissions = tabledata "XREC Fallback Tst ori" = R, tabledata "Access Control" = RIMD;
}

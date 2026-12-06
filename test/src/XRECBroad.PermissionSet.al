namespace Origo.Bifrost.CSP.Test;

using System.Security.AccessControl;

/// <summary>Installed permission metadata fixture for recording analysis.</summary>
permissionset 98465 "XREC Broad ori"
{
    Assignable = true;
    Caption = 'XREC Broad', Locked = true;
    Permissions = tabledata "XREC Standard Tst ori" = R, tabledata "XREC Second Tst ori" = R;
}

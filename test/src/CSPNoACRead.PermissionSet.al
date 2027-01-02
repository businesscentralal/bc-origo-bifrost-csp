namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.Apps;
using System.Environment.Configuration;

/// <summary>Platform reads for a caller without direct read of Access Control (issue 202). Use it instead of "CSP Setup Test ori", which grants that read.</summary>
permissionset 98479 "CSP No AC Read ori"
{
    Assignable = true;
    Caption = 'No Access Control read', Locked = true;
    IncludedPermissionSets = "Guided Experience - View";
    Permissions =
        tabledata "NAV App Setting" = r,
        tabledata "NAV App Installed App" = r,
        tabledata "Setup ori" = R;
}

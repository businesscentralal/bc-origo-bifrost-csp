namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.Apps;
using System.Environment.Configuration;

/// <summary>Platform reads for a caller who cannot read Access Control (issue 206), so that the fields from it are absent.</summary>
permissionset 98481 "CSP Help No AC ori"
{
    Assignable = true;
    Caption = 'Help compare without assignments', Locked = true;
    IncludedPermissionSets = "Guided Experience - View";
    Permissions =
        tabledata "NAV App Setting" = r,
        tabledata "NAV App Installed App" = r,
        tabledata "Setup ori" = R;
}

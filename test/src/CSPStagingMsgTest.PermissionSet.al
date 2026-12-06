namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.Apps;
using System.Environment.Configuration;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Test helpers for the restricted staging message tests in 98414: execute on the test codeunit, its probe and the
/// test libraries, plus platform reads. No CSP table data and no product execute: those come from the real roles.
/// </summary>
permissionset 98414 "CSP Stg Msg Test ori"
{
    Assignable = true;
    Caption = 'Staging message test', Locked = true;
    IncludedPermissionSets = "Guided Experience - View";
    Permissions =
        tabledata "NAV App Setting" = r,
        tabledata "NAV App Installed App" = r,
        tabledata "Setup ori" = R,
        codeunit "CSP Staging Msg Tst ori" = X,
        codeunit "CSP Test Staging Probe ori" = X,
        codeunit "CSP Test Gate User ori" = X,
        codeunit "CSP Test State Tst ori" = X,
        codeunit "CSP Test Applier Tst ori" = X,
        codeunit "Library Assert" = X,
        codeunit "Library - Lower Permissions" = X,
        codeunit "Permissions Mock" = X;
}

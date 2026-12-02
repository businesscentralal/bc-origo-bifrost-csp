namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.Environment.Configuration;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Test helpers for running with only the read role: execute on the test codeunit and libraries, no write on CSP tables.
/// </summary>
permissionset 98410 "CSP Read Test ori"
{
    Assignable = true;
    Caption = 'Staging read test', Locked = true;
    IncludedPermissionSets = "Guided Experience - View";
    Permissions =
        tabledata "NAV App Setting" = r,
        tabledata "Setup ori" = R,
        codeunit "CSP Staging Tst ori" = X,
        codeunit "CSP Test State Tst ori" = X,
        codeunit "Library Assert" = X,
        codeunit "Library - Lower Permissions" = X,
        codeunit "Permissions Mock" = X;
}

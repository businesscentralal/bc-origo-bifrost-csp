namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.Security.AccessControl;
using System.Environment.Configuration;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Test helpers for running with only the read role: execute on the test codeunit and libraries, no write on CSP tables.
/// D365 READ supplies execute on Base Application objects (read-only data): Base Application event subscribers,
/// such as the Change Log subscriber in codeunit 36951 on BC 28.5, run on every insert during the read-role test in 98409.
/// </summary>
permissionset 98410 "CSP Read Test ori"
{
    Assignable = true;
    Caption = 'Staging read test', Locked = true;
    IncludedPermissionSets = "Guided Experience - View", "D365 READ";
    Permissions =
        tabledata "NAV App Setting" = r,
        tabledata "Setup ori" = R,
        codeunit "CSP Staging Tst ori" = X,
        codeunit "CSP Target Text Tst ori" = X,
        codeunit "CSP Result Text Tst ori" = X,
        codeunit "CSP Test State Tst ori" = X,
        codeunit "Library Assert" = X,
        codeunit "Library - Lower Permissions" = X,
        codeunit "Permissions Mock" = X;
}

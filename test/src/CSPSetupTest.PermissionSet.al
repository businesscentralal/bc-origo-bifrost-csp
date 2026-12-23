namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Apps;
using System.Security.AccessControl;
using System.Diagnostics;
using System.Environment.Configuration;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Supplies platform reads and execute on the test codeunits and libraries for the restricted tests.
/// Product execute and administrator permissions must come from the real product roles.
/// </summary>
permissionset 98401 "CSP Setup Test ori"
{
    Assignable = true;
    Caption = 'Setup test platform', Locked = true;
    IncludedPermissionSets = "Guided Experience - View";
    Permissions =
        codeunit "CSP User Reads Tst ori" = X,
        tabledata "NAV App Setting" = r,
        tabledata "NAV App Installed App" = r,
        tabledata "Setup ori" = R,
        tabledata "CSP Change Request ori" = RIMD,
        tabledata "CSP Change Audit ori" = RIMD,
        codeunit "CSP Scaffold Tst ori" = X,
        codeunit "CSP Gate Tst ori" = X,
        codeunit "CSP Environment Tst ori" = X,
        codeunit "CSP Change Request Tst ori" = X,
        codeunit "CSP AccessControl Tst ori" = X,
        codeunit "CSP Sessions Get Tst ori" = X,
        codeunit "CSP Request Get Tst ori" = X,
        codeunit "CSP Staging Msg Tst ori" = X,
        codeunit "CSP Test Staging Probe ori" = X,
        codeunit "CSP Test State Tst ori" = X,
        codeunit "CSP Test Applier Tst ori" = X,
        codeunit "CSP Staging Tst ori" = X,
        tabledata "CSP Test Target Tst ori" = RIMD,
        codeunit "CSP User Mgmt Tst ori" = X,
        codeunit "CSP Maintenance Tst ori" = X,
        codeunit "CSP Maintenance Msg Tst ori" = X,
        tabledata "CSP Change Step ori" = RIMD,
        tabledata "Access Control" = R,
        codeunit "CSP Test Gate User ori" = X,
        codeunit "CSP Gate Session ori" = X,
        codeunit "CSP Missing Indexes Tst ori" = X,
        codeunit "CSP Usage Limit Tst ori" = X,
        codeunit "Library Assert" = X,
        codeunit "Library - Lower Permissions" = X,
        codeunit "Permissions Mock" = X;
}

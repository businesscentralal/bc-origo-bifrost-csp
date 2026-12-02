namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.Diagnostics;
using System.Environment.Configuration;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Supplies platform reads and execute on the test codeunits and libraries for the restricted tests.
/// Product execute and administrator permissions must come from the real product roles.
/// D365 READ supplies execute on Base Application objects (read-only data): Base Application event subscribers,
/// such as the Change Log subscriber in codeunit 36951 on BC 28.5, run on every insert during the restricted tests.
/// </summary>
permissionset 98401 "CSP Setup Test ori"
{
    Assignable = true;
    Caption = 'Setup test platform', Locked = true;
    IncludedPermissionSets = "Guided Experience - View", "D365 READ";
    Permissions =
        tabledata "NAV App Setting" = r,
        tabledata "Setup ori" = R,
        tabledata "CSP Change Request ori" = RIMD,
        tabledata "CSP Change Audit ori" = RIMD,
        codeunit "CSP Scaffold Tst ori" = X,
        codeunit "CSP Gate Tst ori" = X,
        codeunit "CSP Change Request Tst ori" = X,
        codeunit "CSP AccessControl Tst ori" = X,
        codeunit "CSP Test State Tst ori" = X,
        codeunit "CSP Test Applier Tst ori" = X,
        codeunit "CSP Staging Tst ori" = X,
        tabledata "CSP Test Target Tst ori" = RIMD,
        tabledata "Access Control" = RIMD,
        codeunit "CSP Test Gate User ori" = X,
        codeunit "Library Assert" = X,
        codeunit "Library - Lower Permissions" = X,
        codeunit "Permissions Mock" = X;
}

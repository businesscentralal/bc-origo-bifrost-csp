namespace Origo.Bifrost.CSP;

using System.Diagnostics;
using System.DataAdministration;
using System.Environment;
using System.Environment.Configuration;

/// <summary>
/// Grants prepare, validate, confirm and cancel for CSP change requests, including the confirmation page, its runner,
/// the CSP Change Requests list and bundles, plus reads for CSP read message types.
/// Audit rows can be read and inserted, never modified or deleted.
/// Holding this set (or BIFROST CSPFull ori) makes a user a Support/CSP user for the CSP Gate ori.
/// BIFROST CSPRead ori does not include this set. It is not included in the Foundation Read or Full roles.
/// </summary>
permissionset 73741101 "BIFROST CSP ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP';
    Permissions =
        codeunit "CSP Permission Find Impl ori" = X,
        codeunit "CSP Permission Find Input ori" = X,
        codeunit "CSP Permission Find Reader ori" = X,
        codeunit "CSP Permission Find Help ori" = X,
        table "CSP Permission Candidate ori" = X,
        codeunit "CSP Users List Impl ori" = X,
        codeunit "CSP Users Get Impl ori" = X,
        codeunit "CSP Dormant Users Impl ori" = X,
        codeunit "CSP User Reader ori" = X,
        codeunit "CSP User Contract ori" = X,
        codeunit "CSP Environment Impl ori" = X,
        codeunit "CSP Apps Impl ori" = X,
        codeunit "CSP Companies Impl ori" = X,
        codeunit "CSP Job Queue Impl ori" = X,
        codeunit "CSP Job Queue Log Impl ori" = X,
        codeunit "CSP Features Impl ori" = X,
        codeunit "CSP Retention Impl ori" = X,
        codeunit "CSP Table Sizes Impl ori" = X,
        codeunit "CSP License Impl ori" = X,
        codeunit "CSP Environment Reader ori" = X,
        codeunit "CSP Environment Contract ori" = X,
        codeunit "CSP Registration ori" = X,
        codeunit "CSP User Permissions Get ori" = X,
        codeunit "CSP Eff Perm Check ori" = X,
        codeunit "CSP Database Locks Impl ori" = X,
        codeunit "CSP Change Request Mgt ori" = X,
        codeunit "CSP AccessControl Applier ori" = X,
        codeunit "CSP Change Confirm Runner ori" = X,
        codeunit "CSP Bundle Applier ori" = X,
        codeunit "CSP Bundle Step Tracker ori" = X,
        codeunit "CSP AccessCtrl Prepare ori" = X,
        codeunit "CSP Elevation Mgt ori" = X,
        codeunit "CSP Elevation Expiry ori" = X,
        codeunit "CSP Msg ElevAccess List ori" = X,
        page "CSP Elevated Access ori" = X,
        table "CSP Elevated Access ori" = X,
        tabledata "CSP Elevated Access ori" = RIMD,
        codeunit "CSP Missing Indexes Get ori" = X,
        tabledata "Database Missing Indexes" = R,
        codeunit "CSP Request Get Impl ori" = X,
        codeunit "CSP User Helper ori" = X,
        codeunit "CSP User State Applier ori" = X,
        codeunit "CSP User Settings Applier ori" = X,
        codeunit "CSP User Copy Applier ori" = X,
        codeunit "CSP User Bulk Applier ori" = X,
        codeunit "CSP Msg Users Prepare ori" = X,
        codeunit "CSP Msg PermSets Prepare ori" = X,
        codeunit "CSP PermSet Applier ori" = X,
        codeunit "CSP Role Template Mgt ori" = X,
        page "CSP Role Templates ori" = X,
        page "CSP Role Template Lines ori" = X,
        table "CSP Role Template ori" = X,
        table "CSP Role Template Line ori" = X,
        tabledata "CSP Role Template ori" = RIMD,
        tabledata "CSP Role Template Line ori" = RIMD,
        codeunit "CSP Offboarding Check ori" = X,
        codeunit "CSP Offboarding Prepare ori" = X,
        codeunit "CSP Offboarding Mgt ori" = X,
        codeunit "CSP Approval Sub Applier ori" = X,
        page "CSP Offboarding Override ori" = X,
        page "CSP Change Steps ori" = X,
        codeunit "CSP JobQ Hold Applier ori" = X,
        codeunit "CSP JobQ Ready Applier ori" = X,
        codeunit "CSP JobQ Restart Applier ori" = X,
        codeunit "CSP JobQ Reassign Applier ori" = X,
        codeunit "CSP JobQ Helper ori" = X,
        codeunit "CSP Msg JobQueue Prepare ori" = X,
        codeunit "CSP Maintenance Prepare ori" = X,
        codeunit "CSP Maintenance Helper ori" = X,
        codeunit "CSP Retention Applier ori" = X,
        codeunit "CSP Feature Applier ori" = X,
        page "CSP Typed Confirm ori" = X,
        table "CSP Change Step ori" = X,
        tabledata "CSP Change Step ori" = RI,
        page "CSP Change Confirm ori" = X,
        page "CSP Change Requests ori" = X,
        page "CSP Change Lines ori" = X,
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = RIM,
        tabledata "CSP Change Audit ori" = RI,
        codeunit "CSP Sessions Get Impl ori" = X,
        tabledata "Active Session" = R,
        tabledata "Database Locks" = R,
        tabledata "Retention Policy Setup" = R,
        tabledata "Retention Period" = R,
        tabledata "Feature Key" = R,
        tabledata "Feature Data Update Status" = R;
}

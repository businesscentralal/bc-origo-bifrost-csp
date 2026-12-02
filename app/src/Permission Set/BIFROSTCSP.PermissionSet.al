namespace Origo.Bifrost.CSP;

/// <summary>
/// Grants prepare, validate, confirm and cancel for CSP change requests, including the confirmation page, its runner,
/// the CSP Change Requests list and bundles. Audit rows can be read and inserted, never modified or deleted.
/// Holding this set (or BIFROST CSPFull ori) makes a user a Support/CSP user for the CSP Gate ori.
/// BIFROST CSPRead ori does not include this set. It is not included in the Foundation Read or Full roles.
/// </summary>
permissionset 73741101 "BIFROST CSP ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP';
    Permissions =
        codeunit "CSP Registration ori" = X,
        codeunit "CSP User Permissions Get ori" = X,
        codeunit "CSP Database Locks Impl ori" = X,
        codeunit "CSP Change Request Mgt ori" = X,
        codeunit "CSP AccessControl Applier ori" = X,
        codeunit "CSP Change Confirm Runner ori" = X,
        codeunit "CSP Bundle Applier ori" = X,
        codeunit "CSP Bundle Step Tracker ori" = X,
        page "CSP Change Confirm ori" = X,
        page "CSP Change Requests ori" = X,
        page "CSP Change Lines ori" = X,
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = RIM,
        tabledata "CSP Change Audit ori" = RI;
}

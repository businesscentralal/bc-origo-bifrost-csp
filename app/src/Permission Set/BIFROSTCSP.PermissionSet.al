namespace Origo.Bifrost.CSP;

/// <summary>
/// Grants prepare and confirm for CSP change requests, including the confirmation page and its runner.
/// The Read role does not include this set. Message types add their own execute permissions here as they are built.
/// </summary>
permissionset 73741101 "BIFROST CSP ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP';
    Permissions =
        codeunit "CSP Registration ori" = X,
        codeunit "CSP Change Request Mgt ori" = X,
        codeunit "CSP AccessControl Applier ori" = X,
        codeunit "CSP Change Confirm Runner ori" = X,
        page "CSP Change Confirm ori" = X,
        page "CSP Change Lines ori" = X,
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = RIM,
        tabledata "CSP Change Audit ori" = RI;
}

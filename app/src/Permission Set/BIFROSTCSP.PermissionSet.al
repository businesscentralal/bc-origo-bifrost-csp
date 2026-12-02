namespace Origo.Bifrost.CSP;

/// <summary>
/// Grants Bifrost CSP execution, including preparing and confirming change requests. Message types add their own permissions here as they are built.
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
        page "CSP Change Confirm ori" = X,
        page "CSP Change Lines ori" = X,
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = RIM,
        tabledata "CSP Change Audit ori" = RI;
}

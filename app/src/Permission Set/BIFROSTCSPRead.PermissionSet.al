namespace Origo.Bifrost.CSP;

/// <summary>
/// Read-only Bifrost CSP role. It does not include prepare or confirm.
/// Message types add their read permissions here as they are built.
/// </summary>
permissionset 73741103 "BIFROST CSPRead ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP Read', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP (lestur)';
    Permissions =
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
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = R,
        tabledata "CSP Change Audit ori" = R;
}

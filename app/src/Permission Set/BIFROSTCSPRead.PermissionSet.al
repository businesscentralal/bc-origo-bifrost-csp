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
        table "CSP Change Request ori" = X,
        table "CSP Change Audit ori" = X,
        tabledata "CSP Change Request ori" = R,
        tabledata "CSP Change Audit ori" = R;
}

namespace Origo.Bifrost.CSP;

/// <summary>
/// Full Bifrost CSP role. Includes the read role; message types add their write permissions here as they are built.
/// </summary>
permissionset 73741102 "BIFROST CSPFull ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP Full', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP (fullt)';
    IncludedPermissionSets = "BIFROST CSPRead ori";
}

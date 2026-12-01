namespace Origo.Bifrost.CSP;

/// <summary>
/// Read-only Bifrost CSP role. Message types add their read permissions here as they are built.
/// </summary>
permissionset 73741103 "BIFROST CSPRead ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP Read', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP (lestur)';
    IncludedPermissionSets = "BIFROST CSP ori";
}

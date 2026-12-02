namespace Origo.Bifrost.CSP;

/// <summary>
/// Full Bifrost CSP role. Includes the read role and prepare and confirm from BIFROST CSP ori.
/// </summary>
permissionset 73741102 "BIFROST CSPFull ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP Full', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP (fullt)';
    IncludedPermissionSets = "BIFROST CSPRead ori", "BIFROST CSP ori";
}

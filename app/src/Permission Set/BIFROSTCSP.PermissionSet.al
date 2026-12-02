namespace Origo.Bifrost.CSP;

/// <summary>
/// Grants Bifrost CSP scaffold execution. Holding this set (or BIFROST CSPFull ori) makes a user a Support/CSP user for the CSP Gate ori. It is not included in the Foundation Read or Full roles.
/// </summary>
permissionset 73741101 "BIFROST CSP ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP';
    Permissions = codeunit "CSP Registration ori" = X;
}

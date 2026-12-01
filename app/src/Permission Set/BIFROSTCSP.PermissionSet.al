namespace Origo.Bifrost.CSP;

/// <summary>
/// Grants Bifrost CSP scaffold execution. Message types add their own permissions here as they are built.
/// </summary>
permissionset 73741101 "BIFROST CSP ori"
{
    Assignable = true;
    Access = Public;
    Caption = 'Bifrost CSP', MaxLength = 30, Comment = 'is-IS=Bifröst - CSP';
    Permissions = codeunit "CSP Registration ori" = X;
}

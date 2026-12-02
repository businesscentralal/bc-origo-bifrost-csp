namespace Origo.Bifrost.CSP;

/// <summary>
/// The kinds of sensitive CSP change that go through a prepare-then-confirm request. Each value names the
/// applier that validates, describes and applies it. Extend this enum to add a change type.
/// </summary>
enum 73741107 "CSP Change Type ori" implements "CSP Change Applier ori"
{
    Extensible = true;

    /// <summary>Adds or removes a user's permission set (Access Control).</summary>
    value(0; AccessControl)
    {
        Caption = 'Access control', Comment = 'is-IS=Aðgangsstýring';
        Implementation = "CSP Change Applier ori" = "CSP AccessControl Applier ori";
    }
    /// <summary>Several steps applied together as one request (for example offboarding). The steps are in the payload.</summary>
    value(1; Bundle)
    {
        Caption = 'Bundle', Comment = 'is-IS=Samsett beiðni';
        Implementation = "CSP Change Applier ori" = "CSP Bundle Applier ori";
    }
}

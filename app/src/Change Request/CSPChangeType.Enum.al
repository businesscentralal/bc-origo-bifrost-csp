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

    /// <summary>Enables or disables a user.</summary>
    value(10; UserState)
    {
        Caption = 'User state', Comment = 'is-IS=Staða notanda';
        Implementation = "CSP Change Applier ori" = "CSP User State Applier ori";
    }

    /// <summary>Changes the settings of a user.</summary>
    value(11; UserSettings)
    {
        Caption = 'User settings', Comment = 'is-IS=Stillingar notanda';
        Implementation = "CSP Change Applier ori" = "CSP User Settings Applier ori";
    }


    /// <summary>Copies permission sets, security groups and settings from a template user.</summary>
    value(13; UserCopy)
    {
        Caption = 'Copy from template user', Comment = 'is-IS=Afrita frá fyrirmyndarnotanda';
        Implementation = "CSP Change Applier ori" = "CSP User Copy Applier ori";
    }

    /// <summary>Several user changes in one request.</summary>
    value(14; UserBulk)
    {
        Caption = 'User bulk change', Comment = 'is-IS=Magnbreyting notenda';
        Implementation = "CSP Change Applier ori" = "CSP User Bulk Applier ori";
    }

    /// <summary>Several steps applied together as one request (for example offboarding). The steps are in the payload.</summary>
    value(1; Bundle)
    {
        Caption = 'Bundle', Comment = 'is-IS=Samsett beiðni';
        Implementation = "CSP Change Applier ori" = "CSP Bundle Applier ori";
    }
}

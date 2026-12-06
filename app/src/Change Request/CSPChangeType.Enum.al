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

    /// <summary>A reviewed offboarding plan, using existing per-step appliers.</summary>
    value(50; Offboarding)
    {
        Caption = 'Offboarding', Comment = 'is-IS=Starfslok';
        Implementation = "CSP Change Applier ori" = "CSP Offboarding Mgt ori";
    }
    /// <summary>Sets an approval substitute in User Setup.</summary>
    value(51; ApprovalSubstitute)
    {
        Caption = 'Approval substitute', Comment = 'is-IS=Staðgengill samþykkjanda';
        Implementation = "CSP Change Applier ori" = "CSP Approval Sub Applier ori";
    }

    /// <summary>Several steps applied together as one request (for example offboarding). The steps are in the payload.</summary>
    value(1; Bundle)
    {
        Caption = 'Bundle', Comment = 'is-IS=Samsett beiðni';
        Implementation = "CSP Change Applier ori" = "CSP Bundle Applier ori";
    }

    /// <summary>Puts job queue entries on hold.</summary>
    value(30; JobQueueHold)
    {
        Caption = 'Job queue: set on hold', Comment = 'is-IS=Verkröð: setja í bið';
        Implementation = "CSP Change Applier ori" = "CSP JobQ Hold Applier ori";
    }

    /// <summary>Sets job queue entries that are on hold to ready.</summary>
    value(31; JobQueueReady)
    {
        Caption = 'Job queue: set ready', Comment = 'is-IS=Verkröð: setja tilbúið';
        Implementation = "CSP Change Applier ori" = "CSP JobQ Ready Applier ori";
    }

    /// <summary>Restarts errored or stalled job queue entries.</summary>
    value(32; JobQueueRestart)
    {
        Caption = 'Job queue: restart', Comment = 'is-IS=Verkröð: endurræsa';
        Implementation = "CSP Change Applier ori" = "CSP JobQ Restart Applier ori";
    }

    /// <summary>Changes the user of job queue entries.</summary>
    value(33; JobQueueReassign)
    {
        Caption = 'Job queue: reassign user', Comment = 'is-IS=Verkröð: breyta notanda';
        Implementation = "CSP Change Applier ori" = "CSP JobQ Reassign Applier ori";
    }

    /// <summary>Enables or disables a retention policy or changes its period. Enabling or shortening is high risk: the next policy run deletes the expired records.</summary>
    value(20; RetentionPolicy)
    {
        Caption = 'Retention policy', Comment = 'is-IS=Varðveislustefna';
        Implementation = "CSP Change Applier ori" = "CSP Retention Applier ori";
    }

    /// <summary>Enables or disables a feature in Feature Management for all users, where Business Central allows it.</summary>
    value(21; FeatureToggle)
    {
        Caption = 'Feature toggle', Comment = 'is-IS=Kveikja eða slökkva á eiginleika';
        Implementation = "CSP Change Applier ori" = "CSP Feature Applier ori";
    }

    /// <summary>Creates, clones or edits a tenant permission set. System and extension permission sets are never edited.</summary>
    value(40; TenantPermissionSet)
    {
        Caption = 'Tenant permission set', Comment = 'is-IS=Heimildasett leigjanda';
        Implementation = "CSP Change Applier ori" = "CSP PermSet Applier ori";
    }
    /// <summary>Customer-side Microsoft 365 wizard, with count observations.</summary>
    value(15; UserSyncM365)
    {
        Caption = 'Update users from Microsoft 365', Comment = 'is-IS=Uppfæra notendur úr Microsoft 365';
        Implementation = "CSP Change Applier ori" = "CSP M365 Sync Applier ori";
    }
}

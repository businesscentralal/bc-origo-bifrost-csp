namespace Origo.Bifrost.CSP;

/// <summary>
/// The language-neutral kind of a change request's Target text. The kind and its string arguments are stored with the
/// request and rendered in the viewer's language. The blank value marks a legacy or free-text request.
/// </summary>
enum 73741110 "CSP Target Kind ori"
{
    Extensible = false;

    /// <summary>Legacy or free text: the stored Target Summary is shown as it is.</summary>
    value(0; " ")
    {
    }
    /// <summary>Retention policy. Argument: table number.</summary>
    value(1; RetentionPolicy)
    {
    }
    /// <summary>Feature toggle. Argument: feature id.</summary>
    value(2; Feature)
    {
    }
    /// <summary>Add a permission set. Arguments: role id, user name.</summary>
    value(3; AccessAdd)
    {
    }
    /// <summary>Remove a permission set. Arguments: role id, user name.</summary>
    value(4; AccessRemove)
    {
    }
    /// <summary>Extend a time-bound permission set. Arguments: role id, user name, end time.</summary>
    value(5; AccessExtend)
    {
    }
    /// <summary>Add a permission set until a time. Arguments: role id, user name, end time.</summary>
    value(6; AccessAddUntil)
    {
    }
    /// <summary>Add a permission set for the default period. Arguments: role id, user name.</summary>
    value(7; AccessAddDefault)
    {
    }
    /// <summary>Role template. Argument: template code.</summary>
    value(8; RoleTemplate)
    {
    }
    /// <summary>Permission clean-up. No arguments.</summary>
    value(9; PermissionCleanup)
    {
    }
    /// <summary>Permission sets aligned with another user. No arguments.</summary>
    value(10; PermissionCompare)
    {
    }
    /// <summary>Tenant permission set. Argument: role id.</summary>
    value(11; TenantPermissionSet)
    {
    }
    /// <summary>Usage limits. No arguments.</summary>
    value(12; UsageLimits)
    {
    }
    /// <summary>Microsoft 365 user sync. No arguments.</summary>
    value(13; M365Sync)
    {
    }
    /// <summary>User state change. No arguments.</summary>
    value(14; UserState)
    {
    }
    /// <summary>User settings change. No arguments.</summary>
    value(15; UserSettings)
    {
    }
    /// <summary>Copy from template user. No arguments.</summary>
    value(16; UserCopy)
    {
    }
    /// <summary>User bulk change. No arguments.</summary>
    value(17; UserBulk)
    {
    }
}

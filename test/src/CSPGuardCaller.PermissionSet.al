namespace Origo.Bifrost.CSP.Test;

using Microsoft.Foundation.AuditCodes;
using Origo.Bifrost;

/// <summary>
/// CSP#180: a user who may call Data.Records.Set and change Reason Code, without execute on the staging write guard.
/// BIFROST API ori grants execute on all codeunits, so the guard is excluded by name.
/// </summary>
permissionset 98476 "CSP Guard Caller ori"
{
    Assignable = true;
    Caption = 'Guard caller', Locked = true;
    IncludedPermissionSets = "BIFROST API ori";
    ExcludedPermissionSets = "CSP Guard Excl ori";
    Permissions =
        tabledata "Reason Code" = RM;
}

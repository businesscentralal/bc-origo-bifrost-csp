namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Includes the matching Bifrost CSP permissions in the Foundation Read role.
/// </summary>
permissionsetextension 73741105 "CSP Read Role ori" extends "BIFROST Read ori"
{
    IncludedPermissionSets = "BIFROST CSPRead ori";
}

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers approved Bifrost CSP message contracts with Foundation.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    /// <summary>Reads effective permissions and their sources without changing access.</summary>
    value(73741130; "CSP.UserPermissions.Get")
    {
        Caption = 'CSP.UserPermissions.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP User Permissions Get ori", "Msg Discovery ori" = "CSP User Permissions Get ori", "Msg Contract ori" = "CSP User Permissions Get ori";
    }
}

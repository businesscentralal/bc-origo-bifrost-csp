namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers the Bifrost CSP message types with Foundation. Keys are the published contract and are never renamed.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    /// <summary>Prepares a permission set add or remove as a change request (CSP#3).</summary>
    value(73741121; "CSP.AccessControl.Prepare")
    {
        Caption = 'CSP.AccessControl.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP AccessCtrl Prepare ori",
                         "Msg Discovery ori" = "CSP AccessCtrl Prepare ori",
                         "Msg Contract ori" = "CSP AccessCtrl Prepare ori";
    }
}

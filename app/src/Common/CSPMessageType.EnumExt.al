namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers the Bifrost CSP message contracts with Foundation. The scaffold has no values yet;
/// the first story adds CSP.* message types here.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    value(73741142; "CSP.Users.Prepare")
    {
        Caption = 'CSP.Users.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Msg Users Prepare ori", "Msg Contract ori" = "CSP Msg Users Prepare ori";
    }
}

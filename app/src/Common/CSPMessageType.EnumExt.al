namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers the Bifrost CSP message contracts with Foundation.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    /// <summary>Reads active sessions. It does not stop a session.</summary>
    value(73741118; "CSP.Sessions.Get")
    {
        Caption = 'CSP.Sessions.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Sessions Get Impl ori",
                          "Msg Discovery ori" = "CSP Sessions Get Impl ori",
                          "Msg Contract ori" = "CSP Sessions Get Impl ori";
    }
}

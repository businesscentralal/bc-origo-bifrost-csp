namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers the Bifrost CSP message contracts with Foundation. Diagnostics run through the shared CSP gate.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    value(73741142; "CSP.Users.Prepare")
    {
        Caption = 'CSP.Users.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Msg Users Prepare ori", "Msg Contract ori" = "CSP Msg Users Prepare ori";
    }
    /// <summary>Reads a bounded snapshot of current database locks.</summary>
    value(73741139; "CSP.DatabaseLocks.Get")
    {
        Caption = 'CSP.DatabaseLocks.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Database Locks Impl ori",
                         "Msg Discovery ori" = "CSP Database Locks Impl ori",
                         "Msg Contract ori" = "CSP Database Locks Impl ori";
    }
}

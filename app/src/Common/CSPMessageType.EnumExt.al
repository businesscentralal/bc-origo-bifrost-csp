namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers the Bifrost CSP message contracts with Foundation. Diagnostics run through the shared CSP gate.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    /// <summary>Reads the status of one prepared CSP change request.</summary>
    value(73741118; "CSP.ChangeRequest.Get")
    {
        Caption = 'CSP.ChangeRequest.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Request Get Impl ori",
                         "Msg Discovery ori" = "CSP Request Get Impl ori",
                         "Msg Contract ori" = "CSP Request Get Impl ori";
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

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers the Bifrost CSP message contracts with Foundation. Every value is gated by CSP Gate ori.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    /// <summary>Reads the SQL missing-index suggestions (story #7).</summary>
    value(73741138; "CSP.MissingIndexes.Get")
    {
        Caption = 'CSP.MissingIndexes.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Missing Indexes Get ori",
                         "Msg Discovery ori" = "CSP Missing Indexes Get ori",
                         "Msg Contract ori" = "CSP Missing Indexes Get ori";
    }
}

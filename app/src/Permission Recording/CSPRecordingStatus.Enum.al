namespace Origo.Bifrost.CSP;

/// <summary>Lifecycle of a user-owned native permission recording.</summary>
enum 73741180 "CSP Recording Status ori"
{
    Extensible = false;
    /// <summary>Requested recording.</summary>
    value(0; Requested) { Caption = 'Requested', Comment = 'is-IS=Óskað'; }
    /// <summary>Recording recording.</summary>
    value(1; Recording) { Caption = 'Recording', Comment = 'is-IS=Upptaka'; }
    /// <summary>Recorded recording.</summary>
    value(2; Recorded) { Caption = 'Recorded', Comment = 'is-IS=Skráð'; }
    /// <summary>Applied recording.</summary>
    value(3; Applied) { Caption = 'Applied', Comment = 'is-IS=Beitt'; }
    /// <summary>Discarded recording.</summary>
    value(4; Discarded) { Caption = 'Discarded', Comment = 'is-IS=Hafnað'; }
}

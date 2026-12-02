namespace Origo.Bifrost.CSP;

/// <summary>The life cycle status of a CSP change request.</summary>
enum 73741108 "CSP Request Status ori"
{
    Extensible = false;

    /// <summary>Staged and waiting for a person to confirm. Confirmable; Validate moves it to Validated.</summary>
    value(0; Pending)
    {
        Caption = 'Pending', Comment = 'is-IS=Í bið';
    }
    /// <summary>Confirmed and applied. One-time use.</summary>
    value(1; Applied)
    {
        Caption = 'Applied', Comment = 'is-IS=Framkvæmd';
    }
    /// <summary>Rejected by a person.</summary>
    value(2; Rejected)
    {
        Caption = 'Rejected', Comment = 'is-IS=Hafnað';
    }
    /// <summary>Not confirmed before the expiry time.</summary>
    value(3; Expired)
    {
        Caption = 'Expired', Comment = 'is-IS=Útrunnin';
    }
    /// <summary>The change could not be applied, or the state changed since it was prepared.</summary>
    value(4; Failed)
    {
        Caption = 'Failed', Comment = 'is-IS=Mistókst';
    }
    /// <summary>The dry-run passed: the change is valid, the state is unchanged and the preview lines were shown. Still confirmable.</summary>
    value(5; Validated)
    {
        Caption = 'Validated', Comment = 'is-IS=Sannreynd';
    }
    /// <summary>Withdrawn by the person who prepared it. Nothing was applied.</summary>
    value(6; Cancelled)
    {
        Caption = 'Cancelled', Comment = 'is-IS=Afturkölluð';
    }
}

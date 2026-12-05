namespace Origo.Bifrost.CSP;

/// <summary>The decisions and outcomes recorded in the CSP change audit.</summary>
enum 73741116 "CSP Audit Event ori"
{
    Extensible = false;

    /// <summary>A request was prepared.</summary>
    value(0; Created)
    {
        Caption = 'Created', Comment = 'is-IS=Stofnuð';
    }
    /// <summary>A person confirmed and the change was applied.</summary>
    value(1; Applied)
    {
        Caption = 'Applied', Comment = 'is-IS=Framkvæmd';
    }
    /// <summary>A person rejected the request.</summary>
    value(2; Rejected)
    {
        Caption = 'Rejected', Comment = 'is-IS=Hafnað';
    }
    /// <summary>The request expired.</summary>
    value(3; Expired)
    {
        Caption = 'Expired', Comment = 'is-IS=Útrunnin';
    }
    /// <summary>The apply failed.</summary>
    value(4; Failed)
    {
        Caption = 'Failed', Comment = 'is-IS=Mistókst';
    }
    /// <summary>A confirmation was refused and the request stays as it was.</summary>
    value(5; Refused)
    {
        Caption = 'Refused', Comment = 'is-IS=Synjað';
    }
    /// <summary>A dry-run passed and the request was marked Validated. Nothing was applied.</summary>
    value(6; Validated)
    {
        Caption = 'Validated', Comment = 'is-IS=Sannreynd';
    }
    /// <summary>The person who prepared the request cancelled it.</summary>
    value(7; Cancelled)
    {
        Caption = 'Cancelled', Comment = 'is-IS=Afturkölluð';
    }

    /// <summary>The applier explicitly overrode checklist blockers with an audit note.</summary>
    value(9; BlockersOverridden)
    {
        Caption = 'Blockers overridden', Comment = 'is-IS=Hindrunum hnekkt';
    }

    /// <summary>A maintenance change is about to be applied: the row carries the value before and after, whether the change can be reversed and the expected number of records affected.</summary>
    value(8; Changed)
    {
        Caption = 'Changed', Comment = 'is-IS=Breytt';
    }
}

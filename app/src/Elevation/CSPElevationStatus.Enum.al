namespace Origo.Bifrost.CSP;

/// <summary>The state of an elevated access record.</summary>
enum 73741109 "CSP Elevation Status ori"
{
    Extensible = false;
    Caption = 'Elevation Status', Comment = 'is-IS=Staða hækkaðs aðgangs';

    /// <summary>The permission set is assigned and has not reached its end time.</summary>
    value(0; Active)
    {
        Caption = 'Active', Comment = 'is-IS=Virkt';
    }
    /// <summary>The end time passed and the pre-approved auto-revoke removed the permission set.</summary>
    value(1; Expired)
    {
        Caption = 'Expired', Comment = 'is-IS=Útrunnið';
    }
    /// <summary>The permission set was removed early by a normal staged request.</summary>
    value(2; Revoked)
    {
        Caption = 'Revoked', Comment = 'is-IS=Afturkallað';
    }
    /// <summary>Replaced by a later record with a new end time.</summary>
    value(3; Extended)
    {
        Caption = 'Extended', Comment = 'is-IS=Framlengt';
    }
}

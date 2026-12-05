namespace Origo.Bifrost.CSP;

/// <summary>Collects the applying user's required reason for accepting remaining offboarding blockers.</summary>
page 73741163 "CSP Offboarding Override ori"
{
    PageType = StandardDialog;
    Caption = 'Override Offboarding Blockers', Comment = 'is-IS=Hnekkja starfslokahindrunum';
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(AuditNote; Note)
            {
                Caption = 'Audit Note', Comment = 'is-IS=Athugasemd í breytingaskrá';
                ToolTip = 'Explain why you accept the remaining blockers. Last-SUPER safety and permissions still apply.', Comment = 'is-IS=Útskýrðu hvers vegna þú samþykkir óleystar hindranir. Vörn síðasta SUPER-notanda og heimildir gilda áfram.';
                MultiLine = true;
                ShowMandatory = true;
            }
        }
    }
    var
        Note: Text[250];

    /// <summary>Returns the note entered by the person applying the request.</summary>
    /// <returns>The required audit reason.</returns>
    internal procedure GetNote(): Text
    begin
        exit(Note);
    end;
}

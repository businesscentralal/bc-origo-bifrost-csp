namespace Origo.Bifrost.CSP;

/// <summary>
/// Asks the approver to type a confirmation text before a high-risk maintenance change is applied, for example the
/// table number of a retention policy that would let records be deleted.
/// </summary>
page 73741101 "CSP Typed Confirm ori"
{
    Caption = 'Confirm a high-risk change', Comment = 'is-IS=Staðfesta breytingu með mikilli áhættu';
    PageType = StandardDialog;
    ContextSensitiveHelpPage = 'typed-confirmation';
    UsageCategory = None;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(InstructionField; InstructionText)
            {
                Caption = 'Warning', Comment = 'is-IS=Viðvörun';
                ToolTip = 'Specifies what the change does and what to type to confirm it.', Comment = 'is-IS=Tilgreinir hvað breytingin gerir og hvað á að slá inn til að staðfesta hana.';
                Editable = false;
                MultiLine = true;
                StyleExpr = 'Unfavorable';
                ShowCaption = false;
            }
            field(TypedField; TypedText)
            {
                Caption = 'Type to confirm', Comment = 'is-IS=Sláðu inn til að staðfesta';
                ToolTip = 'Specifies the confirmation text. Apply runs only when it matches.', Comment = 'is-IS=Tilgreinir staðfestingartextann. Framkvæma keyrir aðeins ef hann passar.';
            }
        }
    }

    var
        InstructionText: Text;
        TypedText: Text;

    /// <summary>Sets the warning shown to the approver.</summary>
    /// <param name="NewInstruction">The warning and what to type.</param>
    procedure SetInstruction(NewInstruction: Text)
    begin
        InstructionText := NewInstruction;
    end;

    /// <summary>Returns the text the approver typed.</summary>
    /// <returns>The typed text.</returns>
    procedure GetTypedText(): Text
    begin
        exit(TypedText);
    end;
}

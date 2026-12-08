namespace Origo.Bifrost.CSP;

/// <summary>Shows the before and after lines of a change request on the confirmation page.</summary>
page 73741115 "CSP Change Lines ori"
{
    Caption = 'Change', Comment = 'is-IS=Breyting';
    PageType = ListPart;
    ContextSensitiveHelpPage = 'change-lines';
    SourceTable = "CSP Change Line ori";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Description; Rec.Description)
                {
                    StyleExpr = LineStyle;
                }
                field(Before; Rec.Before)
                {
                }
                field(After; Rec.After)
                {
                }
            }
        }
    }

    var
        LineStyle: Text;

    /// <summary>Replaces the lines shown.</summary>
    /// <param name="TempLines">The lines to show.</param>
    procedure SetData(var TempLines: Record "CSP Change Line ori" temporary)
    begin
        Rec.Reset();
        Rec.DeleteAll();
        if TempLines.FindSet() then
            repeat
                Rec := TempLines;
                Rec.Insert();
            until TempLines.Next() = 0;
        if Rec.FindFirst() then;
        CurrPage.Update(false);
    end;

    trigger OnAfterGetRecord()
    begin
        if Rec.Warning then
            LineStyle := 'Unfavorable'
        else
            LineStyle := 'Standard';
    end;
}

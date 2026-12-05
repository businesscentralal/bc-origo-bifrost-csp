namespace Origo.Bifrost.CSP;

/// <summary>Read-only outcomes of each step in a bulk or offboarding request.</summary>
page 73741164 "CSP Change Steps ori"
{
    PageType = List;
    Caption = 'CSP Change Step Results', Comment = 'is-IS=Niðurstöður CSP breytingarskrefa';
    SourceTable = "CSP Change Step ori";
    ApplicationArea = All;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Steps)
            {
                field("Step No."; Rec."Step No.") { }
                field("Change Type"; Rec."Change Type") { }
                field(Target; Rec.Target) { }
                field(Status; Rec.Status) { }
                field("Result Text"; Rec."Result Text") { }
            }
        }
    }
}

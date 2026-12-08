namespace Origo.Bifrost.CSP;

/// <summary>Shows object identifiers and recorded native permission levels, without record data.</summary>
page 73741181 "CSP Recording Entries ori"
{
    PageType = ListPart;
    ContextSensitiveHelpPage = 'recorded-permissions';
    SourceTable = "CSP Recording Entry ori";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    Permissions = tabledata "CSP Recording Entry ori" = r;
    Caption = 'Recorded Permissions', Comment = 'is-IS=Skráðar heimildir';
    layout
    {
        area(Content)
        {
            repeater(Entries)
            {
                field("Object Type"; Rec."Object Type") { ApplicationArea = All; }
                field("Object ID"; Rec."Object ID") { ApplicationArea = All; }
                field("Read Permission"; Rec."Read Permission") { ApplicationArea = All; }
                field("Insert Permission"; Rec."Insert Permission") { ApplicationArea = All; }
                field("Modify Permission"; Rec."Modify Permission") { ApplicationArea = All; }
                field("Delete Permission"; Rec."Delete Permission") { ApplicationArea = All; }
                field("Execute Permission"; Rec."Execute Permission") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    var
        Mgt: Codeunit "CSP Recording Mgt ori";
    begin
        Mgt.AssertEntryView(Rec);
    end;
}

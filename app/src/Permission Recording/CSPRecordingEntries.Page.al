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
                field("Object Type"; RecordedObjectType)
                {
                    ApplicationArea = All;
                    Caption = 'Object Type', Comment = 'is-IS=Hlutategund';
                    OptionCaption = 'Table Data,Table,2,Report,4,Codeunit,XMLport,MenuSuite,Page,Query,System', Comment = 'is-IS=Töflugögn,Tafla,2,Skýrsla,4,Kóðaeining,XMLport,MenuSuite,Síða,Fyrirspurn,Kerfi';
                    ToolTip = 'Specifies object type for this recording.', Comment = 'is-IS=Tilgreinir hlutategund fyrir þessa upptöku.';
                }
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
        Mgt.FilterVisibleEntries(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        RecordedObjectType := Rec."Object Type";
    end;

    var
        // The recorder's object type numbers. 2 and 4 are not in use, so their caption is the number itself.
        RecordedObjectType: Option "Table Data","Table","2","Report","4","Codeunit","XMLport","MenuSuite","Page","Query","System";
}

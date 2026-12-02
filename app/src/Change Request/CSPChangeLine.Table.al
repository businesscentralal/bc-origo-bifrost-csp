namespace Origo.Bifrost.CSP;

/// <summary>A before-and-after line that describes a change to the confirming person. Used as a temporary table.</summary>
table 73741111 "CSP Change Line ori"
{
    Caption = 'CSP Change Line', Comment = 'is-IS=CSP breytingarlína';
    DataClassification = SystemMetadata;
    TableType = Temporary;

    fields
    {
        field(1; "Line No."; Integer)
        {
            Caption = 'Line No.', Comment = 'is-IS=Línunúmer';
        }
        field(2; Description; Text[250])
        {
            Caption = 'Description', Comment = 'is-IS=Lýsing';
            ToolTip = 'Specifies what is changed.', Comment = 'is-IS=Tilgreinir hverju er breytt.';
        }
        field(3; Before; Text[250])
        {
            Caption = 'Before', Comment = 'is-IS=Áður';
            ToolTip = 'Specifies the value before the change.', Comment = 'is-IS=Tilgreinir gildið fyrir breytingu.';
        }
        field(4; After; Text[250])
        {
            Caption = 'After', Comment = 'is-IS=Eftir';
            ToolTip = 'Specifies the value after the change.', Comment = 'is-IS=Tilgreinir gildið eftir breytingu.';
        }
        field(5; Warning; Boolean)
        {
            Caption = 'Warning', Comment = 'is-IS=Viðvörun';
            ToolTip = 'Specifies that this line needs extra attention, for example a SUPER or SECURITY grant.', Comment = 'is-IS=Tilgreinir að þessi lína krefjist sérstakrar athygli, til dæmis SUPER eða SECURITY heimild.';
        }
    }

    keys
    {
        key(PK; "Line No.")
        {
            Clustered = true;
        }
    }

    /// <summary>Adds a line.</summary>
    /// <param name="NewDescription">What is changed.</param>
    /// <param name="NewBefore">The value before.</param>
    /// <param name="NewAfter">The value after.</param>
    /// <param name="IsWarning">Whether the line is a warning.</param>
    procedure AddLine(NewDescription: Text; NewBefore: Text; NewAfter: Text; IsWarning: Boolean)
    var
        NextNo: Integer;
    begin
        Reset();
        if FindLast() then
            NextNo := "Line No.";
        Init();
        "Line No." := NextNo + 1;
        Description := CopyStr(NewDescription, 1, MaxStrLen(Description));
        Before := CopyStr(NewBefore, 1, MaxStrLen(Before));
        After := CopyStr(NewAfter, 1, MaxStrLen(After));
        Warning := IsWarning;
        Insert();
    end;
}

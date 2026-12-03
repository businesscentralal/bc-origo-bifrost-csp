namespace Origo.Bifrost.CSP;

/// <summary>One audit row per decision or outcome on a CSP change request.</summary>
table 73741110 "CSP Change Audit ori"
{
    Caption = 'CSP Change Audit', Comment = 'is-IS=CSP breytingarskrá';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.', Comment = 'is-IS=Færslunúmer';
            AutoIncrement = true;
        }
        field(2; "Request Id"; Guid)
        {
            Caption = 'Request Id', Comment = 'is-IS=Auðkenni beiðni';
        }
        field(3; "Audit Event"; Enum "CSP Audit Event ori")
        {
            Caption = 'Event', Comment = 'is-IS=Atburður';
        }
        field(4; "User Id"; Code[50])
        {
            Caption = 'User Id', Comment = 'is-IS=Notandi';
        }
        field(5; "Logged At"; DateTime)
        {
            Caption = 'Logged At', Comment = 'is-IS=Skráð þann';
        }
        field(6; Detail; Text[250])
        {
            Caption = 'Detail', Comment = 'is-IS=Nánar';
        }
        field(7; "Gate Route"; Text[20])
        {
            Caption = 'Gate Route', Comment = 'is-IS=Aðgangsleið';
            ToolTip = 'Specifies why the user passed the CSP gate: CSP set or SUPER. Blank when the user holds neither.', Comment = 'is-IS=Tilgreinir hvers vegna notandinn komst gegnum CSP hliðið: CSP set eða SUPER. Autt þegar notandinn hefur hvorugt.';
        }
        field(8; "Before Value"; Text[250])
        {
            Caption = 'Before', Comment = 'is-IS=Fyrir';
            ToolTip = 'Specifies the value before the change.', Comment = 'is-IS=Tilgreinir gildið fyrir breytinguna.';
        }
        field(9; "After Value"; Text[250])
        {
            Caption = 'After', Comment = 'is-IS=Eftir';
            ToolTip = 'Specifies the value after the change.', Comment = 'is-IS=Tilgreinir gildið eftir breytinguna.';
        }
        field(10; Reversible; Boolean)
        {
            Caption = 'Reversible', Comment = 'is-IS=Afturkræf';
            ToolTip = 'Specifies whether the change can be reversed by a new change.', Comment = 'is-IS=Tilgreinir hvort hægt sé að snúa breytingunni til baka með nýrri breytingu.';
        }
        field(11; "Expected Count"; Integer)
        {
            Caption = 'Expected Count', Comment = 'is-IS=Áætlaður fjöldi';
            ToolTip = 'Specifies the expected number of records the change affects, for example the records a retention policy would delete. -1 means it could not be counted.', Comment = 'is-IS=Tilgreinir áætlaðan fjölda færslna sem breytingin hefur áhrif á, til dæmis færslur sem varðveislustefna myndi eyða. -1 þýðir að ekki tókst að telja.';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(Request; "Request Id")
        {
        }
    }
}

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

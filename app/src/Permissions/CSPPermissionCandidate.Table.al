namespace Origo.Bifrost.CSP;

/// <summary>Temporary ranked permission-set candidates; no persistent data is stored.</summary>
table 73741101 "CSP Permission Candidate ori"
{
    Access = Internal;
    TableType = Temporary;
    DataClassification = SystemMetadata;
    Caption = 'Permission Candidate', Comment = 'is-IS=Aðgangstillaga';
    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.', Comment = 'is-IS=Færslunr.';
        }
        field(2; "Broad"; Boolean)
        {
            Caption = 'Broad', Comment = 'is-IS=Víðtækt';
        }
        field(3; "Excluded"; Boolean)
        {
            Caption = 'Excluded', Comment = 'is-IS=Undanskilið';
        }
        field(4; "Indirect"; Boolean)
        {
            Caption = 'Indirect', Comment = 'is-IS=Óbeint';
        }
        field(5; "Excess Rights"; Integer)
        {
            Caption = 'Excess Rights', Comment = 'is-IS=Umframheimildir';
        }
        field(6; "Object Count"; Integer)
        {
            Caption = 'Object Count', Comment = 'is-IS=Fjöldi hluta';
        }
        field(7; "Other App"; Boolean)
        {
            Caption = 'Other App', Comment = 'is-IS=Annað forrit';
        }
        field(8; "Role ID"; Code[20])
        {
            Caption = 'Role ID', Comment = 'is-IS=Auðkenni heimildasamstæðu';
        }
        field(9; "Payload"; Blob)
        {
            Caption = 'Payload', Comment = 'is-IS=Gögn';
        }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(Ranking; Broad, Excluded, Indirect, "Excess Rights", "Object Count", "Other App", "Role ID", "Entry No.") { }
    }
}

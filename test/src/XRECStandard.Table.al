namespace Origo.Bifrost.CSP.Test;

/// <summary>Object-only fixture for permission recording acceptance tests.</summary>
table 98464 "XREC Standard Tst ori"
{
    DataClassification = SystemMetadata;
    Caption = 'XREC Standard', Locked = true;
    fields
    {
        field(1; "Entry No."; Integer) { Caption = 'Entry No.', Locked = true; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

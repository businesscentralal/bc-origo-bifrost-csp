namespace Origo.Bifrost.CSP.Test;

/// <summary>Object-only fixture for permission recording acceptance tests.</summary>
table 98466 "XREC Second Tst ori"
{
    DataClassification = SystemMetadata;
    Caption = 'XREC Second', Locked = true;
    fields
    {
        field(1; "Entry No."; Integer) { Caption = 'Entry No.', Locked = true; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}

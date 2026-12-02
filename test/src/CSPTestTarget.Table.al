namespace Origo.Bifrost.CSP.Test;

/// <summary>The target table the test applier writes to, so tests can prove what was and was not written.</summary>
table 98408 "CSP Test Target Tst ori"
{
    Caption = 'CSP Test Target', Locked = true;
    DataClassification = SystemMetadata;
    ReplicateData = false;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.', Locked = true;
            AutoIncrement = true;
        }
        field(2; Value; Integer)
        {
            Caption = 'Value', Locked = true;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}

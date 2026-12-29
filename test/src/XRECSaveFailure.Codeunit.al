namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>Bound only by the retry test: the save of a recording fails after its first entry is inserted (CSP#185).</summary>
codeunit 98477 "XREC Save Failure ori"
{
    EventSubscriberInstance = Manual;
    var
        Rows: Integer;
        FailureErr: Label 'XREC simulated save failure', Locked = true;

    /// <summary>Returns the number of entries inserted before the failure.</summary>
    procedure InsertedRows(): Integer
    begin
        exit(Rows);
    end;

    [EventSubscriber(ObjectType::Table, Database::"CSP Recording Entry ori", 'OnAfterInsertEvent', '', false, false)]
    local procedure FailAfterFirstEntry()
    begin
        Rows += 1;
        Error(FailureErr);
    end;
}

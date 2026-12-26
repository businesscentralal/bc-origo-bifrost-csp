namespace Origo.Bifrost.CSP;

/// <summary>
/// Page background task that counts the records an enabled retention policy would let the next policy run delete.
/// The count can take minutes on a large table, so the pages that show a request run it here and stay usable.
/// Parameter: the request id. Result: the count, or -1 when the records cannot be counted.
/// </summary>
codeunit 73741128 "CSP Retention Count Task ori"
{
    Access = Internal;

    var
        RequestIdTok: Label 'requestId', Locked = true;
        ExpectedCountTok: Label 'expectedCount', Locked = true;

    trigger OnRun()
    var
        Request: Record "CSP Change Request ori";
        RetentionApplier: Codeunit "CSP Retention Applier ori";
        Results: Dictionary of [Text, Text];
        RequestId: Guid;
    begin
        Evaluate(RequestId, Page.GetBackgroundParameters().Get(RequestIdTok));
        Request.Get(RequestId);
        Results.Add(ExpectedCountTok, Format(RetentionApplier.GetExpectedCount(Request), 0, 9));
        Page.SetBackgroundTaskResult(Results);
    end;

    /// <summary>Returns the parameters that start the task for one request.</summary>
    /// <param name="RequestId">The request.</param>
    /// <returns>The task parameters.</returns>
    procedure GetParameters(RequestId: Guid) Parameters: Dictionary of [Text, Text]
    begin
        Parameters.Add(RequestIdTok, Format(RequestId));
    end;

    /// <summary>Reads the count from the task result.</summary>
    /// <param name="Results">The task result.</param>
    /// <returns>The count, or -1 when the result has none.</returns>
    procedure GetExpectedCount(Results: Dictionary of [Text, Text]) ExpectedCount: Integer
    var
        CountText: Text;
    begin
        if Results.Get(ExpectedCountTok, CountText) then
            if Evaluate(ExpectedCount, CountText, 9) then
                exit(ExpectedCount);
        exit(-1);
    end;

    /// <summary>Returns how long the task may run: the platform maximum of ten minutes.</summary>
    /// <returns>The timeout in milliseconds.</returns>
    procedure GetTimeout(): Integer
    begin
        exit(600000);
    end;
}

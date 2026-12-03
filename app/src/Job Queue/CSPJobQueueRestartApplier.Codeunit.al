namespace Origo.Bifrost.CSP;

using System.Threading;

/// <summary>
/// Restarts errored or stalled job queue entries: the error is reset and the entry is scheduled to run again. Payload: <c>entryId</c> or <c>entryIds</c> (1 to 50 entries in Error, or In Process for more than 24 hours).
/// Applying a second time is refused, because the entry no longer has the required status.
/// </summary>
codeunit 73741103 "CSP JobQ Restart Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        JobHelper: Codeunit "CSP JobQ Helper ori";
        WrongStatusErr: Label 'Job queue entry "%1" has status %2 and cannot be changed this way.', Comment = '%1 = description, %2 = status, is-IS=Verkraðarfærsla "%1" er með stöðuna %2 og því ekki hægt að breyta henni svona.';

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Entry: Record "Job Queue Entry";
        Payload: JsonObject;
        Ids: List of [Guid];
        Id: Guid;
    begin
        Payload := Request.GetPayload();
        JobHelper.GetIds(Payload, Ids);
        foreach Id in Ids do begin
            JobHelper.GetEntry(Id, Entry);
            if not Allowed(Entry) then
                Error(WrongStatusErr, Entry.Description, Format(Entry.Status));
        end;
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    begin
        JobHelper.CheckCanModify();
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    begin
        exit(JobHelper.Fingerprint(Request.GetPayload()));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Entry: Record "Job Queue Entry";
        Payload: JsonObject;
        Ids: List of [Guid];
        Id: Guid;
    begin
        Payload := Request.GetPayload();
        JobHelper.GetIds(Payload, Ids);
        foreach Id in Ids do begin
            JobHelper.GetEntry(Id, Entry);
            JobHelper.DescribeStatus(Entry, Format(Entry.Status::Ready), Lines);
        end;
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Entry: Record "Job Queue Entry";
        Payload: JsonObject;
        Ids: List of [Guid];
        Id: Guid;
    begin
        Payload := Request.GetPayload();
        JobHelper.GetIds(Payload, Ids);
        foreach Id in Ids do begin
            JobHelper.GetEntry(Id, Entry);
            if not Allowed(Entry) then
                Error(WrongStatusErr, Entry.Description, Format(Entry.Status));
            Entry.Restart();
        end;
    end;

    local procedure Allowed(Entry: Record "Job Queue Entry"): Boolean
    begin
        if Entry.Status = Entry.Status::Error then
            exit(true);
        exit((Entry.Status = Entry.Status::"In Process") and (Entry."Last Ready State" < CurrentDateTime() - 86400000));
    end;
}

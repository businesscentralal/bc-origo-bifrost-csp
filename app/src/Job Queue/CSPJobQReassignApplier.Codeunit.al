namespace Origo.Bifrost.CSP;

using System.Threading;

/// <summary>
/// Changes the user a job queue entry runs as. Payload: <c>entryId</c> or <c>entryIds</c> and <c>userId</c> (the user name of the new owner). Entries that are In Process are refused.
/// Applying a second time is refused, because the entry no longer has the required status.
/// </summary>
codeunit 73741110 "CSP JobQ Reassign Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        JobHelper: Codeunit "CSP JobQ Helper ori";
        WrongStatusErr: Label 'Job queue entry "%1" has status %2 and cannot be changed this way.', Comment = '%1 = description, %2 = status, is-IS=Verkraðarfærsla "%1" er með stöðuna %2 og því ekki hægt að breyta henni svona.';
        SameUserErr: Label 'Job queue entry "%1" already runs as %2.', Comment = '%1 = description, %2 = user, is-IS=Verkraðarfærsla "%1" keyrir þegar sem %2.';

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Entry: Record "Job Queue Entry";
        Payload: JsonObject;
        Ids: List of [Guid];
        Id: Guid;
        NewUser: Text;
    begin
        Payload := Request.GetPayload();
        JobHelper.GetIds(Payload, Ids);
        NewUser := JobHelper.GetNewUser(Payload);
        foreach Id in Ids do begin
            JobHelper.GetEntry(Id, Entry);
            if not Allowed(Entry, NewUser) then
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
            JobHelper.DescribeReassign(Entry, JobHelper.GetNewUser(Payload), Lines);
        end;
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Entry: Record "Job Queue Entry";
        Payload: JsonObject;
        Ids: List of [Guid];
        Id: Guid;
        NewUser: Text;
    begin
        Payload := Request.GetPayload();
        JobHelper.GetIds(Payload, Ids);
        NewUser := JobHelper.GetNewUser(Payload);
        foreach Id in Ids do begin
            JobHelper.GetEntry(Id, Entry);
            if not Allowed(Entry, NewUser) then
                Error(WrongStatusErr, Entry.Description, Format(Entry.Status));
            Entry.Validate("User ID", CopyStr(NewUser, 1, MaxStrLen(Entry."User ID")));
            Entry.Modify(true);
        end;
    end;

    local procedure Allowed(Entry: Record "Job Queue Entry"; NewUser: Text): Boolean
    begin
        if Entry.Status = Entry.Status::"In Process" then
            exit(false);
        if UpperCase(Entry."User ID") = UpperCase(NewUser) then
            Error(SameUserErr, Entry.Description, NewUser);
        exit(true);
    end;
}

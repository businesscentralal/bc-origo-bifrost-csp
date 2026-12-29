namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>Captures native recorder output for its target user; never assigns a permission set.</summary>
codeunit 73741183 "CSP Recording Mgt ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Recording ori" = rim,
                  tabledata "CSP Recording Entry ori" = ri,
                  tabledata "Tenant Permission Set" = r,
                  tabledata "Access Control" = r;
    var
        OwnerErr: Label 'Only the requested user can record this task, in the requested company.', Comment = 'is-IS=Aðeins umbeðinn notandi getur tekið upp þetta verkefni í umbeðnu fyrirtæki.';
        StateErr: Label 'This action is not available for the current recording state.', Comment = 'is-IS=Þessi aðgerð er ekki tiltæk í núverandi stöðu upptöku.';
        TooManyErr: Label 'The recording contains more than 2000 objects. Record a smaller task.', Comment = 'is-IS=Upptakan inniheldur fleiri en 2000 hluti. Taktu upp minna verkefni.';
        AccessErr: Label 'You cannot view this recording.', Comment = 'is-IS=Þú mátt ekki skoða þessa upptöku.';
        NameErr: Label 'No free permission-set name is available for this user today.', Comment = 'is-IS=Ekkert laust heiti heimildasamstæðu er tiltækt fyrir þennan notanda í dag.';

    /// <summary>Creates only a recording request. The caller must already have passed the CSP gate.</summary>
    internal procedure Prepare(TargetUser: Record User; RequestedCompany: Text[30]; TaskDescription: Text[250]; var Recording: Record "CSP Recording ori")
    var
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        if not Gate.IsEnabled(GateSession.Get()) then
            Error(AccessErr);
        Recording.Init();
        Recording.Id := CreateGuid();
        Recording."User Security ID" := TargetUser."User Security ID";
        Recording."Company Name" := RequestedCompany;
        Recording."Task Description" := TaskDescription;
        Recording."Requested At" := CurrentDateTime();
        Recording."Draft Role ID" := AvailableRoleId(TargetUser);
        Recording.Insert(true);
    end;

    /// <summary>Restricts the page to the owner unless the current user passes the CSP gate.</summary>
    internal procedure FilterVisible(var Recording: Record "CSP Recording ori")
    var
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        if Gate.IsEnabled(GateSession.Get()) then
            exit;
        Recording.FilterGroup(2);
        Recording.SetRange("User Security ID", UserSecurityId());
        Recording.FilterGroup(0);
    end;

    /// <summary>Starts only the target user's current session. The user must finish in this session.</summary>
    internal procedure Start(var Recording: Record "CSP Recording ori")
    var
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        Recording.Get(Recording.Id);
        AssertOwner(Recording);
        Recording.TestField(Status, Recording.Status::Requested);
        Recording.Status := Recording.Status::Recording;
        Recording.Modify(true);
        RecorderSession.Start(Recording.Id);
    end;

    /// <summary>
    /// Saves the recorded objects and rights as entries and sets the state. Writes to no table outside this app.
    /// When the save fails, the captured entries stay in the session and the user can stop again.
    /// </summary>
    internal procedure Stop(var Recording: Record "CSP Recording ori")
    var
        Entry: Record "CSP Recording Entry ori";
        TempEntries: Record "Tenant Permission" temporary;
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        Recording.Get(Recording.Id);
        AssertOwner(Recording);
        Recording.TestField(Status, Recording.Status::Recording);
        RecorderSession.Stop(Recording.Id, TempEntries);
        if TempEntries.Count() > 2000 then begin
            // Every retry would fail in the same way, so the session is freed for a new, smaller recording.
            RecorderSession.Release();
            Error(TooManyErr);
        end;
        if TempEntries.FindSet() then
            repeat
                Entry.Init();
                Entry."Recording ID" := Recording.Id;
                Entry."Object Type" := TempEntries."Object Type";
                Entry."Object ID" := TempEntries."Object ID";
                Entry."Read Permission" := TempEntries."Read Permission";
                Entry."Insert Permission" := TempEntries."Insert Permission";
                Entry."Modify Permission" := TempEntries."Modify Permission";
                Entry."Delete Permission" := TempEntries."Delete Permission";
                Entry."Execute Permission" := TempEntries."Execute Permission";
                Entry.Insert(true);
            until TempEntries.Next() = 0;
        Recording."Entry Count" := TempEntries.Count();
        Recording."Recorded At" := CurrentDateTime();
        Recording.Status := Recording.Status::Recorded;
        Recording.Modify(true);
        // Session memory does not roll back with the database: release the captured entries only after the save is committed.
        Commit();
        RecorderSession.Release();
    end;

    /// <summary>Marks a request discarded while retaining evidence; never deletes a tenant set or assignment.</summary>
    internal procedure Discard(var Recording: Record "CSP Recording ori")
    begin
        Recording.Get(Recording.Id);
        AssertOwner(Recording);
        if not (Recording.Status in [Recording.Status::Requested, Recording.Status::Recorded]) then
            Error(StateErr);
        Recording.Status := Recording.Status::Discarded;
        Recording.Modify(true);
    end;

    /// <summary>Returns a link to the target company's recording page.</summary>
    internal procedure RecordingUrl(Recording: Record "CSP Recording ori"): Text
    begin
        Recording.SetRecFilter();
        exit(GetUrl(ClientType::Web, Recording."Company Name", ObjectType::Page, Page::"CSP Recording ori", Recording, true));
    end;

    /// <summary>Serializes a recording and its immutable evidence without record data.</summary>
    internal procedure Describe(Recording: Record "CSP Recording ori"; IncludeEntries: Boolean) Result: JsonObject
    var
        Entry: Record "CSP Recording Entry ori";
        ChangeRequest: Record "CSP Change Request ori";
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        Entries: JsonArray;
        StatusName: Text;
    begin
        if (Recording."User Security ID" <> UserSecurityId()) and not Gate.IsEnabled(GateSession.Get()) then
            Error(AccessErr);
        StatusName := SelectStr(Recording.Status.AsInteger() + 1, 'requested,recording,recorded,applied,discarded');
        ChangeRequest.ChangeCompany(Recording."Company Name");
        if not IsNullGuid(Recording."Change Request ID") then
            if ChangeRequest.Get(Recording."Change Request ID") then
                if ChangeRequest.Status = ChangeRequest.Status::Applied then
                    StatusName := 'applied';
        Result.Add('recordingId', Format(Recording.Id, 0, 4));
        Result.Add('userSecurityId', Format(Recording."User Security ID", 0, 4));
        Result.Add('companyName', Recording."Company Name");
        Result.Add('task', Recording."Task Description");
        Result.Add('state', StatusName);
        Result.Add('draftRoleId', Recording."Draft Role ID");
        Result.Add('entryCount', Recording."Entry Count");
        Result.Add('recordingUrl', RecordingUrl(Recording));
        Result.Add('changeRequestId', Format(Recording."Change Request ID", 0, 4));
        if IncludeEntries then begin
            Entry.SetRange("Recording ID", Recording.Id);
            Entry.ReadIsolation := IsolationLevel::ReadCommitted;
            if Entry.FindSet() then
                repeat
                    Entries.Add(EntryJson(Entry));
                until Entry.Next() = 0;
            Result.Add('entries', Entries);
        end;
    end;

    /// <summary>Serializes one recorded object using native direct/indirect permission levels.</summary>
    internal procedure EntryJson(Entry: Record "CSP Recording Entry ori") Result: JsonObject
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
    begin
        Result.Add('objectType', Entry."Object Type");
        Result.Add('objectId', Entry."Object ID");
        Result.Add('read', Helper.RightName(Entry."Read Permission"));
        Result.Add('insert', Helper.RightName(Entry."Insert Permission"));
        Result.Add('modify', Helper.RightName(Entry."Modify Permission"));
        Result.Add('delete', Helper.RightName(Entry."Delete Permission"));
        Result.Add('execute', Helper.RightName(Entry."Execute Permission"));
    end;

    /// <summary>
    /// Restricts the entries to the user's own recordings unless the user passes the CSP gate, also when the page is opened directly.
    /// The client opens the entries part before it sets the link to the recording, so the link cannot be checked here.
    /// </summary>
    internal procedure FilterVisibleEntries(var Entry: Record "CSP Recording Entry ori")
    var
        Recording: Record "CSP Recording ori";
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        OwnRecordings: TextBuilder;
        NullGuid: Guid;
    begin
        if Gate.IsEnabled(GateSession.Get()) then
            exit;
        OwnRecordings.Append(Format(NullGuid));
        Recording.SetRange("User Security ID", UserSecurityId());
        Recording.SetLoadFields(Id);
        if Recording.FindSet() then
            repeat
                OwnRecordings.Append('|' + Format(Recording.Id));
            until Recording.Next() = 0;
        Entry.FilterGroup(2);
        Entry.SetFilter("Recording ID", OwnRecordings.ToText());
        Entry.FilterGroup(0);
    end;

    /// <summary>Names tenant sets CSP-user-yyyyMMdd within the native 20-character role limit and returns the first free ID.</summary>
    internal procedure AvailableRoleId(TargetUser: Record User): Code[20]
    var
        NullGuid: Guid;
        RoleId: Code[20];
        UserPart: Text;
        Suffix: Text;
        Index: Integer;
    begin
        for Index := 0 to 99 do begin
            Clear(Suffix);
            if Index > 0 then
                Suffix := Format(Index, 0, 9);
            UserPart := CopyStr(DelChr(TargetUser."User Name", '=', ' |&*?<>'), 1, 7 - StrLen(Suffix)) + Suffix;
            RoleId := CopyStr('CSP-' + UserPart + '-' + Format(Today(), 0, '<Year4><Month,2><Day,2>'), 1, 20);
            if IsRoleIdFree(RoleId, NullGuid) then
                exit(RoleId);
        end;
        Error(NameErr);
    end;

    /// <summary>
    /// Returns true when no tenant permission set has the ID, no assignment uses it and no other recording has reserved it.
    /// An assignment without a permission set counts as used: a new set with that ID would give its rights to that user.
    /// </summary>
    internal procedure IsRoleIdFree(RoleId: Code[20]; OwnRecordingId: Guid): Boolean
    var
        TenantSet: Record "Tenant Permission Set";
        Assignment: Record "Access Control";
        Reserved: Record "CSP Recording ori";
    begin
        if RoleId = '' then
            exit(false);
        TenantSet.SetRange("Role ID", RoleId);
        if not TenantSet.IsEmpty() then
            exit(false);
        Assignment.SetRange("Role ID", RoleId);
        if not Assignment.IsEmpty() then
            exit(false);
        Reserved.SetRange("Draft Role ID", RoleId);
        Reserved.SetFilter(Id, '<>%1', OwnRecordingId);
        exit(Reserved.IsEmpty());
    end;

    local procedure AssertOwner(Recording: Record "CSP Recording ori")
    begin
        if (Recording."User Security ID" <> UserSecurityId()) or (Recording."Company Name" <> CompanyName()) then
            Error(OwnerErr);
    end;
}

namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>Captures native recorder output for its target user; never assigns a permission set.</summary>
codeunit 73741183 "CSP Recording Mgt ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Recording ori" = rim,
                  tabledata "CSP Recording Entry ori" = ri,
                  tabledata "Tenant Permission Set" = r,
                  tabledata "Access Control" = r,
                  tabledata User = r;
    var
        OwnerErr: Label 'Only the requested user can record this task, in the requested company.', Comment = 'is-IS=Aðeins umbeðinn notandi getur tekið upp þetta verkefni í umbeðnu fyrirtæki.';
        StateErr: Label 'This action is not available for the current recording state.', Comment = 'is-IS=Þessi aðgerð er ekki tiltæk í núverandi stöðu upptöku.';
        DiscardErr: Label 'Only the recorded user or a user with a CSP role can discard this recording.', Comment = 'is-IS=Aðeins notandinn sem upptakan er fyrir eða notandi með CSP-hlutverk getur hafnað þessari upptöku.';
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

    /// <summary>
    /// Finds the recording the page shows when it is opened without a record: the one this session records, the user's own
    /// running recording (current company first), the user's own newest, and for a CSP user without own recordings the newest of all.
    /// </summary>
    /// <param name="Recording">The recording that was found.</param>
    /// <returns>False when the user has no recording to see.</returns>
    internal procedure FindForPage(var Recording: Record "CSP Recording ori"): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        Recording.Reset();
        if not IsNullGuid(RecorderSession.ActiveRecordingId()) then
            if Recording.Get(RecorderSession.ActiveRecordingId()) then
                exit(true);
        Recording.SetCurrentKey("User Security ID", "Requested At");
        Recording.SetRange("User Security ID", UserSecurityId());
        Recording.SetRange(Status, Recording.Status::Recording);
        Recording.SetRange("Company Name", CompanyName());
        if Recording.FindLast() then
            exit(true);
        Recording.SetRange("Company Name");
        if Recording.FindLast() then
            exit(true);
        Recording.SetRange(Status);
        if Recording.FindLast() then
            exit(true);
        if not Gate.IsEnabled(GateSession.Get()) then
            exit(false);
        Recording.Reset();
        Recording.SetCurrentKey("Requested At");
        exit(Recording.FindLast());
    end;

    /// <summary>
    /// Stops the recorder of this session and drops what it captured when its recording is no longer in the state recording,
    /// for example because it was discarded in another session.
    /// </summary>
    internal procedure ReleaseEndedRecording()
    var
        Recording: Record "CSP Recording ori";
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        if IsNullGuid(RecorderSession.ActiveRecordingId()) then
            exit;
        Recording.ReadIsolation := IsolationLevel::ReadCommitted;
        if Recording.Get(RecorderSession.ActiveRecordingId()) then
            if Recording.Status = Recording.Status::Recording then
                exit;
        RecorderSession.Drop();
    end;

    /// <summary>Tells whether this session records the recording. Any other recording in the state recording belongs to another session.</summary>
    internal procedure IsRecordingHere(Recording: Record "CSP Recording ori"): Boolean
    var
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        exit((Recording.Status = Recording.Status::Recording) and (Recording.Id = RecorderSession.ActiveRecordingId()));
    end;

    /// <summary>The name of the recorded user.</summary>
    /// <returns>The user name, or the security ID when the user no longer exists.</returns>
    internal procedure RecordedUserName(Recording: Record "CSP Recording ori"): Text
    var
        User: Record User;
    begin
        if IsNullGuid(Recording."User Security ID") then
            exit('');
        if User.Get(Recording."User Security ID") then
            exit(User."User Name");
        exit(Format(Recording."User Security ID", 0, 4));
    end;

    /// <summary>Tells whether the recording exists and the user may see it: the recorded user or a CSP user.</summary>
    internal procedure IsVisible(RecordingId: Guid): Boolean
    var
        Recording: Record "CSP Recording ori";
    begin
        FilterVisible(Recording);
        Recording.SetRange(Id, RecordingId);
        exit(not Recording.IsEmpty());
    end;

    /// <summary>Starts only the target user's current session. The user must finish in this session.</summary>
    internal procedure Start(var Recording: Record "CSP Recording ori")
    var
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        ReleaseEndedRecording();
        GetLocked(Recording);
        AssertOwner(Recording);
        Recording.TestField(Status, Recording.Status::Requested);
        Recording.Status := Recording.Status::Recording;
        Recording.Modify(true);
        RecorderSession.Start(Recording.Id);
    end;

    /// <summary>
    /// Saves the recorded objects and rights as entries and sets the state. Writes to no table outside this app.
    /// When the save fails, the captured entries stay in the session and the user can stop again.
    /// When the recording was discarded in another session, the captured entries are dropped and nothing is saved.
    /// </summary>
    /// <param name="Recording">The recording to stop; returned with its current state.</param>
    /// <returns>True when the recording was saved, false when it had been discarded in another session.</returns>
    internal procedure Stop(var Recording: Record "CSP Recording ori"): Boolean
    var
        Entry: Record "CSP Recording Entry ori";
        TempEntries: Record "Tenant Permission" temporary;
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        GetLocked(Recording);
        AssertOwner(Recording);
        if (Recording.Status = Recording.Status::Discarded) and (Recording.Id = RecorderSession.ActiveRecordingId()) then begin
            RecorderSession.Drop();
            exit(false);
        end;
        ReleaseEndedRecording();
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
        exit(true);
    end;

    /// <summary>
    /// Marks a recording discarded while retaining saved evidence; never deletes a tenant set or assignment.
    /// The recorded user and a CSP user can discard, from any session and company. In the session that records, the recorder
    /// is stopped and what it captured is dropped. The caller asks for confirmation.
    /// </summary>
    internal procedure Discard(var Recording: Record "CSP Recording ori")
    var
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        GetLocked(Recording);
        if (Recording."User Security ID" <> UserSecurityId()) and not Gate.IsEnabled(GateSession.Get()) then
            Error(DiscardErr);
        if not (Recording.Status in [Recording.Status::Requested, Recording.Status::Recording, Recording.Status::Recorded]) then
            Error(StateErr);
        Recording.Status := Recording.Status::Discarded;
        Recording.Modify(true);
        if Recording.Id <> RecorderSession.ActiveRecordingId() then
            exit;
        // Session memory does not roll back with the database: drop the captured entries only after the state is committed.
        Commit();
        RecorderSession.Drop();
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
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        if Gate.IsEnabled(GateSession.Get()) then
            exit;
        Entry.FilterGroup(2);
        Entry.SetRange("Recording User Security ID", UserSecurityId());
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

    /// <summary>Reads the recording under an update lock, so a late Stop cannot change a discarded recording. The lock mode stays off the caller's record.</summary>
    local procedure GetLocked(var Recording: Record "CSP Recording ori")
    var
        LockedRecording: Record "CSP Recording ori";
    begin
        LockedRecording.ReadIsolation := IsolationLevel::UpdLock;
        LockedRecording.Get(Recording.Id);
        Recording.Get(Recording.Id);
    end;

    local procedure AssertOwner(Recording: Record "CSP Recording ori")
    begin
        if (Recording."User Security ID" <> UserSecurityId()) or (Recording."Company Name" <> CompanyName()) then
            Error(OwnerErr);
    end;
}

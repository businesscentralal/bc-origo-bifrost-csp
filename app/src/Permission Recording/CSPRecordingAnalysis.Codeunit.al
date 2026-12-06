namespace Origo.Bifrost.CSP;

using System.Reflection;
using System.Security.AccessControl;

/// <summary>Compares native evidence with effective rights and builds an unstaged, bounded standard-set cover plus a minimal fallback.</summary>
codeunit 73741184 "CSP Recording Analysis ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Recording Entry ori" = r;
    var
        IncompleteErr: Label 'Permission metadata is incomplete or this task exceeds the analysis bound (100 missing object rights, 200 candidate sets). Record a smaller task or restore source access before proposing changes.', Comment = 'is-IS=Lýsigögn heimilda eru ófullnægjandi eða verkefnið fer yfir greiningarmörk (100 hlutaheimildir sem vantar, 200 heimildasett). Taktu upp minna verkefni eða endurheimtu aðgang að uppruna áður en þú leggur til breytingar.';
        StateErr: Label 'Only a completed recording can be analysed.', Comment = 'is-IS=Aðeins er hægt að greina lokið upptöku.';
        GateErr: Label 'A CSP role is required to analyse a recording.', Comment = 'is-IS=CSP hlutverk þarf til að greina upptöku.';
        NameErr: Label 'No free permission-set name is available for this user today.', Comment = 'is-IS=Ekkert laust heiti heimildasetts er tiltækt fyrir þennan notanda í dag.';

    /// <summary>Returns missing rights, unobserved assignments and an unapplied bundle proposal. All rights retain their recorded directness.</summary>
    internal procedure Analyse(Recording: Record "CSP Recording ori") Result: JsonObject
    var
        Entry: Record "CSP Recording Entry ori";
        TargetUser: Record User;
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        EffectiveMgt: Codeunit "Effective Permissions Mgt.";
        Missing: JsonArray;
        Excluded: JsonArray;
        Cover: JsonArray;
        Fallback: JsonArray;
        Pool: JsonObject;
        Proposal: JsonObject;
        Effective: array[5] of Integer;
        Needed: array[5] of Integer;
        SingleRight: array[5] of Integer;
        Index: Integer;
        HasMissing: Boolean;
    begin
        if not Gate.IsEnabled(GateSession.Get()) then
            Error(GateErr);
        if Recording.Status <> Recording.Status::Recorded then
            Error(StateErr);
        TargetUser.Get(Recording."User Security ID");
        EffectiveMgt.DisallowViewingEffectivePermissionsForNonAdminUsers(TargetUser."User Security ID");
        Entry.SetRange("Recording ID", Recording.Id);
        Entry.ReadIsolation := IsolationLevel::ReadCommitted;
        if Entry.FindSet() then
            repeat
                if IsFrameworkRead(Entry) then
                    Excluded.Add(Mgt.EntryJson(Entry))
                else begin
                    Clear(Effective);
                    Helper.EffectiveRights(TargetUser."User Security ID", Recording."Company Name", Entry."Object Type", Entry."Object ID", Effective);
                    EntryRights(Entry, Needed);
                    HasMissing := false;
                    for Index := 1 to 5 do
                        if (Needed[Index] = 0) or (Effective[Index] = 1) or (Effective[Index] = Needed[Index]) then
                            Needed[Index] := 0
                        else
                            HasMissing := true;
                    if HasMissing then
                        for Index := 1 to 5 do
                            if Needed[Index] <> 0 then begin
                                Clear(SingleRight);
                                SingleRight[Index] := Needed[Index];
                                Missing.Add(RightsJson(Entry, SingleRight));
                                if Missing.Count() > 100 then
                                    Error(IncompleteErr);
                                CollectCandidates(Entry, SingleRight, Missing.Count(), Pool);
                            end;
                end;
            until Entry.Next() = 0;
        SelectCover(Pool, Missing, Cover, Fallback);
        Fallback := MergeFallback(Fallback);
        Proposal := BuildProposal(Recording, TargetUser, Cover, Fallback);
        Result.Add('recordingId', Format(Recording.Id, 0, 4));
        Result.Add('missing', Missing);
        Result.Add('frameworkExcluded', Excluded);
        Result.Add('unusedSets', UnusedSets(Recording));
        Result.Add('standardCover', Cover);
        Result.Add('fallbackPermissions', Fallback);
        Result.Add('proposal', Proposal);
        Result.Add('partial', false);
    end;

    local procedure IsFrameworkRead(Entry: Record "CSP Recording Entry ori"): Boolean
    begin
        if (Entry."Object Type" <> 0) or (Entry."Insert Permission" <> 0) or
           (Entry."Modify Permission" <> 0) or (Entry."Delete Permission" <> 0) or (Entry."Execute Permission" <> 0)
        then
            exit(false);
        exit(Entry."Object ID" in [Database::AllObj, Database::AllObjWithCaption, Database::Field,
                                   Database::"CSP Recording ori", Database::"CSP Recording Entry ori"]);
    end;

    local procedure CollectCandidates(Entry: Record "CSP Recording Entry ori"; Needed: array[5] of Integer; MissingIndex: Integer; var Pool: JsonObject)
    var
        Finder: Codeunit "CSP Permission Find Reader ori";
        Candidates: JsonArray;
        Candidate: JsonObject;
        Existing: JsonObject;
        Token: JsonToken;
        Requested: array[5] of Boolean;
        CandidateKey: Text;
        Index: Integer;
    begin
        for Index := 1 to 5 do
            Requested[Index] := Needed[Index] <> 0;
        if not Finder.FindForRecording(Entry."Object Type", Entry."Object ID", Requested, Candidates) then
            Error(IncompleteErr);
        foreach Token in Candidates do begin
            Candidate := Token.AsObject();
            if CandidateSuitable(Candidate, Needed) then begin
                CandidateKey := Candidate.GetObject('app').GetText('id') + '|' + Candidate.GetText('roleId');
                if Pool.Get(CandidateKey, Token) then begin
                    Existing := Token.AsObject();
                    Existing.Replace('coverage', Existing.GetText('coverage') + '|' + Format(MissingIndex, 0, 9) + '|');
                    Pool.Replace(CandidateKey, Existing);
                end else begin
                    Candidate.Add('coverage', '|' + Format(MissingIndex, 0, 9) + '|');
                    Pool.Add(CandidateKey, Candidate);
                    if Pool.Keys().Count() > 200 then
                        Error(IncompleteErr);
                end;
            end;
        end;
    end;

    local procedure CandidateSuitable(Candidate: JsonObject; Needed: array[5] of Integer): Boolean
    var
        Rights: JsonObject;
        AppId: Guid;
        PermissionName: Text;
        Index: Integer;
    begin
        if Candidate.GetBoolean('broad') or Candidate.GetBoolean('excluded') then
            exit(false);
        if Candidate.GetText('roleId') in ['BIFROST CSP ori', 'BIFROST CSPFull ori'] then
            exit(false);
        Evaluate(AppId, Candidate.GetObject('app').GetText('id'));
        if DangerousSet(0, AppId, CopyStr(Candidate.GetText('roleId'), 1, 30)) then
            exit(false);
        Rights := Candidate.GetObject('effectivePermissions');
        for Index := 1 to 5 do
            if Needed[Index] <> 0 then begin
                PermissionName := SelectStr(Index, 'read,insert,modify,delete,execute');
                if (Needed[Index] = 1) and (Rights.GetText(PermissionName) <> 'Direct') then
                    exit(false);
                if (Needed[Index] = 2) and (Rights.GetText(PermissionName) <> 'Indirect') then
                    exit(false);
            end;
        exit(true);
    end;

    local procedure DangerousSet(Scope: Integer; AppId: Guid; RoleId: Code[30]): Boolean
    var
        Expanded: Record "Expanded Permission";
    begin
        if RoleId in ['SUPER', 'SECURITY', 'BIFROST CSP ori', 'BIFROST CSPFull ori'] then
            exit(true);
        Expanded.SetRange(Scope, Scope);
        Expanded.SetRange("App ID", AppId);
        Expanded.SetRange("Role ID", RoleId);
        Expanded.SetRange("Object Type", Expanded."Object Type"::"Table Data");
        if Expanded.FindSet() then
            repeat
                if Expanded."Object ID" = 0 then
                    exit(true);
                if Expanded."Object ID" in [Database::"Access Control", Database::User, Database::"Tenant Permission", Database::"Tenant Permission Set", Database::"Tenant Permission Set Rel."] then
                    if (Expanded."Insert Permission" <> 0) or (Expanded."Modify Permission" <> 0) or (Expanded."Delete Permission" <> 0) then
                        exit(true);
            until Expanded.Next() = 0;
        exit(false);
    end;

    local procedure SelectCover(Pool: JsonObject; Missing: JsonArray; var Cover: JsonArray; var Fallback: JsonArray)
    var
        First: JsonObject;
        Second: JsonObject;
        FirstKey: Text;
        SecondKey: Text;
        BestFirst: Text;
        BestSecond: Text;
        Coverage: Text;
        BestCoverage: Text;
        BestScore: Integer;
        Width: Integer;
        BestWidth: Integer;
        MissingIndex: Integer;
        Item: JsonToken;
    begin
        BestWidth := 2147483647;
        foreach FirstKey in Pool.Keys() do begin
            First := Pool.GetObject(FirstKey);
            ConsiderCover(First.GetText('coverage'), First.GetInteger('objectCount'), FirstKey, '', Missing.Count(), BestScore, BestWidth, BestCoverage, BestFirst, BestSecond);
            foreach SecondKey in Pool.Keys() do
                if FirstKey < SecondKey then begin
                    Second := Pool.GetObject(SecondKey);
                    Coverage := First.GetText('coverage') + Second.GetText('coverage');
                    Width := First.GetInteger('objectCount') + Second.GetInteger('objectCount');
                    ConsiderCover(Coverage, Width, FirstKey, SecondKey, Missing.Count(), BestScore, BestWidth, BestCoverage, BestFirst, BestSecond);
                end;
        end;
        if BestFirst <> '' then begin
            First := Pool.GetObject(BestFirst);
            First.Remove('coverage');
            Cover.Add(First);
        end;
        if BestSecond <> '' then begin
            Second := Pool.GetObject(BestSecond);
            Second.Remove('coverage');
            Cover.Add(Second);
        end;
        for MissingIndex := 1 to Missing.Count() do
            if not BestCoverage.Contains('|' + Format(MissingIndex, 0, 9) + '|') then begin
                Missing.Get(MissingIndex - 1, Item);
                Fallback.Add(Item);
            end;
    end;

    local procedure ConsiderCover(Coverage: Text; Width: Integer; FirstKey: Text; SecondKey: Text; MissingCount: Integer; var BestScore: Integer; var BestWidth: Integer; var BestCoverage: Text; var BestFirst: Text; var BestSecond: Text)
    var
        Index: Integer;
        Score: Integer;
    begin
        for Index := 1 to MissingCount do
            if Coverage.Contains('|' + Format(Index, 0, 9) + '|') then
                Score += 1;
        if (Score > BestScore) or ((Score = BestScore) and (Width < BestWidth)) or
           ((Score = BestScore) and (Width = BestWidth) and (SecondKey = '') and (BestSecond <> ''))
        then begin
            BestScore := Score;
            BestWidth := Width;
            BestCoverage := Coverage;
            BestFirst := FirstKey;
            BestSecond := SecondKey;
        end;
    end;

    local procedure UnusedSets(Recording: Record "CSP Recording ori") Result: JsonArray
    var
        PermissionSet: Record "Aggregate Permission Set";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Assignments: Dictionary of [Text, Text];
        Partial: Boolean;
        Source: Text;
        Item: JsonObject;
    begin
        Helper.GetAssignmentKeys(Recording."User Security ID", Recording."Company Name", Assignments, Partial);
        if Partial then
            Error(IncompleteErr);
        if PermissionSet.FindSet() then
            repeat
                if Assignments.Get(Helper.PermissionSetKey(PermissionSet.Scope = PermissionSet.Scope::Tenant, PermissionSet."App ID", PermissionSet."Role ID"), Source) then
                    if not SetWasUsed(Recording.Id, PermissionSet) then begin
                        Clear(Item);
                        Item.Add('roleId', PermissionSet."Role ID");
                        Item.Add('scope', Helper.ScopeName(PermissionSet.Scope));
                        Item.Add('appId', Format(PermissionSet."App ID", 0, 4));
                        Item.Add('source', Source);
                        Item.Add('protected', DangerousSet(PermissionSet.Scope, PermissionSet."App ID", PermissionSet."Role ID"));
                        Item.Add('removeAutomatically', false);
                        Result.Add(Item);
                    end;
            until PermissionSet.Next() = 0;
    end;

    local procedure SetWasUsed(RecordingId: Guid; PermissionSet: Record "Aggregate Permission Set"): Boolean
    var
        Entry: Record "CSP Recording Entry ori";
        Expanded: Record "Expanded Permission";
    begin
        Entry.SetRange("Recording ID", RecordingId);
        Entry.ReadIsolation := IsolationLevel::ReadCommitted;
        Expanded.SetRange(Scope, PermissionSet.Scope);
        Expanded.SetRange("App ID", PermissionSet."App ID");
        Expanded.SetRange("Role ID", PermissionSet."Role ID");
        if Entry.FindSet() then
            repeat
                Expanded.SetRange("Object Type", Entry."Object Type");
                Expanded.SetFilter("Object ID", '%1|%2', 0, Entry."Object ID");
                if Expanded.FindSet() then
                    repeat
                        if ((Entry."Read Permission" <> 0) and (Expanded."Read Permission" <> 0)) or
                           ((Entry."Insert Permission" <> 0) and (Expanded."Insert Permission" <> 0)) or
                           ((Entry."Modify Permission" <> 0) and (Expanded."Modify Permission" <> 0)) or
                           ((Entry."Delete Permission" <> 0) and (Expanded."Delete Permission" <> 0)) or
                           ((Entry."Execute Permission" <> 0) and (Expanded."Execute Permission" <> 0))
                        then
                            exit(true);
                    until Expanded.Next() = 0;
            until Entry.Next() = 0;
        exit(false);
    end;

    local procedure BuildProposal(Recording: Record "CSP Recording ori"; TargetUser: Record User; Cover: JsonArray; Fallback: JsonArray) Result: JsonObject
    var
        Payload: JsonObject;
        Candidate: JsonObject;
        PermissionItem: JsonObject;
        Token: JsonToken;
        Steps: JsonArray;
        Permissions: JsonArray;
        RoleId: Code[20];
        AppId: Guid;
    begin
        foreach Token in Cover do begin
            Candidate := Token.AsObject();
            Evaluate(AppId, Candidate.GetObject('app').GetText('id'));
            Steps.Add(AssignmentStep(Recording, Candidate.GetText('roleId'), 'System', AppId));
        end;
        if Fallback.Count() > 0 then begin
            RoleId := FreeRoleId(TargetUser);
            foreach Token in Fallback do begin
                PermissionItem := Token.Clone().AsObject();
                PermissionItem.Replace('objectType', Format(PermissionItem.GetInteger('objectType'), 0, 9));
                ConvertNone(PermissionItem);
                Permissions.Add(PermissionItem);
            end;
            Payload.Add('action', 'Create');
            Payload.Add('roleId', RoleId);
            Payload.Add('name', CopyStr(Recording."Task Description", 1, 30));
            Payload.Add('addPermissions', Permissions);
            Steps.Add(Step("CSP Change Type ori"::TenantPermissionSet, Payload));
            Clear(AppId);
            Steps.Add(AssignmentStep(Recording, RoleId, 'Tenant', AppId));
        end;
        Result.Add('steps', Steps);
        Result.Add('messages', ProposalMessages(Steps));
        Result.Add('requiresConfirmation', true);
        Result.Add('removals', EmptyArray());
        Result.Add('retainsRecordingDraft', true);
    end;

    local procedure MergeFallback(Entries: JsonArray) Result: JsonArray
    var
        Objects: JsonObject;
        Entry: JsonObject;
        Existing: JsonObject;
        Token: JsonToken;
        ObjectKey: Text;
        PermissionName: Text;
        Index: Integer;
    begin
        foreach Token in Entries do begin
            Entry := Token.Clone().AsObject();
            ObjectKey := Format(Entry.GetInteger('objectType'), 0, 9) + '|' + Format(Entry.GetInteger('objectId'), 0, 9);
            if Objects.Contains(ObjectKey) then begin
                Existing := Objects.GetObject(ObjectKey);
                for Index := 1 to 5 do begin
                    PermissionName := SelectStr(Index, 'read,insert,modify,delete,execute');
                    if Entry.GetText(PermissionName) <> 'None' then
                        Existing.Replace(PermissionName, Entry.GetText(PermissionName));
                end;
                Objects.Replace(ObjectKey, Existing);
            end else
                Objects.Add(ObjectKey, Entry);
        end;
        foreach ObjectKey in Objects.Keys() do
            Result.Add(Objects.GetObject(ObjectKey));
    end;

    local procedure ProposalMessages(Steps: JsonArray) Result: JsonArray
    var
        StepToken: JsonToken;
        StepObject: JsonObject;
        Message: JsonObject;
        Data: JsonObject;
    begin
        foreach StepToken in Steps do begin
            StepObject := StepToken.AsObject();
            Clear(Message);
            Clear(Data);
            if StepObject.GetInteger('type') = "CSP Change Type ori"::TenantPermissionSet.AsInteger() then begin
                Message.Add('type', 'CSP.PermissionSets.Prepare');
                Data.Add('payload', StepObject.GetObject('payload'));
            end else begin
                Message.Add('type', 'CSP.AccessControl.Prepare');
                Data := StepObject.GetObject('payload');
            end;
            Message.Add('data', Data);
            Result.Add(Message);
        end;
    end;

    local procedure ConvertNone(var PermissionItem: JsonObject)
    var
        Index: Integer;
        PermissionName: Text;
    begin
        for Index := 1 to 5 do begin
            PermissionName := SelectStr(Index, 'read,insert,modify,delete,execute');
            if PermissionItem.GetText(PermissionName) = 'None' then
                PermissionItem.Replace(PermissionName, '');
        end;
    end;

    local procedure AssignmentStep(Recording: Record "CSP Recording ori"; RoleId: Text; Scope: Text; AppId: Guid): JsonObject
    var
        Payload: JsonObject;
    begin
        Payload.Add('action', 'Add');
        Payload.Add('userSecurityId', Format(Recording."User Security ID", 0, 4));
        Payload.Add('roleId', RoleId);
        Payload.Add('scope', Scope);
        Payload.Add('appId', Format(AppId, 0, 4));
        Payload.Add('companyName', Recording."Company Name");
        exit(Step("CSP Change Type ori"::AccessControl, Payload));
    end;

    local procedure Step(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject) Result: JsonObject
    begin
        Result.Add('type', ChangeType.AsInteger());
        Result.Add('payload', Payload);
    end;

    local procedure FreeRoleId(TargetUser: Record User): Code[20]
    var
        TenantSet: Record "Tenant Permission Set";
        NullGuid: Guid;
        RoleId: Code[20];
        Prefix: Text;
        Index: Integer;
    begin
        Prefix := 'CSP-' + CopyStr(DelChr(TargetUser."User Name", '=', ' |&*?<>'), 1, 5);
        for Index := 0 to 9 do begin
            RoleId := CopyStr(Prefix + Format(Index, 0, 9) + '-' + Format(Today(), 0, '<Year4><Month,2><Day,2>'), 1, 20);
            if not TenantSet.Get(NullGuid, RoleId) then
                exit(RoleId);
        end;
        Error(NameErr);
    end;

    local procedure EntryRights(Entry: Record "CSP Recording Entry ori"; var Rights: array[5] of Integer)
    begin
        Rights[1] := Entry."Read Permission";
        Rights[2] := Entry."Insert Permission";
        Rights[3] := Entry."Modify Permission";
        Rights[4] := Entry."Delete Permission";
        Rights[5] := Entry."Execute Permission";
    end;

    local procedure RightsJson(Entry: Record "CSP Recording Entry ori"; Rights: array[5] of Integer) Result: JsonObject
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        Index: Integer;
    begin
        Result.Add('objectType', Entry."Object Type");
        Result.Add('objectId', Entry."Object ID");
        for Index := 1 to 5 do
            Result.Add(SelectStr(Index, 'read,insert,modify,delete,execute'), Helper.RightName(Rights[Index]));
    end;

    local procedure EmptyArray() Result: JsonArray
    begin
        Clear(Result);
    end;
}

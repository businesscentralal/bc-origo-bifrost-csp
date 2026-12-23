namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Apps;
using System.Reflection;
using System.Security.AccessControl;

/// <summary>Finds permission sets using native expansion and traces raw include/exclude sources without granting access.</summary>
codeunit 73741151 "CSP Permission Find Reader ori"
{
    Access = Internal;

    var
        SearchObject: Record AllObjWithCaption;
        TargetUser: Record User;
        Input: Codeunit "CSP Permission Find Input ori";
        RequestedRights: array[5] of Boolean;
        Partial: Boolean;
        Unavailable: JsonArray;
        UnavailableKeys: List of [Text];
        CandidateKeys: Dictionary of [Text, Boolean];
        WildcardCounts: Dictionary of [Integer, Integer];
        UserNotFoundErr: Label 'The user was not found.', Comment = 'is-IS=Notandinn fannst ekki.';
        UserExpectedTxt: Label 'An existing user name or user security id.', Comment = 'is-IS=Notandanafn eða öryggiskenni notanda sem er til.';
        UserNextStepTxt: Label 'Send the user name as shown on the Users page, or the user security id.', Comment = 'is-IS=Sendu notandanafnið eins og það birtist á síðunni Notendur, eða öryggiskenni notandans.';
        ProposalDetailTxt: Label 'Send this request to stage the assignment; it is applied only after confirmation on the CSP Change Confirmation page.', Comment = 'is-IS=Sendu þessa beiðni til að undirbúa úthlutunina; hún tekur aðeins gildi eftir staðfestingu á síðunni CSP-breytingarstaðfesting.';
        HasUser: Boolean;
        RequestedCompany: Text;
        GrantingRoles: List of [Text];

    /// <summary>Validates the request and returns paged, ranked candidates using the caller's source permissions.</summary>
    procedure Execute(var Argument: Record "Message Argument ori")
    var
        FindHelp: Codeunit "CSP Permission Find Help ori";
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        Check: Codeunit "CSP Eff Perm Check ori";
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        Parsed: JsonObject;
        UserJson: JsonObject;
        Proposal: JsonObject;
        Diagnoses: JsonArray;
        MissingReasons: JsonArray;
        Missing: Boolean;
        DirectSets: JsonArray;
        IndirectSets: JsonArray;
        ScopeFilter: Text;
        AppFilterText: Text;
        AppFilter: Guid;
        Take: Integer;
        Skip: Integer;
        Total: Integer;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument, GateSession.Get()) then
            exit;
        FindHelp.GetParameters("Message Type ori"::"CSP.PermissionSets.Find", DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Clear(Partial);
        Clear(Unavailable);
        Clear(UnavailableKeys);
        Clear(CandidateKeys);
        Clear(WildcardCounts);
        Request := Argument.GetRequestJson();
        if not Input.Parse(Request, SearchObject, RequestedRights, Argument) then
            exit;
        Take := 20;
        if not Input.ReadInteger(Request, 'take', Take, 1, 100, Argument) then
            exit;
        if not Input.ReadInteger(Request, 'skip', Skip, 0, 1000000, Argument) then
            exit;
        if not Input.ReadText(Request, 'scope', ScopeFilter, Argument) then
            exit;
        ScopeFilter := LowerCase(ScopeFilter);
        if not (ScopeFilter in ['', 'system', 'extension', 'tenant']) then begin
            Input.Invalid('scope', Argument);
            exit;
        end;
        if not Input.ReadText(Request, 'appId', AppFilterText, Argument) then
            exit;
        if Request.Contains('appId') then
            if (AppFilterText = '') or not Evaluate(AppFilter, AppFilterText) then begin
                Input.Invalid('appId', Argument);
                exit;
            end;
        // AC3: per-user diagnostics come from the shared CSP.EffectivePermissions.Check logic (#19).
        Clear(HasUser);
        Clear(GrantingRoles);
        Clear(TargetUser);
        RequestedCompany := CompanyName();
        if not Input.ReadText(Request, 'company', RequestedCompany, Argument) then
            exit;
        if Request.Contains('company') and not Request.Contains('user') then begin
            Input.Invalid('company', Argument);
            exit;
        end;
        if Request.Contains('user') then begin
            if not ResolveUser(Request, Argument) then
                exit;
            if not Check.ValidateCompany(RequestedCompany, Argument) then
                exit;
            EffectivePermissionsMgt.DisallowViewingEffectivePermissionsForNonAdminUsers(TargetUser."User Security ID");
            HasUser := true;
            DiagnoseUser(Diagnoses, MissingReasons, Missing);
        end;
        FindCandidates(ScopeFilter, AppFilter, Request.Contains('appId'), Take, Skip, DirectSets, IndirectSets, Total);
        Parsed.Add('objectType', Input.TypeName(SearchObject."Object Type"));
        Parsed.Add('objectId', SearchObject."Object ID");
        Parsed.Add('objectName', SearchObject."Object Name");
        Parsed.Add('permissions', Input.PermissionNames(RequestedRights));
        Result.Add('parsed', Parsed);
        if HasUser then begin
            UserJson.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
            UserJson.Add('userName', TargetUser."User Name");
            UserJson.Add('companyName', RequestedCompany);
            Result.Add('user', UserJson);
            Result.Add('allowed', not Missing);
            Result.Add('diagnosis', Diagnoses);
            Result.Add('missingReasons', MissingReasons);
            if Missing then
                if BuildProposal(DirectSets, Proposal) then
                    Result.Add('proposal', Proposal);
        end;
        Result.Add('permissionSets', DirectSets);
        Result.Add('indirectPermissionSets', IndirectSets);
        Result.Add('count', DirectSets.Count() + IndirectSets.Count());
        Result.Add('totalCount', Total);
        Result.Add('hasMore', Total > Skip + Take);
        if Total > Skip + Take then
            Result.Add('nextSkip', Skip + Take);
        Result.Add('partial', Partial);
        Result.Add('notAvailable', Unavailable);
        Argument.SetResponseJson(Result);
    end;

    /// <summary>Reuses the complete native expansion and ranking for one recorded object's missing rights. No writes or staging.</summary>
    internal procedure FindForRecording(ObjectType: Integer; ObjectId: Integer; Rights: array[5] of Boolean; var Candidates: JsonArray): Boolean
    var
        IndirectSets: JsonArray;
        CandidateToken: JsonToken;
        NullGuid: Guid;
        Total: Integer;
    begin
        Clear(Partial);
        Clear(Unavailable);
        Clear(UnavailableKeys);
        Clear(CandidateKeys);
        Clear(WildcardCounts);
        Clear(HasUser);
        SearchObject.Get(ObjectType, ObjectId);
        CopyArray(RequestedRights, Rights, 1);
        FindCandidates('system', NullGuid, false, 10000, 0, Candidates, IndirectSets, Total);
        foreach CandidateToken in IndirectSets do
            Candidates.Add(CandidateToken);
        exit(not Partial and (Candidates.Count() = Total));
    end;

    local procedure FindCandidates(ScopeFilter: Text; AppFilter: Guid; FilterApp: Boolean; Take: Integer; Skip: Integer; var DirectSets: JsonArray; var IndirectSets: JsonArray; var Total: Integer)
    var
        PermissionSet: Record "Aggregate Permission Set";
        Expanded: Record "Expanded Permission";
        TempCandidate: Record "CSP Permission Candidate ori" temporary;
        Payload: JsonObject;
        PayloadText: Text;
        InputStream: InStream;
        Position: Integer;
    begin
        if not PermissionSet.ReadPermission() or not Expanded.ReadPermission() then begin
            MarkUnavailable('permissionSets', 'PermissionDenied');
            exit;
        end;
        if not BuildCandidateKeys() then
            MarkUnavailable('permissionSources', 'SourceReadFailed');
        if ScopeFilter = 'tenant' then
            PermissionSet.SetRange(Scope, PermissionSet.Scope::Tenant);
        if ScopeFilter in ['system', 'extension'] then
            PermissionSet.SetRange(Scope, PermissionSet.Scope::System);
        if FilterApp then
            PermissionSet.SetRange("App ID", AppFilter);
        if PermissionSet.FindSet() then
            repeat
                if (ScopeFilter <> 'extension') or not IsNullGuid(PermissionSet."App ID") then
                    if CandidateKeys.ContainsKey(SetKey(PermissionSet.Scope, PermissionSet."App ID", PermissionSet."Role ID")) or IsNullGuid(PermissionSet."App ID") then
                        AddCandidate(PermissionSet, TempCandidate);
            until PermissionSet.Next() = 0;
        Total := TempCandidate.Count();
        Position := 0;
        TempCandidate.SetCurrentKey(Broad, Excluded, Indirect, "Excess Rights", "Object Count", "Other App", "Role ID", "Entry No.");
        if TempCandidate.FindSet() then
            repeat
                if (Position >= Skip) and (Position < Skip + Take) then begin
                    TempCandidate.CalcFields(Payload);
                    TempCandidate.Payload.CreateInStream(InputStream, TextEncoding::UTF8);
                    InputStream.ReadText(PayloadText);
                    Payload.ReadFrom(PayloadText);
                    if TempCandidate.Indirect then
                        IndirectSets.Add(Payload)
                    else
                        DirectSets.Add(Payload);
                end;
                Position += 1;
            until (TempCandidate.Next() = 0) or (Position >= Skip + Take);
    end;

    local procedure AddCandidate(PermissionSet: Record "Aggregate Permission Set"; var TempCandidate: Record "CSP Permission Candidate ori" temporary)
    var
        Rights: array[5] of Integer;
        Entries: JsonArray;
        Path: JsonArray;
        Visited: List of [Text];
        Payload: JsonObject;
        App: JsonObject;
        OutputStream: OutStream;
        PayloadText: Text;
        RawRights: array[5] of Integer;
        HasExclusion: Boolean;
        RawIndirect: Boolean;
        IsIndirect: Boolean;
        EffectiveGrant: Boolean;
        ObjectCount: Integer;
        Excess: Integer;
        Index: Integer;
    begin
        ReadExpanded(PermissionSet, Rights, ObjectCount);
        EffectiveGrant := Covers(Rights, IsIndirect);
        Trace(PermissionSet.Scope, PermissionSet."App ID", PermissionSet."Role ID", Path, Visited, Entries, RawRights, HasExclusion, 0, false);
        if not EffectiveGrant and not (Covers(RawRights, RawIndirect) and HasExclusion) then
            exit;
        for Index := 1 to 5 do
            if not RequestedRights[Index] and (Rights[Index] <> 0) then
                Excess += 1;
        Payload.Add('roleId', PermissionSet."Role ID");
        Payload.Add('name', PermissionSet.Name);
        Payload.Add('scope', SelectStr(PermissionSet.Scope + 1, 'System,Tenant'));
        App.Add('id', Format(PermissionSet."App ID", 0, 4));
        App.Add('name', PermissionSet."App Name");
        AddPublisher(PermissionSet."App ID", App);
        Payload.Add('app', App);
        Payload.Add('grantingEntries', Entries);
        Payload.Add('excluded', not EffectiveGrant);
        Payload.Add('indirectOnly', IsIndirect);
        Payload.Add('objectCount', ObjectCount);
        Payload.Add('broad', PermissionSet."Role ID" in ['SUPER', 'SECURITY']);
        Payload.Add('effectivePermissions', RightsJson(Rights));
        if HasUser then
            Payload.Add('alreadyAssigned', IsAssigned(PermissionSet));
        TempCandidate.Init();
        TempCandidate."Entry No." := TempCandidate.Count() + 1;
        TempCandidate.Broad := PermissionSet."Role ID" in ['SUPER', 'SECURITY'];
        TempCandidate.Excluded := not EffectiveGrant;
        TempCandidate.Indirect := IsIndirect;
        TempCandidate."Excess Rights" := Excess;
        TempCandidate."Object Count" := ObjectCount;
        TempCandidate."Other App" := PermissionSet."App ID" <> SearchObject."App ID";
        TempCandidate."Role ID" := PermissionSet."Role ID";
        Payload.WriteTo(PayloadText);
        TempCandidate.Payload.CreateOutStream(OutputStream, TextEncoding::UTF8);
        OutputStream.WriteText(PayloadText);
        TempCandidate.Insert();
    end;

    [TryFunction]
    local procedure BuildCandidateKeys()
    var
        Metadata: Record "Metadata Permission";
        TenantPermission: Record "Tenant Permission";
        Rights: array[5] of Integer;
    begin
        // Start at entries for the requested object, then walk reverse include edges once per set.
        // This avoids expanding unrelated permission sets just to discard them after sorting.
        if Metadata.ReadPermission() then begin
            Metadata.SetRange("Object Type", SearchObject."Object Type");
            Metadata.SetFilter("Object ID", '%1|%2', 0, SearchObject."Object ID");
            if Metadata.FindSet() then
                repeat
                    SetRights(Rights, Metadata."Read Permission", Metadata."Insert Permission", Metadata."Modify Permission", Metadata."Delete Permission", Metadata."Execute Permission");
                    if RelevantRights(Rights) then
                        AddParents(0, Metadata."App ID", Metadata."Role ID");
                until Metadata.Next() = 0;
        end else
            MarkUnavailable('metadataPermissions', 'PermissionDenied');
        if TenantPermission.ReadPermission() then begin
            TenantPermission.SetRange("Object Type", SearchObject."Object Type");
            TenantPermission.SetFilter("Object ID", '%1|%2', 0, SearchObject."Object ID");
            if TenantPermission.FindSet() then
                repeat
                    SetRights(Rights, TenantPermission."Read Permission", TenantPermission."Insert Permission", TenantPermission."Modify Permission", TenantPermission."Delete Permission", TenantPermission."Execute Permission");
                    if RelevantRights(Rights) then
                        AddParents(1, TenantPermission."App ID", TenantPermission."Role ID");
                until TenantPermission.Next() = 0;
        end else
            MarkUnavailable('tenantPermissions', 'PermissionDenied');
    end;

    local procedure AddParents(Scope: Integer; AppId: Guid; RoleId: Code[30])
    var
        MetadataRelation: Record "Metadata Permission Set Rel.";
        TenantRelation: Record "Tenant Permission Set Rel.";
        VisitKey: Text;
    begin
        VisitKey := SetKey(Scope, AppId, RoleId);
        if CandidateKeys.ContainsKey(VisitKey) then
            exit;
        CandidateKeys.Add(VisitKey, true);
        if Scope = 0 then
            if MetadataRelation.ReadPermission() then begin
                MetadataRelation.SetRange("Related App ID", AppId);
                MetadataRelation.SetRange("Related Role ID", RoleId);
                MetadataRelation.SetRange(Type, MetadataRelation.Type::Include);
                if MetadataRelation.FindSet() then
                    repeat
                        AddParents(0, MetadataRelation."App ID", MetadataRelation."Role ID");
                    until MetadataRelation.Next() = 0;
            end else
                MarkUnavailable('metadataRelations', 'PermissionDenied');
        if TenantRelation.ReadPermission() then begin
            TenantRelation.SetRange("Related Scope", Scope);
            TenantRelation.SetRange("Related App ID", AppId);
            TenantRelation.SetRange("Related Role ID", RoleId);
            TenantRelation.SetRange(Type, TenantRelation.Type::Include);
            if TenantRelation.FindSet() then
                repeat
                    AddParents(1, TenantRelation."App ID", TenantRelation."Role ID");
                until TenantRelation.Next() = 0;
        end else
            MarkUnavailable('tenantRelations', 'PermissionDenied');
    end;

    local procedure SetKey(Scope: Integer; AppId: Guid; RoleId: Code[30]): Text
    begin
        exit(Format(Scope, 0, 9) + '/' + Format(AppId, 0, 4) + '/' + RoleId);
    end;

    local procedure RelevantRights(Rights: array[5] of Integer): Boolean
    var
        Index: Integer;
    begin
        for Index := 1 to 5 do
            if RequestedRights[Index] and (Rights[Index] <> 0) then
                exit(true);
        exit(false);
    end;

    local procedure ReadExpanded(PermissionSet: Record "Aggregate Permission Set"; var Rights: array[5] of Integer; var ObjectCount: Integer)
    var
        Expanded: Record "Expanded Permission";
        Objects: Record AllObj;
        Values: array[5] of Integer;
        WildcardCount: Integer;
    begin
        Expanded.SetRange(Scope, PermissionSet.Scope);
        Expanded.SetRange("App ID", PermissionSet."App ID");
        Expanded.SetRange("Role ID", PermissionSet."Role ID");
        ObjectCount := Expanded.Count();
        Expanded.SetRange("Object ID", 0);
        if Expanded.FindSet() then
            repeat
                if not WildcardCounts.Get(Expanded."Object Type", WildcardCount) then begin
                    Objects.SetRange("Object Type", Expanded."Object Type");
                    WildcardCount := Objects.Count();
                    WildcardCounts.Add(Expanded."Object Type", WildcardCount);
                end;
                ObjectCount += WildcardCount - 1;
            until Expanded.Next() = 0;
        Expanded.SetRange("Object Type", SearchObject."Object Type");
        Expanded.SetFilter("Object ID", '%1|%2', 0, SearchObject."Object ID");
        if Expanded.FindSet() then
            repeat
                SetRights(Values, Expanded."Read Permission", Expanded."Insert Permission", Expanded."Modify Permission", Expanded."Delete Permission", Expanded."Execute Permission");
                MergeRights(Rights, Values);
            until Expanded.Next() = 0;
    end;

    local procedure Trace(Scope: Integer; AppId: Guid; RoleId: Code[30]; Path: JsonArray; Visited: List of [Text]; var Entries: JsonArray; var RawRights: array[5] of Integer; var HasExclusion: Boolean; Depth: Integer; ExcludedPath: Boolean)
    var
        Metadata: Record "Metadata Permission";
        TenantPermission: Record "Tenant Permission";
        MetadataRelation: Record "Metadata Permission Set Rel.";
        TenantRelation: Record "Tenant Permission Set Rel.";
        Node: JsonObject;
        VisitKey: Text;
        Rights: array[5] of Integer;
    begin
        VisitKey := SetKey(Scope, AppId, RoleId);
        if (Depth >= 32) or Visited.Contains(VisitKey) then begin
            MarkUnavailable('grantingEntries', 'CycleOrDepthLimit');
            exit;
        end;
        Visited.Add(VisitKey);
        Node.Add('roleId', RoleId);
        Node.Add('appId', Format(AppId, 0, 4));
        Node.Add('scope', SelectStr(Scope + 1, 'System,Tenant'));
        Node.Add('excluded', ExcludedPath);
        Path.Add(Node);
        if Scope = 0 then begin
            if not Metadata.ReadPermission() or not MetadataRelation.ReadPermission() then begin
                MarkUnavailable('grantingEntries', 'PermissionDenied');
                Visited.Remove(VisitKey);
                exit;
            end;
            Metadata.SetRange("App ID", AppId);
            Metadata.SetRange("Role ID", RoleId);
            Metadata.SetRange("Object Type", SearchObject."Object Type");
            Metadata.SetFilter("Object ID", '%1|%2', 0, SearchObject."Object ID");
            if Metadata.FindSet() then
                repeat
                    SetRights(Rights, Metadata."Read Permission", Metadata."Insert Permission", Metadata."Modify Permission", Metadata."Delete Permission", Metadata."Execute Permission");
                    AddEntry(Rights, Metadata."Object ID", ExcludedPath or (Metadata.Type = Metadata.Type::Exclude), Path, Entries, RawRights, HasExclusion);
                until Metadata.Next() = 0;
            MetadataRelation.SetRange("App ID", AppId);
            MetadataRelation.SetRange("Role ID", RoleId);
            if MetadataRelation.FindSet() then
                repeat
                    if CandidateKeys.ContainsKey(SetKey(0, MetadataRelation."Related App ID", MetadataRelation."Related Role ID")) then
                        Trace(0, MetadataRelation."Related App ID", MetadataRelation."Related Role ID", Path.Clone().AsArray(), Visited, Entries, RawRights, HasExclusion, Depth + 1, ExcludedPath or (MetadataRelation.Type = MetadataRelation.Type::Exclude));
                until MetadataRelation.Next() = 0;
        end else begin
            if not TenantPermission.ReadPermission() or not TenantRelation.ReadPermission() then begin
                MarkUnavailable('grantingEntries', 'PermissionDenied');
                Visited.Remove(VisitKey);
                exit;
            end;
            TenantPermission.SetRange("App ID", AppId);
            TenantPermission.SetRange("Role ID", RoleId);
            TenantPermission.SetRange("Object Type", SearchObject."Object Type");
            TenantPermission.SetFilter("Object ID", '%1|%2', 0, SearchObject."Object ID");
            if TenantPermission.FindSet() then
                repeat
                    SetRights(Rights, TenantPermission."Read Permission", TenantPermission."Insert Permission", TenantPermission."Modify Permission", TenantPermission."Delete Permission", TenantPermission."Execute Permission");
                    AddEntry(Rights, TenantPermission."Object ID", ExcludedPath or (TenantPermission.Type = TenantPermission.Type::Exclude), Path, Entries, RawRights, HasExclusion);
                until TenantPermission.Next() = 0;
            TenantRelation.SetRange("App ID", AppId);
            TenantRelation.SetRange("Role ID", RoleId);
            if TenantRelation.FindSet() then
                repeat
                    if CandidateKeys.ContainsKey(SetKey(TenantRelation."Related Scope", TenantRelation."Related App ID", TenantRelation."Related Role ID")) then
                        Trace(TenantRelation."Related Scope", TenantRelation."Related App ID", TenantRelation."Related Role ID", Path.Clone().AsArray(), Visited, Entries, RawRights, HasExclusion, Depth + 1, ExcludedPath or (TenantRelation.Type = TenantRelation.Type::Exclude));
                until TenantRelation.Next() = 0;
        end;
        Visited.Remove(VisitKey);
    end;

    local procedure AddEntry(Rights: array[5] of Integer; ObjectId: Integer; Excluded: Boolean; Path: JsonArray; var Entries: JsonArray; var RawRights: array[5] of Integer; var HasExclusion: Boolean)
    var
        Entry: JsonObject;
        Index: Integer;
        Relevant: Boolean;
    begin
        for Index := 1 to 5 do
            Relevant := Relevant or (RequestedRights[Index] and (Rights[Index] <> 0));
        if not Relevant then
            exit;
        if Excluded then
            HasExclusion := true
        else
            MergeRights(RawRights, Rights);
        Entry.Add('objectId', ObjectId);
        Entry.Add('wildcard', ObjectId = 0);
        Entry.Add('excluded', Excluded);
        Entry.Add('path', Path);
        Entry.Add('permissions', RightsJson(Rights));
        Entries.Add(Entry);
    end;

    local procedure SetRights(var Rights: array[5] of Integer; ReadRight: Integer; InsertRight: Integer; ModifyRight: Integer; DeleteRight: Integer; ExecuteRight: Integer)
    begin
        Rights[1] := ReadRight;
        Rights[2] := InsertRight;
        Rights[3] := ModifyRight;
        Rights[4] := DeleteRight;
        Rights[5] := ExecuteRight;
    end;

    local procedure MergeRights(var Target: array[5] of Integer; Source: array[5] of Integer)
    var
        Index: Integer;
    begin
        for Index := 1 to 5 do
            if (Source[Index] = 1) or (Target[Index] = 0) then
                Target[Index] := Source[Index];
    end;

    local procedure Covers(Rights: array[5] of Integer; var IsIndirect: Boolean): Boolean
    var
        Index: Integer;
    begin
        for Index := 1 to 5 do
            if RequestedRights[Index] then begin
                if Rights[Index] = 0 then
                    exit(false);
                IsIndirect := IsIndirect or (Rights[Index] = 2);
            end;
        exit(true);
    end;

    local procedure RightsJson(Rights: array[5] of Integer) Result: JsonObject
    var
        Index: Integer;
    begin
        for Index := 1 to 5 do
            Result.Add(SelectStr(Index, 'read,insert,modify,delete,execute'), SelectStr(Rights[Index] + 1, 'None,Direct,Indirect'));
    end;

    local procedure AddPublisher(AppId: Guid; var App: JsonObject)
    var
        Installed: Record "NAV App Installed App";
    begin
        if IsNullGuid(AppId) then begin
            App.Add('publisher', '');
            exit;
        end;
        if not Installed.ReadPermission() then begin
            MarkUnavailable('app.publisher', 'PermissionDenied');
            exit;
        end;
        Installed.SetRange("App ID", AppId);
        if Installed.FindFirst() then
            App.Add('publisher', Installed.Publisher)
        else
            MarkUnavailable('app.publisher', 'NotAvailable');
    end;

    local procedure MarkUnavailable(Path: Text; Reason: Text)
    var
        Entry: JsonObject;
    begin
        Partial := true;
        Entry.Add('path', Path);
        Entry.Add('reason', Reason);
        if not UnavailableKeys.Contains(Path + '/' + Reason) then begin
            Unavailable.Add(Entry);
            UnavailableKeys.Add(Path + '/' + Reason);
        end;
    end;

    local procedure ResolveUser(Request: JsonObject; var Argument: Record "Message Argument ori"): Boolean
    var
        Identifier: Text;
        SecurityId: Guid;
    begin
        if not Input.ReadText(Request, 'user', Identifier, Argument) then
            exit(false);
        if Identifier = '' then
            exit(Input.Invalid('user', Argument));
        if Evaluate(SecurityId, Identifier) then begin
            if TargetUser.Get(SecurityId) then
                exit(true);
        end else begin
            TargetUser.SetRange("User Name", CopyStr(Identifier, 1, MaxStrLen(TargetUser."User Name")));
            if TargetUser.FindFirst() then
                exit(true);
        end;
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, UserNotFoundErr, 'user', '', UserExpectedTxt, UserNextStepTxt);
        exit(false);
    end;

    local procedure DiagnoseUser(var Diagnoses: JsonArray; var MissingReasons: JsonArray; var Missing: Boolean)
    var
        Check: Codeunit "CSP Eff Perm Check ori";
        Diagnosis: JsonObject;
        Item: JsonToken;
        Value: JsonToken;
        Collection: JsonToken;
        ReasonKeys: List of [Text];
        ReasonKey: Text;
        Index: Integer;
    begin
        for Index := 1 to 5 do
            if RequestedRights[Index] then begin
                Diagnosis := Check.Diagnose(TargetUser, RequestedCompany, SearchObject."Object Type", SearchObject."Object ID", Index);
                Diagnosis.Add('permission', SelectStr(Index, 'read,insert,modify,delete,execute'));
                Diagnoses.Add(Diagnosis);
                if Diagnosis.Get('grantingSources', Collection) then
                    foreach Item in Collection.AsArray() do
                        if Item.AsObject().Get('permissionSet', Value) then
                            if not GrantingRoles.Contains(Value.AsValue().AsText()) then
                                GrantingRoles.Add(Value.AsValue().AsText());
                Diagnosis.Get('allowed', Value);
                if not Value.AsValue().AsBoolean() then begin
                    Missing := true;
                    Diagnosis.Get('reasons', Collection);
                    foreach Item in Collection.AsArray() do begin
                        Item.AsObject().WriteTo(ReasonKey);
                        if not ReasonKeys.Contains(ReasonKey) then begin
                            ReasonKeys.Add(ReasonKey);
                            MissingReasons.Add(Item.AsObject().Clone());
                        end;
                    end;
                end;
            end;
    end;

    local procedure IsAssigned(PermissionSet: Record "Aggregate Permission Set"): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        if GrantingRoles.Contains(PermissionSet."Role ID") then
            exit(true);
        if not AccessControl.ReadPermission() then
            exit(false);
        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        AccessControl.SetRange("Role ID", PermissionSet."Role ID");
        AccessControl.SetRange(Scope, PermissionSet.Scope);
        AccessControl.SetRange("App ID", PermissionSet."App ID");
        AccessControl.SetFilter("Company Name", '%1|%2', '', RequestedCompany);
        exit(not AccessControl.IsEmpty());
    end;

    /// <summary>Stages nothing: returns a CSP.AccessControl.Prepare request for the best ranked, unassigned, non-broad direct candidate.</summary>
    local procedure BuildProposal(DirectSets: JsonArray; var Proposal: JsonObject): Boolean
    var
        Candidate: JsonObject;
        PrepareRequest: JsonObject;
        Item: JsonToken;
        Value: JsonToken;
    begin
        foreach Item in DirectSets do begin
            Candidate := Item.AsObject();
            if not (Flag(Candidate, 'excluded') or Flag(Candidate, 'broad') or Flag(Candidate, 'alreadyAssigned')) then begin
                PrepareRequest.Add('action', 'Add');
                PrepareRequest.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
                PrepareRequest.Add('companyName', RequestedCompany);
                Candidate.Get('roleId', Value);
                PrepareRequest.Add('roleId', Value.AsValue().AsText());
                Candidate.Get('scope', Value);
                PrepareRequest.Add('scope', Value.AsValue().AsText());
                Candidate.SelectToken('app.id', Value);
                PrepareRequest.Add('appId', Value.AsValue().AsText());
                Proposal.Add('messageType', 'CSP.AccessControl.Prepare');
                Proposal.Add('request', PrepareRequest);
                Proposal.Add('detail', ProposalDetailTxt);
                exit(true);
            end;
        end;
        exit(false);
    end;

    local procedure Flag(Candidate: JsonObject; Name: Text): Boolean
    var
        Value: JsonToken;
    begin
        if Candidate.Get(Name, Value) then
            exit(Value.AsValue().AsBoolean());
    end;
}

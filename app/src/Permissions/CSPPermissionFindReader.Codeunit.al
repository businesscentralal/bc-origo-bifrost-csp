namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Apps;
using System.Reflection;
using System.Security.AccessControl;

/// <summary>Finds permission sets using native expansion and traces raw include/exclude sources without granting access.</summary>
codeunit 73741103 "CSP Permission Find Reader ori"
{
    Access = Internal;

    var
        SearchObject: Record AllObjWithCaption;
        Input: Codeunit "CSP Permission Find Input ori";
        RequestedRights: array[5] of Boolean;
        Partial: Boolean;
        Unavailable: JsonArray;
        UnavailableKeys: List of [Text];

    /// <summary>Validates the request and returns paged, ranked candidates using the caller's source permissions.</summary>
    procedure Execute(var Argument: Record "Message Argument ori")
    var
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        Request: JsonObject;
        Result: JsonObject;
        Parsed: JsonObject;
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
        Clear(Partial);
        Clear(Unavailable);
        Clear(UnavailableKeys);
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
        // AC3 integration must reuse CSP.EffectivePermissions.Check from issue #19.
        // Until that dependency is present, never manufacture a diagnosis or a staged proposal.
        if Request.Contains('user') or Request.Contains('company') then begin
            Input.Invalid('user/company: requires CSP.EffectivePermissions.Check', Argument);
            exit;
        end;
        FindCandidates(ScopeFilter, AppFilter, Request.Contains('appId'), Take, Skip, DirectSets, IndirectSets, Total);
        Parsed.Add('objectType', Input.TypeName(SearchObject."Object Type"));
        Parsed.Add('objectId', SearchObject."Object ID");
        Parsed.Add('objectName', SearchObject.Name);
        Parsed.Add('permissions', Input.PermissionNames(RequestedRights));
        Result.Add('parsed', Parsed);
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
        if ScopeFilter = 'tenant' then
            PermissionSet.SetRange(Scope, PermissionSet.Scope::Tenant);
        if ScopeFilter in ['system', 'extension'] then
            PermissionSet.SetRange(Scope, PermissionSet.Scope::System);
        if FilterApp then
            PermissionSet.SetRange("App ID", AppFilter);
        if PermissionSet.FindSet() then
            repeat
                if (ScopeFilter <> 'extension') or not IsNullGuid(PermissionSet."App ID") then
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

    local procedure ReadExpanded(PermissionSet: Record "Aggregate Permission Set"; var Rights: array[5] of Integer; var ObjectCount: Integer)
    var
        Expanded: Record "Expanded Permission";
        Objects: Record AllObj;
        Values: array[5] of Integer;
    begin
        Expanded.SetRange(Scope, PermissionSet.Scope);
        Expanded.SetRange("App ID", PermissionSet."App ID");
        Expanded.SetRange("Role ID", PermissionSet."Role ID");
        if Expanded.FindSet() then
            repeat
                if Expanded."Object ID" = 0 then begin
                    Objects.SetRange("Object Type", Expanded."Object Type");
                    ObjectCount += Objects.Count();
                end else
                    ObjectCount += 1;
                if (Expanded."Object Type" = SearchObject."Object Type") and (Expanded."Object ID" in [0, SearchObject."Object ID"]) then begin
                    Values[1] := Expanded."Read Permission";
                    Values[2] := Expanded."Insert Permission";
                    Values[3] := Expanded."Modify Permission";
                    Values[4] := Expanded."Delete Permission";
                    Values[5] := Expanded."Execute Permission";
                    MergeRights(Rights, Values);
                end;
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
        VisitKey := Format(Scope, 0, 9) + '/' + Format(AppId, 0, 4) + '/' + RoleId;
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
}

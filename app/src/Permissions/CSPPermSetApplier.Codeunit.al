namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;
using System.Security.Encryption;

/// <summary>
/// Applies a change to a tenant permission set: <c>Create</c> a new tenant set, <c>Clone</c> any permission set into a
/// new tenant set (a flat copy of its expanded permissions), or <c>Edit</c> an existing tenant set (add or remove
/// permission lines and included sets). System and extension permission sets are never edited.
/// Payload: <c>action</c>, <c>roleId</c>, optional <c>name</c>; for Clone <c>sourceRoleId</c> and optional
/// <c>sourceAppId</c> and <c>sourceScope</c> (System or Tenant); optional arrays <c>addPermissions</c>
/// (<c>objectType</c>, <c>objectId</c>, <c>read</c>, <c>insert</c>, <c>modify</c>, <c>delete</c>, <c>execute</c> as Yes,
/// Indirect or empty), <c>removePermissions</c> (<c>objectType</c>, <c>objectId</c>), <c>addIncludedSets</c> and
/// <c>removeIncludedSets</c> (<c>roleId</c>, optional <c>appId</c> and <c>scope</c>).
/// </summary>
codeunit 73741157 "CSP PermSet Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;
    Permissions = tabledata "Tenant Permission Set" = r,
                  tabledata "Tenant Permission" = r,
                  tabledata "Tenant Permission Set Rel." = r,
                  tabledata "Aggregate Permission Set" = r,
                  tabledata "Expanded Permission" = r;

    var
        CreateTok: Label 'Create', Locked = true;
        CloneTok: Label 'Clone', Locked = true;
        EditTok: Label 'Edit', Locked = true;
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;
        FingerprintTok: Label 'Exists=%1;Lines=%2;Included=%3;Sum=%4;Source=%5', Locked = true;
        BadActionErr: Label 'The action must be Create, Clone or Edit.', Comment = 'is-IS=Aðgerðin verður að vera Create, Clone eða Edit.';
        MissingErr: Label 'The payload must contain %1.', Comment = '%1 = the property name, is-IS=Gögnin verða að innihalda %1.';
        BadValueErr: Label 'The value of %1 is not valid: %2.', Comment = '%1 = the property name, %2 = the value, is-IS=Gildið á %1 er ekki gilt: %2.';
        TooLongErr: Label 'The permission set id can have at most 20 characters.', Comment = 'is-IS=Auðkenni heimildasamstæðu má vera í mesta lagi 20 stafir.';
        ExistsErr: Label 'A permission set with the id %1 already exists.', Comment = '%1 = role id, is-IS=Heimildasamstæða með auðkennið %1 er þegar til.';
        NotTenantErr: Label 'Permission set %1 is a system or extension permission set and cannot be edited. Only tenant permission sets can be edited; clone it to a tenant set first.', Comment = '%1 = role id, is-IS=Heimildasamstæða %1 er kerfis- eða viðbótarheimildasamstæða og henni er ekki hægt að breyta. Aðeins er hægt að breyta heimildasamstæðum leigjanda; afritaðu hana fyrst í heimildasamstæðu leigjanda.';
        NotFoundErr: Label 'The permission set %1 does not exist.', Comment = '%1 = role id, is-IS=Heimildasamstæðan %1 er ekki til.';
        NoLineErr: Label 'Permission set %1 has no permission for %2 %3.', Comment = '%1 = role id, %2 = object type, %3 = object id, is-IS=Heimildasamstæða %1 hefur enga heimild fyrir %2 %3.';
        ExcludedErr: Label 'Permission set %1 excludes %2. Remove the exclusion before preparing an include.', Comment = '%1 = role id, %2 = excluded role id, is-IS=Heimildasamstæða %1 útilokar %2. Fjarlægðu útilokunina áður en þú undirbýrð innifalda samstæðu.';
        NotIncludedErr: Label 'Permission set %1 does not include %2.', Comment = '%1 = role id, %2 = included role id, is-IS=Heimildasamstæða %1 inniheldur ekki %2.';
        SelfIncludeErr: Label 'A permission set cannot include itself.', Comment = 'is-IS=Heimildasamstæða getur ekki innihaldið sjálfa sig.';
        NothingErr: Label 'An Edit must add or remove at least one permission or included set.', Comment = 'is-IS=Breyting verður að bæta við eða fjarlægja að minnsta kosti eina heimild eða innifalda samstæðu.';
        NoPermissionErr: Label 'You need permission to change tenant permission sets.', Comment = 'is-IS=Þú þarft heimild til að breyta heimildasamstæðum leigjanda.';
        SetLbl: Label 'Tenant permission set %1', Comment = '%1 = role id, is-IS=Heimildasamstæða leigjanda %1';
        ExistsLbl: Label 'Exists', Comment = 'is-IS=Til';
        NotExistsLbl: Label 'Does not exist', Comment = 'is-IS=Ekki til';
        CopyLbl: Label 'Copied from %1', Comment = '%1 = source role id, is-IS=Afritað úr %1';
        CopyCountLbl: Label '%1 permissions', Comment = '%1 = number of permissions, is-IS=%1 heimildir';
        PermissionLbl: Label 'Permission %1 %2', Comment = '%1 = object type, %2 = object id, is-IS=Heimild %1 %2';
        IncludedLbl: Label 'Included set %1', Comment = '%1 = role id, is-IS=Innifalin samstæða %1';
        NoneLbl: Label 'None', Comment = 'is-IS=Engin';
        IncludedYesLbl: Label 'Included', Comment = 'is-IS=Innifalin';
        RwxLbl: Label 'R=%1 I=%2 M=%3 D=%4 X=%5', Comment = '%1..%5 = the permission values, is-IS=R=%1 I=%2 M=%3 D=%4 X=%5';
        WarningLbl: Label 'WARNING: this gives the tenant set full control (%1).', Comment = '%1 = SUPER or SECURITY, is-IS=VIÐVÖRUN: þetta veitir heimildasamstæðu leigjanda full yfirráð (%1).';

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Payload: JsonObject;
        Action: Text;
        RoleId: Text;
    begin
        Payload := Request.GetPayload();
        Action := GetAction(Payload);
        RoleId := GetRoleId(Payload, 'roleId');
        case Action of
            CreateTok, CloneTok:
                begin
                    if AnySetExists(RoleId) then
                        Error(ExistsErr, RoleId);
                    if Action = CloneTok then
                        CheckSourceExists(Payload);
                end;
            EditTok:
                begin
                    CheckIsTenantSet(RoleId);
                    if not HasEdits(Payload) then
                        Error(NothingErr);
                    CheckRemovals(Payload, RoleId);
                end;
        end;
        CheckAdditions(Payload, RoleId);
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
    begin
        if not (TenantPermissionSet.WritePermission() and TenantPermission.WritePermission() and TenantPermissionSetRel.WritePermission()) then
            Error(NoPermissionErr);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        RoleId: Text;
        Exists: Integer;
        Sum: BigInteger;
        SourceFingerprint: Text;
    begin
        Payload := Request.GetPayload();
        RoleId := GetRoleId(Payload, 'roleId');
        if AnySetExists(RoleId) then
            Exists := 1;
        FilterTenantLines(TenantPermission, RoleId);
        if TenantPermission.FindSet() then
            repeat
                Sum += TenantPermission."Object ID" + TenantPermission."Object Type" * 7 + TenantPermission."Read Permission" * 11 +
                       TenantPermission."Insert Permission" * 13 + TenantPermission."Modify Permission" * 17 +
                       TenantPermission."Delete Permission" * 19 + TenantPermission."Execute Permission" * 23;
            until TenantPermission.Next() = 0;
        FilterTenantRels(TenantPermissionSetRel, RoleId);
        SourceFingerprint := '0';
        if GetAction(Payload) = CloneTok then
            SourceFingerprint := GetSourceFingerprint(Payload);
        exit(StrSubstNo(FingerprintTok, Format(Exists, 0, 9), Format(TenantPermission.Count(), 0, 9), Format(TenantPermissionSetRel.Count(), 0, 9), Format(Sum, 0, 9), SourceFingerprint));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        ExpandedPermission: Record "Expanded Permission";
        Payload: JsonObject;
        Item: JsonObject;
        Items: JsonArray;
        RoleId: Text;
        Action: Text;
        Index: Integer;
    begin
        Payload := Request.GetPayload();
        Action := GetAction(Payload);
        RoleId := GetRoleId(Payload, 'roleId');
        if Action = EditTok then
            Lines.AddLine(StrSubstNo(SetLbl, RoleId), ExistsLbl, ExistsLbl, false)
        else
            Lines.AddLine(StrSubstNo(SetLbl, RoleId), NotExistsLbl, ExistsLbl, false);
        if Action = CloneTok then begin
            FilterSource(ExpandedPermission, Payload);
            Lines.AddLine(StrSubstNo(CopyLbl, GetRoleId(Payload, 'sourceRoleId')), '', StrSubstNo(CopyCountLbl, ExpandedPermission.Count()), false);
            if IsPrivileged(GetRoleId(Payload, 'sourceRoleId')) then
                Lines.AddLine(StrSubstNo(WarningLbl, UpperCase(GetRoleId(Payload, 'sourceRoleId'))), '', '', true);
        end;
        Items := GetArray(Payload, 'addPermissions');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            Lines.AddLine(StrSubstNo(PermissionLbl, GetText(Item, 'objectType', true), GetText(Item, 'objectId', true)), CurrentLineText(RoleId, Item), NewLineText(Item), false);
        end;
        Items := GetArray(Payload, 'removePermissions');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            Lines.AddLine(StrSubstNo(PermissionLbl, GetText(Item, 'objectType', true), GetText(Item, 'objectId', true)), CurrentLineText(RoleId, Item), NoneLbl, false);
        end;
        Items := GetArray(Payload, 'addIncludedSets');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            Lines.AddLine(StrSubstNo(IncludedLbl, GetRoleId(Item, 'roleId')), NoneLbl, IncludedYesLbl, false);
            if IsPrivileged(GetRoleId(Item, 'roleId')) then
                Lines.AddLine(StrSubstNo(WarningLbl, UpperCase(GetRoleId(Item, 'roleId'))), '', '', true);
        end;
        Items := GetArray(Payload, 'removeIncludedSets');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            Lines.AddLine(StrSubstNo(IncludedLbl, GetRoleId(Item, 'roleId')), IncludedYesLbl, NoneLbl, false);
        end;
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        Payload: JsonObject;
        RoleId: Text;
        Action: Text;
        EmptyGuid: Guid;
    begin
        Payload := Request.GetPayload();
        Action := GetAction(Payload);
        RoleId := GetRoleId(Payload, 'roleId');
        if Action in [CreateTok, CloneTok] then begin
            TenantPermissionSet.Init();
            TenantPermissionSet."App ID" := EmptyGuid;
            TenantPermissionSet."Role ID" := CopyStr(RoleId, 1, MaxStrLen(TenantPermissionSet."Role ID"));
            TenantPermissionSet.Name := CopyStr(GetText(Payload, 'name', false), 1, MaxStrLen(TenantPermissionSet.Name));
            if TenantPermissionSet.Name = '' then
                TenantPermissionSet.Name := TenantPermissionSet."Role ID";
            TenantPermissionSet.Assignable := true;
            TenantPermissionSet.Insert(true);
            if Action = CloneTok then
                CopySource(Payload, RoleId);
        end;
        ApplyRemovals(Payload, RoleId);
        ApplyAdditions(Payload, RoleId);
    end;

    /// <summary>True when the change makes the tenant set SUPER or SECURITY equivalent (clone or include of such a set).</summary>
    /// <param name="Request">The change request.</param>
    /// <returns>True when a second person must confirm.</returns>
    internal procedure GrantsPrivileged(var Request: Record "CSP Change Request ori"): Boolean
    var
        Payload: JsonObject;
        Items: JsonArray;
        Index: Integer;
    begin
        Payload := Request.GetPayload();
        if GetText(Payload, 'action', false) = CloneTok then
            if IsPrivileged(GetText(Payload, 'sourceRoleId', false)) then
                exit(true);
        Items := GetArray(Payload, 'addIncludedSets');
        for Index := 0 to Items.Count() - 1 do
            if IsPrivileged(GetText(GetItem(Items, Index), 'roleId', false)) then
                exit(true);
        exit(false);
    end;

    local procedure GetSourceFingerprint(Payload: JsonObject): Text
    var
        ExpandedPermission: Record "Expanded Permission";
        CryptographyManagement: Codeunit "Cryptography Management";
        Rows: JsonArray;
        Row: JsonArray;
        Canonical: Text;
        ExpandedHash: Text;
        Visited: List of [Text];
    begin
        FilterSource(ExpandedPermission, Payload);
        // Primary-key order and JSON boundaries make every identity, right and filter part of the snapshot.
        if ExpandedPermission.FindSet() then
            repeat
                Clear(Row);
                Row.Add(Format(ExpandedPermission."App ID", 0, 4));
                Row.Add(ExpandedPermission."Role ID");
                Row.Add(Format(ExpandedPermission.Scope, 0, 9));
                Row.Add(Format(ExpandedPermission."Object Type", 0, 9));
                Row.Add(ExpandedPermission."Object ID");
                Row.Add(Format(ExpandedPermission."Read Permission", 0, 9));
                Row.Add(Format(ExpandedPermission."Insert Permission", 0, 9));
                Row.Add(Format(ExpandedPermission."Modify Permission", 0, 9));
                Row.Add(Format(ExpandedPermission."Delete Permission", 0, 9));
                Row.Add(Format(ExpandedPermission."Execute Permission", 0, 9));
                Row.Add(Format(ExpandedPermission."Security Filter"));
                Rows.Add(Row);
            until ExpandedPermission.Next() = 0;
        Rows.WriteTo(Canonical);
        ExpandedHash := CryptographyManagement.GenerateHash(Canonical, 2);
        if ExpandedPermission.GetRangeMin(Scope) <> ExpandedPermission.Scope::Tenant then
            exit(ExpandedHash);
        Clear(Rows);
        AddRawSourceGraph(ExpandedPermission.GetRangeMin("App ID"), ExpandedPermission.GetRangeMin("Role ID"), Rows, Visited);
        Rows.WriteTo(Canonical);
        exit(ExpandedHash + ';Raw=' + CryptographyManagement.GenerateHash(Canonical, 2));
    end;

    local procedure AddRawSourceGraph(AppId: Guid; RoleId: Code[30]; var Rows: JsonArray; var Visited: List of [Text])
    var
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Row: JsonArray;
        Identity: Text;
    begin
        // JSON identity boundaries distinguish role names and stop repeated/cyclic tenant references.
        Row.Add(Format(AppId, 0, 4));
        Row.Add(RoleId);
        Row.Add(Format(TenantPermissionSetRel."Related Scope"::Tenant, 0, 9));
        Row.WriteTo(Identity);
        if Visited.Contains(Identity) then
            exit;
        Visited.Add(Identity);
        Rows.Add(Row);
        TenantPermission.SetRange("App ID", AppId);
        TenantPermission.SetRange("Role ID", RoleId);
        if TenantPermission.FindSet() then
            repeat
                Clear(Row);
                Row.Add(Format(TenantPermission."App ID", 0, 4));
                Row.Add(TenantPermission."Role ID");
                Row.Add(Format(TenantPermission."Object Type", 0, 9));
                Row.Add(TenantPermission."Object ID");
                Row.Add(Format(TenantPermission."Read Permission", 0, 9));
                Row.Add(Format(TenantPermission."Insert Permission", 0, 9));
                Row.Add(Format(TenantPermission."Modify Permission", 0, 9));
                Row.Add(Format(TenantPermission."Delete Permission", 0, 9));
                Row.Add(Format(TenantPermission."Execute Permission", 0, 9));
                Row.Add(Format(TenantPermission."Security Filter"));
                Rows.Add(Row);
            until TenantPermission.Next() = 0;
        TenantPermissionSetRel.SetRange("App ID", AppId);
        TenantPermissionSetRel.SetRange("Role ID", RoleId);
        if TenantPermissionSetRel.FindSet() then
            repeat
                Clear(Row);
                Row.Add(Format(TenantPermissionSetRel."Related App ID", 0, 4));
                Row.Add(TenantPermissionSetRel."Related Role ID");
                Row.Add(Format(TenantPermissionSetRel."Related Scope", 0, 9));
                Row.Add(Format(TenantPermissionSetRel.Type, 0, 9));
                Rows.Add(Row);
                if TenantPermissionSetRel."Related Scope" = TenantPermissionSetRel."Related Scope"::Tenant then
                    AddRawSourceGraph(TenantPermissionSetRel."Related App ID", TenantPermissionSetRel."Related Role ID", Rows, Visited);
            until TenantPermissionSetRel.Next() = 0;
    end;

    local procedure CopySource(Payload: JsonObject; RoleId: Text)
    var
        ExpandedPermission: Record "Expanded Permission";
        TenantPermission: Record "Tenant Permission";
        EmptyGuid: Guid;
    begin
        FilterSource(ExpandedPermission, Payload);
        if ExpandedPermission.FindSet() then
            repeat
                TenantPermission.Init();
                TenantPermission."App ID" := EmptyGuid;
                TenantPermission."Role ID" := CopyStr(RoleId, 1, MaxStrLen(TenantPermission."Role ID"));
                TenantPermission."Object Type" := ExpandedPermission."Object Type";
                TenantPermission."Object ID" := ExpandedPermission."Object ID";
                TenantPermission."Read Permission" := ExpandedPermission."Read Permission";
                TenantPermission."Insert Permission" := ExpandedPermission."Insert Permission";
                TenantPermission."Modify Permission" := ExpandedPermission."Modify Permission";
                TenantPermission."Delete Permission" := ExpandedPermission."Delete Permission";
                TenantPermission."Execute Permission" := ExpandedPermission."Execute Permission";
                TenantPermission."Security Filter" := ExpandedPermission."Security Filter";
                TenantPermission.Insert(true);
            until ExpandedPermission.Next() = 0;
    end;

    local procedure ApplyRemovals(Payload: JsonObject; RoleId: Text)
    var
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Items: JsonArray;
        Index: Integer;
    begin
        Items := GetArray(Payload, 'removePermissions');
        for Index := 0 to Items.Count() - 1 do
            if FindLine(TenantPermission, RoleId, GetItem(Items, Index)) then
                TenantPermission.Delete(true);
        Items := GetArray(Payload, 'removeIncludedSets');
        for Index := 0 to Items.Count() - 1 do
            if FindRel(TenantPermissionSetRel, RoleId, GetItem(Items, Index), TenantPermissionSetRel.Type::Include) then
                TenantPermissionSetRel.Delete(true);
    end;

    local procedure ApplyAdditions(Payload: JsonObject; RoleId: Text)
    var
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Item: JsonObject;
        Items: JsonArray;
        Index: Integer;
        EmptyGuid: Guid;
        Found: Boolean;
    begin
        Items := GetArray(Payload, 'addPermissions');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            Found := FindLine(TenantPermission, RoleId, Item);
            if not Found then begin
                TenantPermission.Init();
                TenantPermission."App ID" := EmptyGuid;
                TenantPermission."Role ID" := CopyStr(RoleId, 1, MaxStrLen(TenantPermission."Role ID"));
                TenantPermission."Object Type" := GetObjectType(Item);
                TenantPermission."Object ID" := GetObjectId(Item);
            end;
            TenantPermission."Read Permission" := GetPermissionValue(Item, 'read');
            TenantPermission."Insert Permission" := GetPermissionValue(Item, 'insert');
            TenantPermission."Modify Permission" := GetPermissionValue(Item, 'modify');
            TenantPermission."Delete Permission" := GetPermissionValue(Item, 'delete');
            TenantPermission."Execute Permission" := GetPermissionValue(Item, 'execute');
            if Found then
                TenantPermission.Modify(true)
            else
                TenantPermission.Insert(true);
        end;
        Items := GetArray(Payload, 'addIncludedSets');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            if not FindRel(TenantPermissionSetRel, RoleId, Item, TenantPermissionSetRel.Type::Include) then begin
                TenantPermissionSetRel.Init();
                TenantPermissionSetRel."App ID" := EmptyGuid;
                TenantPermissionSetRel."Role ID" := CopyStr(RoleId, 1, MaxStrLen(TenantPermissionSetRel."Role ID"));
                TenantPermissionSetRel."Related App ID" := ResolveAppId(Item);
                TenantPermissionSetRel."Related Role ID" := CopyStr(GetRoleId(Item, 'roleId'), 1, MaxStrLen(TenantPermissionSetRel."Related Role ID"));
                TenantPermissionSetRel."Related Scope" := GetScope(Item, 'scope');
                TenantPermissionSetRel.Type := TenantPermissionSetRel.Type::Include;
                TenantPermissionSetRel.Insert(true);
            end;
        end;
    end;

    local procedure CheckIsTenantSet(RoleId: Text)
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        EmptyGuid: Guid;
    begin
        if TenantPermissionSet.Get(EmptyGuid, CopyStr(RoleId, 1, MaxStrLen(TenantPermissionSet."Role ID"))) then
            exit;
        if AnySetExists(RoleId) then
            Error(NotTenantErr, RoleId);
        Error(NotFoundErr, RoleId);
    end;

    local procedure CheckSourceExists(Payload: JsonObject)
    var
        AggregatePermissionSet: Record "Aggregate Permission Set";
        SourceRoleId: Text;
    begin
        SourceRoleId := GetRoleId(Payload, 'sourceRoleId');
        AggregatePermissionSet.SetRange("Role ID", CopyStr(SourceRoleId, 1, MaxStrLen(AggregatePermissionSet."Role ID")));
        AggregatePermissionSet.SetRange(Scope, GetScope(Payload, 'sourceScope'));
        if GetText(Payload, 'sourceAppId', false) <> '' then
            AggregatePermissionSet.SetRange("App ID", GetGuid(Payload, 'sourceAppId'));
        if AggregatePermissionSet.IsEmpty() then
            Error(NotFoundErr, SourceRoleId);
    end;

    local procedure CheckRemovals(Payload: JsonObject; RoleId: Text)
    var
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Item: JsonObject;
        Items: JsonArray;
        Index: Integer;
    begin
        Items := GetArray(Payload, 'removePermissions');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            if not FindLine(TenantPermission, RoleId, Item) then
                Error(NoLineErr, RoleId, GetText(Item, 'objectType', true), GetText(Item, 'objectId', true));
        end;
        Items := GetArray(Payload, 'removeIncludedSets');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            if not FindRel(TenantPermissionSetRel, RoleId, Item, TenantPermissionSetRel.Type::Include) then
                Error(NotIncludedErr, RoleId, GetRoleId(Item, 'roleId'));
        end;
    end;

    local procedure CheckAdditions(Payload: JsonObject; RoleId: Text)
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        AggregatePermissionSet: Record "Aggregate Permission Set";
        Item: JsonObject;
        Items: JsonArray;
        Index: Integer;
        IncludedRoleId: Text;
    begin
        Items := GetArray(Payload, 'addPermissions');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            GetObjectType(Item);
            GetObjectId(Item);
            GetPermissionValue(Item, 'read');
            GetPermissionValue(Item, 'insert');
            GetPermissionValue(Item, 'modify');
            GetPermissionValue(Item, 'delete');
            GetPermissionValue(Item, 'execute');
        end;
        Items := GetArray(Payload, 'addIncludedSets');
        for Index := 0 to Items.Count() - 1 do begin
            Item := GetItem(Items, Index);
            IncludedRoleId := GetRoleId(Item, 'roleId');
            if UpperCase(IncludedRoleId) = UpperCase(RoleId) then
                Error(SelfIncludeErr);
            AggregatePermissionSet.Reset();
            AggregatePermissionSet.SetRange("Role ID", CopyStr(IncludedRoleId, 1, MaxStrLen(AggregatePermissionSet."Role ID")));
            AggregatePermissionSet.SetRange(Scope, GetScope(Item, 'scope'));
            if GetText(Item, 'appId', false) <> '' then
                AggregatePermissionSet.SetRange("App ID", GetGuid(Item, 'appId'));
            if AggregatePermissionSet.IsEmpty() then
                Error(NotFoundErr, IncludedRoleId);
            if FindRel(TenantPermissionSetRel, RoleId, Item, TenantPermissionSetRel.Type::Exclude) then
                Error(ExcludedErr, RoleId, IncludedRoleId);
        end;
    end;

    local procedure ResolveAppId(Item: JsonObject): Guid
    var
        AggregatePermissionSet: Record "Aggregate Permission Set";
    begin
        if GetText(Item, 'appId', false) <> '' then
            exit(GetGuid(Item, 'appId'));
        AggregatePermissionSet.SetRange("Role ID", CopyStr(GetRoleId(Item, 'roleId'), 1, MaxStrLen(AggregatePermissionSet."Role ID")));
        AggregatePermissionSet.SetRange(Scope, GetScope(Item, 'scope'));
        if AggregatePermissionSet.FindFirst() then
            exit(AggregatePermissionSet."App ID");
    end;

    local procedure HasEdits(Payload: JsonObject): Boolean
    begin
        exit((GetArray(Payload, 'addPermissions').Count() + GetArray(Payload, 'removePermissions').Count() +
              GetArray(Payload, 'addIncludedSets').Count() + GetArray(Payload, 'removeIncludedSets').Count()) > 0);
    end;

    local procedure AnySetExists(RoleId: Text): Boolean
    var
        AggregatePermissionSet: Record "Aggregate Permission Set";
    begin
        AggregatePermissionSet.SetRange("Role ID", CopyStr(RoleId, 1, MaxStrLen(AggregatePermissionSet."Role ID")));
        exit(not AggregatePermissionSet.IsEmpty());
    end;

    local procedure FilterTenantLines(var TenantPermission: Record "Tenant Permission"; RoleId: Text)
    var
        EmptyGuid: Guid;
    begin
        TenantPermission.SetRange("App ID", EmptyGuid);
        TenantPermission.SetRange("Role ID", CopyStr(RoleId, 1, MaxStrLen(TenantPermission."Role ID")));
    end;

    local procedure FilterTenantRels(var TenantPermissionSetRel: Record "Tenant Permission Set Rel."; RoleId: Text)
    var
        EmptyGuid: Guid;
    begin
        TenantPermissionSetRel.SetRange("App ID", EmptyGuid);
        TenantPermissionSetRel.SetRange("Role ID", CopyStr(RoleId, 1, MaxStrLen(TenantPermissionSetRel."Role ID")));
    end;

    local procedure FilterSource(var ExpandedPermission: Record "Expanded Permission"; Payload: JsonObject)
    var
        AggregatePermissionSet: Record "Aggregate Permission Set";
    begin
        AggregatePermissionSet.SetRange("Role ID", CopyStr(GetText(Payload, 'sourceRoleId', true), 1, MaxStrLen(AggregatePermissionSet."Role ID")));
        AggregatePermissionSet.SetRange(Scope, GetScope(Payload, 'sourceScope'));
        if GetText(Payload, 'sourceAppId', false) <> '' then
            AggregatePermissionSet.SetRange("App ID", GetGuid(Payload, 'sourceAppId'));
        AggregatePermissionSet.FindFirst();
        ExpandedPermission.Reset();
        ExpandedPermission.SetRange("Role ID", AggregatePermissionSet."Role ID");
        ExpandedPermission.SetRange(Scope, AggregatePermissionSet.Scope);
        // The virtual expansion needs a complete set key, including the empty app ID for tenant sets.
        ExpandedPermission.SetRange("App ID", AggregatePermissionSet."App ID");
    end;

    local procedure FindLine(var TenantPermission: Record "Tenant Permission"; RoleId: Text; Item: JsonObject): Boolean
    var
        EmptyGuid: Guid;
    begin
        exit(TenantPermission.Get(EmptyGuid, CopyStr(RoleId, 1, MaxStrLen(TenantPermission."Role ID")), GetObjectType(Item), GetObjectId(Item)));
    end;

    local procedure FindRel(var TenantPermissionSetRel: Record "Tenant Permission Set Rel."; RoleId: Text; Item: JsonObject; RelationType: Option Include,Exclude): Boolean
    begin
        TenantPermissionSetRel.Reset();
        FilterTenantRels(TenantPermissionSetRel, RoleId);
        TenantPermissionSetRel.SetRange(Type, RelationType);
        TenantPermissionSetRel.SetRange("Related Scope", GetScope(Item, 'scope'));
        TenantPermissionSetRel.SetRange("Related Role ID", CopyStr(GetRoleId(Item, 'roleId'), 1, MaxStrLen(TenantPermissionSetRel."Related Role ID")));
        TenantPermissionSetRel.SetRange("Related App ID", ResolveAppId(Item));
        exit(TenantPermissionSetRel.FindFirst());
    end;

    local procedure CurrentLineText(RoleId: Text; Item: JsonObject): Text
    var
        TenantPermission: Record "Tenant Permission";
    begin
        if not FindLine(TenantPermission, RoleId, Item) then
            exit(NoneLbl);
        exit(StrSubstNo(RwxLbl, TenantPermission."Read Permission", TenantPermission."Insert Permission", TenantPermission."Modify Permission",
            TenantPermission."Delete Permission", TenantPermission."Execute Permission"));
    end;

    local procedure NewLineText(Item: JsonObject): Text
    var
        TenantPermission: Record "Tenant Permission";
    begin
        TenantPermission."Read Permission" := GetPermissionValue(Item, 'read');
        TenantPermission."Insert Permission" := GetPermissionValue(Item, 'insert');
        TenantPermission."Modify Permission" := GetPermissionValue(Item, 'modify');
        TenantPermission."Delete Permission" := GetPermissionValue(Item, 'delete');
        TenantPermission."Execute Permission" := GetPermissionValue(Item, 'execute');
        exit(StrSubstNo(RwxLbl, TenantPermission."Read Permission", TenantPermission."Insert Permission", TenantPermission."Modify Permission",
            TenantPermission."Delete Permission", TenantPermission."Execute Permission"));
    end;

    local procedure GetAction(Payload: JsonObject): Text
    var
        Action: Text;
    begin
        Action := GetText(Payload, 'action', true);
        if not (Action in [CreateTok, CloneTok, EditTok]) then
            Error(BadActionErr);
        exit(Action);
    end;

    local procedure GetRoleId(Payload: JsonObject; PropertyName: Text): Text
    var
        RoleId: Text;
    begin
        RoleId := GetText(Payload, PropertyName, true);
        if StrLen(RoleId) > 20 then
            Error(TooLongErr);
        exit(RoleId);
    end;

    local procedure GetObjectType(Item: JsonObject): Option
    var
        TenantPermission: Record "Tenant Permission";
        Value: Text;
    begin
        Value := GetText(Item, 'objectType', true);
        if not Evaluate(TenantPermission."Object Type", Value) then
            Error(BadValueErr, 'objectType', Value);
        exit(TenantPermission."Object Type");
    end;

    local procedure GetObjectId(Item: JsonObject): Integer
    var
        Value: Text;
        Result: Integer;
    begin
        Value := GetText(Item, 'objectId', true);
        if not Evaluate(Result, Value) or (Result < 0) then
            Error(BadValueErr, 'objectId', Value);
        exit(Result);
    end;

    local procedure GetPermissionValue(Item: JsonObject; PropertyName: Text): Option
    var
        TenantPermission: Record "Tenant Permission";
        Value: Text;
    begin
        Value := GetText(Item, PropertyName, false);
        case LowerCase(Value) of
            '', 'no', 'none':
                exit(TenantPermission."Read Permission"::" ");
            'yes':
                exit(TenantPermission."Read Permission"::Yes);
            'indirect':
                exit(TenantPermission."Read Permission"::Indirect);
        end;
        Error(BadValueErr, PropertyName, Value);
    end;

    local procedure GetScope(Payload: JsonObject; PropertyName: Text): Option System,Tenant
    var
        Value: Text;
    begin
        Value := LowerCase(GetText(Payload, PropertyName, false));
        case Value of
            '', 'system':
                exit(0);
            'tenant':
                exit(1);
        end;
        Error(BadValueErr, PropertyName, Value);
    end;

    local procedure GetGuid(Payload: JsonObject; PropertyName: Text): Guid
    var
        Result: Guid;
        Value: Text;
    begin
        Value := GetText(Payload, PropertyName, false);
        if Value <> '' then
            if not Evaluate(Result, Value) then
                Error(BadValueErr, PropertyName, Value);
        exit(Result);
    end;

    local procedure IsPrivileged(RoleId: Text): Boolean
    begin
        exit(UpperCase(RoleId) in [SuperTok, SecurityTok]);
    end;

    local procedure GetArray(Payload: JsonObject; PropertyName: Text): JsonArray
    var
        Token: JsonToken;
        Empty: JsonArray;
    begin
        if Payload.Get(PropertyName, Token) then begin
            if Token.IsArray() then
                exit(Token.AsArray());
            if not (Token.IsValue() and Token.AsValue().IsNull()) then
                Error(BadValueErr, PropertyName, Format(Token));
        end;
        exit(Empty);
    end;

    local procedure GetItem(Items: JsonArray; Index: Integer): JsonObject
    var
        Token: JsonToken;
    begin
        Items.Get(Index, Token);
        if not Token.IsObject() then
            Error(BadValueErr, StrSubstNo('[%1]', Index), Format(Token));
        exit(Token.AsObject());
    end;

    local procedure GetText(Payload: JsonObject; PropertyName: Text; Required: Boolean): Text
    var
        Token: JsonToken;
    begin
        if Payload.Get(PropertyName, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    if Token.AsValue().AsText() <> '' then
                        exit(Token.AsValue().AsText());
        if Required then
            Error(MissingErr, PropertyName);
        exit('');
    end;
}

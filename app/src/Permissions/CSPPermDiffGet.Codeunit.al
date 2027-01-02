namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Reflection;
using System.Security.AccessControl;

/// <summary>Compares two users: permission sets only in one, in both, effective-permission differences by object and an optional CSP.AccessControl.Prepare proposal (CSP#52, from #19).</summary>
codeunit 73741173 "CSP Perm Diff Get ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata User = r,
                  tabledata "Access Control" = r,
                  tabledata "Aggregate Permission Set" = r,
                  tabledata "Tenant Permission" = r,
                  tabledata "Metadata Permission" = r,
                  tabledata "Tenant Permission Set Rel." = r,
                  tabledata "Metadata Permission Set Rel." = r,
                  tabledata AllObj = r;

    var
        DescriptionTxt: Label 'Compare two users: permission sets only in one, effective differences by object, optional proposal.', Comment = 'is-IS=Bera saman tvo notendur: heimildasamstæður aðeins hjá öðrum, raunverulegur munur eftir hlut og tillaga að breytingu.';
        KeywordsTxt: Label 'support, permission diff, compare users, permission sets, effective permissions, proposal', Comment = 'is-IS=stoðþjónusta, heimildamunur, bera saman notendur, heimildasamstæður, raunverulegar heimildir, tillaga';
        LeftOutMsgTxt: Label 'Permission sets left out of proposal: %1. CSP.AccessControl.Prepare needs reason and approveAutoRevoke true for them. The access is granted for a limited time only: by default it ends 2 hours after the request is applied, and at most 8 hours after the first grant.', Comment = '%1 = the ids of the permission sets, is-IS=Heimildasamstæður sem ekki eru teknar með í proposal: %1. CSP.AccessControl.Prepare krefst reason og approveAutoRevoke (true) fyrir þær. Aðgangurinn er aðeins veittur tímabundið: sjálfgefið endar hann 2 klukkustundum eftir að beiðnin er framkvæmd og í mesta lagi 8 klukkustundum eftir fyrstu veitingu.';
        LeftOutNextStepTxt: Label 'Ask the person who needs the access for the reason. Then send CSP.AccessControl.Prepare once for each of these permission sets, with that reason in reason and with approveAutoRevoke true.', Comment = 'is-IS=Fáðu ástæðuna hjá þeim sem þarf aðganginn. Sendu síðan CSP.AccessControl.Prepare einu sinni fyrir hverja heimildasamstæðu, með ástæðunni í reason og approveAutoRevoke (true).';

    /// <summary>Hides the type unless the current user passes the shared CSP gate.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>Parameters are documented in the contract; no implicit table filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized description.</summary>
    procedure GetDescription(): Text[250]
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>This message reads data.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Returns localized discovery keywords.</summary>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsTxt);
    end;

    /// <summary>Returns the distinguishing description.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Runs the gated read using the caller's permissions.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        UserA: Record User;
        UserB: Record User;
        Gate: Codeunit "CSP Gate ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        OnlyA: JsonArray;
        OnlyB: JsonArray;
        InBoth: JsonArray;
        Differences: JsonArray;
        Proposal: JsonArray;
        AssignedA: Dictionary of [Text, Text];
        AssignedB: Dictionary of [Text, Text];
        LeftOutRoleIds: List of [Text];
        RequestedCompany: Text;
        ProposalFor: Text;
        IncludeEffective: Boolean;
        Partial: Boolean;
        Capped: Boolean;
        Incomplete: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Request := Argument.GetRequestJson();
        if not ResolveUsers(Request, Argument, UserA, UserB) then
            exit;
        RequestedCompany := CompanyName();
        if not Helper.ReadText(Request, 'companyName', RequestedCompany, Argument) then
            exit;
        if not Helper.ValidateCompany(RequestedCompany, Argument) then
            exit;
        IncludeEffective := true;
        if not Helper.ReadBoolean(Request, 'includeEffective', IncludeEffective, Argument) then
            exit;
        if not Helper.ReadText(Request, 'proposalFor', ProposalFor, Argument) then
            exit;
        if not (ProposalFor in ['', 'A', 'B']) then begin
            Helper.Invalid('proposalFor', Argument);
            exit;
        end;
        Helper.GetAssignmentKeys(UserA."User Security ID", RequestedCompany, AssignedA, Partial);
        Helper.GetAssignmentKeys(UserB."User Security ID", RequestedCompany, AssignedB, Partial);
        Classify(AssignedA, AssignedB, OnlyA, InBoth, true);
        Classify(AssignedB, AssignedA, OnlyB, InBoth, false);
        if IncludeEffective then begin
            // Microsoft lets only administrators view the effective permissions of other users.
            EffectivePermissionsMgt.DisallowViewingEffectivePermissionsForNonAdminUsers(UserA."User Security ID");
            EffectivePermissionsMgt.DisallowViewingEffectivePermissionsForNonAdminUsers(UserB."User Security ID");
            if not CompareEffective(Request, Argument, UserA, UserB, RequestedCompany, AssignedA, AssignedB, Differences, Capped, Incomplete) then
                exit;
        end;
        if ProposalFor = 'B' then
            BuildProposal(AssignedA, AssignedB, UserB, RequestedCompany, Proposal, LeftOutRoleIds);
        if ProposalFor = 'A' then
            BuildProposal(AssignedB, AssignedA, UserA, RequestedCompany, Proposal, LeftOutRoleIds);
        Result.Add('companyName', RequestedCompany);
        Result.Add('userA', UserEntry(UserA));
        Result.Add('userB', UserEntry(UserB));
        Result.Add('onlyInA', OnlyA);
        Result.Add('onlyInB', OnlyB);
        Result.Add('inBoth', InBoth);
        Result.Add('effectiveCompared', IncludeEffective);
        Result.Add('effectiveDifferences', Differences);
        Result.Add('effectiveCapped', Capped);
        Result.Add('effectiveIncomplete', Incomplete);
        if ProposalFor <> '' then
            Result.Add('proposal', Proposal);
        if LeftOutRoleIds.Count() > 0 then
            Result.Add('warnings', LeftOutWarnings(LeftOutRoleIds));
        Result.Add('partial', Partial);
        Argument.SetResponseJson(Result);
    end;

    local procedure ResolveUsers(Request: JsonObject; var Argument: Record "Message Argument ori"; var UserA: Record User; var UserB: Record User): Boolean
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        Found: Integer;
    begin
        Found := Helper.ResolveUser(Request, Argument, 'userSecurityIdA', 'userNameA', false, UserA);
        if Found = 0 then
            Helper.MissingUser('userNameA', Argument);
        if Found <> 1 then
            exit(false);
        Found := Helper.ResolveUser(Request, Argument, 'userSecurityIdB', 'userNameB', false, UserB);
        if Found = 0 then
            Helper.MissingUser('userNameB', Argument);
        if Found <> 1 then
            exit(false);
        if UserA."User Security ID" = UserB."User Security ID" then begin
            Helper.Invalid('userNameB', Argument);
            exit(false);
        end;
        exit(true);
    end;

    local procedure UserEntry(TargetUser: Record User) Entry: JsonObject
    begin
        Entry.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Entry.Add('userName', TargetUser."User Name");
    end;

    // First pass (Both = true) also reports sets in both; the second pass only reports what is missing in the other user.
    local procedure Classify(Mine: Dictionary of [Text, Text]; Other: Dictionary of [Text, Text]; var Only: JsonArray; var InBoth: JsonArray; ReportBoth: Boolean)
    var
        MyKey: Text;
        Entry: JsonObject;
    begin
        foreach MyKey in Mine.Keys() do
            if not Other.ContainsKey(MyKey) then
                Only.Add(SetEntry(MyKey, Mine.Get(MyKey), ''))
            else
                if ReportBoth then begin
                    Clear(Entry);
                    Entry := SetEntry(MyKey, Mine.Get(MyKey), Other.Get(MyKey));
                    InBoth.Add(Entry);
                end;
    end;

    local procedure SetEntry(SetKey: Text; Source: Text; OtherSource: Text) Entry: JsonObject
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        SetScope: Text;
        AppIdText: Text;
        RoleId: Text;
    begin
        Helper.ReadPermissionSetKey(SetKey, SetScope, AppIdText, RoleId);
        Entry.Add('roleId', RoleId);
        Entry.Add('scope', SetScope);
        Entry.Add('appId', AppIdText);
        if OtherSource = '' then
            Entry.Add('source', Source)
        else begin
            Entry.Add('sourceA', Source);
            Entry.Add('sourceB', OtherSource);
        end;
    end;

    /// <summary>
    /// Builds one CSP.AccessControl.Prepare request for each set that only the donor holds. SUPER and SECURITY are left out,
    /// because Prepare needs a reason and an approval for them that only a person can give (CSP#188).
    /// </summary>
    /// <param name="Donor">The permission set keys of the user who holds the sets.</param>
    /// <param name="Receiver">The permission set keys of the user the proposal is for.</param>
    /// <param name="Target">The user the proposal is for.</param>
    /// <param name="RequestedCompany">The company of the proposed assignments.</param>
    /// <param name="Proposal">Out: the proposed requests.</param>
    /// <param name="LeftOutRoleIds">Out: the ids of the sets left out, each once.</param>
    internal procedure BuildProposal(Donor: Dictionary of [Text, Text]; Receiver: Dictionary of [Text, Text]; Target: Record User; RequestedCompany: Text; var Proposal: JsonArray; var LeftOutRoleIds: List of [Text])
    var
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Item: JsonObject;
        PrepareRequest: JsonObject;
        DonorKey: Text;
        SetScope: Text;
        AppIdText: Text;
        RoleId: Text;
    begin
        foreach DonorKey in Donor.Keys() do
            if not Receiver.ContainsKey(DonorKey) then begin
                Helper.ReadPermissionSetKey(DonorKey, SetScope, AppIdText, RoleId);
                if ElevationMgt.IsPrivilegedRole(RoleId) then begin
                    if not LeftOutRoleIds.Contains(UpperCase(RoleId)) then
                        LeftOutRoleIds.Add(UpperCase(RoleId));
                end else begin
                    Clear(Item);
                    Clear(PrepareRequest);
                    PrepareRequest.Add('action', 'Add');
                    PrepareRequest.Add('userSecurityId', Format(Target."User Security ID", 0, 4));
                    PrepareRequest.Add('roleId', RoleId);
                    PrepareRequest.Add('scope', SetScope);
                    PrepareRequest.Add('appId', AppIdText);
                    PrepareRequest.Add('companyName', RequestedCompany);
                    Item.Add('messageType', 'CSP.AccessControl.Prepare');
                    Item.Add('request', PrepareRequest);
                    Proposal.Add(Item);
                end;
            end;
    end;

    // One warning names every set left out of the proposal; code and parameter are English in both languages.
    local procedure LeftOutWarnings(LeftOutRoleIds: List of [Text]) Warnings: JsonArray
    var
        Warning: JsonObject;
        RoleIds: Text;
        RoleId: Text;
    begin
        foreach RoleId in LeftOutRoleIds do begin
            if RoleIds <> '' then
                RoleIds += ', ';
            RoleIds += RoleId;
        end;
        Warning.Add('code', 'PrivilegedSetsNotProposed');
        Warning.Add('message', StrSubstNo(LeftOutMsgTxt, RoleIds));
        Warning.Add('parameter', 'proposalFor');
        Warning.Add('nextStep', LeftOutNextStepTxt);
        Warnings.Add(Warning);
    end;

    local procedure CompareEffective(Request: JsonObject; var Argument: Record "Message Argument ori"; UserA: Record User; UserB: Record User; RequestedCompany: Text; AssignedA: Dictionary of [Text, Text]; AssignedB: Dictionary of [Text, Text]; var Differences: JsonArray; var Capped: Boolean; var Incomplete: Boolean): Boolean
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        ObjectKeys: List of [Text];
        ObjectKey: Text;
        Parts: List of [Text];
        RightsA: array[5] of Integer;
        RightsB: array[5] of Integer;
        ObjectType: Integer;
        ObjectId: Integer;
        Index: Integer;
        Differs: Boolean;
    begin
        if not CollectObjects(Request, Argument, AssignedA, AssignedB, ObjectKeys, Capped, Incomplete) then
            exit(false);
        foreach ObjectKey in ObjectKeys do begin
            Parts := ObjectKey.Split('|');
            Evaluate(ObjectType, Parts.Get(1));
            Evaluate(ObjectId, Parts.Get(2));
            Helper.EffectiveRights(UserA."User Security ID", CopyStr(RequestedCompany, 1, 50), ObjectType, ObjectId, RightsA);
            Helper.EffectiveRights(UserB."User Security ID", CopyStr(RequestedCompany, 1, 50), ObjectType, ObjectId, RightsB);
            Differs := false;
            for Index := 1 to 5 do
                if RightsA[Index] <> RightsB[Index] then
                    Differs := true;
            if Differs then
                Differences.Add(DifferenceEntry(ObjectType, ObjectId, RightsA, RightsB));
        end;
        exit(true);
    end;

    local procedure DifferenceEntry(ObjectType: Integer; ObjectId: Integer; RightsA: array[5] of Integer; RightsB: array[5] of Integer) Entry: JsonObject
    var
        Object: Record AllObj;
    begin
        Entry.Add('objectType', ObjectType);
        Entry.Add('objectId', ObjectId);
        Object.SetRange("Object Type", ObjectType);
        Object.SetRange("Object ID", ObjectId);
        if Object.FindFirst() then
            Entry.Add('objectName', Object."Object Name")
        else
            Entry.Add('objectName', '');
        Entry.Add('a', RightsEntry(RightsA));
        Entry.Add('b', RightsEntry(RightsB));
    end;

    local procedure RightsEntry(Rights: array[5] of Integer) Entry: JsonObject
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
    begin
        Entry.Add('read', Helper.RightName(Rights[1]));
        Entry.Add('insert', Helper.RightName(Rights[2]));
        Entry.Add('modify', Helper.RightName(Rights[3]));
        Entry.Add('delete', Helper.RightName(Rights[4]));
        Entry.Add('execute', Helper.RightName(Rights[5]));
    end;

    // Objects to compare: the request objects, else the objects named by the permission sets only one user holds.
    local procedure CollectObjects(Request: JsonObject; var Argument: Record "Message Argument ori"; AssignedA: Dictionary of [Text, Text]; AssignedB: Dictionary of [Text, Text]; var ObjectKeys: List of [Text]; var Capped: Boolean; var Incomplete: Boolean): Boolean
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        Token: JsonToken;
        Objects: JsonArray;
        Item: JsonObject;
        ItemToken: JsonToken;
        ObjectType: Integer;
        ObjectId: Integer;
        Index: Integer;
    begin
        if Request.Get('objects', Token) then begin
            if not Token.IsArray() then
                exit(Helper.Invalid('objects', Argument));
            Objects := Token.AsArray();
            if Objects.Count() > 50 then
                exit(Helper.Invalid('objects', Argument));
            for Index := 0 to Objects.Count() - 1 do begin
                Objects.Get(Index, ItemToken);
                if not ItemToken.IsObject() then
                    exit(Helper.Invalid('objects', Argument));
                Item := ItemToken.AsObject();
                ObjectType := -1;
                ObjectId := 0;
                if not Helper.ReadInteger(Item, 'objectType', ObjectType, Argument) then
                    exit(false);
                if not Helper.ReadInteger(Item, 'objectId', ObjectId, Argument) then
                    exit(false);
                if not (ObjectType in [0, 1, 3, 5, 6, 7, 8, 9, 10]) or (ObjectId <= 0) then
                    exit(Helper.Invalid('objects', Argument));
                AddObject(ObjectKeys, ObjectType, ObjectId, Capped);
            end;
            exit(true);
        end;
        CollectDefaultObjects(AssignedA, AssignedB, ObjectKeys, Capped, Incomplete);
        exit(true);
    end;

    /// <summary>
    /// Collects the objects named by the sets only one user holds, following included and excluded sets (CSP#52 amend).
    /// Incomplete is set when a set names all objects of a type (Object ID 0) or the relation depth limit is reached; such rights are not enumerated.
    /// </summary>
    procedure CollectDefaultObjects(AssignedA: Dictionary of [Text, Text]; AssignedB: Dictionary of [Text, Text]; var ObjectKeys: List of [Text]; var Capped: Boolean; var Incomplete: Boolean)
    var
        Visited: List of [Text];
        SetKey: Text;
    begin
        foreach SetKey in AssignedA.Keys() do
            if not AssignedB.ContainsKey(SetKey) then
                AddSetObjects(SetKey, ObjectKeys, Capped, Incomplete, Visited);
        foreach SetKey in AssignedB.Keys() do
            if not AssignedA.ContainsKey(SetKey) then
                AddSetObjects(SetKey, ObjectKeys, Capped, Incomplete, Visited);
    end;

    local procedure AddSetObjects(SetKey: Text; var ObjectKeys: List of [Text]; var Capped: Boolean; var Incomplete: Boolean; var Visited: List of [Text])
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        SetScope: Text;
        AppIdText: Text;
        RoleId: Text;
        AppId: Guid;
    begin
        Helper.ReadPermissionSetKey(SetKey, SetScope, AppIdText, RoleId);
        Evaluate(AppId, AppIdText);
        AddRoleObjects(SetScope = 'Tenant', AppId, CopyStr(RoleId, 1, 30), ObjectKeys, Capped, Incomplete, Visited, 0);
    end;

    local procedure AddRoleObjects(IsTenant: Boolean; AppId: Guid; RoleId: Code[30]; var ObjectKeys: List of [Text]; var Capped: Boolean; var Incomplete: Boolean; var Visited: List of [Text]; Depth: Integer)
    var
        TenantPermission: Record "Tenant Permission";
        MetadataPermission: Record "Metadata Permission";
        TenantRelation: Record "Tenant Permission Set Rel.";
        MetadataRelation: Record "Metadata Permission Set Rel.";
        VisitKey: Text;
    begin
        if Capped then
            exit;
        if Depth > 10 then begin
            Incomplete := true;
            exit;
        end;
        VisitKey := Format(IsTenant) + '|' + Format(AppId, 0, 4) + '|' + RoleId;
        if Visited.Contains(VisitKey) then
            exit;
        Visited.Add(VisitKey);
        // Include and Exclude entries both change the effective rights, so both name candidate objects.
        if IsTenant then begin
            TenantPermission.SetRange("App ID", AppId);
            TenantPermission.SetRange("Role ID", RoleId);
            if TenantPermission.FindSet() then
                repeat
                    AddEntryObject(TenantPermission."Object Type", TenantPermission."Object ID", ObjectKeys, Capped, Incomplete);
                until (TenantPermission.Next() = 0) or Capped;
            TenantRelation.SetRange("App ID", AppId);
            TenantRelation.SetRange("Role ID", RoleId);
            if TenantRelation.FindSet() then
                repeat
                    AddRoleObjects(TenantRelation."Related Scope" = TenantRelation."Related Scope"::Tenant, TenantRelation."Related App ID", TenantRelation."Related Role ID", ObjectKeys, Capped, Incomplete, Visited, Depth + 1);
                until (TenantRelation.Next() = 0) or Capped;
            exit;
        end;
        MetadataPermission.SetRange("App ID", AppId);
        MetadataPermission.SetRange("Role ID", RoleId);
        if MetadataPermission.FindSet() then
            repeat
                AddEntryObject(MetadataPermission."Object Type", MetadataPermission."Object ID", ObjectKeys, Capped, Incomplete);
            until (MetadataPermission.Next() = 0) or Capped;
        MetadataRelation.SetRange("App ID", AppId);
        MetadataRelation.SetRange("Role ID", RoleId);
        if MetadataRelation.FindSet() then
            repeat
                AddRoleObjects(false, MetadataRelation."Related App ID", MetadataRelation."Related Role ID", ObjectKeys, Capped, Incomplete, Visited, Depth + 1);
            until (MetadataRelation.Next() = 0) or Capped;
    end;

    local procedure AddEntryObject(ObjectType: Integer; ObjectId: Integer; var ObjectKeys: List of [Text]; var Capped: Boolean; var Incomplete: Boolean)
    begin
        // Object ID 0 covers every object of the type; those rights cannot be listed, so the scan is incomplete.
        if ObjectId = 0 then begin
            Incomplete := true;
            exit;
        end;
        AddObject(ObjectKeys, ObjectType, ObjectId, Capped);
    end;

    local procedure AddObject(var ObjectKeys: List of [Text]; ObjectType: Integer; ObjectId: Integer; var Capped: Boolean)
    var
        ObjectKey: Text;
    begin
        if not (ObjectType in [0, 1, 3, 5, 6, 7, 8, 9, 10]) or (ObjectId <= 0) then
            exit;
        ObjectKey := Format(ObjectType, 0, 9) + '|' + Format(ObjectId, 0, 9);
        if ObjectKeys.Contains(ObjectKey) then
            exit;
        if ObjectKeys.Count() >= 100 then begin
            Capped := true;
            exit;
        end;
        ObjectKeys.Add(ObjectKey);
    end;

    /// <summary>Declares version 1.0, JSON and the optional subject identifier.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"optional","forms":["userName","guid"],"description":"Not used; name both users in data."},"dataRequired":false,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>Documents identifier precedence.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.ReadFrom('[{"source":"data.userSecurityIdA / userNameA","form":"guid or string","description":"User A; the security ID takes precedence."},{"source":"data.userSecurityIdB / userNameB","form":"guid or string","description":"User B; the security ID takes precedence. Must differ from user A."}]');
        exit(true);
    end;

    /// <summary>Declares every accepted request parameter and its bounds.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
    begin
        Parameter := ContractMgt.Parameter('userSecurityIdA', 'string', false, 'Security ID of user A; send this or userNameA.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('userNameA', 'string', false, 'Exact user name of user A.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('userSecurityIdB', 'string', false, 'Security ID of user B; send this or userNameB.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('userNameB', 'string', false, 'Exact user name of user B.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('companyName', 'string', false, 'Company to compare (assignments for it and for all companies). Default current company.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('includeEffective', 'boolean', false, 'Compare effective rights by object (default true). Microsoft allows this only for administrators.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('objects', 'array', false, 'Up to 50 objects {objectType, objectId} to compare; each entry needs both. objectType is a number, not a name: 0 TableData, 1 Table, 3 Report, 5 Codeunit, 6 XMLport, 7 MenuSuite, 8 Page, 9 Query, 10 System. objectId is a positive whole number. Omitted, the objects named by the sets only one user holds and the sets they include or exclude (at most 100).');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('proposalFor', 'string', false, 'A or B: return CSP.AccessControl.Prepare requests that add to this user the sets only the other user holds. SUPER and SECURITY are never proposed; warnings names them. Omitted, no proposal and no warnings.');
        Parameters.Add(Parameter);
        exit(true);
    end;

    /// <summary>Describes the response fields.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        AddField(Fields, 'companyName', 'string', 'The company that was compared. Assignments for all companies are included.');
        AddParent(Fields, 'userA', 'object', 'The first user.', UserFields());
        AddParent(Fields, 'userB', 'object', 'The second user.', UserFields());
        AddParent(Fields, 'onlyInA', 'array', 'Sets only user A holds, SUPER and SECURITY included.', SetFields(false));
        AddParent(Fields, 'onlyInB', 'array', 'Sets only user B holds, SUPER and SECURITY included.', SetFields(false));
        AddParent(Fields, 'inBoth', 'array', 'Sets both users hold, with the source for each user.', SetFields(true));
        AddField(Fields, 'effectiveCompared', 'boolean', 'True when effective rights were compared. False when includeEffective is false; effectiveDifferences is then empty.');
        AddParent(Fields, 'effectiveDifferences', 'array', 'Objects where the effective rights of the two users differ. Empty when none differ or rights were not compared; see effectiveCompared, effectiveCapped and effectiveIncomplete.', DifferenceFields());
        AddField(Fields, 'effectiveCapped', 'boolean', 'True when there were more than 100 objects to compare; only the first 100 were compared.');
        AddField(Fields, 'effectiveIncomplete', 'boolean', 'True when a differing set (or a set it includes) names all objects of a type, or sets are included in too many levels; those rights are not listed. Send objects to compare them.');
        AddParent(Fields, 'proposal', 'array', 'Only with proposalFor: one request for each set that only the other user holds. SUPER and SECURITY are left out. Empty when there is nothing to propose. Nothing is staged.', ProposalFields());
        AddParent(Fields, 'warnings', 'array', 'Only when proposalFor is sent and SUPER or SECURITY was left out of proposal; otherwise the field is absent. One entry names every set left out.', WarningFields());
        AddField(Fields, 'partial', 'boolean', 'True when security groups could not be read; sets held only through a group are then missing.');
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    // The fields of userA and userB.
    local procedure UserFields() Children: JsonArray
    begin
        AddField(Children, 'userSecurityId', 'string', 'Security ID of the user.');
        AddField(Children, 'userName', 'string', 'User name.');
    end;

    // The fields of one permission set; a set both users hold has a source for each.
    local procedure SetFields(InBoth: Boolean) Children: JsonArray
    begin
        AddField(Children, 'roleId', 'string', 'ID of the permission set.');
        AddField(Children, 'scope', 'string', 'System or Tenant.');
        AddField(Children, 'appId', 'string', 'ID of the app that owns the permission set; an all-zero GUID when no app owns it.');
        if not InBoth then begin
            AddField(Children, 'source', 'string', 'Direct when the set is assigned to the user, or SecurityGroup: followed by the group code when only a security group gives it.');
            exit;
        end;
        AddField(Children, 'sourceA', 'string', 'How user A holds the set. Direct when the set is assigned to the user, or SecurityGroup: followed by the group code when only a security group gives it.');
        AddField(Children, 'sourceB', 'string', 'How user B holds the set. Direct when the set is assigned to the user, or SecurityGroup: followed by the group code when only a security group gives it.');
    end;

    // The fields of one entry in effectiveDifferences.
    local procedure DifferenceFields() Children: JsonArray
    begin
        AddField(Children, 'objectType', 'integer', 'Object type number: 0 TableData, 1 Table, 3 Report, 5 Codeunit, 6 XMLport, 7 MenuSuite, 8 Page, 9 Query or 10 System.');
        AddField(Children, 'objectId', 'integer', 'ID of the object.');
        AddField(Children, 'objectName', 'string', 'AL name of the object; empty when the object does not exist.');
        AddParent(Children, 'a', 'object', 'Effective rights of user A on the object.', RightFields());
        AddParent(Children, 'b', 'object', 'Effective rights of user B on the object.', RightFields());
    end;

    // One field for each operation.
    local procedure RightFields() Children: JsonArray
    begin
        AddField(Children, 'read', 'string', 'Read right: Yes, Indirect or None.');
        AddField(Children, 'insert', 'string', 'Insert right: Yes, Indirect or None.');
        AddField(Children, 'modify', 'string', 'Modify right: Yes, Indirect or None.');
        AddField(Children, 'delete', 'string', 'Delete right: Yes, Indirect or None.');
        AddField(Children, 'execute', 'string', 'Execute right: Yes, Indirect or None.');
    end;

    // The fields of one entry in proposal.
    local procedure ProposalFields() Children: JsonArray
    begin
        AddField(Children, 'messageType', 'string', 'The message type that takes the request: CSP.AccessControl.Prepare.');
        AddParent(Children, 'request', 'object', 'The data to send to messageType.', RequestFields());
    end;

    // The fields of one proposed CSP.AccessControl.Prepare request.
    local procedure RequestFields() Children: JsonArray
    begin
        AddField(Children, 'action', 'string', 'Always Add.');
        AddField(Children, 'userSecurityId', 'string', 'Security ID of the user who gets the set: the user named in proposalFor.');
        AddField(Children, 'roleId', 'string', 'ID of the permission set.');
        AddField(Children, 'scope', 'string', 'System or Tenant.');
        AddField(Children, 'appId', 'string', 'ID of the app that owns the permission set; an all-zero GUID when no app owns it.');
        AddField(Children, 'companyName', 'string', 'Company of the assignment: the company that was compared.');
    end;

    // The fields of one entry in warnings.
    local procedure WarningFields() Children: JsonArray
    begin
        AddField(Children, 'code', 'string', 'PrivilegedSetsNotProposed: sets were left out of proposal because they need a reason and an approval.');
        AddField(Children, 'message', 'string', 'Explanation for people, in the language of the call. It names each set left out.');
        AddField(Children, 'parameter', 'string', 'The parameter the warning is about: proposalFor.');
        AddField(Children, 'nextStep', 'string', 'What to do next, in the language of the call.');
    end;

    local procedure AddField(var Fields: JsonArray; Name: Text; JsonType: Text; Description: Text)
    var
        ResponseField: JsonObject;
    begin
        ResponseField.Add('name', Name);
        ResponseField.Add('type', JsonType);
        ResponseField.Add('description', Description);
        Fields.Add(ResponseField);
    end;

    local procedure AddParent(var Fields: JsonArray; Name: Text; JsonType: Text; Description: Text; Children: JsonArray)
    var
        ResponseField: JsonObject;
    begin
        ResponseField.Add('name', Name);
        ResponseField.Add('type', JsonType);
        ResponseField.Add('description', Description);
        ResponseField.Add('children', Children);
        Fields.Add(ResponseField);
    end;

    /// <summary>Documents validation and authorization failures.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        Errors.ReadFrom('[{"code":"PermissionDenied","when":"Caller fails the shared CSP gate.","fix":"Assign BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies)."},{"code":"InvalidParameterFormat","when":"A parameter has the wrong type or is outside its bounds.","fix":"Correct the named parameter."},{"code":"MissingParameter","when":"A required parameter is missing.","fix":"Send the named parameter."},{"code":"RecordNotFound","when":"A named user or company does not exist.","fix":"Use an existing user or company."},{"error":"Microsoft admin permission error","when":"includeEffective is true and the caller cannot manage users.","fix":"Ask a SUPER or SECURITY administrator, or send includeEffective false."}]');
        Gate.AddUnknownParameterError(Errors);
        exit(true);
    end;

    /// <summary>Declares a read without changes.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"read","changes":"None. Nothing is written or staged. Foundation request logging and metering follow Foundation policy.","idempotent":true,"permissionSet":"BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)","preconditions":["CSP gate passes"]}');
        exit(true);
    end;

    /// <summary>No app-specific meters supplement Foundation metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Points to related types.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        Related.ReadFrom('[{"name":"CSP.PermissionSetAssignments.List","useInsteadWhen":"List the assignments of one user."},{"name":"CSP.EffectivePermissions.Check","useInsteadWhen":"Explain one right on one object for one user."},{"name":"CSP.AccessControl.Prepare","useInsteadWhen":"Stage the assignments named in proposal."}]');
        exit(true);
    end;

    /// <summary>Describes the workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.PermissionDiff.Get","purpose":"Find what differs; ask for a proposal with proposalFor."},{"messageType":"CSP.AccessControl.Prepare","purpose":"Optional: stage a proposed Add; it is applied on the CSP Change Confirmation page. SUPER and SECURITY are not in proposal: get the reason from the person who needs the access, then send Prepare with reason and approveAutoRevoke true."}],"text":"This type changes no permissions."}');
        exit(true);
    end;

    /// <summary>Shows an example request and response.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Why does user B see less than user A?","request":{"type":"CSP.PermissionDiff.Get","version":"1.0","data":{"userNameA":"ANNA","userNameB":"BJORN","proposalFor":"B"}},"response":{"status":"Success","companyName":"CRONUS International Ltd.","onlyInA":[{"roleId":"D365 BUS FULL ACCESS","scope":"System","appId":"437dbf0e-84ff-417a-965d-ed2bb9650972","source":"Direct"}],"onlyInB":[],"inBoth":[],"effectiveCompared":true,"effectiveDifferences":[],"effectiveCapped":false,"effectiveIncomplete":false,"proposal":[{"messageType":"CSP.AccessControl.Prepare","request":{"action":"Add","userSecurityId":"00000000-0000-0000-0000-000000000002","roleId":"D365 BUS FULL ACCESS","scope":"System","appId":"437dbf0e-84ff-417a-965d-ed2bb9650972","companyName":"CRONUS International Ltd."}}],"partial":false}},{"title":"Compare the rights of two users on Customer table data: objectType 0 (TableData), objectId 18.","request":{"type":"CSP.PermissionDiff.Get","version":"1.0","data":{"userNameA":"ANNA","userNameB":"BJORN","objects":[{"objectType":0,"objectId":18}]}},"response":{"status":"Success","companyName":"CRONUS International Ltd.","onlyInA":[{"roleId":"D365 BUS FULL ACCESS","scope":"System","appId":"437dbf0e-84ff-417a-965d-ed2bb9650972","source":"Direct"}],"onlyInB":[],"inBoth":[],"effectiveCompared":true,"effectiveDifferences":[{"objectType":0,"objectId":18,"objectName":"Customer","a":{"read":"Yes","insert":"Yes","modify":"Yes","delete":"Yes","execute":"None"},"b":{"read":"None","insert":"None","modify":"None","delete":"None","execute":"None"}}],"effectiveCapped":false,"effectiveIncomplete":false,"partial":false}}]');
        exit(true);
    end;

    /// <summary>Explains the read.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Compare the permission sets of two users for one company (direct and through security groups) and, optionally, the effective rights on the objects those sets differ on. proposalFor returns ready CSP.AccessControl.Prepare requests that give one user the sets only the other holds, except SUPER and SECURITY.';
        exit(true);
    end;

    /// <summary>Explains limits of the read.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Rights, scope and source names are invariant English tokens in both locales. The proposal only adds sets; it never removes any and stages nothing. SUPER and SECURITY stay in onlyInA or onlyInB but are left out of proposal, because CSP.AccessControl.Prepare needs a reason and approveAutoRevoke true for them, and only a person can give these. Such access is granted for a limited time: 2 hours after the request is applied by default, and at most 8 hours in total. warnings names the sets left out. Effective rights come from Microsoft Effective Permissions Mgt. and may differ from the sets because of entitlements, Exclude entries and inherent permissions. Comparing another user requires an administrator unless includeEffective is false. Without objects, the candidates come from the differing sets and the sets they include or exclude; entries for all objects of a type set effectiveIncomplete.';
        exit(true);
    end;
}

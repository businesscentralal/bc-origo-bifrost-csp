namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Environment;
using System.Reflection;
using System.Security.AccessControl;

/// <summary>Answers why a user can or cannot use one object: effective right, granting sources, Exclude entries, security filters and entitlement limits.</summary>
codeunit 73741129 "CSP Eff Perm Check ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    // A Support/CSP caller holds only BIFROST CSP ori (execute); the sources explained here are read for that caller.
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata User = r,
                  tabledata Company = r,
                  tabledata "Access Control" = r,
                  tabledata "Tenant Permission" = r;

    var
        InvalidInputErr: Label 'The value of %1 is invalid.', Comment = '%1 = request parameter; is-IS=Gildi %1 er ógilt.';
        ExpectedTxt: Label 'A valid user, company, object type, object ID and permission, as described in the message contract.', Comment = 'is-IS=Gildur notandi, fyrirtæki, hlutategund, auðkenni hlutar og heimild eins og lýst er í skilaboðasamningnum.';
        ExpectedObjectTypeTxt: Label 'An object type number (0, 1, 3, 5, 6, 7, 8, 9, 10) or name (TableData, Table, Report, Codeunit, XMLport, Page, Query, System).', Comment = 'is-IS=Númer hlutategundar (0, 1, 3, 5, 6, 7, 8, 9, 10) eða heiti (TableData, Table, Report, Codeunit, XMLport, Page, Query, System).';
        NextStepTxt: Label 'Correct the named parameter and repeat the check. Use Help.Implementation.Get for CSP.EffectivePermissions.Check.', Comment = 'is-IS=Leiðréttu tilgreinda færibreytu og endurtaktu athugunina. Notaðu Help.Implementation.Get fyrir CSP.EffectivePermissions.Check.';
        NotFoundErr: Label 'The requested user, company or object does not exist.', Comment = 'is-IS=Umbeðinn notandi, fyrirtæki eða hlutur er ekki til.';
        MissingUserErr: Label 'Specify a user name or user security ID.', Comment = 'is-IS=Tilgreindu notandanafn eða öryggisauðkenni notanda.';
        MissingObjectErr: Label 'Specify the object type and a positive object ID.', Comment = 'is-IS=Tilgreindu hlutategund og jákvætt auðkenni hlutar.';
        RightNamesTok: Label 'read,insert,modify,delete,execute', Locked = true;
        SecurityFilterTxt: Label 'A granting permission set limits the records with a security filter. The filter value is not returned; open the permission set to read it.', Comment = 'is-IS=Heimildasamstæða sem veitir heimildina takmarkar færslurnar með öryggissíu. Gildi síunnar er ekki skilað; opnaðu heimildasamstæðuna til að lesa það.';
        EntitlementTxt: Label 'A permission set grants more than the effective right; the licence or entitlement of the user limits it.', Comment = 'is-IS=Heimildasamstæða veitir meira en virka heimildin; leyfi eða réttindi notandans takmarka hana.';
        MissingPermissionTxt: Label 'No permission set, security group or entitlement assigned to the user in this company grants this right.', Comment = 'is-IS=Engin heimildasamstæða, öryggishópur eða réttindi sem notandanum er úthlutað í þessu fyrirtæki veitir þessa heimild.';
        ExcludeEntryTxt: Label 'The permission set has an Exclude entry for this object that removes the right (%1).', Comment = '%1 = removed right, Yes or Indirect (not translated); is-IS=Heimildasamstæðan er með útilokunarfærslu fyrir þennan hlut sem fjarlægir heimildina (%1).';
        EditSetFixTxt: Label 'Remove or narrow the Exclude entry in the named permission set on the Permission Set page. Removing the whole set also removes its other rights.', Comment = 'is-IS=Fjarlægðu eða þrengdu útilokunarfærsluna í tilgreindu heimildasamstæðunni á síðu heimildasamstæðunnar. Ef öll samstæðan er fjarlægð falla aðrar heimildir hennar líka niður.';
        EntitlementFixTxt: Label 'Check the licence of the user; a permission set cannot grant more than the entitlement allows.', Comment = 'is-IS=Athugaðu leyfi notandans; heimildasamstæða getur ekki veitt meira en réttindin leyfa.';
        AssignFixTxt: Label 'Fill roleId with a permission set that grants this right, then send the request; the change is staged and applied on the CSP Change Confirmation page.', Comment = 'is-IS=Settu í roleId heimildasamstæðu sem veitir þessa heimild og sendu svo beiðnina; breytingin er undirbúin og tekur gildi á síðunni CSP-breytingarstaðfesting.';

    /// <summary>Hides the type unless the current user passes the shared CSP gate.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>This read does not accept a Foundation table filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized catalogue description.</summary>
    procedure GetDescription(): Text[250]
    var
        DescriptionTxt: Label 'Explain why a user can or cannot use one object: the effective right, the granting permission sets and the entry that blocks it.', Comment = 'is-IS=Útskýra hvers vegna notandi getur eða getur ekki notað einn hlut: virka heimildin, heimildasamstæðurnar sem veita hana og færslan sem hindrar hana.';
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>Declares an outbound read.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Returns localized access troubleshooting terms.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'access denied, effective permissions, why no access, missing permission, exclude entry, security filter, entitlement, permission check', Comment = 'is-IS=aðgangi hafnað, virkar heimildir, af hverju enginn aðgangur, heimild vantar, útilokunarfærsla, öryggissía, réttindi, heimildaathugun';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains when to choose this read.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Validates the request, keeps Microsoft's other-user admin check and explains one right on one object.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        TargetUser: Record User;
        Object: Record AllObj;
        Gate: Codeunit "CSP Gate ori";
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        Diagnosis: JsonObject;
        DiagnosisValue: JsonToken;
        DiagnosisKey: Text;
        RequestedCompany: Text;
        PermissionName: Text;
        ObjectType: Integer;
        ObjectId: Integer;
        RightIndex: Integer;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Request := Argument.GetRequestJson();
        if not ResolveUser(Request, Argument, TargetUser) then
            exit;
        EffectivePermissionsMgt.DisallowViewingEffectivePermissionsForNonAdminUsers(TargetUser."User Security ID");
        RequestedCompany := CompanyName();
        if not ReadText(Request, 'companyName', RequestedCompany, Argument) then
            exit;
        if not ValidateCompany(RequestedCompany, Argument) then
            exit;
        ObjectType := -1;
        if not ReadObjectType(Request, ObjectType, Argument) then
            exit;
        if not ReadInteger(Request, 'objectId', ObjectId, Argument) then
            exit;
        if (ObjectType = -1) or (ObjectId = 0) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, MissingObjectErr, 'objectId', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        if not (ObjectType in [0, 1, 3, 5, 6, 7, 8, 9, 10]) then begin
            Invalid('objectType', Argument);
            exit;
        end;
        if ObjectId < 0 then begin
            Invalid('objectId', Argument);
            exit;
        end;
        if ObjectType = 0 then
            PermissionName := 'read'
        else
            PermissionName := 'execute';
        if not ReadText(Request, 'permission', PermissionName, Argument) then
            exit;
        RightIndex := RightNamesTok.Split(',').IndexOf(PermissionName.ToLower());
        if RightIndex = 0 then begin
            Invalid('permission', Argument);
            exit;
        end;
        Object.SetRange("Object Type", ObjectType);
        Object.SetRange("Object ID", ObjectId);
        if not Object.FindFirst() then begin
            Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'objectId', Format(ObjectId, 0, 9), ExpectedTxt, NextStepTxt);
            exit;
        end;
        Result.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Result.Add('userName', TargetUser."User Name");
        Result.Add('companyName', RequestedCompany);
        Result.Add('objectType', ObjectType);
        Result.Add('objectId', ObjectId);
        Result.Add('objectName', Object."Object Name");
        Result.Add('permission', PermissionName.ToLower());
        Diagnosis := Diagnose(TargetUser, RequestedCompany, ObjectType, ObjectId, RightIndex);
        foreach DiagnosisKey in Diagnosis.Keys() do begin
            Diagnosis.Get(DiagnosisKey, DiagnosisValue);
            Result.Add(DiagnosisKey, DiagnosisValue);
        end;
        Argument.SetResponseJson(Result);
    end;

    /// <summary>Shared diagnosis of one right for one user in one company. CSP.PermissionSets.Find reuses it for its user diagnostics.</summary>
    /// <param name="TargetUser">The user to diagnose.</param>
    /// <param name="RequestedCompany">The validated company name.</param>
    /// <param name="ObjectType">The object type number (0 = TableData).</param>
    /// <param name="ObjectId">The object id.</param>
    /// <param name="RightIndex">1 read, 2 insert, 3 modify, 4 delete, 5 execute.</param>
    /// <returns>effectiveRight, allowed, indirectOnly, grantingSources, reasons, suggestedFix (when not allowed) and partial.</returns>
    procedure Diagnose(TargetUser: Record User; RequestedCompany: Text; ObjectType: Integer; ObjectId: Integer; RightIndex: Integer) Diagnosis: JsonObject
    var
        Granting: JsonArray;
        Reasons: JsonArray;
        EffectiveRight: Integer;
        BestSourceRight: Integer;
        HasExclude: Boolean;
        HasFilter: Boolean;
        Partial: Boolean;
    begin
        EffectiveRight := ReadEffectiveRight(TargetUser."User Security ID", CopyStr(RequestedCompany, 1, 50), ObjectType, ObjectId, RightIndex);
        ReadGrantingSources(TargetUser."User Security ID", CopyStr(RequestedCompany, 1, 50), ObjectType, ObjectId, RightIndex, Granting, BestSourceRight, HasFilter);
        // Assignments add up; an Exclude entry only subtracts inside its own composed set,
        // so it explains a refusal only when the right is not effective.
        if EffectiveRight <> 1 then
            Partial := not AddExcludeReasons(TargetUser."User Security ID", CopyStr(RequestedCompany, 1, 50), ObjectType, ObjectId, RightIndex, Reasons, HasExclude);
        AddAccessReasons(Reasons, EffectiveRight, BestSourceRight, HasExclude, HasFilter);
        Diagnosis.Add('effectiveRight', RightName(EffectiveRight));
        Diagnosis.Add('allowed', EffectiveRight = 1);
        Diagnosis.Add('indirectOnly', EffectiveRight = 2);
        Diagnosis.Add('grantingSources', Granting);
        Diagnosis.Add('reasons', Reasons);
        if EffectiveRight <> 1 then
            Diagnosis.Add('suggestedFix', SuggestedFix(TargetUser, RequestedCompany, HasExclude, IsEntitlementLimited(EffectiveRight, BestSourceRight, HasExclude)));
        Diagnosis.Add('partial', Partial);
    end;

    /// <summary>Adds the SecurityFilter, Entitlement and MissingPermission reasons, explained in the language of the call.</summary>
    /// <param name="Reasons">The reasons found so far; new reasons are appended.</param>
    /// <param name="EffectiveRight">0 None, 1 Yes, 2 Indirect.</param>
    /// <param name="BestSourceRight">The strongest right any source assigns, same values.</param>
    /// <param name="HasExclude">An Exclude entry removes the right.</param>
    /// <param name="HasFilter">A granting source has a security filter.</param>
    internal procedure AddAccessReasons(var Reasons: JsonArray; EffectiveRight: Integer; BestSourceRight: Integer; HasExclude: Boolean; HasFilter: Boolean)
    begin
        if HasFilter then
            AddReason(Reasons, 'SecurityFilter', '', SecurityFilterTxt);
        if IsEntitlementLimited(EffectiveRight, BestSourceRight, HasExclude) then
            AddReason(Reasons, 'Entitlement', '', EntitlementTxt);
        if (BestSourceRight = 0) and not HasExclude then
            AddReason(Reasons, 'MissingPermission', '', MissingPermissionTxt);
    end;

    local procedure ReadEffectiveRight(SecurityId: Guid; RequestedCompany: Text[50]; ObjectType: Integer; ObjectId: Integer; RightIndex: Integer) Right: Integer
    var
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        PermissionRef: RecordRef;
        PermissionValue: Variant;
    begin
        // Same RecordRef-backed temporary Permission record as CSP.UserPermissions.Get (BC 28/29 safe).
        PermissionRef.Open(2000000005, true);
        PermissionValue := PermissionRef;
        PermissionRef.SetTable(PermissionValue);
        EffectivePermissionsMgt.PopulatePermissionRecordWithEffectivePermissionsForObject(PermissionValue, SecurityId, RequestedCompany, ObjectType, ObjectId);
        PermissionRef.GetTable(PermissionValue);
        Right := PermissionRef.Field(5 + RightIndex).Value();
        PermissionRef.Close();
    end;

    local procedure ReadGrantingSources(SecurityId: Guid; RequestedCompany: Text[50]; ObjectType: Integer; ObjectId: Integer; RightIndex: Integer; var Granting: JsonArray; var BestRight: Integer; var HasFilter: Boolean)
    var
        TempBuffer: Record "Permission Buffer" temporary;
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        Entry: JsonObject;
        SourceRight: Integer;
    begin
        EffectivePermissionsMgt.PopulatePermissionBuffer(TempBuffer, SecurityId, RequestedCompany, ObjectType, ObjectId);
        if TempBuffer.FindSet() then
            repeat
                SourceRight := BufferRight(TempBuffer, RightIndex);
                if SourceRight <> 0 then begin
                    if (BestRight = 0) or (SourceRight = 1) then
                        BestRight := SourceRight;
                    Clear(Entry);
                    Entry.Add('source', SelectStr(TempBuffer.Source + 1, 'PermissionSet,Entitlement,SecurityGroup,Inherent'));
                    Entry.Add('permissionSet', TempBuffer."Permission Set");
                    Entry.Add('permissionSetType', SelectStr(TempBuffer.Type + 1, 'UserDefined,Extension,System'));
                    Entry.Add('appId', Format(TempBuffer."App ID", 0, 4));
                    Entry.Add('right', RightName(SourceRight));
                    Entry.Add('hasSecurityFilter', Format(TempBuffer."Security Filter") <> '');
                    if Format(TempBuffer."Security Filter") <> '' then
                        HasFilter := true;
                    Granting.Add(Entry);
                end;
            until TempBuffer.Next() = 0;
    end;

    local procedure BufferRight(var TempBuffer: Record "Permission Buffer" temporary; RightIndex: Integer): Integer
    begin
        case RightIndex of
            1:
                exit(TempBuffer."Read Permission");
            2:
                exit(TempBuffer."Insert Permission");
            3:
                exit(TempBuffer."Modify Permission");
            4:
                exit(TempBuffer."Delete Permission");
        end;
        exit(TempBuffer."Execute Permission");
    end;

    /// <summary>True when a granting source assigns a stronger right (Yes over Indirect over None) than the effective right and no Exclude entry explains the gap.</summary>
    local procedure IsEntitlementLimited(EffectiveRight: Integer; BestSourceRight: Integer; HasExclude: Boolean): Boolean
    begin
        exit((RightRank(EffectiveRight) < RightRank(BestSourceRight)) and not HasExclude);
    end;

    local procedure RightRank(Right: Integer): Integer
    begin
        // Stored values: 0 None, 1 Yes, 2 Indirect.
        case Right of
            1:
                exit(2);
            2:
                exit(1);
        end;
        exit(0);
    end;

    /// <summary>Adds the Exclude entries that remove the right. Returns false when Access Control or Tenant Permission cannot be read.</summary>
    local procedure AddExcludeReasons(SecurityId: Guid; RequestedCompany: Text[50]; ObjectType: Integer; ObjectId: Integer; RightIndex: Integer; var Reasons: JsonArray; var HasExclude: Boolean): Boolean
    var
        AccessControl: Record "Access Control";
        TenantPermission: Record "Tenant Permission";
        ExcludedRight: Integer;
    begin
        if not (AccessControl.ReadPermission() and TenantPermission.ReadPermission()) then
            exit(false);
        // Exclude entries live in tenant (user-defined) permission sets assigned directly to the user.
        AccessControl.SetRange("User Security ID", SecurityId);
        AccessControl.SetFilter("Company Name", '%1|%2', '', RequestedCompany);
        AccessControl.SetRange(Scope, AccessControl.Scope::Tenant);
        if not AccessControl.FindSet() then
            exit(true);
        repeat
            TenantPermission.SetRange("App ID", AccessControl."App ID");
            TenantPermission.SetRange("Role ID", AccessControl."Role ID");
            TenantPermission.SetRange(Type, TenantPermission.Type::Exclude);
            TenantPermission.SetRange("Object Type", ObjectType);
            TenantPermission.SetFilter("Object ID", '%1|%2', 0, ObjectId);
            if TenantPermission.FindSet() then
                repeat
                    ExcludedRight := TenantRight(TenantPermission, RightIndex);
                    if ExcludedRight <> 0 then begin
                        HasExclude := true;
                        AddReason(Reasons, 'ExcludeEntry', AccessControl."Role ID", StrSubstNo(ExcludeEntryTxt, RightName(ExcludedRight)));
                    end;
                until TenantPermission.Next() = 0;
        until AccessControl.Next() = 0;
        exit(true);
    end;

    local procedure TenantRight(var TenantPermission: Record "Tenant Permission"; RightIndex: Integer): Integer
    begin
        case RightIndex of
            1:
                exit(TenantPermission."Read Permission");
            2:
                exit(TenantPermission."Insert Permission");
            3:
                exit(TenantPermission."Modify Permission");
            4:
                exit(TenantPermission."Delete Permission");
        end;
        exit(TenantPermission."Execute Permission");
    end;

    local procedure AddReason(var Reasons: JsonArray; Reason: Text; PermissionSet: Text; Detail: Text)
    var
        Entry: JsonObject;
    begin
        Entry.Add('reason', Reason);
        Entry.Add('permissionSet', PermissionSet);
        Entry.Add('detail', Detail);
        Reasons.Add(Entry);
    end;

    /// <summary>The next step for a refused right; detail is in the language of the call, action is invariant.</summary>
    /// <param name="TargetUser">The diagnosed user.</param>
    /// <param name="RequestedCompany">The company of the check.</param>
    /// <param name="HasExclude">An Exclude entry removes the right.</param>
    /// <param name="EntitlementLimited">The entitlement limits an assigned right.</param>
    /// <returns>action, detail and, for AssignPermissionSet, messageType and request.</returns>
    internal procedure SuggestedFix(TargetUser: Record User; RequestedCompany: Text; HasExclude: Boolean; EntitlementLimited: Boolean) Fix: JsonObject
    var
        PrepareRequest: JsonObject;
    begin
        if HasExclude then begin
            Fix.Add('action', 'EditPermissionSet');
            Fix.Add('detail', EditSetFixTxt);
            exit;
        end;
        // An Indirect-only source is not an entitlement limit: a set that grants the right directly is missing.
        if EntitlementLimited then begin
            Fix.Add('action', 'ReviewEntitlement');
            Fix.Add('detail', EntitlementFixTxt);
            exit;
        end;
        Fix.Add('action', 'AssignPermissionSet');
        Fix.Add('messageType', 'CSP.AccessControl.Prepare');
        PrepareRequest.Add('action', 'Add');
        PrepareRequest.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        PrepareRequest.Add('companyName', RequestedCompany);
        PrepareRequest.Add('roleId', '');
        Fix.Add('request', PrepareRequest);
        Fix.Add('detail', AssignFixTxt);
    end;

    local procedure ResolveUser(Request: JsonObject; var Argument: Record "Message Argument ori"; var TargetUser: Record User): Boolean
    var
        Identifier: Text;
        SecurityId: Guid;
    begin
        if Request.Contains('userSecurityId') then begin
            if not Argument.TryReadSystemId(Request, 'userSecurityId', true, SecurityId) then
                exit(false);
            if TargetUser.Get(SecurityId) then
                exit(true);
        end else begin
            if not ReadText(Request, 'userName', Identifier, Argument) then
                exit(false);
            if not Request.Contains('userName') then
                Identifier := Argument.Subject;
            if Identifier = '' then begin
                Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, MissingUserErr, 'userName', '', ExpectedTxt, NextStepTxt);
                exit(false);
            end;
            if Evaluate(SecurityId, Identifier) then begin
                if TargetUser.Get(SecurityId) then
                    exit(true);
            end else begin
                TargetUser.SetRange("User Name", Identifier);
                if TargetUser.FindFirst() then
                    exit(true);
            end;
        end;
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'userName', '', ExpectedTxt, NextStepTxt);
        exit(false);
    end;

    /// <summary>Refuses an unknown company with RecordNotFound; shared with CSP.PermissionSets.Find.</summary>
    procedure ValidateCompany(RequestedCompany: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Company: Record Company;
    begin
        if (RequestedCompany <> '') and (StrLen(RequestedCompany) <= 50) then
            if Company.Get(RequestedCompany) then
                exit(true);
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'companyName', RequestedCompany, ExpectedTxt, NextStepTxt);
        exit(false);
    end;

    local procedure RightName(Right: Integer): Text
    begin
        case Right of
            1:
                exit('Yes');
            2:
                exit('Indirect');
        end;
        exit('None');
    end;

    local procedure ReadText(Request: JsonObject; ParameterName: Text; var Value: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Serialized.StartsWith('"') then
            exit(Invalid(ParameterName, Argument));
        Value := Token.AsValue().AsText();
        exit(true);
    end;

    local procedure ReadInteger(Request: JsonObject; ParameterName: Text; var Value: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Evaluate(Value, Serialized, 9) then
            exit(Invalid(ParameterName, Argument));
        exit(true);
    end;

    local procedure ReadObjectType(Request: JsonObject; var Value: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        PermissionFindInput: Codeunit "CSP Permission Find Input ori";
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get('objectType', Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Serialized.StartsWith('"') then
            exit(ReadInteger(Request, 'objectType', Value, Argument));
        Value := PermissionFindInput.TypeNumber(Token.AsValue().AsText());
        if Value < 0 then
            exit(Invalid('objectType', Argument));
        exit(true);
    end;

    local procedure Invalid(ParameterName: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Expected: Text;
    begin
        Expected := ExpectedTxt;
        if ParameterName = 'objectType' then
            Expected := ExpectedObjectTypeTxt;
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidInputErr, ParameterName), ParameterName, '', Expected, NextStepTxt);
        exit(false);
    end;

    /// <summary>Declares version 1.0, JSON and the optional subject identifier.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"optional","forms":["userName","guid"],"description":"User name or security ID when data does not identify the user."},"dataRequired":true,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>Documents identifier precedence.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.ReadFrom('[{"source":"data.userSecurityId","form":"guid","description":"Exact User Security ID; takes precedence."},{"source":"data.userName","form":"string","description":"Exact user name; used when userSecurityId is absent."},{"source":"subject","form":"userName or guid","description":"Used when both data identifiers are absent. No fallback after an invalid supplied identifier."}]');
        exit(true);
    end;

    /// <summary>Declares every accepted request parameter and its bounds.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
        Allowed: JsonArray;
    begin
        Parameter := ContractMgt.Parameter('userSecurityId', 'string', false, 'Exact security ID; required if neither userName nor subject identifies a user.');
        Parameter.Add('format', 'guid');
        Parameters.Add(Parameter);
        Parameters.Add(ContractMgt.Parameter('userName', 'string', false, 'Exact user name; used only without userSecurityId.'));
        Parameter := ContractMgt.Parameter('companyName', 'string', false, 'Exact existing company name; nonempty, at most 50 characters.');
        Parameter.Add('default', 'current company');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('objectType', 'integer', true, 'Number: 0 TableData, 1 Table, 3 Report, 5 Codeunit, 6 XMLport, 7 MenuSuite, 8 Page, 9 Query, 10 System. Also accepts the case-insensitive names TableData, Table, Report, Codeunit, XMLport, Page, Query, System, using the same names and aliases as CSP.PermissionSets.Find in every call language. MenuSuite (7) is number-only. The response always uses the number.');
        Allowed.ReadFrom('[0, 1, 3, 5, 6, 7, 8, 9, 10]');
        Parameter.Add('allowed', Allowed);
        Parameters.Add(Parameter);
        Parameters.Add(ContractMgt.Parameter('objectId', 'integer', true, 'Positive ID of an existing object of objectType.'));
        Parameter := ContractMgt.Parameter('permission', 'string', false, 'read, insert, modify, delete or execute. Default read for TableData, otherwise execute.');
        Clear(Allowed);
        Allowed.ReadFrom('["read","insert","modify","delete","execute"]');
        Parameter.Add('allowed', Allowed);
        Parameters.Add(Parameter);
        exit(true);
    end;

    /// <summary>Describes the verdict, sources, reasons and suggested fix.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    begin
        Response.ReadFrom('{"contentType":"text/json","fields":[{"name":"userSecurityId","type":"string"},{"name":"userName","type":"string"},{"name":"companyName","type":"string"},{"name":"objectType","type":"integer"},{"name":"objectId","type":"integer"},{"name":"objectName","type":"string"},{"name":"permission","type":"string","description":"The checked right, lower case."},{"name":"effectiveRight","type":"string","description":"None, Yes or Indirect; stable across languages."},{"name":"allowed","type":"boolean","description":"True only when the effective right is Yes."},{"name":"indirectOnly","type":"boolean","description":"True when the right is only indirect (through application code)."},{"name":"grantingSources","type":"array","description":"Sources that assign the checked right.","children":[{"name":"source","type":"string","description":"PermissionSet, Entitlement, SecurityGroup or Inherent."},{"name":"permissionSet","type":"string"},{"name":"permissionSetType","type":"string","description":"UserDefined, Extension or System."},{"name":"appId","type":"string"},{"name":"right","type":"string","description":"Yes or Indirect."},{"name":"hasSecurityFilter","type":"boolean","description":"The source limits records with a security filter. The filter value is never returned."}]},{"name":"reasons","type":"array","description":"Why access is missing or limited.","children":[{"name":"reason","type":"string","description":"MissingPermission, ExcludeEntry, SecurityFilter or Entitlement."},{"name":"permissionSet","type":"string","description":"The permission set with the Exclude entry; empty otherwise."},{"name":"detail","type":"string","description":"Explanation in the language of the call (en-US or is-IS). For people only: do not parse it, read reason instead."}]},{"name":"suggestedFix","type":"object","description":"Present when allowed is false. action AssignPermissionSet includes a CSP.AccessControl.Prepare request template; EditPermissionSet and ReviewEntitlement are manual steps. Its detail follows the language of the call and must not be parsed; read action instead."},{"name":"partial","type":"boolean","description":"True when a source could not be read."}]}');
        exit(true);
    end;

    /// <summary>Documents validation and authorization failures.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        Errors.ReadFrom('[{"code":"PermissionDenied","when":"Caller fails the shared CSP gate.","fix":"Assign BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies)."},{"error":"Microsoft admin permission error","when":"Caller cannot manage users and requests another user.","fix":"Ask a SUPER or SECURITY administrator, or check your own permissions."},{"code":"MissingParameter","when":"No user identifier, or no objectType and objectId, is supplied.","fix":"Supply the user and the object."},{"code":"InvalidParameterFormat","when":"An identifier, JSON type, object type or permission is invalid.","fix":"Follow the parameter contract. objectType accepts 0, 1, 3, 5, 6, 7, 8, 9, 10 or TableData, Table, Report, Codeunit, XMLport, Page, Query, System (case-insensitive names in every call language)."},{"code":"RecordNotFound","when":"The selected user, company or object is absent.","fix":"Use an existing identifier."},{"error":"Unsupported version","when":"The message version is not 1.0.","fix":"Use version 1.0."}]');
        Gate.AddUnknownParameterError(Errors);
        exit(true);
    end;

    /// <summary>Declares a read without changes.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"read","changes":"None. Only temporary permission buffers are populated; the suggested fix is a template, nothing is staged. Foundation request logging and metering follow Foundation policy.","idempotent":true,"permissionSet":"BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)","preconditions":["CSP gate passes","Microsoft permits viewing the selected user"]}');
        exit(true);
    end;

    /// <summary>No app-specific meters supplement Foundation metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Points to the detailed permission read and the staged grant.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        Related.ReadFrom('[{"name":"CSP.UserPermissions.Get","useInsteadWhen":"List all rights of the user, not one right on one object."},{"name":"CSP.AccessControl.Prepare","useInsteadWhen":"Stage the permission set assignment named in suggestedFix."},{"name":"Help.Implementation.Get","useInsteadWhen":"Read the complete calling contract for this type."}]');
        exit(true);
    end;

    /// <summary>Describes the read-then-stage workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.EffectivePermissions.Check","purpose":"Find whether the right is effective and what blocks it."},{"messageType":"CSP.AccessControl.Prepare","purpose":"Optional: stage the assignment from suggestedFix with a chosen roleId; it is applied on the CSP Change Confirmation page."}],"text":"This type changes no permissions."}');
        exit(true);
    end;

    /// <summary>Shows a refused check with its reason and fix.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Check insert on Customer table data. Pass this object as data to CSP.EffectivePermissions.Check, version 1.0. Substitute userName with an existing demo user. CSP-DEMO is only a placeholder. Subject stays supported and is not required when data names the user. Success may report allowed false.","request":{"userName":"CSP-DEMO","objectType":0,"objectId":18,"permission":"insert"},"response":{"status":"Success","userName":"CSP-DEMO","companyName":"CRONUS International Ltd.","objectType":0,"objectId":18,"objectName":"Customer","permission":"insert","effectiveRight":"None","allowed":false,"indirectOnly":false,"grantingSources":[],"reasons":[{"reason":"MissingPermission","permissionSet":"","detail":"No permission set, security group or entitlement assigned to the user in this company grants this right."}],"suggestedFix":{"action":"AssignPermissionSet","messageType":"CSP.AccessControl.Prepare","request":{"action":"Add","userSecurityId":"00000000-0000-0000-0000-000000000001","companyName":"CRONUS International Ltd.","roleId":""}},"partial":false}},{"title":"Check Customer table data using a name. Pass this object as data, version 1.0, and substitute an existing demo user. Names are case-insensitive in every call language; the response objectType stays numeric.","request":{"userName":"CSP-DEMO","objectType":"TableData","objectId":18,"permission":"insert"},"response":{"status":"Success","objectType":0,"objectId":18,"permission":"insert"}}]');
        exit(true);
    end;

    /// <summary>Explains the public read route.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Answer "why can''t user X access object Y?". The effective right comes from codeunit 9852 Effective Permissions Mgt.; granting sources come from its permission buffer; Exclude entries are read from the user-defined permission sets assigned to the user. Microsoft still restricts checking another user to administrators.';
        exit(true);
    end;

    /// <summary>Explains limits of the explanation.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Rights, reason names and actions are invariant English tokens in both locales. The detail explanations follow the language of the call and must not be parsed. An Exclude entry only removes rights inside its own permission set (with its included sets); rights from other assigned sets still add up. Exclude entries are reported when the right is not effective, for user-defined permission sets assigned directly to the user (all companies or the selected company); Exclude entries in included sets or security groups are not named, but they still lower the effective right. Security filter values are never returned. Entitlement sources are returned only where Microsoft exposes them (SaaS). No user, permission, staging or audit record is modified.';
        exit(true);
    end;
}

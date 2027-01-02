namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>
/// Message type CSP.PermissionSets.Prepare: prepares a tenant permission set change (Create, Clone or Edit) as a
/// change request. System and extension permission sets are never edited. Nothing is changed until a person confirms the request
/// on the CSP Change Confirmation page.
/// </summary>
codeunit 73741156 "CSP Msg PermSets Prepare ori" implements "Msg Interface ori", "Msg Contract ori"
{
    Access = Internal;
    Permissions = tabledata "Access Control" = r;

    var
        DescriptionTxt: Label 'Prepares a tenant permission set change (create, clone, edit) as a change request to confirm in Business Central. Changes nothing itself.', Comment = 'is-IS=Undirbýr breytingu á heimildasamstæðu leigjanda (stofna, afrita, breyta) sem breytingarbeiðni til staðfestingar í Business Central. Breytir engu sjálft.';
        MissingErr: Label 'The request must contain payload.', Comment = 'is-IS=Beiðnin verður að innihalda payload.';
        ExpectedTxt: Label 'payload with action (Create, Clone or Edit) and roleId, or action ApplyTemplate with template and userSecurityIds, or action Cleanup with assignments, or action Compare with userSecurityId and sourceUserSecurityId.', Comment = 'is-IS=payload með action (Create, Clone eða Edit) og roleId, eða action ApplyTemplate með template og userSecurityIds, eða action Cleanup með assignments, eða action Compare með userSecurityId og sourceUserSecurityId.';
        ApplyTemplateTok: Label 'ApplyTemplate', Locked = true;
        CleanupTok: Label 'Cleanup', Locked = true;
        CompareTok: Label 'Compare', Locked = true;
        NoDiffErr: Label 'The users already have the same permission sets.', Comment = 'is-IS=Notendurnir eru þegar með sömu heimildasamstæður.';
        CompareUsersErr: Label 'The payload must contain two different users: userSecurityId (the user to change) and sourceUserSecurityId.', Comment = 'is-IS=Gögnin verða að innihalda tvo ólíka notendur: userSecurityId (notandann sem á að breyta) og sourceUserSecurityId.';
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;
        NoAssignmentsErr: Label 'The payload must contain assignments with 1 to 50 objects, each with userSecurityId and roleId.', Comment = 'is-IS=Gögnin verða að innihalda assignments með 1 til 50 hlutum, hver með userSecurityId og roleId.';
        ElevationHelpTxt: Label 'Elevation fields (optional, required when SUPER or SECURITY would be added): `reason`, `approveAutoRevoke` (true), `ticketReference`, `reminderMinutes` and `validUntil`. For ApplyTemplate and Compare, the fields go in `payload` and apply to every SUPER or SECURITY step. Without `validUntil` the access ends 2 hours after Apply; it never lasts more than 8 hours in total from the first grant. A request that would grant SUPER or SECURITY without `reason` and `approveAutoRevoke` is refused.', Comment = 'is-IS=Hækkunarreitir (valfrjálsir, skylda þegar SUPER eða SECURITY bætast við): `reason`, `approveAutoRevoke` (true), `ticketReference`, `reminderMinutes` og `validUntil`. Fyrir ApplyTemplate og Compare fara reitirnir í `payload` og gilda um hvert SUPER- eða SECURITY-skref. Án `validUntil` lýkur aðganginum 2 klukkustundum eftir Apply; hann varir aldrei lengur en 8 klukkustundir samtals frá fyrstu veitingu. Beiðni sem myndi veita SUPER eða SECURITY án `reason` og `approveAutoRevoke` er hafnað.';
        NextStepTxt: Label 'Correct the request and repeat the call. Call this type with help for the payload of each change type.', Comment = 'is-IS=Leiðréttu beiðnina og endurtaktu kallið. Kallaðu í þessa gerð með help til að sjá gögn hverrar breytingartegundar.';
        ResponseExampleTxt: Label '{"status":"Success","requestId":"0b7d4c1e-0000-4000-8000-000000000020","requestStatus":"Pending","confirmUrl":"https://businesscentral.dynamics.com/?page=73741114","expiresAt":"2026-12-05T18:00:00Z","fourEyes":false}', Locked = true;

    /// <summary>The type is only available to Support/CSP users.</summary>
    /// <returns>True for a Support/CSP user.</returns>
    procedure IsEnabled(): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        exit(CspGate.IsEnabled());
    end;

    /// <summary>The type works on no table.</summary>
    /// <returns>0.</returns>
    procedure GetFilterTableNo(): Integer
    begin
    end;

    /// <summary>Describes the type for Bifrost discovery.</summary>
    /// <returns>The description.</returns>
    procedure GetDescription(): Text[250]
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>The type stages a change.</summary>
    /// <returns>Inbound.</returns>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Inbound);
    end;

    /// <summary>Returns the request and response contract as markdown.</summary>
    /// <param name="Argument">Receives the markdown help.</param>
    procedure GetMessageHelpAsMarkdownDocument(var Argument: Record "Message Argument ori")
    begin
        Argument.SetResponseMarkdown(HelpText());
    end;

    local procedure HelpText(): Text
    var
        Help: TextBuilder;
    begin
        Help.AppendLine('# CSP.PermissionSets.Prepare');
        Help.AppendLine();
        Help.AppendLine('Prepares a change to a tenant permission set as a change request. Nothing is changed by this call: a person with permission to change tenant permission sets confirms the request on the CSP Change Confirmation page, opened from `confirmUrl`. The request expires after 60 minutes.');
        Help.AppendLine();
        Help.AppendLine('Request: `payload` with `action` and `roleId` (at most 20 characters).');
        Help.AppendLine();
        Help.AppendLine('| action | payload |');
        Help.AppendLine('|---|---|');
        Help.AppendLine('| Create | `roleId` (must not exist), optional `name`, `addPermissions`, `addIncludedSets`. |');
        Help.AppendLine('| Clone | `roleId` (must not exist), `sourceRoleId`, optional `sourceAppId`, `sourceScope` (System or Tenant, default System) and `name`. Copies the expanded permissions of the source set into the new tenant set. A source permission or security-filter change after staging requires a new request. |');
        Help.AppendLine('| ApplyTemplate | `template` (code of a role template on the CSP Role Templates page) and `userSecurityIds` (1 to 50 users). Creates one bulk request with an Access Control Add per user and permission set of the template (at most 50 steps). A step that is not valid at confirmation, for example because the user already has the set, is skipped and recorded as failed; the others are applied. The request records the template code and version. |');
        Help.AppendLine('| Cleanup | `assignments`: 1 to 50 objects with `userSecurityId`, `roleId` and optional `appId`, `scope`, `companyName` (when `appId` is left out, the one matching assignment of the user supplies it), for example the dormant users or duplicate assignments from the CSP read reports. Creates one bulk request with an Access Control Remove per assignment; only those assignments are removed. A step that is no longer valid at confirmation is skipped and recorded as failed. Removing SUPER or SECURITY needs a second person, and the last enabled SUPER user is never removed. |');
        Help.AppendLine('| Compare | `userSecurityId` (the user to change), `sourceUserSecurityId` and optional `removeExtra` (true to also remove the sets the source user does not have; default false, add only). Creates one bulk request that brings the user to the permission sets of the source user. SUPER or SECURITY in a step needs a second person. |');
        Help.AppendLine('| Edit | `roleId` of an existing tenant permission set and at least one of `addPermissions`, `removePermissions`, `addIncludedSets`, `removeIncludedSets`. System and extension permission sets are refused: clone them first. |');
        Help.AppendLine();
        Help.AppendLine('`addPermissions`: objects with `objectType` (for example Table Data, Page, Codeunit), `objectId`, and `read`, `insert`, `modify`, `delete`, `execute` as Yes, Indirect or empty. An existing line for the same object is replaced. `removePermissions`: objects with `objectType` and `objectId`. `addIncludedSets` and `removeIncludedSets`: objects with `roleId` and optional `appId` and `scope`.');
        Help.AppendLine();
        Help.AppendLine(ElevationHelpTxt);
        Help.AppendLine();
        Help.AppendLine('Included-set edits match roleId, appId, scope and Include type. Adding a set that is explicitly excluded is refused; remove the exclusion before preparing the include.');
        Help.AppendLine('Response: `requestId`, `confirmUrl`, `expiresAt`, `requestStatus` (Pending) and `fourEyes` (true when the set would get SUPER or SECURITY by a clone or an included set, or a template, clean-up or compare step adds or removes SUPER or SECURITY; then someone other than the requester must confirm).');
        exit(Help.ToText());
    end;

    /// <summary>Prepares the change request.</summary>
    /// <param name="Argument">The Bifrost request and response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        CspGate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        TemplateMgt: Codeunit "CSP Role Template Mgt ori";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        PayloadToken: JsonToken;
        Payload: JsonObject;
        BulkPayload: JsonObject;
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        ChangeType: Enum "CSP Change Type ori";
        RequestId: Guid;
        ConfirmUrl: Text;
        TemplateCode: Text;
        TargetKind: Enum "CSP Target Kind ori";
        TargetArgs: List of [Text];
        FourEyes: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if CspGate.RefuseIfNotCsp(Argument) then
            exit;
        RequestJson := Argument.GetRequestJson();
        if not RequestJson.Get('payload', PayloadToken) or not PayloadToken.IsObject() then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, MissingErr, '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        Payload := PayloadToken.AsObject();
        case GetValue(Payload, 'action') of
            ApplyTemplateTok:
                begin
                    ChangeType := ChangeType::UserBulk;
                    TemplateCode := GetValue(Payload, 'template');
                    if not TryBuildBulk(TemplateCode, Payload, BulkPayload) then begin
                        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
                        exit;
                    end;
                    FourEyes := TemplateMgt.GrantsPrivileged(TemplateCode);
                    ElevationMgt.AddElevationFieldsToSteps(Payload, BulkPayload);
                    Payload := BulkPayload;
                    TargetKind := TargetKind::RoleTemplate;
                    TargetArgs.Add(TemplateCode);
                end;
            CleanupTok:
                begin
                    ChangeType := ChangeType::UserBulk;
                    if not TryBuildCleanup(Payload, BulkPayload, FourEyes) then begin
                        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
                        exit;
                    end;
                    Payload := BulkPayload;
                    TargetKind := TargetKind::PermissionCleanup;
                end;
            CompareTok:
                begin
                    ChangeType := ChangeType::UserBulk;
                    if not TryBuildCompare(Payload, BulkPayload, FourEyes) then begin
                        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
                        exit;
                    end;
                    ElevationMgt.AddElevationFieldsToSteps(Payload, BulkPayload);
                    Payload := BulkPayload;
                    TargetKind := TargetKind::PermissionCompare;
                end;
            else begin
                ChangeType := ChangeType::TenantPermissionSet;
                FourEyes := NeedsFourEyes(ChangeType, Payload);
                TargetKind := TargetKind::TenantPermissionSet;
                TargetArgs.Add(GetValue(Payload, 'roleId'));
            end;
        end;
        if not TryValidate(ChangeType, Payload) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        RequestId := Mgt.Create(ChangeType, Payload, TargetKind, TargetArgs, FourEyes, ConfirmUrl);
        Request.Get(RequestId);
        ResponseJson.Add('requestId', Format(RequestId, 0, 4));
        ResponseJson.Add('requestStatus', RequestGet.StatusName(Request.Status));
        ResponseJson.Add('confirmUrl', ConfirmUrl);
        ResponseJson.Add('expiresAt', Request."Expires At");
        ResponseJson.Add('fourEyes', FourEyes);
        Argument.SetResponseJson(ResponseJson);
    end;

    [TryFunction]
    local procedure TryBuildBulk(TemplateCode: Text; Payload: JsonObject; var BulkPayload: JsonObject)
    var
        TemplateMgt: Codeunit "CSP Role Template Mgt ori";
        Token: JsonToken;
        Users: JsonArray;
    begin
        if Payload.Get('userSecurityIds', Token) then
            if Token.IsArray() then
                Users := Token.AsArray();
        BulkPayload := TemplateMgt.BuildBulkPayload(TemplateCode, Users);
    end;

    [TryFunction]
    local procedure TryBuildCleanup(Payload: JsonObject; var BulkPayload: JsonObject; var FourEyes: Boolean)
    var
        Token: JsonToken;
        ItemToken: JsonToken;
        Assignments: JsonArray;
        Steps: JsonArray;
        Step: JsonObject;
        StepPayload: JsonObject;
        PropertyNames: List of [Text];
        PropertyName: Text;
        Index: Integer;
    begin
        PropertyNames.AddRange('userSecurityId', 'roleId', 'appId', 'scope', 'companyName');
        if Payload.Get('assignments', Token) then
            if Token.IsArray() then
                Assignments := Token.AsArray();
        if (Assignments.Count() < 1) or (Assignments.Count() > 50) then
            Error(NoAssignmentsErr);
        for Index := 0 to Assignments.Count() - 1 do begin
            Assignments.Get(Index, ItemToken);
            if not ItemToken.IsObject() then
                Error(NoAssignmentsErr);
            if (GetValue(ItemToken.AsObject(), 'userSecurityId') = '') or (GetValue(ItemToken.AsObject(), 'roleId') = '') then
                Error(NoAssignmentsErr);
            Clear(StepPayload);
            Clear(Step);
            StepPayload.Add('action', 'Remove');
            foreach PropertyName in PropertyNames do
                if GetValue(ItemToken.AsObject(), PropertyName) <> '' then
                    StepPayload.Add(PropertyName, GetValue(ItemToken.AsObject(), PropertyName));
            if GetValue(ItemToken.AsObject(), 'appId') = '' then
                AddAssignmentKey(StepPayload);
            if UpperCase(GetValue(ItemToken.AsObject(), 'roleId')) in [SuperTok, SecurityTok] then
                FourEyes := true;
            Step.Add('changeType', 'AccessControl');
            Step.Add('payload', StepPayload);
            Steps.Add(Step);
        end;
        BulkPayload.Add('steps', Steps);
        BulkPayload.Add('cleanup', true);
    end;

    [TryFunction]
    local procedure TryBuildCompare(Payload: JsonObject; var BulkPayload: JsonObject; var FourEyes: Boolean)
    var
        SourceAccess: Record "Access Control";
        TargetAccess: Record "Access Control";
        Steps: JsonArray;
        TargetSid: Guid;
        SourceSid: Guid;
    begin
        if not Evaluate(TargetSid, GetValue(Payload, 'userSecurityId')) or not Evaluate(SourceSid, GetValue(Payload, 'sourceUserSecurityId')) or (TargetSid = SourceSid) then
            Error(CompareUsersErr);
        SourceAccess.SetRange("User Security ID", SourceSid);
        if SourceAccess.FindSet() then
            repeat
                if not HasSameAssignment(TargetSid, SourceAccess) then
                    AddCompareStep(Steps, 'Add', TargetSid, SourceAccess, FourEyes);
            until SourceAccess.Next() = 0;
        if LowerCase(GetValue(Payload, 'removeExtra')) = 'true' then begin
            TargetAccess.SetRange("User Security ID", TargetSid);
            if TargetAccess.FindSet() then
                repeat
                    if not HasSameAssignment(SourceSid, TargetAccess) then
                        AddCompareStep(Steps, 'Remove', TargetSid, TargetAccess, FourEyes);
                until TargetAccess.Next() = 0;
        end;
        if Steps.Count() = 0 then
            Error(NoDiffErr);
        if Steps.Count() > 50 then
            Error(NoAssignmentsErr);
        BulkPayload.Add('steps', Steps);
        BulkPayload.Add('compareWith', Format(SourceSid, 0, 4));
    end;

    local procedure HasSameAssignment(UserSid: Guid; var Other: Record "Access Control"): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        exit(AccessControl.Get(UserSid, Other."Role ID", Other."Company Name", Other.Scope, Other."App ID"));
    end;

    local procedure AddCompareStep(var Steps: JsonArray; Action: Text; TargetSid: Guid; var Assignment: Record "Access Control"; var FourEyes: Boolean)
    var
        Step: JsonObject;
        StepPayload: JsonObject;
    begin
        StepPayload.Add('action', Action);
        StepPayload.Add('userSecurityId', Format(TargetSid, 0, 4));
        StepPayload.Add('roleId', Assignment."Role ID");
        if not IsNullGuid(Assignment."App ID") then
            StepPayload.Add('appId', Format(Assignment."App ID", 0, 4));
        if Assignment.Scope = Assignment.Scope::Tenant then
            StepPayload.Add('scope', 'Tenant');
        if Assignment."Company Name" <> '' then
            StepPayload.Add('companyName', Assignment."Company Name");
        if UpperCase(Assignment."Role ID") in [SuperTok, SecurityTok] then
            FourEyes := true;
        Step.Add('changeType', 'AccessControl');
        Step.Add('payload', StepPayload);
        Steps.Add(Step);
    end;

    local procedure AddAssignmentKey(var StepPayload: JsonObject)
    var
        AccessControl: Record "Access Control";
        UserSid: Guid;
    begin
        if not Evaluate(UserSid, GetValue(StepPayload, 'userSecurityId')) then
            exit;
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", CopyStr(GetValue(StepPayload, 'roleId'), 1, MaxStrLen(AccessControl."Role ID")));
        AccessControl.SetRange("Company Name", CopyStr(GetValue(StepPayload, 'companyName'), 1, MaxStrLen(AccessControl."Company Name")));
        if AccessControl.Count() <> 1 then
            exit;
        AccessControl.FindFirst();
        if not IsNullGuid(AccessControl."App ID") then
            StepPayload.Add('appId', Format(AccessControl."App ID", 0, 4));
        if not StepPayload.Contains('scope') then
            if AccessControl.Scope = AccessControl.Scope::Tenant then
                StepPayload.Add('scope', 'Tenant');
    end;

    local procedure GetValue(Payload: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if Payload.Get(PropertyName, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    exit(Token.AsValue().AsText());
        exit('');
    end;

    [TryFunction]
    local procedure TryValidate(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject)
    var
        TempProbe: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
    begin
        TempProbe.Id := CreateGuid();
        TempProbe.Type := ChangeType;
        TempProbe.SetPayload(Payload);
        TempProbe.Insert();
        Applier := ChangeType;
        Applier.Validate(TempProbe);
    end;

    local procedure NeedsFourEyes(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject): Boolean
    var
        TempProbe: Record "CSP Change Request ori" temporary;
        PermSetApplier: Codeunit "CSP PermSet Applier ori";
    begin
        TempProbe.Id := CreateGuid();
        TempProbe.Type := ChangeType;
        TempProbe.SetPayload(Payload);
        TempProbe.Insert();
        exit(PermSetApplier.GrantsPrivileged(TempProbe));
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Envelope">Not used.</param>
    /// <returns>False.</returns>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Target">Not used.</param>
    /// <returns>False.</returns>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Declares the request parameters.</summary>
    /// <param name="Parameters">Receives the parameters chapter.</param>
    /// <returns>True.</returns>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Parameters);
        Parameters.Add(ContractMgt.Parameter('payload', 'object', true, 'action (Create, Clone, Edit, ApplyTemplate, Cleanup or Compare) and the fields of that action; see the notes.'));
        exit(true);
    end;

    /// <summary>Declares the response.</summary>
    /// <param name="Response">Receives the response chapter.</param>
    /// <returns>True.</returns>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
    begin
        Clear(Response);
        Response.Add('contentType', 'text/json');
        Response.Add('description', 'The pending change request that a person confirms in Business Central.');
        Response.Add('status', 'Success');
        Fields.Add(ContractMgt.ResponseField('requestId', 'string', 'The id of the change request (GUID).'));
        Fields.Add(ContractMgt.ResponseField('requestStatus', 'string', 'Pending.'));
        Fields.Add(ContractMgt.ResponseField('confirmUrl', 'string', 'Opens the CSP Change Confirmation page for the request.'));
        Fields.Add(ContractMgt.ResponseField('expiresAt', 'string', 'When the request expires (60 minutes, ISO 8601).'));
        Fields.Add(ContractMgt.ResponseField('fourEyes', 'boolean', 'True when SUPER or SECURITY is granted or removed; then someone other than the requester must confirm.'));
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Declares the errors.</summary>
    /// <param name="Errors">Receives the errors chapter.</param>
    /// <returns>True.</returns>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Errors);
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user (no BIFROST CSP ori or BIFROST CSPFull ori, and no all-company SUPER).', 'Ask a user administrator to assign BIFROST CSP ori, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, 'payload is missing or not valid for the action: unknown action, a roleId that exists for Create or Clone or is not a tenant set for Edit (system and extension sets are refused), an unknown template, no or more than 50 users, assignments or steps, an unknown user, the same user as source, or an approveAutoRevoke or reminderMinutes that cannot be read when SUPER or SECURITY would be added.', 'Correct the payload as the message says and repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, 'The request contains a key this type does not accept.', 'Remove the key.'));
        exit(true);
    end;

    /// <summary>Declares the effect of the call.</summary>
    /// <param name="Effect">Receives the effect chapter.</param>
    /// <returns>True.</returns>
    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Preconditions: JsonArray;
    begin
        Clear(Effect);
        Effect.Add('effect', 'write');
        Effect.Add('changes', 'Creates one pending CSP change request. No permission set or assignment changes until a person with the needed permissions confirms the request; the change then runs as that person.');
        Effect.Add('idempotent', false);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        Preconditions.Add('The caller passes the CSP gate (BIFROST CSP ori, BIFROST CSPFull ori or all-company SUPER).');
        Preconditions.Add('The person who confirms may change tenant permission sets or assign the sets in the request.');
        Effect.Add('preconditions', Preconditions);
        exit(true);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Metering">Not used.</param>
    /// <returns>False.</returns>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Related">Not used.</param>
    /// <returns>False.</returns>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Workflow">Not used.</param>
    /// <returns>False.</returns>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Returns request and response examples.</summary>
    /// <param name="Examples">Receives the examples chapter.</param>
    /// <returns>True.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Examples);
        Examples.Add(ContractMgt.Example('Clone a system set to a tenant set', '{"payload":{"action":"Clone","roleId":"SALES-EXT","sourceRoleId":"D365 SALES DOC, EDIT","name":"Sales documents, extended"}}', ResponseExampleTxt));
        Examples.Add(ContractMgt.Example('Add a permission line to a tenant set', '{"payload":{"action":"Edit","roleId":"SALES-EXT","addPermissions":[{"objectType":"Table Data","objectId":18,"read":"Yes","modify":"Yes"}]}}', ResponseExampleTxt));
        Examples.Add(ContractMgt.Example('Apply a role template to two users', '{"payload":{"action":"ApplyTemplate","template":"SALES","userSecurityIds":["5f1c2d3e-0000-4000-8000-000000000001","5f1c2d3e-0000-4000-8000-000000000002"]}}', ResponseExampleTxt));
        Examples.Add(ContractMgt.Example('Remove an assignment found by a read report', '{"payload":{"action":"Cleanup","assignments":[{"userSecurityId":"5f1c2d3e-0000-4000-8000-000000000001","roleId":"D365 BASIC","companyName":"CRONUS International Ltd."}]}}', ResponseExampleTxt));
        Examples.Add(ContractMgt.Example('Bring a user to the sets of another user', '{"payload":{"action":"Compare","userSecurityId":"5f1c2d3e-0000-4000-8000-000000000001","sourceUserSecurityId":"5f1c2d3e-0000-4000-8000-000000000002","removeExtra":false}}', ResponseExampleTxt));
        exit(true);
    end;

    /// <summary>Returns a one-sentence overview.</summary>
    /// <param name="Overview">Receives the overview.</param>
    /// <returns>True.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Prepares a tenant permission set create, clone or edit, a role template, a clean-up of assignments or a copy of another user''s sets as a change request. Nothing is changed until a person confirms it in Business Central.';
        exit(true);
    end;

    /// <summary>Returns the help of the type as its notes chapter.</summary>
    /// <param name="Notes">Receives the notes.</param>
    /// <returns>True when the type has help.</returns>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := HelpText();
        exit(Notes <> '');
    end;
}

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
        MissingErr: Label 'The request must contain payload.', Comment = 'is-IS=Beiðnin verður að innihalda payload.';
        ExpectedTxt: Label 'payload with action (Create, Clone or Edit) and roleId, or action ApplyTemplate with template and userSecurityIds, or action Cleanup with assignments, or action Compare with userSecurityId and sourceUserSecurityId.', Comment = 'is-IS=payload með action (Create, Clone eða Edit) og roleId, eða action ApplyTemplate með template og userSecurityIds, eða action Cleanup með assignments, eða action Compare með userSecurityId og sourceUserSecurityId.';
        ApplyTemplateTok: Label 'ApplyTemplate', Locked = true;
        CleanupTok: Label 'Cleanup', Locked = true;
        CompareTok: Label 'Compare', Locked = true;
        CompareTargetLbl: Label 'Permission sets aligned with another user', Comment = 'is-IS=Heimildasett samræmd við annan notanda';
        NoDiffErr: Label 'The users already have the same permission sets.', Comment = 'is-IS=Notendurnir eru þegar með sömu heimildasett.';
        CompareUsersErr: Label 'The payload must contain two different users: userSecurityId (the user to change) and sourceUserSecurityId.', Comment = 'is-IS=Gögnin verða að innihalda tvo ólíka notendur: userSecurityId (notandann sem á að breyta) og sourceUserSecurityId.';
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;
        CleanupTargetLbl: Label 'Permission clean-up', Comment = 'is-IS=Hreinsun heimilda';
        NoAssignmentsErr: Label 'The payload must contain assignments with 1 to 50 objects, each with userSecurityId and roleId.', Comment = 'is-IS=Gögnin verða að innihalda assignments með 1 til 50 hlutum, hver með userSecurityId og roleId.';
        TemplateTargetLbl: Label 'Role template %1', Comment = '%1 = template code, is-IS=Hlutverkasniðmát %1';
        TargetLbl: Label 'Tenant permission set %1', Comment = '%1 = role id, is-IS=Heimildasett leigjanda %1';
        NextStepTxt: Label 'Correct the request and repeat the call. Call this type with help for the payload of each change type.', Comment = 'is-IS=Leiðréttu beiðnina og endurtaktu kallið. Kallaðu í þessa gerð með help til að sjá gögn hverrar breytingartegundar.';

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
        exit('Prepares a tenant permission set change (create, clone, edit) as a change request to confirm in Business Central. Changes nothing itself.');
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
        Help.AppendLine('| Clone | `roleId` (must not exist), `sourceRoleId`, optional `sourceAppId`, `sourceScope` (System or Tenant, default System) and `name`. Copies the expanded permissions of the source set into the new tenant set. |');
        Help.AppendLine('| ApplyTemplate | `template` (code of a role template on the CSP Role Templates page) and `userSecurityIds` (1 to 50 users). Creates one bulk request with an Access Control Add per user and permission set of the template (at most 50 steps). A step that is not valid at confirmation, for example because the user already has the set, is skipped and recorded as failed; the others are applied. The request records the template code and version. |');
        Help.AppendLine('| Cleanup | `assignments`: 1 to 50 objects with `userSecurityId`, `roleId` and optional `appId`, `scope`, `companyName` (when `appId` is left out, the one matching assignment of the user supplies it), for example the dormant users or duplicate assignments from the CSP read reports. Creates one bulk request with an Access Control Remove per assignment; only those assignments are removed. A step that is no longer valid at confirmation is skipped and recorded as failed. Removing SUPER or SECURITY needs a second person, and the last enabled SUPER user is never removed. |');
        Help.AppendLine('| Compare | `userSecurityId` (the user to change), `sourceUserSecurityId` and optional `removeExtra` (true to also remove the sets the source user does not have; default false, add only). Creates one bulk request that brings the user to the permission sets of the source user. SUPER or SECURITY in a step needs a second person. |');
        Help.AppendLine('| Edit | `roleId` of an existing tenant permission set and at least one of `addPermissions`, `removePermissions`, `addIncludedSets`, `removeIncludedSets`. System and extension permission sets are refused: clone them first. |');
        Help.AppendLine();
        Help.AppendLine('`addPermissions`: objects with `objectType` (for example Table Data, Page, Codeunit), `objectId`, and `read`, `insert`, `modify`, `delete`, `execute` as Yes, Indirect or empty. An existing line for the same object is replaced. `removePermissions`: objects with `objectType` and `objectId`. `addIncludedSets` and `removeIncludedSets`: objects with `roleId` and optional `appId` and `scope`.');
        Help.AppendLine();
        Help.AppendLine('Response: `requestId`, `confirmUrl`, `expiresAt`, `requestStatus` (Pending) and `fourEyes` (true when the set would get SUPER or SECURITY by a clone or an included set, or a template, clean-up or compare step adds or removes SUPER or SECURITY; then someone other than the requester must confirm).');
        Argument.SetResponseMarkdown(Help.ToText());
    end;

    /// <summary>Prepares the change request.</summary>
    /// <param name="Argument">The Bifrost request and response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        CspGate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        TemplateMgt: Codeunit "CSP Role Template Mgt ori";
        PayloadToken: JsonToken;
        Payload: JsonObject;
        BulkPayload: JsonObject;
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        ChangeType: Enum "CSP Change Type ori";
        RequestId: Guid;
        ConfirmUrl: Text;
        TemplateCode: Text;
        Target: Text;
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
                    Payload := BulkPayload;
                    Target := StrSubstNo(TemplateTargetLbl, TemplateCode);
                end;
            CleanupTok:
                begin
                    ChangeType := ChangeType::UserBulk;
                    if not TryBuildCleanup(Payload, BulkPayload, FourEyes) then begin
                        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
                        exit;
                    end;
                    Payload := BulkPayload;
                    Target := CleanupTargetLbl;
                end;
            CompareTok:
                begin
                    ChangeType := ChangeType::UserBulk;
                    if not TryBuildCompare(Payload, BulkPayload, FourEyes) then begin
                        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
                        exit;
                    end;
                    Payload := BulkPayload;
                    Target := CompareTargetLbl;
                end;
            else begin
                ChangeType := ChangeType::TenantPermissionSet;
                FourEyes := NeedsFourEyes(ChangeType, Payload);
                Target := StrSubstNo(TargetLbl, GetValue(Payload, 'roleId'));
            end;
        end;
        if not TryValidate(ChangeType, Payload) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        RequestId := Mgt.Create(ChangeType, Payload, CopyStr(Target, 1, 250), FourEyes, ConfirmUrl);
        Request.Get(RequestId);
        ResponseJson.Add('requestId', Format(RequestId, 0, 4));
        ResponseJson.Add('requestStatus', Format(Request.Status));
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
                Parameters.Add(ContractMgt.Parameter('payload', 'object', true, 'action (Create, Clone or Edit), roleId and the action fields; see the notes.'));
        exit(true);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Response">Not used.</param>
    /// <returns>False.</returns>
    procedure GetResponse(var Response: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Errors">Not used.</param>
    /// <returns>False.</returns>
    procedure GetErrors(var Errors: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Effect">Not used.</param>
    /// <returns>False.</returns>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        exit(false);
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

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Examples">Not used.</param>
    /// <returns>False.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Returns a one-sentence overview.</summary>
    /// <param name="Overview">Receives the overview.</param>
    /// <returns>True.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Prepares a tenant permission set create, clone or edit as a change request. Nothing is changed until a person confirms it in Business Central.';
        exit(true);
    end;

    /// <summary>Returns the help of the type as its notes chapter.</summary>
    /// <param name="Notes">Receives the notes.</param>
    /// <returns>True when the type has help.</returns>
    procedure GetNotes(var Notes: Text): Boolean
    var
        TempArgument: Record "Message Argument ori" temporary;
    begin
        this.GetMessageHelpAsMarkdownDocument(TempArgument);
        Notes := TempArgument.GetResponseText();
        exit(Notes <> '');
    end;
}

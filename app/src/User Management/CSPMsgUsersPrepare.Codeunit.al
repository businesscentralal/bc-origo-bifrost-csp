namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>
/// Message type CSP.Users.Prepare: prepares a user change (enable or disable, settings, copy from a
/// template user, or a bulk of those) as a change request. Nothing is changed until a person confirms the request
/// on the CSP Change Confirmation page.
/// </summary>
codeunit 73741142 "CSP Msg Users Prepare ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;

    var
        DescriptionTxt: Label 'Prepares a user change (enable/disable, settings, copy from template, bulk) as a change request to confirm in Business Central. Changes nothing itself.', Comment = 'is-IS=Undirbýr notandabreytingu (virkja/óvirkja, stillingar, afritun frá fyrirmynd, magn) sem breytingarbeiðni til staðfestingar í Business Central. Breytir engu sjálft.';
        KeywordsLbl: Label 'users, disable user, enable user, user settings, copy user permissions', Comment = 'is-IS=notendur, óvirkja notanda, virkja notanda, notandastillingar, afrita heimildir notanda';
        DeniedWhenTxt: Label 'The caller does not pass the shared CSP gate, or a copy that could grant SUPER or SECURITY was prepared by a caller without read access to Access Control and User (parameter payload).', Locked = true;
        DeniedFixTxt: Label 'Use an approved CSP role or all-companies SUPER. For such a copy, ask for a role with read access to users and permission sets, then repeat the call.', Locked = true;
        InvalidWhenTxt: Label 'payload is missing or not an object, changeType is missing or unknown, a step of UserBulk is not an object or has no payload object, or the payload fails the validation of its change type, for example an unknown user, a change that would change nothing, or an approveAutoRevoke or reminderMinutes that cannot be read when SUPER or SECURITY would be added.', Locked = true;
        InvalidFixTxt: Label 'Correct changeType or payload as the error text says, then repeat the call.', Locked = true;
        UnknownKeyWhenTxt: Label 'The request contains a key this type does not accept.', Locked = true;
        UnknownKeyFixTxt: Label 'Remove the key.', Locked = true;
        MissingErr: Label 'The request must contain changeType and payload.', Comment = 'is-IS=Beiðnin verður að innihalda changeType og payload.';
        BadTypeErr: Label 'The change type must be one of UserState, UserSettings, UserCopy or UserBulk.', Comment = 'is-IS=Breytingartegundin verður að vera UserState, UserSettings, UserCopy eða UserBulk.';
        ExpectedTxt: Label 'changeType (UserState, UserSettings, UserCopy or UserBulk) and payload.', Comment = 'is-IS=changeType (UserState, UserSettings, UserCopy eða UserBulk) og payload.';
        PermissionDeniedTxt: Label 'The caller needs read access to Access Control and User to prepare a copy that can grant SUPER or SECURITY.', Comment = 'is-IS=Notandinn þarf lesaðgang að Access Control og User til að undirbúa afritun sem getur veitt SUPER eða SECURITY.';
        PermissionNextStepTxt: Label 'Ask for a role with read access to users and permission sets, then repeat the call.', Comment = 'is-IS=Biddu um hlutverk með lesaðgang að notendum og heimildasamstæðum og endurtaktu kallið.';
        ElevationHelpTxt: Label 'For UserCopy (alone or as a UserBulk step) and UserBulk AccessControl steps, elevation fields go in the payload of that change (required when SUPER or SECURITY would be added): `reason`, `approveAutoRevoke` (true), `ticketReference`, `reminderMinutes` and `validUntil`. Without `validUntil` the access ends 2 hours after Apply; it never lasts more than 8 hours in total from the first grant. A request that would grant SUPER or SECURITY without `reason` and `approveAutoRevoke` is refused.', Comment = 'is-IS=Fyrir UserCopy (eitt og sér eða sem skref í UserBulk) og AccessControl-skref í UserBulk fara hækkunarreitir í payload þeirrar breytingar (skylda þegar SUPER eða SECURITY bætast við): `reason`, `approveAutoRevoke` (true), `ticketReference`, `reminderMinutes` og `validUntil`. Án `validUntil` lýkur aðganginum 2 klukkustundum eftir Apply; hann varir aldrei lengur en 8 klukkustundir samtals frá fyrstu veitingu. Beiðni sem myndi veita SUPER eða SECURITY án `reason` og `approveAutoRevoke` er hafnað.';
        PermissionDeniedHelpTxt: Label 'A caller without read access to Access Control and User gets PermissionDenied for a copy that could grant SUPER or SECURITY.', Comment = 'is-IS=Kallari án lesaðgangs að Access Control og User fær PermissionDenied fyrir afritun sem gæti veitt SUPER eða SECURITY.';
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
        exit(DescriptionTxt);
    end;

    /// <summary>The type stages a change.</summary>
    /// <returns>Inbound.</returns>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Inbound);
    end;

    /// <summary>Returns localized discovery keywords.</summary>
    /// <returns>The comma-separated keywords.</returns>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Returns the distinguishing description.</summary>
    /// <returns>The description.</returns>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Returns the request and response contract as markdown.</summary>
    /// <param name="Argument">Receives the markdown help.</param>
    procedure GetMessageHelpAsMarkdownDocument(var Argument: Record "Message Argument ori")
    begin
        Argument.SetResponseMarkdown(this.HelpText());
    end;

    local procedure HelpText(): Text
    var
        Help: TextBuilder;
    begin
        Help.AppendLine('# CSP.Users.Prepare');
        Help.AppendLine();
        Help.AppendLine('Prepares a user change as a change request. Nothing is changed by this call: a person with the needed access confirms the request on the CSP Change Confirmation page, opened from `confirmUrl`. The request expires after 60 minutes.');
        Help.AppendLine();
        Help.AppendLine('Request: `changeType` and `payload`.');
        Help.AppendLine();
        Help.AppendLine('| changeType | payload |');
        Help.AppendLine('|---|---|');
        Help.AppendLine('| UserState | `userSecurityId`, `state` (Enabled or Disabled), `acknowledgeSelf` (true, only to disable your own account). The last enabled SUPER user cannot be disabled. |');
        Help.AppendLine('| UserSettings | `userSecurityId` and at least one of `fullName`, `contactEmail`, `languageId`, `localeId`, `timeZone`, `profileId`, `company`. |');
        Help.AppendLine('| UserCopy | `userSecurityId` (target), `templateUserSecurityId`. Copies the permission sets and settings the target lacks; refused when nothing would be copied. |');
        Help.AppendLine('| UserBulk | `steps`: 1 to 50 objects with `changeType` and `payload`. A step that is no longer valid at confirmation is skipped and recorded as failed; the others are applied. |');
        Help.AppendLine();
        Help.AppendLine(ElevationHelpTxt);
        Help.AppendLine(PermissionDeniedHelpTxt);
        Help.AppendLine();
        Help.AppendLine('Example: pass one JSON object as data to this type, version 1.0. For UserSettings, substitute payload.userSecurityId with an existing demo user''s security ID and payload.fullName with a different demo name. The published placeholders are <existing-demo-user-security-id> and <different-demo-name>. Preparing returns Pending and does not change that user.');
        Help.AppendLine();
        Help.AppendLine('Response: `requestId`, `confirmUrl`, `expiresAt`, `requestStatus` (Pending) and `fourEyes` (true when someone other than the requester must confirm, which applies when SUPER or SECURITY would be granted).');
        exit(Help.ToText());
    end;

    /// <summary>Prepares the change request.</summary>
    /// <param name="Argument">The Bifrost request and response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        AccessControl: Record "Access Control";
        Request: Record "CSP Change Request ori";
        User: Record User;
        CspGate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        Helper: Codeunit "CSP User Helper ori";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        PayloadToken: JsonToken;
        Payload: JsonObject;
        EmptyFields: JsonObject;
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        ChangeType: Enum "CSP Change Type ori";
        TargetKind: Enum "CSP Target Kind ori";
        NoArgs: List of [Text];
        RequestId: Guid;
        TypeName: Text;
        ConfirmUrl: Text;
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
        TypeName := Helper.GetText(RequestJson, 'changeType', false);
        if (TypeName = '') or not Evaluate(ChangeType, TypeName) or not (ChangeType in [ChangeType::UserState, ChangeType::UserSettings, ChangeType::UserCopy, ChangeType::UserBulk]) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, BadTypeErr, '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        Payload := PayloadToken.AsObject();
        if ChangeType = ChangeType::UserBulk then
            ElevationMgt.AddElevationFieldsToSteps(EmptyFields, Payload);
        if not TryNeedsFourEyes(ChangeType, Payload, FourEyes) then begin
            if not (AccessControl.ReadPermission() and User.ReadPermission()) then
                Argument.RespondWithError("Bifrost Error Code ori"::PermissionDenied, PermissionDeniedTxt, 'payload', '', ExpectedTxt, PermissionNextStepTxt)
            else
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        if not TryValidate(ChangeType, Payload) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        case ChangeType of
            ChangeType::UserState:
                TargetKind := TargetKind::UserState;
            ChangeType::UserSettings:
                TargetKind := TargetKind::UserSettings;
            ChangeType::UserCopy:
                TargetKind := TargetKind::UserCopy;
            ChangeType::UserBulk:
                TargetKind := TargetKind::UserBulk;
        end;
        RequestId := Mgt.Create(ChangeType, Payload, TargetKind, NoArgs, FourEyes, ConfirmUrl);
        Request.Get(RequestId);
        ResponseJson.Add('requestId', Format(RequestId, 0, 4));
        ResponseJson.Add('requestStatus', RequestGet.StatusName(Request.Status));
        ResponseJson.Add('confirmUrl', ConfirmUrl);
        ResponseJson.Add('expiresAt', Request."Expires At");
        ResponseJson.Add('fourEyes', FourEyes);
        Argument.SetResponseJson(ResponseJson);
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

    [TryFunction]
    local procedure TryNeedsFourEyes(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject; var FourEyes: Boolean)
    var
        TempProbe: Record "CSP Change Request ori" temporary;
        CopyApplier: Codeunit "CSP User Copy Applier ori";
        Helper: Codeunit "CSP User Helper ori";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Token: JsonToken;
        StepToken: JsonToken;
        Steps: JsonArray;
        Index: Integer;
    begin
        FourEyes := false;
        case ChangeType of
            ChangeType::UserCopy:
                begin
                    TempProbe.Id := CreateGuid();
                    TempProbe.SetPayload(Payload);
                    TempProbe.Insert();
                    FourEyes := CopyApplier.GrantsPrivileged(TempProbe);
                end;
            ChangeType::UserBulk:
                if Payload.Get('steps', Token) and Token.IsArray() then begin
                    Steps := Token.AsArray();
                    for Index := 0 to Steps.Count() - 1 do begin
                        Steps.Get(Index, StepToken);
                        if StepToken.IsObject() then
                            if ElevationMgt.IsPrivilegedAccessChange(StepToken.AsObject()) then
                                FourEyes := true
                            else
                                if StepToken.AsObject().Get('payload', Token) and Token.IsObject() then
                                if Helper.GetText(StepToken.AsObject(), 'changeType', false) = Format(ChangeType::UserCopy) then begin
                                    TempProbe.Reset();
                                    TempProbe.DeleteAll();
                                    TempProbe.Id := CreateGuid();
                                    TempProbe.SetPayload(Token.AsObject());
                                    TempProbe.Insert();
                                    if CopyApplier.GrantsPrivileged(TempProbe) then
                                        FourEyes := true;
                                end;
                    end;
                end;
        end;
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
        Parameters.Add(ContractMgt.Parameter('changeType', 'string', true, 'UserState, UserSettings, UserCopy or UserBulk.'));
        Parameters.Add(ContractMgt.Parameter('payload', 'object', true, 'The payload of the change type; see the notes for each type.'));
        exit(true);
    end;

    /// <summary>Declares the response fields, the same for every change type.</summary>
    /// <param name="Response">Receives the response chapter.</param>
    /// <returns>True.</returns>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
    begin
        Fields.Add(ContractMgt.ResponseField('requestId', 'string', 'The id of the change request (GUID).'));
        Fields.Add(ContractMgt.ResponseField('requestStatus', 'string', 'Pending.'));
        Fields.Add(ContractMgt.ResponseField('confirmUrl', 'string', 'Opens the CSP Change Confirmation page for the request.'));
        Fields.Add(ContractMgt.ResponseField('expiresAt', 'string', 'When the request expires (60 minutes, ISO 8601).'));
        Fields.Add(ContractMgt.ResponseField('fourEyes', 'boolean', 'True when someone other than the requester must confirm, which applies when SUPER or SECURITY would be granted.'));
        Response.Add('contentType', 'application/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Declares the errors the type answers.</summary>
    /// <param name="Errors">Receives the errors chapter.</param>
    /// <returns>True.</returns>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, DeniedWhenTxt, DeniedFixTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, InvalidWhenTxt, InvalidFixTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownKeyWhenTxt, UnknownKeyFixTxt));
        exit(true);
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

    /// <summary>Returns a UserSettings example whose data object is replayed after the documented substitutions.</summary>
    /// <param name="Examples">Receives the example.</param>
    /// <returns>True.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Examples);
        Examples.Add(ContractMgt.Example(
            'Prepare a UserSettings change. Pass this object as data to CSP.Users.Prepare, version 1.0. Substitute payload.userSecurityId with an existing demo user''s security ID and payload.fullName with a different demo name. The call stages a Pending request and does not change the user. Open confirmUrl to confirm.',
            '{"changeType":"UserSettings","payload":{"userSecurityId":"<existing-demo-user-security-id>","fullName":"<different-demo-name>"}}',
            '{"status":"Success","requestId":"<illustrative>","requestStatus":"Pending","confirmUrl":"<confirmation link>","expiresAt":"<illustrative>","fourEyes":false}'));
        exit(true);
    end;

    /// <summary>Returns a one-sentence overview.</summary>
    /// <param name="Overview">Receives the overview.</param>
    /// <returns>True.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Prepares a user change as a change request. Nothing is changed until a person confirms it in Business Central.';
        exit(true);
    end;

    /// <summary>Returns the help of the type as its notes chapter.</summary>
    /// <param name="Notes">Receives the notes.</param>
    /// <returns>True when the type has help.</returns>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := this.HelpText();
        exit(Notes <> '');
    end;
}

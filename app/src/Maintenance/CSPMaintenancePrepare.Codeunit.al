namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Message type CSP.Maintenance.Prepare: prepares a company maintenance setup change (a retention policy or a feature
/// toggle) as a change request. Nothing is changed by the call: a person with the needed access applies it on the CSP
/// Change Confirmation page within 24 hours, or from <c>validFrom</c> when the request names an apply window.
/// </summary>
codeunit 73741124 "CSP Maintenance Prepare ori" implements "Msg Interface ori", "Msg Contract ori"
{
    Access = Internal;

    var
        DescriptionTxt: Label 'Prepares a maintenance setup change (retention policy, feature toggle) as a change request to apply in Business Central. Changes nothing itself.', Comment = 'is-IS=Undirbýr breytingu á viðhaldsuppsetningu (varðveislustefna, eiginleikarofi) sem breytingarbeiðni til framkvæmdar í Business Central. Breytir engu sjálft.';
        MissingErr: Label 'The request must contain changeType and payload.', Comment = 'is-IS=Beiðnin verður að innihalda changeType og payload.';
        BadTypeErr: Label 'The change type must be RetentionPolicy or FeatureToggle.', Comment = 'is-IS=Breytingartegundin verður að vera RetentionPolicy eða FeatureToggle.';
        ExpectedTxt: Label 'changeType (RetentionPolicy or FeatureToggle) and payload.', Comment = 'is-IS=changeType (RetentionPolicy eða FeatureToggle) og payload.';
        NextStepTxt: Label 'Correct the request and repeat the call. Call this type with help for the payload of each change type.', Comment = 'is-IS=Leiðréttu beiðnina og endurtaktu kallið. Kallaðu í þessa gerð með help til að sjá payload hverrar breytingartegundar.';
        ApplyNextStepTxt: Label 'Open confirmUrl in Business Central and choose Apply before expiresAt. Nothing changes until then.', Comment = 'is-IS=Opnaðu confirmUrl í Business Central og veldu Framkvæma fyrir expiresAt. Ekkert breytist fyrr en þá.';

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
    var
        Help: TextBuilder;
    begin
        Help.AppendLine('# CSP.Maintenance.Prepare');
        Help.AppendLine();
        Help.AppendLine('Prepares a company maintenance setup change as a change request. Nothing is changed by this call: a person with the needed access applies the request on the CSP Change Confirmation page, opened from `confirmUrl`, within 24 hours. A maintenance request is never applied automatically.');
        Help.AppendLine();
        Help.AppendLine('Request: `changeType` and `payload`. Every payload may also carry `validFrom` (UTC date and time, before the request expires): the request is then a reminder that can be applied only from that time.');
        Help.AppendLine();
        Help.AppendLine('| changeType | payload | Reversible |');
        Help.AppendLine('|---|---|---|');
        Help.AppendLine('| RetentionPolicy | `tableId` of an existing retention policy and at least one of `enabled` (true or false) and `retentionPeriod` (a Retention Period code). | Disabling: yes. Enabling or changing the period of an enabled policy: no, the next retention policy run deletes the expired records. |');
        Help.AppendLine('| FeatureToggle | `featureId` (Feature Management ID) and `enabled` (true or false). Refused for a feature that needs a data update and for switching off a one-way feature. | Yes, unless the feature is one way. |');
        Help.AppendLine();
        Help.AppendLine('The preview of a retention change shows the cutoff date and the estimated number of records the next policy run would delete. A change that lets the policy delete records is marked high risk: the approver types the table number on the confirmation page before Apply, and the audit row records the expected count before the policy changes.');
        Help.AppendLine();
        Help.AppendLine('Apply checks that the current setup is still the one the request was prepared on, and that the approver may change retention policies or Feature Management. Every apply writes an audit row with the value before and after and whether the change can be reversed. Notification and telemetry setup are not change types: Business Central has no plain company setup for them in AL. Admin Center settings are out of scope.');
        Help.AppendLine();
        Help.AppendLine('Feature window example: substitute validFrom with a UTC ISO timestamp one hour from execution, before the 24-hour expiry. Do not copy a fixed calendar time. featureId stands for a reversible feature (not one-way, and no data update) and enabled must be the opposite of its current value.');
        Help.AppendLine('Retention example: tableId must already have a retention policy and retentionPeriod must be a Retention Period code: substitute <retention-period-code>. The codes are company data and can differ between companies. They are listed on the Retention Periods page; Data.Records.Get with subject ''Retention Period'' returns them (the code is primaryKey.Code). Dates, ids and counts in the example answer are illustrative. Do not run retention or Apply.');
        Help.AppendLine();
        Help.AppendLine('Response: `requestId`, `requestStatus` (Pending), `confirmUrl`, `expiresAt`, `highRisk`, `reversible`, `expectedCount` (records a retention change would let the next policy run delete; 0 otherwise, -1 when they cannot be counted), `validFrom` when given, `preview` (the before and after lines) and `nextStep`.');
        Argument.SetResponseMarkdown(Help.ToText());
    end;

    /// <summary>Prepares the change request.</summary>
    /// <param name="Argument">The Bifrost request and response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        CspGate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        Helper: Codeunit "CSP User Helper ori";
        Maintenance: Codeunit "CSP Maintenance Helper ori";
        RetentionApplier: Codeunit "CSP Retention Applier ori";
        PayloadToken: JsonToken;
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        Line: JsonObject;
        Preview: JsonArray;
        ChangeType: Enum "CSP Change Type ori";
        RequestId: Guid;
        TypeName: Text;
        ConfirmUrl: Text;
        TargetKind: Enum "CSP Target Kind ori";
        TargetArgs: List of [Text];
        HighRisk: Boolean;
        Reversible: Boolean;
        ExpectedCount: Integer;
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
        if (TypeName = '') or not Evaluate(ChangeType, TypeName) or not (ChangeType in [ChangeType::RetentionPolicy, ChangeType::FeatureToggle]) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, BadTypeErr, '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        if not TryValidate(ChangeType, PayloadToken.AsObject()) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        if ChangeType = ChangeType::RetentionPolicy then begin
            TargetKind := TargetKind::RetentionPolicy;
            TargetArgs.Add(Helper.GetText(PayloadToken.AsObject(), 'tableId', false));
        end else begin
            TargetKind := TargetKind::Feature;
            TargetArgs.Add(Helper.GetText(PayloadToken.AsObject(), 'featureId', false));
        end;
        RequestId := Mgt.Create(ChangeType, PayloadToken.AsObject(), TargetKind, TargetArgs, false, ConfirmUrl);
        Request.Get(RequestId);
        Reversible := true;
        if ChangeType = ChangeType::RetentionPolicy then begin
            HighRisk := RetentionApplier.IsHighRisk(Request);
            Reversible := not HighRisk;
            ExpectedCount := RetentionApplier.GetExpectedCount(Request);
        end;
        Mgt.Describe(Request, TempLines);
        if TempLines.FindSet() then
            repeat
                Clear(Line);
                Line.Add('description', TempLines.Description);
                Line.Add('before', TempLines.Before);
                Line.Add('after', TempLines.After);
                Line.Add('warning', TempLines.Warning);
                Preview.Add(Line);
                if (ChangeType = ChangeType::FeatureToggle) and TempLines.Warning then
                    Reversible := false;
            until TempLines.Next() = 0;
        ResponseJson.Add('requestId', Format(RequestId, 0, 4));
        ResponseJson.Add('requestStatus', RequestGet.StatusName(Request.Status));
        ResponseJson.Add('confirmUrl', ConfirmUrl);
        ResponseJson.Add('expiresAt', Request."Expires At");
        ResponseJson.Add('highRisk', HighRisk);
        ResponseJson.Add('reversible', Reversible);
        ResponseJson.Add('expectedCount', ExpectedCount);
        if Maintenance.GetValidFrom(Request.GetPayload()) <> 0DT then
            ResponseJson.Add('validFrom', Maintenance.GetValidFrom(Request.GetPayload()));
        ResponseJson.Add('preview', Preview);
        ResponseJson.Add('nextStep', ApplyNextStepTxt);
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
        Parameters.Add(ContractMgt.Parameter('changeType', 'string', true, 'RetentionPolicy or FeatureToggle.'));
        Parameters.Add(ContractMgt.Parameter('payload', 'object', true, 'RetentionPolicy: tableId and enabled and/or retentionPeriod. FeatureToggle: featureId and enabled. Both: optional validFrom (UTC date and time).'));
        exit(true);
    end;

    /// <summary>Declares the response fields.</summary>
    /// <param name="Response">Receives the response chapter.</param>
    /// <returns>True.</returns>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
    begin
        Clear(Response);
        Response.Add('contentType', 'text/json');
        Response.Add('description', 'The prepared change request. Nothing is applied yet.');
        Response.Add('status', 'Success');
        Fields.Add(ContractMgt.ResponseField('requestId', 'string', 'The id of the change request.'));
        Fields.Add(ContractMgt.ResponseField('requestStatus', 'string', 'Always Pending.'));
        Fields.Add(ContractMgt.ResponseField('confirmUrl', 'string', 'The Business Central link that opens the CSP Change Confirmation page for this request.'));
        Fields.Add(ContractMgt.ResponseField('expiresAt', 'string', 'The time after which the request can no longer be applied (24 hours, UTC).'));
        Fields.Add(ContractMgt.ResponseField('highRisk', 'boolean', 'True when the change lets a retention policy delete records; Apply then needs a typed confirmation.'));
        Fields.Add(ContractMgt.ResponseField('reversible', 'boolean', 'Whether a new request can reverse the change.'));
        Fields.Add(ContractMgt.ResponseField('expectedCount', 'integer', 'Records the next retention policy run would delete after the change; 0 when none, -1 when they cannot be counted.'));
        Fields.Add(ContractMgt.ResponseField('validFrom', 'string', 'The start of the apply window, when the request gave one.'));
        Fields.Add(ContractMgt.ResponseField('preview', 'array', 'The before and after lines shown on the confirmation page: description, before, after, warning.'));
        Fields.Add(ContractMgt.ResponseField('nextStep', 'string', 'What the person who applies the change does next.'));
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
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user.', 'Ask a user administrator to assign BIFROST CSP ori, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, 'changeType or payload is missing or wrong, the policy, period or feature does not exist, nothing would change, the feature needs a data update or is one way, or validFrom is after the expiry.', 'Correct the request and repeat the call.'));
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
        Effect.Add('changes', 'Creates one pending CSP change request and one audit row. The retention policy or feature changes only when a person chooses Apply on the CSP Change Confirmation page within 24 hours. The call never deletes records.');
        Effect.Add('idempotent', false);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        Preconditions.Add('The caller holds BIFROST CSP ori or BIFROST CSPFull ori, or SUPER for all companies.');
        Preconditions.Add('The retention policy or the feature exists and the change would change it.');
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
    /// <param name="Examples">Receives the examples.</param>
    /// <returns>True.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Examples);
        Examples.Add(ContractMgt.Example('Prepare enabling a retention policy. Pass this object as data to CSP.Maintenance.Prepare, version 1.0. Prerequisites: an existing retention policy for tableId and a Retention Period code for retentionPeriod. Substitute payload.retentionPeriod: the codes are company data and can differ between companies; they are listed on the Retention Periods page, and Data.Records.Get with subject ''Retention Period'' returns them (the code is primaryKey.Code). Dates, ids and counts in the answer are illustrative. Do not run retention or Apply.',
            '{"changeType":"RetentionPolicy","payload":{"tableId":405,"enabled":true,"retentionPeriod":"<retention-period-code>"}}',
            '{"status":"Success","requestId":"<illustrative>","requestStatus":"Pending","confirmUrl":"<confirmation link>","expiresAt":"<illustrative>","highRisk":true,"reversible":false,"expectedCount":1200,"preview":[],"nextStep":"Open confirmUrl. Do not run retention or Apply."}'));
        Examples.Add(ContractMgt.Example('Prepare a reversible feature toggle for a maintenance window. Pass this object as data to CSP.Maintenance.Prepare, version 1.0. Substitute payload.featureId with a Feature Management id that is not one-way and does not need a data update. Set payload.enabled to the opposite of that feature''s current value; the sample false is only a starting point. Substitute payload.validFrom with a UTC ISO timestamp one hour from execution, before the 24-hour expiry. Do not Apply.',
            '{"changeType":"FeatureToggle","payload":{"featureId":"<reversible-feature-id>","enabled":false,"validFrom":"<utc-now-plus-1-hour>"}}',
            '{"status":"Success","requestId":"<illustrative>","requestStatus":"Pending","confirmUrl":"<confirmation link>","expiresAt":"<illustrative>","highRisk":false,"reversible":true,"expectedCount":0,"validFrom":"<utc-now-plus-1-hour>","preview":[{"description":"Enabled for","before":"All Users","after":"None","warning":false}],"nextStep":"Open confirmUrl. Do not Apply."}'));
        exit(true);
    end;

    /// <summary>Returns a one-sentence overview.</summary>
    /// <param name="Overview">Receives the overview.</param>
    /// <returns>True.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Prepares a maintenance setup change (retention policy or feature toggle) as a change request. Nothing is changed until a person with the needed access applies it in Business Central.';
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

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Stages a change to the company quota, the initial-user quota, or one user's quota.</summary>
codeunit 73741191 "CSP Usage Limit Prepare ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;

    var
        DescriptionTxt: Label 'Stages a change to the company quota, the initial-user quota or one user''s quota. Nothing changes until the request is applied in Business Central.', Comment = 'is-IS=Undirbýr breytingu á kvóta fyrirtækis, upphafskvóta notanda eða kvóta eins notanda. Ekkert breytist fyrr en beiðnin er framkvæmd í Business Central.';
        KeywordsTxt: Label 'support, usage, quota', Comment = 'is-IS=stoðþjónusta, notkun, kvóti';
        ExpectedTxt: Label 'One or more of companyQuota, initialUserQuota, and userSecurityId together with userQuota. Each quota is an integer of 0 or more.', Comment = 'is-IS=Eitt eða fleiri af companyQuota, initialUserQuota, og userSecurityId ásamt userQuota. Hver kvóti er heiltala sem er 0 eða hærri.';
        NextStepTxt: Label 'Send 0 for unlimited, or a positive integer, and repeat the call.', Comment = 'is-IS=Sendu 0 fyrir ótakmarkað, eða jákvæða heiltölu, og endurtaktu kallið.';
        UserSetupNextStepTxt: Label 'Add the user in Bifrost User Setup, then repeat the call.', Comment = 'is-IS=Bættu notandanum við í Notandauppsetningu Bifröst og endurtaktu síðan kallið.';
        ApplyNextStepTxt: Label 'Open confirmUrl and choose Apply within 60 minutes. Nothing changes until then.', Comment = 'is-IS=Opnaðu confirmUrl og veldu Apply innan 60 mínútna. Ekkert breytist fyrr en þá.';

    /// <summary>Uses the shared CSP access gate for discovery.</summary>
    /// <returns>True when the caller is a Support/CSP user.</returns>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>Parameters are documented in the contract; no implicit table filter.</summary>
    /// <returns>Zero.</returns>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized description.</summary>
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

    /// <summary>Returns the help of the type.</summary>
    /// <param name="Argument">Receives the markdown help.</param>
    procedure GetMessageHelpAsMarkdownDocument(var Argument: Record "Message Argument ori")
    begin
        Argument.SetResponseMarkdown(HelpText());
    end;

    /// <summary>Prepares the change request.</summary>
    /// <param name="Argument">The Bifrost request and response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Gate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        RequestJson: JsonObject;
        Payload: JsonObject;
        ResponseJson: JsonObject;
        Line: JsonObject;
        Preview: JsonArray;
        NoArgs: List of [Text];
        RequestId: Guid;
        ConfirmUrl: Text;
        RefusedKey: Text;
        ReceivedValue: Text;
        NextStep: Text;
        UserSetupMissing: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        RequestJson := Argument.GetRequestJson();
        if not TryBuild(RequestJson, Payload, RefusedKey, ReceivedValue, UserSetupMissing) then begin
            NextStep := NextStepTxt;
            if UserSetupMissing then
                NextStep := UserSetupNextStepTxt;
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), RefusedKey, CopyStr(ReceivedValue, 1, 250), ExpectedTxt, NextStep);
            exit;
        end;
        RequestId := Mgt.Create("CSP Change Type ori"::UsageLimit, Payload, "CSP Target Kind ori"::UsageLimits, NoArgs, false, ConfirmUrl);
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        if TempLines.FindSet() then
            repeat
                Clear(Line);
                Line.Add('description', TempLines.Description);
                Line.Add('before', TempLines.Before);
                Line.Add('after', TempLines.After);
                Line.Add('warning', TempLines.Warning);
                Preview.Add(Line);
            until TempLines.Next() = 0;
        ResponseJson.Add('requestId', Format(RequestId, 0, 4));
        ResponseJson.Add('requestStatus', RequestGet.StatusName(Request.Status));
        ResponseJson.Add('confirmUrl', ConfirmUrl);
        ResponseJson.Add('expiresAt', Request."Expires At");
        ResponseJson.Add('highRisk', false);
        ResponseJson.Add('reversible', true);
        ResponseJson.Add('preview', Preview);
        ResponseJson.Add('nextStep', ApplyNextStepTxt);
        Argument.SetResponseJson(ResponseJson);
    end;

    /// <summary>Returns localized discovery keywords.</summary>
    /// <returns>The keywords.</returns>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsTxt);
    end;

    /// <summary>Returns the distinguishing description.</summary>
    /// <returns>The description.</returns>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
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
        Parameters.Add(ContractMgt.Parameter('companyQuota', 'integer', false, 'Company monthly quota. 0 means unlimited. At least one quota is required.'));
        Parameters.Add(ContractMgt.Parameter('initialUserQuota', 'integer', false, 'Quota for a newly created Bifrost user. Existing user quotas stay unchanged. 0 means unlimited.'));
        Parameters.Add(ContractMgt.Parameter('userSecurityId', 'string', false, 'Security id of the user whose quota changes. The user must have Bifrost user setup. Required together with userQuota.'));
        Parameters.Add(ContractMgt.Parameter('userQuota', 'integer', false, 'That user''s monthly quota. 0 means unlimited. Required together with userSecurityId.'));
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
        Fields.Add(ContractMgt.ResponseField('expiresAt', 'string', 'The time after which the request can no longer be applied (60 minutes).'));
        Fields.Add(ContractMgt.ResponseField('highRisk', 'boolean', 'Always false.'));
        Fields.Add(ContractMgt.ResponseField('reversible', 'boolean', 'Always true. A new request can set the previous quota.'));
        Fields.Add(ContractMgt.ResponseField('preview', 'array', 'The before and after lines: description, before, after, warning. 0 is shown as unlimited.'));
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
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user.', 'Ask a user administrator to assign BIFROST CSP ori or BIFROST CSPFull ori, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, 'No quota is named, a quota is negative or not an integer, or the user id is missing or unknown.', 'Send 0 or a positive integer for at least one quota and repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, 'The user in userSecurityId has no Bifrost user setup. Nothing is staged.', 'Add the user in Bifrost User Setup, then repeat the call.'));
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
        Effect.Add('changes', 'Creates one pending CSP change request and one audit row. The quotas change only when a person chooses Apply on the CSP Change Confirmation page within 60 minutes.');
        Effect.Add('idempotent', false);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        Preconditions.Add('The caller holds BIFROST CSP ori or BIFROST CSPFull ori, or SUPER for all companies.');
        Preconditions.Add('At least one quota is an integer of 0 or more. 0 means unlimited.');
        Preconditions.Add('With userSecurityId, the user has Bifrost user setup.');
        Effect.Add('preconditions', Preconditions);
        exit(true);
    end;

    /// <summary>Declares that the call is chargeable.</summary>
    /// <param name="Metering">Receives the metering chapter.</param>
    /// <returns>True.</returns>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        Clear(Metering);
        Metering.Add('kind', 'standard');
        Metering.Add('chargeable', true);
        Metering.Add('exemption', 'none');
        exit(true);
    end;

    /// <summary>Names the type that reads the quotas.</summary>
    /// <param name="Related">Receives the related chapter.</param>
    /// <returns>True.</returns>
    procedure GetRelated(var Related: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Related);
        Related.Add(ContractMgt.RelatedEntry('CSP.UsageLimit.Get', 'Read the quotas and this month''s chargeable counts.'));
        exit(true);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Workflow">Not used.</param>
    /// <returns>False.</returns>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Returns a request that stages an unlimited company quota.</summary>
    /// <param name="Examples">Receives the examples.</param>
    /// <returns>True.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Examples);
        Examples.Add(ContractMgt.Example('Stage an unlimited company quota',
            '{"companyQuota":0}',
            '{"status":"Success","requestId":"<illustrative>","requestStatus":"Pending","confirmUrl":"<confirmation link>","expiresAt":"<illustrative>","highRisk":false,"reversible":true,"preview":[{"description":"Company monthly quota","before":"500","after":"0 (unlimited)","warning":false}],"nextStep":"Open confirmUrl and choose Apply within 60 minutes. Nothing changes until then."}'));
        exit(true);
    end;

    /// <summary>Returns a one-sentence overview.</summary>
    /// <param name="Overview">Receives the overview.</param>
    /// <returns>True.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Stages a change to the existing Foundation monthly quotas. Nothing changes until a person applies the request in Business Central. 0 means unlimited.';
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

    local procedure HelpText(): Text
    var
        Help: TextBuilder;
    begin
        Help.AppendLine('# CSP.UsageLimit.Prepare');
        Help.AppendLine();
        Help.AppendLine('Stages a change request that sets one or more of the company monthly quota, the initial-user monthly quota and one user''s monthly quota. Nothing is changed by this call. A person applies it on the CSP Change Confirmation page, opened from confirmUrl, within 60 minutes.');
        Help.AppendLine();
        Help.AppendLine('0 means unlimited. A negative value is refused. userSecurityId and userQuota must be sent together. The user must already exist. A user without Bifrost user setup is refused and nothing is staged; add the user in Bifrost User Setup first. The same check runs again when the request is applied. Applying writes through the Foundation quota facade. This type is chargeable and has no exemption.');
        Help.AppendLine();
        Help.AppendLine('Response: requestId, requestStatus (Pending), confirmUrl, expiresAt, highRisk (false), reversible (true), preview and nextStep.');
        exit(Help.ToText());
    end;

    [TryFunction]
    local procedure TryBuild(RequestJson: JsonObject; var Payload: JsonObject; var RefusedKey: Text; var ReceivedValue: Text; var UserSetupMissing: Boolean)
    var
        Applier: Codeunit "CSP Usage Limit Applier ori";
    begin
        Applier.BuildPayload(RequestJson, Payload, RefusedKey, ReceivedValue, UserSetupMissing);
    end;
}

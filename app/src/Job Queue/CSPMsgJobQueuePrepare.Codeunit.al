namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Message type CSP.JobQueue.Prepare: prepares a job queue change (hold, ready, restart or reassign
/// user, for one or many entries) as a change request. Nothing is changed until a person confirms the request
/// on the CSP Change Confirmation page.
/// </summary>
codeunit 73741128 "CSP Msg JobQueue Prepare ori" implements "Msg Interface ori", "Msg Contract ori"
{
    Access = Internal;

    var
        MissingErr: Label 'The request must contain changeType and payload.', Comment = 'is-IS=Beiðnin verður að innihalda changeType og payload.';
        BadTypeErr: Label 'The change type must be one of JobQueueHold, JobQueueReady, JobQueueRestart or JobQueueReassign.', Comment = 'is-IS=Breytingartegundin verður að vera JobQueueHold, JobQueueReady, JobQueueRestart eða JobQueueReassign.';
        ExpectedTxt: Label 'changeType (JobQueueHold, JobQueueReady, JobQueueRestart or JobQueueReassign) and payload.', Comment = 'is-IS=changeType (JobQueueHold, JobQueueReady, JobQueueRestart eða JobQueueReassign) og payload.';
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
        exit('Prepares a job queue change (hold, ready, restart, reassign user) as a change request to confirm in Business Central. Changes nothing itself.');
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
        Help.AppendLine('# CSP.JobQueue.Prepare');
        Help.AppendLine();
        Help.AppendLine('Prepares a job queue change as a change request. Nothing is changed by this call: a person with the needed access confirms the request on the CSP Change Confirmation page, opened from `confirmUrl`. The request expires after 60 minutes.');
        Help.AppendLine();
        Help.AppendLine('Request: `changeType` and `payload`.');
        Help.AppendLine();
        Help.AppendLine('| changeType | payload |');
        Help.AppendLine('|---|---|');
        Help.AppendLine('| JobQueueHold | `entryId` or `entryIds` (1 to 50 entries that are Ready or in Error). |');
        Help.AppendLine('| JobQueueReady | `entryId` or `entryIds`: entries that are On Hold. |');
        Help.AppendLine('| JobQueueRestart | `entryId` or `entryIds`: entries in Error, or In Process for more than 24 hours. The error is cleared and the entry is scheduled to run again. |');
        Help.AppendLine('| JobQueueReassign | `entryId` or `entryIds` and `userId` (the user name of the new owner). Entries In Process are refused. The preview warns when the new user lacks Execute permission on the object the job runs, and for system-critical jobs (posting, Bifrost, integration). |');
        Help.AppendLine();
        Help.AppendLine('Response: `requestId`, `confirmUrl`, `expiresAt` and `requestStatus` (Pending). Entries are never created or deleted. A request is refused at confirmation when an entry changed since it was prepared.');
        Argument.SetResponseMarkdown(Help.ToText());
    end;

    /// <summary>Prepares the change request.</summary>
    /// <param name="Argument">The Bifrost request and response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        CspGate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Helper: Codeunit "CSP User Helper ori";
        PayloadToken: JsonToken;
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        ChangeType: Enum "CSP Change Type ori";
        RequestId: Guid;
        TypeName: Text;
        ConfirmUrl: Text;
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
        if (TypeName = '') or not Evaluate(ChangeType, TypeName) or not (ChangeType in [ChangeType::JobQueueHold, ChangeType::JobQueueReady, ChangeType::JobQueueRestart, ChangeType::JobQueueReassign]) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, BadTypeErr, '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        if not TryValidate(ChangeType, PayloadToken.AsObject()) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        RequestId := Mgt.Create(ChangeType, PayloadToken.AsObject(), CopyStr(Format(ChangeType), 1, 250), ConfirmUrl);
        Request.Get(RequestId);
        ResponseJson.Add('requestId', Format(RequestId, 0, 4));
        ResponseJson.Add('requestStatus', Format(Request.Status));
        ResponseJson.Add('confirmUrl', ConfirmUrl);
        ResponseJson.Add('expiresAt', Request."Expires At");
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
        Parameters.Add(ContractMgt.Parameter('changeType', 'string', true, 'JobQueueHold, JobQueueReady, JobQueueRestart or JobQueueReassign.'));
        Parameters.Add(ContractMgt.Parameter('payload', 'object', true, 'The payload of the change type; see the notes for each type.'));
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
        Overview := 'Prepares a job queue change as a change request. Nothing is changed until a person confirms it in Business Central.';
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

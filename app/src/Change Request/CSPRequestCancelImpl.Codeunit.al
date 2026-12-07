namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Cancels one open CSP change request that the caller prepared. Writes only the request's Cancelled status and one
/// audit row, never target data. Refusals write nothing.
/// </summary>
codeunit 73741176 "CSP Request Cancel Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Change Request ori" = RM,
                  tabledata "CSP Change Audit ori" = RI;

    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        DescriptionLbl: Label 'Cancels one prepared CSP change request that you prepared.', MaxLength = 250, Comment = 'is-IS=Afturkallar eina undirbúna CSP-breytingarbeiðni sem þú undirbjóst.';
        NotOpenErr: Label 'Change request %1 is %2 and cannot be cancelled.', Comment = '%1 = request id, %2 = status||is-IS=Breytingarbeiðni %1 er %2 og ekki er hægt að afturkalla hana.';
        NotRequesterErr: Label 'Only %1, who prepared change request %2, can cancel it.', Comment = '%1 = user name, %2 = request id||is-IS=Aðeins %1, sem undirbjó breytingarbeiðni %2, getur afturkallað hana.';
        ExpectedOpenTxt: Label 'A Pending or Validated request.', Comment = 'is-IS=Beiðni í stöðunni Pending eða Validated.';
        ExpectedRequesterTxt: Label 'A request you prepared.', Comment = 'is-IS=Beiðni sem þú undirbjóst.';
        ExpectedKeysTxt: Label 'The key requestId.', Comment = 'is-IS=Lykillinn requestId.';
        NextStepDecidedTxt: Label 'The request is already decided. Read it with CSP.ChangeRequest.Get.', Comment = 'is-IS=Þegar hefur verið tekin ákvörðun um beiðnina. Lestu hana með CSP.ChangeRequest.Get.';
        NextStepRequesterTxt: Label 'Ask the user who prepared the request to cancel it, or reject it on the confirmation page.', Comment = 'is-IS=Biddu notandann sem undirbjó beiðnina að afturkalla hana eða hafnaðu henni á staðfestingarsíðunni.';

        PermissionErrorTxt: Label 'The caller is not a Support/CSP user.', Comment = 'is-IS=Notandinn er ekki Support/CSP-notandi.';
        PermissionRecoveryTxt: Label 'Assign BIFROST CSP ori or BIFROST CSPFull ori.', Comment = 'is-IS=Úthlutaðu BIFROST CSP ori eða BIFROST CSPFull ori.';
        UnknownKeyErrorTxt: Label 'The request contains a key this type does not accept.', Comment = 'is-IS=Beiðnin inniheldur lykil sem þessi tegund samþykkir ekki.';
        UnknownKeyRecoveryTxt: Label 'Remove the key.', Comment = 'is-IS=Fjarlægðu lykilinn.';
        SubjectRequestTxt: Label 'The subject is not used. Send the request id in data.requestId.', Comment = 'is-IS=Viðfangsefnið er ekki notað. Sendu auðkenni beiðninnar í data.requestId.';
        RequestTargetTxt: Label 'request id', Comment = 'is-IS=auðkenni beiðni';
        RequestTargetDescriptionTxt: Label 'Id of the prepared change request, the GUID returned when it was prepared.', Comment = 'is-IS=Auðkenni undirbúinnar breytingarbeiðni, GUID-gildið sem var skilað við undirbúning.';
        RequestParameterTxt: Label 'Id of the prepared change request. A GUID, with or without braces.', Comment = 'is-IS=Auðkenni undirbúinnar breytingarbeiðni. GUID, með eða án slaufusviga.';
        RequestIdFieldTxt: Label 'Id of the change request, lowercase, without braces.', Comment = 'is-IS=Auðkenni breytingarbeiðninnar, með lágstöfum og án slaufusviga.';
        MissingIdErrorTxt: Label 'requestId is missing or empty.', Comment = 'is-IS=requestId vantar eða er tómt.';
        MissingIdRecoveryTxt: Label 'Send requestId.', Comment = 'is-IS=Sendu requestId.';
        InvalidIdErrorTxt: Label 'requestId is not a GUID.', Comment = 'is-IS=requestId er ekki GUID.';
        InvalidIdRecoveryTxt: Label 'Send the id that was returned when the change was prepared.', Comment = 'is-IS=Sendu auðkennið sem var skilað við undirbúning breytingarinnar.';
        NotFoundErrorTxt: Label 'No change request has that id.', Comment = 'is-IS=Engin breytingarbeiðni hefur þetta auðkenni.';
        NotFoundRecoveryTxt: Label 'Check the id.', Comment = 'is-IS=Athugaðu auðkennið.';
        CancelStatusTxt: Label 'Success when the request was cancelled.', Comment = 'is-IS=Success þegar beiðnin var afturkölluð.';
        CancelRequestStatusTxt: Label 'Stored lifecycle status after the call: Cancelled.', Comment = 'is-IS=Geymd lífsferilsstaða eftir kallið: Cancelled.';
        CancelResultTxt: Label 'Outcome of the cancel.', Comment = 'is-IS=Niðurstaða afturköllunar.';
        CancelPreconditionTxt: Label 'The request is not Pending or Validated. Nothing is written.', Comment = 'is-IS=Beiðnin er hvorki Pending né Validated. Ekkert er skrifað.';
        ReadRequestRecoveryTxt: Label 'Read the request with CSP.ChangeRequest.Get.', Comment = 'is-IS=Lestu beiðnina með CSP.ChangeRequest.Get.';
        CancelOwnerErrorTxt: Label 'The caller did not prepare the request. Nothing is written.', Comment = 'is-IS=Notandinn undirbjó ekki beiðnina. Ekkert er skrifað.';
        CancelOwnerRecoveryTxt: Label 'Ask the user who prepared it to cancel it.', Comment = 'is-IS=Biddu notandann sem undirbjó beiðnina að afturkalla hana.';
        CancelChangesTxt: Label 'Sets the status of one open CSP change request that the caller prepared to Cancelled and adds one Cancelled audit row. Never writes target data and never deletes the request. A refusal writes nothing.', Comment = 'is-IS=Setur stöðu einnar opinnar CSP-breytingarbeiðni sem notandinn undirbjó á Cancelled og bætir við einni Cancelled-skráningarfærslu. Skrifar aldrei markgögn og eyðir aldrei beiðninni. Höfnun skrifar ekkert.';
        CancelIdempotentTxt: Label 'A second call is refused with PreconditionFailed because the request is no longer open.', Comment = 'is-IS=Öðru kalli er hafnað með PreconditionFailed þar sem beiðnin er ekki lengur opin.';
        CancelPurposeTxt: Label 'Withdraw a change you prepared before anyone applies it.', Comment = 'is-IS=Dragðu breytingu sem þú undirbjóst til baka áður en nokkur framkvæmir hana.';
        RelatedListTxt: Label 'Find prepared change requests.', Comment = 'is-IS=Finndu undirbúnar breytingarbeiðnir.';
        RelatedGetTxt: Label 'Read the status of one prepared change request.', Comment = 'is-IS=Lestu stöðu einnar undirbúinnar breytingarbeiðni.';
        RelatedPreviewTxt: Label 'Preview a prepared change without applying it.', Comment = 'is-IS=Forskoðaðu undirbúna breytingu án þess að framkvæma hana.';
        RelatedAuditTxt: Label 'Read the audit rows of a change request.', Comment = 'is-IS=Lestu skráningarfærslur breytingarbeiðni.';

        ExampleResultTxt: Label 'The request was cancelled.', Comment = 'is-IS=Beiðnin var afturkölluð.';
        ExampleTitleTxt: Label 'Cancel a change request you prepared', Comment = 'is-IS=Afturkallaðu breytingarbeiðni sem þú undirbjóst';

    /// <summary>The type is visible only to a Support/CSP user.</summary>
    procedure IsEnabled(): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        exit(CspGate.IsEnabled());
    end;

    /// <summary>The type is visible only when the given user is a Support/CSP user. Used by tests with a chosen user.</summary>
    /// <param name="UserSid">The user the CSP gate checks.</param>
    internal procedure IsEnabled(UserSid: Guid): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        exit(CspGate.IsEnabled(UserSid));
    end;

    /// <summary>Returns the change request table this cancel is about.</summary>
    procedure GetFilterTableNo() FilterTableId: Integer
    begin
        exit(Database::"CSP Change Request ori");
    end;

    /// <summary>Describes the cancel.</summary>
    procedure GetDescription() Description: Text[250]
    begin
        exit(DescriptionLbl);
    end;

    /// <summary>Returns search terms for the cancel.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'change request, cancel, withdraw, staging', Comment = 'is-IS=breytingarbeiðni, afturkalla, draga til baka, sviðsetning';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains the cancel when a caller selects it.</summary>
    procedure GetSelectionDescription(): Text
    var
        SelectionLbl: Label 'Cancels one open change request that you prepared. It never applies the change and never deletes the request.', Comment = 'is-IS=Afturkallar eina opna breytingarbeiðni sem þú undirbjóst. Hún framkvæmir aldrei breytinguna og eyðir aldrei beiðninni.';
    begin
        exit(SelectionLbl);
    end;

    /// <summary>Describes the request envelope.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
    begin
        Subject.Add('use', 'notUsed');
        Subject.Add('description', SubjectRequestTxt);
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', true);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'text/json');
        exit(true);
    end;

    /// <summary>Names the change request this call cancels.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.Add(ContractMgt.TargetEntry('data.requestId', RequestTargetTxt, RequestTargetDescriptionTxt));
        exit(true);
    end;

    /// <summary>Describes the request id parameter.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    begin
        Parameters.Add(ContractMgt.Parameter('requestId', 'string', true, RequestParameterTxt));
        exit(true);
    end;

    /// <summary>Describes the successful response.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        RequestGet.AddField(Fields, 'status', 'string', CancelStatusTxt);
        RequestGet.AddField(Fields, 'requestId', 'string', RequestIdFieldTxt);
        RequestGet.AddField(Fields, 'requestStatus', 'string', CancelRequestStatusTxt);
        RequestGet.AddField(Fields, 'resultText', 'string', CancelResultTxt);
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Describes refusals for the cancel.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, PermissionErrorTxt, PermissionRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::MissingParameter, MissingIdErrorTxt, MissingIdRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownKeyErrorTxt, UnknownKeyRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, InvalidIdErrorTxt, InvalidIdRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, NotFoundErrorTxt, NotFoundRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PreconditionFailed, CancelPreconditionTxt, ReadRequestRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, CancelOwnerErrorTxt, CancelOwnerRecoveryTxt));
        exit(true);
    end;

    /// <summary>Describes the status write.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.Add('effect', 'write');
        Effect.Add('changes', CancelChangesTxt);
        Effect.Add('idempotent', false);
        Effect.Add('idempotentNote', CancelIdempotentTxt);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        exit(true);
    end;

    /// <summary>Declares no additional metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Names the related staging types.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeRequests.List', RelatedListTxt));
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeRequest.Get', RelatedGetTxt));
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeRequest.Preview', RelatedPreviewTxt));
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeAudit.Get', RelatedAuditTxt));
        exit(true);
    end;

    /// <summary>Places the cancel when a prepared change is no longer wanted.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        Steps: JsonArray;
        WorkflowStep: JsonObject;
    begin
        WorkflowStep.Add('messageType', 'CSP.ChangeRequest.Cancel');
        WorkflowStep.Add('purpose', CancelPurposeTxt);
        Steps.Add(WorkflowStep);
        Workflow.Add('steps', Steps);
        exit(true);
    end;

    /// <summary>Provides a representative cancel.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        RequestData: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
        Example: JsonObject;
    begin
        RequestData.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Request.Add('type', 'CSP.ChangeRequest.Cancel');
        Request.Add('data', RequestData);
        Response.Add('status', 'Success');
        Response.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Response.Add('requestStatus', 'Cancelled');
        Response.Add('resultText', ExampleResultTxt);
        Example.Add('title', ExampleTitleTxt);
        Example.Add('request', Request);
        Example.Add('response', Response);
        Examples.Add(Example);
        exit(true);
    end;

    /// <summary>Explains when to cancel a change request.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    var
        OverviewLbl: Label 'Cancels one open CSP change request that you prepared. The request becomes Cancelled and stays in the list with its audit. Apply and Reject stay on the confirmation page in Business Central.', Comment = 'is-IS=Afturkallar eina opna CSP-breytingarbeiðni sem þú undirbjóst. Beiðnin fær stöðuna Cancelled og helst á listanum ásamt skránni. Apply og Reject eru á staðfestingarsíðunni í Business Central.';
    begin
        Overview := OverviewLbl;
        exit(true);
    end;

    /// <summary>Documents who can cancel and that refusals write nothing.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    var
        NotesLbl: Label 'Only the user who prepared a request can cancel it; another user gets PermissionDenied. A request that is not Pending or Validated is refused with PreconditionFailed. A refusal writes nothing, not even an audit row. Cancel never deletes the request or its audit.', Comment = 'is-IS=Aðeins notandinn sem undirbjó beiðni getur afturkallað hana; aðrir notendur fá PermissionDenied. Beiðni sem er hvorki Pending né Validated er hafnað með PreconditionFailed. Höfnun skrifar ekkert, ekki heldur færslu í skrána. Afturköllun eyðir aldrei beiðninni né skránni.';
    begin
        Notes := NotesLbl;
        exit(true);
    end;

    /// <summary>Returns the inbound message direction because this call changes staging data.</summary>
    procedure GetMessageDirection() MessageDirection: Enum "Msg Direction ori"
    begin
        exit(Enum::"Msg Direction ori"::Inbound);
    end;

    /// <summary>Cancels one change request through Bifrost Foundation.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    begin
        ExecuteBifrostTask(Argument, UserSecurityId());
    end;

    /// <summary>Cancels one change request after the CSP gate has checked the given user. Used by tests with a chosen user.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    /// <param name="UserSid">The user the CSP gate checks.</param>
    internal procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori"; UserSid: Guid)
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if CspGate.RefuseIfNotCsp(Argument, UserSid) then
            exit;
        CancelRequest(Argument);
    end;

    local procedure CancelRequest(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        AllowedKeys: List of [Text];
        RequestId: Guid;
        IdText: Text;
        ResultText: Text;
    begin
        RequestJson := Argument.GetRequestJson();
        AllowedKeys.Add('requestId');
        if not RequestGet.RejectUnknownKeys(Argument, RequestJson, AllowedKeys, ExpectedKeysTxt) then
            exit;
        if not RequestGet.ReadRequestId(RequestJson, Argument, RequestId) then
            exit;
        if not Request.Get(RequestId) then begin
            RequestGet.RespondNotFound(Argument, RequestId);
            exit;
        end;
        IdText := LowerCase(Format(RequestId, 0, 4));
        if not Mgt.IsOpen(Request) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, StrSubstNo(NotOpenErr, IdText, RequestGet.StatusName(Request.Status)), 'requestId', IdText, ExpectedOpenTxt, NextStepDecidedTxt);
            exit;
        end;
        if UpperCase(UserId()) <> UpperCase(Request."Requested By") then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PermissionDenied, StrSubstNo(NotRequesterErr, Request."Requested By", IdText), 'requestId', IdText, ExpectedRequesterTxt, NextStepRequesterTxt);
            exit;
        end;

        Mgt.Cancel(RequestId, ResultText);
        Request.Get(RequestId);
        ResponseJson.Add('status', 'Success');
        ResponseJson.Add('requestId', IdText);
        ResponseJson.Add('requestStatus', RequestGet.StatusName(Request.Status));
        ResponseJson.Add('resultText', ResultText);
        Argument.SetResponseJson(ResponseJson);
    end;
}

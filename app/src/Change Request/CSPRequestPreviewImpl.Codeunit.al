namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Runs the dry run of one open CSP change request and returns the lines it would change. Writes only the request's
/// Validated status and one audit row, never target data.
/// </summary>
codeunit 73741175 "CSP Request Preview Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Change Request ori" = RM,
                  tabledata "CSP Change Audit ori" = RI;

    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        DescriptionLbl: Label 'Runs the dry run of one prepared CSP change request.', MaxLength = 250, Comment = 'is-IS=Keyrir prufukeyrslu einnar undirbúinnar CSP-breytingarbeiðni.';
        NotOpenErr: Label 'Change request %1 is %2 and cannot be previewed.', Comment = '%1 = request id, %2 = status||is-IS=Breytingarbeiðni %1 er %2 og ekki er hægt að forskoða hana.';
        ExpiredErr: Label 'Change request %1 expired at %2 and cannot be previewed.', Comment = '%1 = request id, %2 = expiry||is-IS=Breytingarbeiðni %1 rann út %2 og ekki er hægt að forskoða hana.';
        ExpectedOpenTxt: Label 'A Pending or Validated request that has not expired.', Comment = 'is-IS=Beiðni í stöðunni Pending eða Validated sem er ekki útrunnin.';
        ExpectedKeysTxt: Label 'The key requestId.', Comment = 'is-IS=Lykillinn requestId.';
        NextStepPrepareTxt: Label 'Prepare the change again and preview the new request.', Comment = 'is-IS=Undirbúðu breytinguna aftur og forskoðaðu nýju beiðnina.';

        PermissionErrorTxt: Label 'The caller is not a Support/CSP user.', Comment = 'is-IS=Notandinn er ekki Support/CSP-notandi.';
        PermissionRecoveryTxt: Label 'Assign BIFROST CSP ori or BIFROST CSPFull ori.', Comment = 'is-IS=Úthlutaðu BIFROST CSP ori eða BIFROST CSPFull ori.';
        UnknownKeyErrorTxt: Label 'The request contains a key this type does not accept.', Comment = 'is-IS=Beiðnin inniheldur lykil sem þessi tegund samþykkir ekki.';
        UnknownKeyRecoveryTxt: Label 'Remove the key.', Comment = 'is-IS=Fjarlægðu lykilinn.';
        SubjectRequestTxt: Label 'The subject is not used. Send the request id in data.requestId.', Comment = 'is-IS=Viðfangsefnið er ekki notað. Sendu auðkenni beiðninnar í data.requestId.';
        RequestTargetTxt: Label 'request id', Comment = 'is-IS=auðkenni beiðni';
        RequestTargetDescriptionTxt: Label 'Id of the prepared change request, the GUID returned when it was prepared.', Comment = 'is-IS=Auðkenni undirbúinnar breytingarbeiðni, GUID-gildið sem var skilað við undirbúning.';
        RequestParameterTxt: Label 'Id of the prepared change request. A GUID, with or without braces.', Comment = 'is-IS=Auðkenni undirbúinnar breytingarbeiðni. GUID, með eða án slaufusviga.';
        PreviewStatusTxt: Label 'Success when the dry run ran, whether or not the request passed it.', Comment = 'is-IS=Success þegar prufukeyrslan var keyrð, hvort sem beiðnin stóðst hana eða ekki.';
        RequestIdFieldTxt: Label 'Id of the change request, lowercase, without braces.', Comment = 'is-IS=Auðkenni breytingarbeiðninnar, með lágstöfum og án slaufusviga.';
        ValidatedFieldTxt: Label 'True when the dry run passed and the request is Validated.', Comment = 'is-IS=True þegar prufukeyrslan stóðst og beiðnin er Validated.';
        PreviewRequestStatusTxt: Label 'Stored lifecycle status after the dry run: Validated, or Failed when the dry run failed or the target changed since the request was prepared.', Comment = 'is-IS=Geymd lífsferilsstaða eftir prufukeyrslu: Validated eða Failed ef prufukeyrslan mistókst eða markgögn breyttust frá undirbúningi.';
        PreviewResultTxt: Label 'Outcome of the dry run.', Comment = 'is-IS=Niðurstaða prufukeyrslu.';
        LineCountTxt: Label 'Number of lines the change would apply.', Comment = 'is-IS=Fjöldi lína sem breytingin myndi framkvæma.';
        WarningCountTxt: Label 'Number of lines marked as a warning.', Comment = 'is-IS=Fjöldi lína merktur með viðvörun.';
        LinesFieldTxt: Label 'Lines the change would apply: lineNo, description, before, after and warning.', Comment = 'is-IS=Línur sem breytingin myndi framkvæma: lineNo, description, before, after og warning.';
        MissingIdErrorTxt: Label 'requestId is missing or empty.', Comment = 'is-IS=requestId vantar eða er tómt.';
        MissingIdRecoveryTxt: Label 'Send requestId.', Comment = 'is-IS=Sendu requestId.';
        InvalidIdErrorTxt: Label 'requestId is not a GUID.', Comment = 'is-IS=requestId er ekki GUID.';
        InvalidIdRecoveryTxt: Label 'Send the id that was returned when the change was prepared.', Comment = 'is-IS=Sendu auðkennið sem var skilað við undirbúning breytingarinnar.';
        NotFoundErrorTxt: Label 'No change request has that id.', Comment = 'is-IS=Engin breytingarbeiðni hefur þetta auðkenni.';
        NotFoundRecoveryTxt: Label 'Check the id.', Comment = 'is-IS=Athugaðu auðkennið.';
        PreviewPreconditionTxt: Label 'The request is not open, or it is past its expiry. Nothing is written.', Comment = 'is-IS=Beiðnin er ekki opin eða er útrunnin. Ekkert er skrifað.';
        PrepareRecoveryTxt: Label 'Prepare the change again.', Comment = 'is-IS=Undirbúðu breytinguna aftur.';
        PreviewChangesTxt: Label 'Runs the dry run of one open CSP change request. Writes only the request status (Validated, or Failed when the dry run fails or the target changed) and one audit row. Never writes target data. A refusal writes nothing. Apply and Reject stay on the confirmation page.', Comment = 'is-IS=Keyrir prufukeyrslu einnar opinnar CSP-breytingarbeiðni. Skrifar aðeins stöðu beiðninnar (Validated eða Failed ef prufukeyrslan mistekst eða markgögn breyttust) og eina skráningarfærslu. Skrifar aldrei markgögn. Höfnun skrifar ekkert. Apply og Reject eru áfram á staðfestingarsíðunni.';
        PreviewIdempotentTxt: Label 'Repeating the call runs the dry run again and adds one more Validated audit row.', Comment = 'is-IS=Endurtekið kall keyrir prufukeyrsluna aftur og bætir við einni Validated-skráningarfærslu.';
        PreviewPurposeTxt: Label 'See what a prepared change would do before a person applies it on the confirmation page.', Comment = 'is-IS=Sjáðu hvað undirbúin breyting myndi gera áður en manneskja framkvæmir hana á staðfestingarsíðunni.';
        RelatedListTxt: Label 'Find prepared change requests.', Comment = 'is-IS=Finndu undirbúnar breytingarbeiðnir.';
        RelatedGetTxt: Label 'Read the status of one prepared change request.', Comment = 'is-IS=Lestu stöðu einnar undirbúinnar breytingarbeiðni.';
        RelatedAuditTxt: Label 'Read the audit rows of a change request.', Comment = 'is-IS=Lestu skráningarfærslur breytingarbeiðni.';

        ExampleTitleTxt: Label 'Preview a pending change request', Comment = 'is-IS=Forskoðaðu breytingarbeiðni í bið';
        ExampleLineTxt: Label 'Permission set', Comment = 'is-IS=Heimildasamstæða';
        ExampleResultTxt: Label 'Validated: 1 line(s), 0 warning(s).', Comment = 'is-IS=Sannreynt: 1 lína, 0 viðvaranir.';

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

    /// <summary>Returns the change request table this preview is about.</summary>
    procedure GetFilterTableNo() FilterTableId: Integer
    begin
        exit(Database::"CSP Change Request ori");
    end;

    /// <summary>Describes the preview.</summary>
    procedure GetDescription() Description: Text[250]
    begin
        exit(DescriptionLbl);
    end;

    /// <summary>Returns search terms for the preview.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'change request, preview, dry run, validate, staging', Comment = 'is-IS=breytingarbeiðni, forskoðun, prufukeyrsla, sannreyna, sviðsetning';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains the preview when a caller selects it.</summary>
    procedure GetSelectionDescription(): Text
    var
        SelectionLbl: Label 'Runs the dry run of one open change request and returns the lines it would change. It never applies the change.', Comment = 'is-IS=Keyrir prufukeyrslu einnar opinnar breytingarbeiðni og skilar línunum sem hún myndi breyta. Hún framkvæmir aldrei breytinguna.';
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

    /// <summary>Names the change request this preview runs.</summary>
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
        RequestGet.AddField(Fields, 'status', 'string', PreviewStatusTxt);
        RequestGet.AddField(Fields, 'requestId', 'string', RequestIdFieldTxt);
        RequestGet.AddField(Fields, 'validated', 'boolean', ValidatedFieldTxt);
        RequestGet.AddField(Fields, 'requestStatus', 'string', PreviewRequestStatusTxt);
        RequestGet.AddField(Fields, 'resultText', 'string', PreviewResultTxt);
        RequestGet.AddField(Fields, 'lineCount', 'integer', LineCountTxt);
        RequestGet.AddField(Fields, 'warningCount', 'integer', WarningCountTxt);
        RequestGet.AddField(Fields, 'lines', 'array', LinesFieldTxt);
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Describes refusals for the preview.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, PermissionErrorTxt, PermissionRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::MissingParameter, MissingIdErrorTxt, MissingIdRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownKeyErrorTxt, UnknownKeyRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, InvalidIdErrorTxt, InvalidIdRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, NotFoundErrorTxt, NotFoundRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PreconditionFailed, PreviewPreconditionTxt, PrepareRecoveryTxt));
        exit(true);
    end;

    /// <summary>Describes the request status and audit writes.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.Add('effect', 'write');
        Effect.Add('changes', PreviewChangesTxt);
        Effect.Add('idempotent', false);
        Effect.Add('idempotentNote', PreviewIdempotentTxt);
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
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeAudit.Get', RelatedAuditTxt));
        exit(true);
    end;

    /// <summary>Places the preview before the decision on the confirmation page.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        Steps: JsonArray;
        WorkflowStep: JsonObject;
    begin
        WorkflowStep.Add('messageType', 'CSP.ChangeRequest.Preview');
        WorkflowStep.Add('purpose', PreviewPurposeTxt);
        Steps.Add(WorkflowStep);
        Workflow.Add('steps', Steps);
        exit(true);
    end;

    /// <summary>Provides a representative preview.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        RequestData: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
        Example: JsonObject;
        Lines: JsonArray;
        Line: JsonObject;
    begin
        RequestData.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Request.Add('type', 'CSP.ChangeRequest.Preview');
        Request.Add('data', RequestData);
        Line.Add('lineNo', 1);
        Line.Add('description', ExampleLineTxt);
        Line.Add('before', '');
        Line.Add('after', 'D365 BUS FULL ACCESS');
        Line.Add('warning', false);
        Lines.Add(Line);
        Response.Add('status', 'Success');
        Response.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Response.Add('validated', true);
        Response.Add('requestStatus', 'Validated');
        Response.Add('resultText', ExampleResultTxt);
        Response.Add('lineCount', 1);
        Response.Add('warningCount', 0);
        Response.Add('lines', Lines);
        Example.Add('title', ExampleTitleTxt);
        Example.Add('request', Request);
        Example.Add('response', Response);
        Examples.Add(Example);
        exit(true);
    end;

    /// <summary>Explains when to preview a change request.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    var
        OverviewLbl: Label 'Runs the dry run of one open CSP change request and returns the lines it would change. The request becomes Validated. Apply and Reject stay on the confirmation page in Business Central.', Comment = 'is-IS=Keyrir prufukeyrslu einnar opinnar CSP-breytingarbeiðni og skilar línunum sem hún myndi breyta. Beiðnin fær stöðuna Validated. Apply og Reject eru á staðfestingarsíðunni í Business Central.';
    begin
        Overview := OverviewLbl;
        exit(true);
    end;

    /// <summary>Documents refusals and the status write.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    var
        NotesLbl: Label 'A request that is not Pending or Validated, or that is past its expiry, is refused with PreconditionFailed and nothing is written. When the target changed since the request was prepared, the request becomes Failed, one Failed audit row is added and validated is false. Target data is never written.', Comment = 'is-IS=Beiðni sem er hvorki Pending né Validated, eða er útrunnin, er hafnað með PreconditionFailed og ekkert er skrifað. Ef markgögnin breyttust eftir að beiðnin var undirbúin fær beiðnin stöðuna Failed, ein Failed-færsla bætist í skrána og validated er false. Markgögn eru aldrei skrifuð.';
    begin
        Notes := NotesLbl;
        exit(true);
    end;

    /// <summary>Returns the inbound message direction because this call changes staging data.</summary>
    procedure GetMessageDirection() MessageDirection: Enum "Msg Direction ori"
    begin
        exit(Enum::"Msg Direction ori"::Inbound);
    end;

    /// <summary>Previews one change request through Bifrost Foundation.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    begin
        ExecuteBifrostTask(Argument, UserSecurityId());
    end;

    /// <summary>Previews one change request after the CSP gate has checked the given user. Used by tests with a chosen user.</summary>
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
        Preview(Argument);
    end;

    local procedure Preview(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        Line: JsonObject;
        Lines: JsonArray;
        AllowedKeys: List of [Text];
        RequestId: Guid;
        IdText: Text;
        ResultText: Text;
        Validated: Boolean;
        WarningCount: Integer;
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
            Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, StrSubstNo(NotOpenErr, IdText, RequestGet.StatusName(Request.Status)), 'requestId', IdText, ExpectedOpenTxt, NextStepPrepareTxt);
            exit;
        end;
        if CurrentDateTime() > Request."Expires At" then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, StrSubstNo(ExpiredErr, IdText, Format(Request."Expires At", 0, 9)), 'requestId', IdText, ExpectedOpenTxt, NextStepPrepareTxt);
            exit;
        end;

        Validated := Mgt.Validate(RequestId, TempLines, ResultText);
        Request.Get(RequestId);
        TempLines.Reset();
        if TempLines.FindSet() then
            repeat
                Clear(Line);
                Line.Add('lineNo', TempLines."Line No.");
                Line.Add('description', TempLines.Description);
                Line.Add('before', TempLines.Before);
                Line.Add('after', TempLines.After);
                Line.Add('warning', TempLines.Warning);
                Lines.Add(Line);
                if TempLines.Warning then
                    WarningCount += 1;
            until TempLines.Next() = 0;

        ResponseJson.Add('status', 'Success');
        ResponseJson.Add('requestId', IdText);
        ResponseJson.Add('validated', Validated);
        ResponseJson.Add('requestStatus', RequestGet.StatusName(Request.Status));
        ResponseJson.Add('resultText', ResultText);
        ResponseJson.Add('lineCount', Lines.Count());
        ResponseJson.Add('warningCount', WarningCount);
        ResponseJson.Add('lines', Lines);
        Argument.SetResponseJson(ResponseJson);
    end;
}

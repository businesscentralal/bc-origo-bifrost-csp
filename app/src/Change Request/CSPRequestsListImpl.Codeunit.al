namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Lists prepared CSP change requests, newest first, with their effective lifecycle status. The call writes nothing.
/// </summary>
codeunit 73741174 "CSP Requests List Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Change Request ori" = R;

    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        DescriptionLbl: Label 'Lists prepared CSP change requests, newest first.', MaxLength = 250, Comment = 'is-IS=Listar undirbúnar CSP-breytingarbeiðnir, nýjustu fyrst.';
        FilterTypeErr: Label 'The filter must be a JSON string.', Comment = 'is-IS=Sían verður að vera JSON-strengur.';
        ExpectedTextTxt: Label 'A JSON string.', Comment = 'is-IS=JSON-strengur.';
        NextStepTextTxt: Label 'Send a string value or omit the filter.', Comment = 'is-IS=Sendu streng eða slepptu síunni.';
        BadStatusErr: Label 'Unknown request status %1.', Comment = '%1 = status name||is-IS=Óþekkt staða beiðni %1.';
        BadLimitErr: Label 'limit must be a whole number from 1 to 500.', Comment = 'is-IS=limit verður að vera heiltala frá 1 til 500.';
        ExpectedStatusTxt: Label 'One of Pending, Validated, Applied, Rejected, Expired, Failed or Cancelled.', Comment = 'is-IS=Eitt af Pending, Validated, Applied, Rejected, Expired, Failed eða Cancelled.';
        ExpectedLimitTxt: Label 'A whole number from 1 to 500.', Comment = 'is-IS=Heiltala frá 1 til 500.';
        NextStepStatusTxt: Label 'Send a status name from the list or leave status out.', Comment = 'is-IS=Sendu stöðuheiti af listanum eða slepptu status.';
        NextStepLimitTxt: Label 'Send a limit from 1 to 500 or leave it out for 100.', Comment = 'is-IS=Sendu limit frá 1 til 500 eða slepptu því til að fá 100.';

        SubjectDescriptionTxt: Label 'The subject is not used. Send the optional filters in data.', Comment = 'is-IS=Viðfangsefnið er ekki notað. Sendu valfrjálsar síur í data.';
        StatusTargetTxt: Label 'request status', Comment = 'is-IS=staða beiðni';
        StatusFilterTxt: Label 'Optional lifecycle status filter.', Comment = 'is-IS=Valfrjáls sía fyrir lífsferilsstöðu.';
        StatusParameterTxt: Label 'Only requests with this effective lifecycle status: Pending, Validated, Applied, Rejected, Expired, Failed or Cancelled.', Comment = 'is-IS=Aðeins beiðnir með þessa virku lífsferilsstöðu: Pending, Validated, Applied, Rejected, Expired, Failed eða Cancelled.';
        RequestedByParameterTxt: Label 'Only requests prepared by this user name.', Comment = 'is-IS=Aðeins beiðnir sem þessi notandi undirbjó.';
        LimitParameterTxt: Label 'Most requests to return, 1 to 500. Default 100.', Comment = 'is-IS=Hámarksfjöldi beiðna, 1 til 500. Sjálfgefið 100.';
        ListStatusTxt: Label 'Success when the list was read.', Comment = 'is-IS=Success þegar listinn var lesinn.';
        RequestCountTxt: Label 'Number of requests returned.', Comment = 'is-IS=Fjöldi beiðna sem er skilað.';
        RequestsFieldTxt: Label 'Requests, newest requestedAt first. Each entry has the fields of CSP.ChangeRequest.Get: requestId, requestStatus, type, targetSummary, requestedBy, requestedByDisplayName, requestedAt, expiresAt, confirmedBy, confirmedByDisplayName, confirmedAt, resultText and confirmUrl. The display names contain personal data. A delegated administrator without a readable name is shown as Delegated administrator, in the language of the call. The names are empty when no name can be read. An open request past its expiry is reported as Expired.', Comment = 'is-IS=Beiðnir, nýjasta requestedAt fyrst. Hver færsla hefur reiti CSP.ChangeRequest.Get: requestId, requestStatus, type, targetSummary, requestedBy, requestedByDisplayName, requestedAt, expiresAt, confirmedBy, confirmedByDisplayName, confirmedAt, resultText og confirmUrl. Birtingarnöfnin innihalda persónuupplýsingar. Úthlutaður stjórnandi án læsilegs nafns er sýndur sem Úthlutaður stjórnandi, á tungumáli kallsins. Nöfnin eru tóm þegar ekkert nafn er hægt að lesa. Opin beiðni sem er útrunnin er sýnd sem Expired.';
        PermissionErrorTxt: Label 'The caller is not a Support/CSP user.', Comment = 'is-IS=Notandinn er ekki Support/CSP-notandi.';
        PermissionRecoveryTxt: Label 'Assign BIFROST CSP ori or BIFROST CSPFull ori.', Comment = 'is-IS=Úthlutaðu BIFROST CSP ori eða BIFROST CSPFull ori.';
        UnknownKeyErrorTxt: Label 'The request contains a key this type does not accept.', Comment = 'is-IS=Beiðnin inniheldur lykil sem þessi tegund samþykkir ekki.';
        UnknownKeyRecoveryTxt: Label 'Remove the key.', Comment = 'is-IS=Fjarlægðu lykilinn.';
        FilterErrorTxt: Label 'A filter has the wrong JSON type, status is unknown, or limit is not 1 to 500.', Comment = 'is-IS=Sía hefur ranga JSON-tegund, status er óþekkt eða limit er ekki frá 1 til 500.';
        FilterRecoveryTxt: Label 'Send string filters and a valid status name or limit.', Comment = 'is-IS=Sendu strengsíur og gilt stöðuheiti eða hámark.';
        ListChangesTxt: Label 'Reads CSP change requests. Writes nothing, including no audit row. An open request past its expiry is reported as Expired without updating the stored row.', Comment = 'is-IS=Les CSP-breytingarbeiðnir. Skrifar ekkert, heldur ekki skráningarfærslu. Opin beiðni sem er útrunnin er sýnd sem Expired án þess að geymda röðin sé uppfærð.';
        ListIdempotentTxt: Label 'Repeating the call returns the same list while no request changes.', Comment = 'is-IS=Endurtekið kall skilar sama lista meðan engin beiðni breytist.';
        ListPurposeTxt: Label 'Find prepared change requests and their status.', Comment = 'is-IS=Finndu undirbúnar breytingarbeiðnir og stöðu þeirra.';
        RelatedGetTxt: Label 'Read the status of one prepared change request.', Comment = 'is-IS=Lestu stöðu einnar undirbúinnar breytingarbeiðni.';
        RelatedPreviewTxt: Label 'Preview a prepared change without applying it.', Comment = 'is-IS=Forskoðaðu undirbúna breytingu án þess að framkvæma hana.';
        RelatedCancelTxt: Label 'Cancel a change request you prepared.', Comment = 'is-IS=Afturkallaðu breytingarbeiðni sem þú undirbjóst.';
        RelatedAuditTxt: Label 'Read the audit rows of a change request.', Comment = 'is-IS=Lestu skráningarfærslur breytingarbeiðni.';

        ExampleTitleTxt: Label 'List pending change requests', Comment = 'is-IS=Listaðu breytingarbeiðnir í bið';
        ExampleTargetTxt: Label 'Permission set D365 BUS FULL ACCESS for user ADELE', Comment = 'is-IS=Heimildasamstæða D365 BUS FULL ACCESS fyrir notandann ADELE';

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

    /// <summary>Returns the change request table this list reads.</summary>
    procedure GetFilterTableNo() FilterTableId: Integer
    begin
        exit(Database::"CSP Change Request ori");
    end;

    /// <summary>Describes the change-request list.</summary>
    procedure GetDescription() Description: Text[250]
    begin
        exit(DescriptionLbl);
    end;

    /// <summary>Returns search terms for the change-request list.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'change requests, list, staging, pending, validated, cancelled, expired', Comment = 'is-IS=breytingarbeiðnir, listi, sviðsetning, í bið, staðfest, afturkölluð, útrunnin';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains the list when a caller selects it.</summary>
    procedure GetSelectionDescription(): Text
    var
        SelectionLbl: Label 'Lists prepared change requests with their status. It does not validate, apply, cancel or change any request.', Comment = 'is-IS=Listar undirbúnar breytingarbeiðnir með stöðu þeirra. Hún sannreynir ekki, framkvæmir ekki, afturkallar ekki og breytir engri beiðni.';
    begin
        exit(SelectionLbl);
    end;

    /// <summary>Describes the request envelope.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
    begin
        Subject.Add('use', 'notUsed');
        Subject.Add('description', SubjectDescriptionTxt);
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', false);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'text/json');
        exit(true);
    end;

    /// <summary>Names the change requests this list returns.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.Add(ContractMgt.TargetEntry('data.status', StatusTargetTxt, StatusFilterTxt));
        exit(true);
    end;

    /// <summary>Describes the optional filters.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    begin
        Parameters.Add(ContractMgt.Parameter('status', 'string', false, StatusParameterTxt));
        Parameters.Add(ContractMgt.Parameter('requestedBy', 'string', false, RequestedByParameterTxt));
        Parameters.Add(ContractMgt.Parameter('limit', 'integer', false, LimitParameterTxt));
        exit(true);
    end;

    /// <summary>Describes the successful response.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        RequestGet.AddField(Fields, 'status', 'string', ListStatusTxt);
        RequestGet.AddField(Fields, 'count', 'integer', RequestCountTxt);
        RequestGet.AddField(Fields, 'requests', 'array', RequestsFieldTxt);
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Describes refusals for the list.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, PermissionErrorTxt, PermissionRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownKeyErrorTxt, UnknownKeyRecoveryTxt));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, FilterErrorTxt, FilterRecoveryTxt));
        exit(true);
    end;

    /// <summary>Describes that the call only reads.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.Add('effect', 'read');
        Effect.Add('changes', ListChangesTxt);
        Effect.Add('idempotent', true);
        Effect.Add('idempotentNote', ListIdempotentTxt);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        exit(true);
    end;

    /// <summary>Declares no additional metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Names the types that act on a listed request.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeRequest.Get', RelatedGetTxt));
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeRequest.Preview', RelatedPreviewTxt));
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeRequest.Cancel', RelatedCancelTxt));
        Related.Add(ContractMgt.RelatedEntry('CSP.ChangeAudit.Get', RelatedAuditTxt));
        exit(true);
    end;

    /// <summary>Places the list first in the staging review.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        Steps: JsonArray;
        WorkflowStep: JsonObject;
    begin
        WorkflowStep.Add('messageType', 'CSP.ChangeRequests.List');
        WorkflowStep.Add('purpose', ListPurposeTxt);
        Steps.Add(WorkflowStep);
        Workflow.Add('steps', Steps);
        exit(true);
    end;

    /// <summary>Provides a representative list call.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        RequestData: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
        Example: JsonObject;
        Requests: JsonArray;
        Entry: JsonObject;
    begin
        RequestData.Add('status', 'Pending');
        RequestData.Add('limit', 10);
        Request.Add('type', 'CSP.ChangeRequests.List');
        Request.Add('data', RequestData);
        Entry.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Entry.Add('requestStatus', 'Pending');
        Entry.Add('type', 'AccessControl');
        Entry.Add('targetSummary', ExampleTargetTxt);
        Entry.Add('requestedBy', 'SUPPORT');
        Entry.Add('requestedByDisplayName', 'Alex Example');
        Entry.Add('requestedAt', '2026-12-02T10:00:00Z');
        Entry.Add('expiresAt', '2026-12-02T11:00:00Z');
        Entry.Add('confirmedBy', '');
        Entry.Add('confirmedByDisplayName', '');
        Entry.Add('confirmedAt', '');
        Entry.Add('resultText', '');
        Entry.Add('confirmUrl', 'https://businesscentral.dynamics.com/');
        Requests.Add(Entry);
        Response.Add('status', 'Success');
        Response.Add('count', 1);
        Response.Add('requests', Requests);
        Example.Add('title', ExampleTitleTxt);
        Example.Add('request', Request);
        Example.Add('response', Response);
        Examples.Add(Example);
        exit(true);
    end;

    /// <summary>Explains when to list change requests.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    var
        OverviewLbl: Label 'Lists prepared CSP change requests, newest first, filtered by status or requester. The call writes nothing. Apply and Reject stay on the confirmation page in Business Central.', Comment = 'is-IS=Listar undirbúnar CSP-breytingarbeiðnir, nýjustu fyrst, síaðar eftir stöðu eða þeim sem bað um. Kallið skrifar ekkert. Apply og Reject eru á staðfestingarsíðunni í Business Central.';
    begin
        Overview := OverviewLbl;
        exit(true);
    end;

    /// <summary>Documents the filters and that expiry is reported without a write.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    var
        NotesLbl: Label 'The status filter matches the reported status, so status Expired also returns open requests past their expiry. The stored row stays as it is. The default limit is 100 and the largest is 500.', Comment = 'is-IS=Stöðusían ber saman við stöðuna sem er skilað, svo status Expired skilar líka opnum beiðnum þar sem gildistíminn er liðinn. Geymda röðin helst óbreytt. Sjálfgefið hámark er 100 og mest 500.';
    begin
        Notes := NotesLbl;
        exit(true);
    end;

    /// <summary>Returns the outbound message direction.</summary>
    procedure GetMessageDirection() MessageDirection: Enum "Msg Direction ori"
    begin
        exit(Enum::"Msg Direction ori"::Outbound);
    end;

    /// <summary>Lists change requests through Bifrost Foundation.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    begin
        ExecuteBifrostTask(Argument, UserSecurityId());
    end;

    /// <summary>Lists change requests after the CSP gate has checked the given user. Used by tests with a chosen user.</summary>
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
        ListRequests(Argument);
    end;

    local procedure ListRequests(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        CspGate: Codeunit "CSP Gate ori";
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        Entry: JsonObject;
        Requests: JsonArray;
        DeclaredParameters: JsonArray;
        StatusFilter: Text;
        RequestedBy: Text;
        EffectiveName: Text;
        Limit: Integer;
        Count: Integer;
    begin
        RequestJson := Argument.GetRequestJson();
        GetParameters(DeclaredParameters);
        if CspGate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        if not ReadStatusFilter(Argument, RequestJson, StatusFilter) then
            exit;
        if not ReadLimit(Argument, RequestJson, Limit) then
            exit;
        if not ReadTextFilter(Argument, RequestJson, 'requestedBy', RequestedBy) then
            exit;

        Request.SetLoadFields(Id, Type, "Target Summary", "Requested By", "Requested At", "Expires At", Status, "Confirmed By", "Confirmed At", "Result Text", "Result Kind");
        Request.SetCurrentKey("Requested At");
        Request.Ascending(false);
        if RequestedBy <> '' then
            Request.SetFilter("Requested By", '%1', '@' + RequestedBy);
        if Request.FindSet() then
            repeat
                EffectiveName := RequestGet.StatusName(EffectiveStatus(Request, Mgt));
                if (StatusFilter = '') or (EffectiveName = StatusFilter) then begin
                    Clear(Entry);
                    RequestGet.AddRequestFields(Entry, Request, EffectiveName);
                    Requests.Add(Entry);
                    Count += 1;
                end;
            until (Request.Next() = 0) or (Count >= Limit);

        ResponseJson.Add('status', 'Success');
        ResponseJson.Add('count', Count);
        ResponseJson.Add('requests', Requests);
        Argument.SetResponseJson(ResponseJson);
    end;

    local procedure EffectiveStatus(Request: Record "CSP Change Request ori"; var Mgt: Codeunit "CSP Change Request Mgt ori"): Enum "CSP Request Status ori"
    begin
        if Mgt.IsOpen(Request) and (CurrentDateTime() > Request."Expires At") then
            exit(Request.Status::Expired);
        exit(Request.Status);
    end;

    local procedure ReadStatusFilter(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; var StatusFilter: Text): Boolean
    var
        Status: Enum "CSP Request Status ori";
        StatusName: Text;
        Value: Text;
    begin
        if not ReadTextFilter(Argument, RequestJson, 'status', Value) then
            exit(false);
        if Value = '' then
            exit(true);
        foreach StatusName in Status.Names() do
            if LowerCase(StatusName) = LowerCase(Value) then begin
                StatusFilter := StatusName;
                exit(true);
            end;
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, StrSubstNo(BadStatusErr, CopyStr(Value, 1, 50)), 'status', CopyStr(Value, 1, 50), ExpectedStatusTxt, NextStepStatusTxt);
        exit(false);
    end;

    local procedure ReadLimit(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; var Limit: Integer): Boolean
    var
        Token: JsonToken;
        Value: Text;
    begin
        Limit := 100;
        if not RequestJson.Get('limit', Token) then
            exit(true);
        if Token.IsValue() then
            if not Token.AsValue().IsNull() then begin
                Value := Token.AsValue().AsText();
                if Evaluate(Limit, Value, 9) then
                    if (Limit >= 1) and (Limit <= 500) then
                        exit(true);
            end;
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, BadLimitErr, 'limit', CopyStr(Value, 1, 50), ExpectedLimitTxt, NextStepLimitTxt);
        exit(false);
    end;

    local procedure ReadTextFilter(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; KeyName: Text; var Value: Text): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not RequestJson.Get(KeyName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if Token.IsValue() then
            if not Token.AsValue().IsNull() then
                if CopyStr(Serialized, 1, 1) = '"' then begin
                    Value := DelChr(Token.AsValue().AsText(), '<>', ' ');
                    exit(true);
                end;
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, FilterTypeErr, KeyName, CopyStr(Serialized, 1, 50), ExpectedTextTxt, NextStepTextTxt);
        exit(false);
    end;
}

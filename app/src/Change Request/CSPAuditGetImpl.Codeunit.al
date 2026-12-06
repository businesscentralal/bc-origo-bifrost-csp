namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Reads the audit rows of one CSP change request in Entry No. order. The call writes nothing.
/// </summary>
codeunit 73741177 "CSP Audit Get Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Change Request ori" = R,
                  tabledata "CSP Change Audit ori" = R;

    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
        DescriptionLbl: Label 'Returns the audit rows of one CSP change request.', MaxLength = 250, Comment = 'is-IS=Skilar færslum úr skrá einnar CSP-breytingarbeiðni.';
        ExpectedKeysTxt: Label 'The key requestId.', Comment = 'is-IS=Lykillinn requestId.';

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

    /// <summary>Returns the audit table this read returns.</summary>
    procedure GetFilterTableNo() FilterTableId: Integer
    begin
        exit(Database::"CSP Change Audit ori");
    end;

    /// <summary>Describes the audit read.</summary>
    procedure GetDescription() Description: Text[250]
    begin
        exit(DescriptionLbl);
    end;

    /// <summary>Returns search terms for the audit read.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'change request, audit, history, log, staging', Comment = 'is-IS=breytingarbeiðni, skrá, saga, færslur, sviðsetning';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains the audit read when a caller selects it.</summary>
    procedure GetSelectionDescription(): Text
    var
        SelectionLbl: Label 'Reads the audit rows of one change request. It does not change the request or its audit.', Comment = 'is-IS=Les færslur úr skrá einnar breytingarbeiðni. Hún breytir hvorki beiðninni né skránni.';
    begin
        exit(SelectionLbl);
    end;

    /// <summary>Describes the request envelope.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
    begin
        Subject.Add('use', 'notUsed');
        Subject.Add('description', 'The subject is not used. Send the request id in data.requestId.');
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', true);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'text/json');
        exit(true);
    end;

    /// <summary>Names the change request whose audit this call reads.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.Add(ContractMgt.TargetEntry('data.requestId', 'request id', 'Id of the prepared change request, the GUID returned when it was prepared.'));
        exit(true);
    end;

    /// <summary>Describes the request id parameter.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    begin
        Parameters.Add(ContractMgt.Parameter('requestId', 'string', true, 'Id of the prepared change request. A GUID, with or without braces.'));
        exit(true);
    end;

    /// <summary>Describes the successful response.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        RequestGet.AddField(Fields, 'status', 'string', 'Success when the audit was read.');
        RequestGet.AddField(Fields, 'requestId', 'string', 'Id of the change request, lowercase, without braces.');
        RequestGet.AddField(Fields, 'count', 'integer', 'Number of audit rows returned.');
        RequestGet.AddField(Fields, 'entries', 'array', 'Audit rows in Entry No. order: entryNo, auditEvent (Created, Validated, Cancelled, Applied, Rejected, Expired, Failed, Refused or Changed), userId, loggedAt, detail, gateRoute, beforeValue, afterValue, reversible and expectedCount.');
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Describes refusals for the audit read.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user.', 'Assign BIFROST CSP ori or BIFROST CSPFull ori.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::MissingParameter, 'requestId is missing or empty.', 'Send requestId.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, 'The request contains a key this type does not accept.', 'Remove the key.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, 'requestId is not a GUID.', 'Send the id that was returned when the change was prepared.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, 'No change request has that id.', 'Check the id.'));
        exit(true);
    end;

    /// <summary>Describes that the call only reads.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.Add('effect', 'read');
        Effect.Add('changes', 'Reads the audit rows of one CSP change request. Writes nothing.');
        Effect.Add('idempotent', true);
        Effect.Add('idempotentNote', 'Repeating the call returns the same rows while nothing happens to the request.');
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
        Related.Add('CSP.ChangeRequests.List');
        Related.Add('CSP.ChangeRequest.Get');
        Related.Add('CSP.ChangeRequest.Preview');
        Related.Add('CSP.ChangeRequest.Cancel');
        exit(true);
    end;

    /// <summary>Places the audit read after a request was prepared, previewed or decided.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        Steps: JsonArray;
        WorkflowStep: JsonObject;
    begin
        WorkflowStep.Add('messageType', 'CSP.ChangeAudit.Get');
        WorkflowStep.Add('purpose', 'See who prepared, previewed, cancelled or decided a change request and when.');
        Steps.Add(WorkflowStep);
        Workflow.Add('steps', Steps);
        exit(true);
    end;

    /// <summary>Provides a representative audit read.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        RequestData: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
        Example: JsonObject;
        Entries: JsonArray;
        Entry: JsonObject;
    begin
        RequestData.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Request.Add('type', 'CSP.ChangeAudit.Get');
        Request.Add('data', RequestData);
        Entry.Add('entryNo', 1);
        Entry.Add('auditEvent', 'Created');
        Entry.Add('userId', 'SUPPORT');
        Entry.Add('loggedAt', '2026-12-02T10:00:00Z');
        Entry.Add('detail', 'Permission set D365 BUS FULL ACCESS for user ADELE');
        Entry.Add('gateRoute', 'CSP');
        Entry.Add('beforeValue', '');
        Entry.Add('afterValue', '');
        Entry.Add('reversible', false);
        Entry.Add('expectedCount', 0);
        Entries.Add(Entry);
        Response.Add('status', 'Success');
        Response.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Response.Add('count', 1);
        Response.Add('entries', Entries);
        Example.Add('title', 'Read the audit of a change request');
        Example.Add('request', Request);
        Example.Add('response', Response);
        Examples.Add(Example);
        exit(true);
    end;

    /// <summary>Explains when to read the audit of a change request.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    var
        OverviewLbl: Label 'Returns the audit rows of one CSP change request in the order they were written. The call writes nothing.', Comment = 'is-IS=Skilar færslum úr skrá einnar CSP-breytingarbeiðni í þeirri röð sem þær voru skrifaðar. Kallið skrifar ekkert.';
    begin
        Overview := OverviewLbl;
        exit(true);
    end;

    /// <summary>Documents the audit events.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    var
        NotesLbl: Label 'auditEvent names are the contract names: Created, Validated, Cancelled, Applied, Rejected, Expired, Failed, Refused and Changed. Changed rows carry the value before and after a maintenance change. Audit rows cannot be changed or deleted through Bifröst.', Comment = 'is-IS=Heiti í auditEvent eru heitin í samningnum: Created, Validated, Cancelled, Applied, Rejected, Expired, Failed, Refused og Changed. Changed-færslur geyma gildið fyrir og eftir viðhaldsbreytingu. Ekki er hægt að breyta eða eyða færslum í skránni í gegnum Bifröst.';
    begin
        Notes := NotesLbl;
        exit(true);
    end;

    /// <summary>Returns the outbound message direction.</summary>
    procedure GetMessageDirection() MessageDirection: Enum "Msg Direction ori"
    begin
        exit(Enum::"Msg Direction ori"::Outbound);
    end;

    /// <summary>Reads the audit of one change request through Bifrost Foundation.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    begin
        ExecuteBifrostTask(Argument, UserSecurityId());
    end;

    /// <summary>Reads the audit of one change request after the CSP gate has checked the given user. Used by tests with a chosen user.</summary>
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
        ReadAudit(Argument);
    end;

    local procedure ReadAudit(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        Entry: JsonObject;
        Entries: JsonArray;
        AllowedKeys: List of [Text];
        RequestId: Guid;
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

        Audit.SetCurrentKey("Entry No.");
        Audit.SetRange("Request Id", RequestId);
        if Audit.FindSet() then
            repeat
                Clear(Entry);
                Entry.Add('entryNo', Audit."Entry No.");
                Entry.Add('auditEvent', Audit."Audit Event".Names.Get(Audit."Audit Event".Ordinals.IndexOf(Audit."Audit Event".AsInteger())));
                Entry.Add('userId', Audit."User Id");
                Entry.Add('loggedAt', Format(Audit."Logged At", 0, 9));
                Entry.Add('detail', Audit.Detail);
                Entry.Add('gateRoute', Audit."Gate Route");
                Entry.Add('beforeValue', Audit."Before Value");
                Entry.Add('afterValue', Audit."After Value");
                Entry.Add('reversible', Audit.Reversible);
                Entry.Add('expectedCount', Audit."Expected Count");
                Entries.Add(Entry);
            until Audit.Next() = 0;

        ResponseJson.Add('status', 'Success');
        ResponseJson.Add('requestId', LowerCase(Format(RequestId, 0, 4)));
        ResponseJson.Add('count', Entries.Count());
        ResponseJson.Add('entries', Entries);
        Argument.SetResponseJson(ResponseJson);
    end;
}

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Azure.Identity;
using System.Security.AccessControl;

/// <summary>
/// Reads the lifecycle status of one prepared CSP change request. The call writes nothing.
/// </summary>
codeunit 73741118 "CSP Request Get Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Change Request ori" = R;

    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        DescriptionLbl: Label 'Returns the status of one prepared CSP change request.', MaxLength = 250, Comment = 'is-IS=Skilar stöðu einnar undirbúinnar CSP-breytingarbeiðni.';
        MissingKeyErr: Label 'Provide %1.', Comment = '%1 = request key||is-IS=Tilgreindu %1.';
        UnknownKeyErr: Label 'Unknown request key %1.', Comment = '%1 = request key||is-IS=Óþekktur beiðnilykill %1.';
        NotGuidErr: Label '%1 must be a GUID.', Comment = '%1 = request key||is-IS=%1 verður að vera GUID.';
        NotFoundErr: Label 'Change request %1 was not found.', Comment = '%1 = request id||is-IS=Breytingarbeiðni %1 fannst ekki.';
        ExpectedNonEmptyTxt: Label 'A non-empty GUID.', Comment = 'is-IS=GUID sem er ekki tómt.';
        ExpectedGuidTxt: Label 'A GUID, with or without braces.', Comment = 'is-IS=GUID, með eða án slaufusviga.';
        ExpectedKnownKeyTxt: Label 'The key requestId.', Comment = 'is-IS=Lykillinn requestId.';
        ExpectedRequestTxt: Label 'The id of a CSP change request that exists.', Comment = 'is-IS=Auðkenni CSP-breytingarbeiðni sem er til.';
        NextStepProvideTxt: Label 'Send requestId in data and call again.', Comment = 'is-IS=Sendu requestId í data og kallaðu aftur.';
        NextStepIdTxt: Label 'Send the id that was returned when the change was prepared.', Comment = 'is-IS=Sendu auðkennið sem kom þegar breytingin var undirbúin.';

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

    /// <summary>Returns the change request table this read is about.</summary>
    procedure GetFilterTableNo() FilterTableId: Integer
    begin
        exit(Database::"CSP Change Request ori");
    end;

    /// <summary>Describes the change-request status read.</summary>
    procedure GetDescription() Description: Text[250]
    begin
        exit(DescriptionLbl);
    end;

    /// <summary>Returns search terms for the change-request status read.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'change request, status, pending, validated, applied, rejected, expired, failed, cancelled', Comment = 'is-IS=breytingarbeiðni, staða, í bið, sannreynd, framkvæmd, hafnað, útrunnin, mistókst, afturkölluð';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains the read when a caller selects it.</summary>
    procedure GetSelectionDescription(): Text
    var
        SelectionLbl: Label 'Reads the status of one prepared change request. It does not apply, reject or change the request.', Comment = 'is-IS=Les stöðu einnar undirbúinnar breytingarbeiðni. Hún framkvæmir ekki, hafnar ekki og breytir ekki beiðninni.';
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

    /// <summary>Names the change request this read returns.</summary>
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
        AddField(Fields, 'status', 'string', 'Success when the request was read.');
        AddField(Fields, 'requestId', 'string', 'Id of the change request, lowercase, without braces.');
        AddField(Fields, 'requestStatus', 'string', 'Lifecycle status: Pending, Validated, Applied, Rejected, Expired, Failed or Cancelled. Only a pending request past its expiry is reported as Expired; a validated request stays Validated. This is not the call status.');
        AddField(Fields, 'type', 'string', 'Change type name, for example AccessControl.');
        AddField(Fields, 'targetSummary', 'string', 'What the change is applied to.');
        AddField(Fields, 'requestedBy', 'string', 'User who prepared the change.');
        AddField(Fields, 'requestedByDisplayName', 'string', 'Full name of the user in requestedBy. A delegated administrator without a readable name is shown as Delegated administrator, in the language of the call. Empty when no name can be read. Contains personal data.');
        AddField(Fields, 'requestedAt', 'string', 'When the change was prepared, XML date-time.');
        AddField(Fields, 'expiresAt', 'string', 'When the request can no longer be confirmed, XML date-time.');
        AddField(Fields, 'confirmedBy', 'string', 'User whose action closed the request: applied, rejected or cancelled it, or made the attempt that ended as Expired or Failed. Read it together with requestStatus. Empty while the request remains open, including when a pending request past its expiry is reported as Expired without closing it.');
        AddField(Fields, 'confirmedByDisplayName', 'string', 'Full name of the user in confirmedBy. A delegated administrator without a readable name is shown as Delegated administrator, in the language of the call. Empty when no name can be read. Contains personal data.');
        AddField(Fields, 'confirmedAt', 'string', 'Time of the action that closed the request, XML date-time. Empty while the request remains open, including when a pending request past its expiry is reported as Expired without closing it.');
        AddField(Fields, 'resultText', 'string', 'Outcome or the reason a confirmation was refused. Empty while it is still pending. The texts of this app are in the language of the call, whoever decided the request; an error from Business Central or a provider is returned as it was received.');
        AddField(Fields, 'confirmUrl', 'string', 'Link that opens the confirmation page for this request. Opening it does not apply the change.');
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Describes refusals for the status read.</summary>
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
        Effect.Add('changes', 'Reads one CSP change request and returns its lifecycle status. Writes nothing, including no audit row. A pending request past its expiry is reported as Expired without updating the stored row. Apply and Reject stay on the confirmation page.');
        Effect.Add('idempotent', true);
        Effect.Add('idempotentNote', 'Repeating the call returns the same status and does not change the request.');
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        exit(true);
    end;

    /// <summary>Declares no additional metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Declares no related message types yet. Later CSP types prepare the request this one reads.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Places the status read after a change has been prepared.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        Steps: JsonArray;
        WorkflowStep: JsonObject;
    begin
        WorkflowStep.Add('messageType', 'CSP.ChangeRequest.Get');
        WorkflowStep.Add('purpose', 'Read whether a prepared change request is pending, validated, applied, rejected, expired, failed or cancelled.');
        Steps.Add(WorkflowStep);
        Workflow.Add('steps', Steps);
        exit(true);
    end;

    /// <summary>Provides a representative status read.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        RequestData: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
        Example: JsonObject;
    begin
        RequestData.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Request.Add('type', 'CSP.ChangeRequest.Get');
        Request.Add('data', RequestData);
        Response.Add('status', 'Success');
        Response.Add('requestId', '00000000-0000-0000-0000-000000000001');
        Response.Add('requestStatus', 'Pending');
        Response.Add('type', 'AccessControl');
        Response.Add('targetSummary', 'Permission set D365 BUS FULL ACCESS for user ADELE');
        Response.Add('requestedBy', 'SUPPORT');
        Response.Add('requestedByDisplayName', 'Alex Example');
        Response.Add('requestedAt', '2026-12-02T10:00:00Z');
        Response.Add('expiresAt', '2026-12-02T11:00:00Z');
        Response.Add('confirmedBy', '');
        Response.Add('confirmedByDisplayName', '');
        Response.Add('confirmedAt', '');
        Response.Add('resultText', '');
        Response.Add('confirmUrl', 'https://businesscentral.dynamics.com/');
        Example.Add('title', 'Read a pending change request');
        Example.Add('request', Request);
        Example.Add('response', Response);
        Examples.Add(Example);
        exit(true);
    end;

    /// <summary>Explains when to read a change request.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    var
        OverviewLbl: Label 'Returns the lifecycle status of one prepared CSP change request. The call writes nothing. Apply and Reject stay on the confirmation page in Business Central.', Comment = 'is-IS=Skilar stöðu einnar undirbúinnar CSP-breytingarbeiðni. Kallið skrifar ekkert. Apply og Reject eru á staðfestingarsíðunni í Business Central.';
    begin
        Overview := OverviewLbl;
        exit(true);
    end;

    /// <summary>Documents the status values and that expiry is reported without a write.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    var
        NotesLbl: Label 'Status values are Pending, Validated, Applied, Rejected, Expired, Failed and Cancelled, returned in requestStatus. The call status is Success or Error. Only a pending request past its expiry is reported as Expired, and the stored row stays pending until someone opens the confirmation page and Apply records the expiry. A validated request stays Validated. Nothing in this call changes the request, its audit, Access Control or any other business data.', Locked = true;
    begin
        Notes := NotesLbl;
        exit(true);
    end;

    /// <summary>Returns the outbound message direction.</summary>
    procedure GetMessageDirection() MessageDirection: Enum "Msg Direction ori"
    begin
        exit(Enum::"Msg Direction ori"::Outbound);
    end;

    /// <summary>Reads one change request through Bifrost Foundation.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    begin
        ExecuteBifrostTask(Argument, UserSecurityId());
    end;

    /// <summary>Reads one change request after the CSP gate has checked the given user. Used by tests with a chosen user.</summary>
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
        ReadStatus(Argument);
    end;

    local procedure ReadStatus(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        RequestJson: JsonObject;
        RequestId: Guid;
    begin
        RequestJson := Argument.GetRequestJson();
        if not RejectUnknownKeys(Argument, RequestJson) then
            exit;
        if not ReadRequestId(RequestJson, Argument, RequestId) then
            exit;

        Request.SetLoadFields(Id, Type, "Target Summary", "Requested By", "Requested At", "Expires At", Status, "Confirmed By", "Confirmed At", "Result Text", "Result Kind");
        if not Request.Get(RequestId) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(NotFoundErr, LowerCase(Format(RequestId, 0, 4))), 'requestId', LowerCase(Format(RequestId, 0, 4)), ExpectedRequestTxt, NextStepIdTxt);
            exit;
        end;

        WriteSuccess(Argument, Request);
    end;

    local procedure WriteSuccess(var Argument: Record "Message Argument ori"; Request: Record "CSP Change Request ori")
    var
        ResponseJson: JsonObject;
    begin
        ResponseJson.Add('status', 'Success');
        AddRequestFields(ResponseJson, Request, StatusName(EffectiveStatus(Request)));
        Argument.SetResponseJson(ResponseJson);
    end;

    /// <summary>Refuses the call with RecordNotFound for a request id that does not exist.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    /// <param name="RequestId">The id that was not found.</param>
    internal procedure RespondNotFound(var Argument: Record "Message Argument ori"; RequestId: Guid)
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(NotFoundErr, LowerCase(Format(RequestId, 0, 4))), 'requestId', LowerCase(Format(RequestId, 0, 4)), ExpectedRequestTxt, NextStepIdTxt);
    end;

    /// <summary>Adds the request fields that CSP.ChangeRequest.Get returns, with the given lifecycle status name.</summary>
    /// <param name="ResponseJson">The object the fields are added to.</param>
    /// <param name="Request">The request.</param>
    /// <param name="RequestStatusName">The lifecycle status name to report.</param>
    internal procedure AddRequestFields(var ResponseJson: JsonObject; Request: Record "CSP Change Request ori"; RequestStatusName: Text)
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
    begin
        ResponseJson.Add('requestId', LowerCase(Format(Request.Id, 0, 4)));
        ResponseJson.Add('requestStatus', RequestStatusName);
        ResponseJson.Add('type', TypeName(Request.Type));
        ResponseJson.Add('targetSummary', Request."Target Summary");
        ResponseJson.Add('requestedBy', Request."Requested By");
        ResponseJson.Add('requestedByDisplayName', UserDisplayName(Request."Requested By"));
        ResponseJson.Add('requestedAt', Format(Request."Requested At", 0, 9));
        ResponseJson.Add('expiresAt', Format(Request."Expires At", 0, 9));
        ResponseJson.Add('confirmedBy', Request."Confirmed By");
        ResponseJson.Add('confirmedByDisplayName', UserDisplayName(Request."Confirmed By"));
        ResponseJson.Add('confirmedAt', Format(Request."Confirmed At", 0, 9));
        ResponseJson.Add('resultText', Request.GetResultText());
        ResponseJson.Add('confirmUrl', Mgt.GetConfirmUrl(Request));
    end;

    /// <summary>
    /// Returns the full name of the user with the stored user name, for display beside it. A delegated administrator
    /// without a readable name is returned as Delegated administrator in the session language. Returns empty when any
    /// other user has no readable name, and when there is no such user or no read access to users. The codeunit holds
    /// no User permission on purpose.
    /// </summary>
    /// <param name="UserName">The stored user name.</param>
    /// <returns>The text to show beside the user name. It is never stored.</returns>
    internal procedure UserDisplayName(UserName: Text): Text
    var
        User: Record User;
        AzureADUserManagement: Codeunit "Azure AD User Management";
        DelegatedAdministratorTxt: Label 'Delegated administrator', Comment = 'is-IS=Úthlutaður stjórnandi';
        FullName: Text;
        IsGenerated: Boolean;
    begin
        if (UserName = '') or (StrLen(UserName) > MaxStrLen(User."User Name")) then
            exit('');
        if not User.ReadPermission() then
            exit('');
        User.SetRange("User Name", CopyStr(UserName, 1, MaxStrLen(User."User Name")));
        if not User.FindFirst() then
            exit('');
        FullName := User."Full Name".Trim();
        IsGenerated := IsGeneratedName(FullName);
        if not IsGenerated and (LowerCase(FullName) <> LowerCase(DelChr(User."User Name", '<>'))) then
            exit(User."Full Name");
        // The plan decides who is a delegated administrator, never the shape of the name.
        if AzureADUserManagement.IsUserDelegated(User."User Security ID") then
            exit(DelegatedAdministratorTxt);
        if IsGenerated then
            exit('');
        exit(User."Full Name");
    end;

    /// <summary>
    /// Returns true when a trimmed full name does not tell who the user is: it is empty, a GUID with or without braces
    /// and hyphens, or User_ and a hexadecimal id, also when an @domain follows.
    /// </summary>
    local procedure IsGeneratedName(FullName: Text): Boolean
    var
        Id: Text;
        GeneratedPrefixTok: Label 'user_', Locked = true;
    begin
        if FullName = '' then
            exit(true);
        FullName := LowerCase(FullName);
        Id := DelChr(FullName, '=', '{}-');
        if (StrLen(Id) = 32) and IsHexadecimal(Id) then
            exit(true);
        if not FullName.StartsWith(GeneratedPrefixTok) then
            exit(false);
        exit(IsHexadecimal(FullName.Substring(StrLen(GeneratedPrefixTok) + 1).Split('@').Get(1)));
    end;

    local procedure IsHexadecimal(LowerCaseValue: Text): Boolean
    begin
        exit((LowerCaseValue <> '') and (DelChr(LowerCaseValue, '=', '0123456789abcdef') = ''));
    end;

    local procedure EffectiveStatus(Request: Record "CSP Change Request ori"): Enum "CSP Request Status ori"
    begin
        if (Request.Status = Request.Status::Pending) and (CurrentDateTime() > Request."Expires At") then
            exit(Request.Status::Expired);
        exit(Request.Status);
    end;

    /// <summary>Returns the contract name of a request status.</summary>
    /// <param name="Status">The status.</param>
    /// <returns>The enum value name, for example Pending.</returns>
    internal procedure StatusName(Status: Enum "CSP Request Status ori"): Text
    begin
        exit(Status.Names.Get(Status.Ordinals.IndexOf(Status.AsInteger())));
    end;

    /// <summary>Returns the contract name of a change type.</summary>
    /// <param name="ChangeType">The change type.</param>
    /// <returns>The enum value name, for example AccessControl.</returns>
    internal procedure TypeName(ChangeType: Enum "CSP Change Type ori"): Text
    begin
        exit(ChangeType.Names.Get(ChangeType.Ordinals.IndexOf(ChangeType.AsInteger())));
    end;

    local procedure RejectUnknownKeys(var Argument: Record "Message Argument ori"; RequestJson: JsonObject): Boolean
    var
        AllowedKeys: List of [Text];
    begin
        AllowedKeys.Add('requestId');
        exit(RejectUnknownKeys(Argument, RequestJson, AllowedKeys, ExpectedKnownKeyTxt));
    end;

    /// <summary>Refuses the call with UnknownParameter when the request carries a key outside the allowed list.</summary>
    /// <param name="Argument">The message argument and response record.</param>
    /// <param name="RequestJson">The request data.</param>
    /// <param name="AllowedKeys">The keys the type accepts.</param>
    /// <param name="ExpectedText">Text that names the accepted keys.</param>
    /// <returns>True when every key is allowed.</returns>
    internal procedure RejectUnknownKeys(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; AllowedKeys: List of [Text]; ExpectedText: Text): Boolean
    var
        Keys: List of [Text];
        KeyName: Text;
    begin
        Keys := RequestJson.Keys();
        foreach KeyName in Keys do
            if not AllowedKeys.Contains(KeyName) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::UnknownParameter, StrSubstNo(UnknownKeyErr, KeyName), KeyName, '', ExpectedText, NextStepProvideTxt);
                exit(false);
            end;
        exit(true);
    end;

    /// <summary>Reads data.requestId as a GUID, with or without braces, and refuses a missing or malformed id.</summary>
    /// <param name="RequestJson">The request data.</param>
    /// <param name="Argument">The message argument and response record.</param>
    /// <param name="RequestId">Returns the request id.</param>
    /// <returns>True when a valid id was read.</returns>
    internal procedure ReadRequestId(RequestJson: JsonObject; var Argument: Record "Message Argument ori"; var RequestId: Guid): Boolean
    var
        Token: JsonToken;
        Value: Text;
    begin
        if (not RequestJson.Get('requestId', Token)) or (not Token.IsValue()) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, StrSubstNo(MissingKeyErr, 'requestId'), 'requestId', '', ExpectedNonEmptyTxt, NextStepProvideTxt);
            exit(false);
        end;
        Value := DelChr(Token.AsValue().AsText(), '<>', ' ');
        if (StrLen(Value) >= 2) and (Value[1] = '{') and (Value[StrLen(Value)] = '}') then
            Value := CopyStr(Value, 2, StrLen(Value) - 2);
        if Value = '' then begin
            Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, StrSubstNo(MissingKeyErr, 'requestId'), 'requestId', '', ExpectedNonEmptyTxt, NextStepProvideTxt);
            exit(false);
        end;
        if not Evaluate(RequestId, Value, 9) or IsNullGuid(RequestId) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(NotGuidErr, 'requestId'), 'requestId', CopyStr(Value, 1, 80), ExpectedGuidTxt, NextStepProvideTxt);
            exit(false);
        end;
        exit(true);
    end;

    /// <summary>Adds one response field description to a contract field list.</summary>
    /// <param name="Fields">The field list.</param>
    /// <param name="FieldName">The field name.</param>
    /// <param name="FieldType">The JSON type.</param>
    /// <param name="FieldDescription">What the field holds.</param>
    internal procedure AddField(var Fields: JsonArray; FieldName: Text; FieldType: Text; FieldDescription: Text)
    var
        ResponseField: JsonObject;
    begin
        ResponseField.Add('name', FieldName);
        ResponseField.Add('type', FieldType);
        ResponseField.Add('description', FieldDescription);
        Fields.Add(ResponseField);
    end;
}

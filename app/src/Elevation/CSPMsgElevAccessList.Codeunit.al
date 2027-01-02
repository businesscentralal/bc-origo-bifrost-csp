namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>
/// Implementation of the <c>CSP.ElevatedAccess.List</c> message type (read only). Returns the active and expiring
/// time-bound elevated access records through the CSP gate. It never applies, revokes or changes a permission.
/// </summary>
codeunit 73741115 "CSP Msg ElevAccess List ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "CSP Elevated Access ori" = r,
                  tabledata User = r;

    var
        BadIntegerErr: Label 'The parameter %1 must be a whole number.', Comment = '%1 = the parameter name, is-IS=Færibreytan %1 verður að vera heiltala.';
        BadBooleanErr: Label 'The parameter %1 must be true or false.', Comment = '%1 = the parameter name, is-IS=Færibreytan %1 verður að vera true eða false.';
        BadGuidErr: Label 'The parameter %1 must be a GUID.', Comment = '%1 = the parameter name, is-IS=Færibreytan %1 verður að vera GUID.';
        WholeNumberLbl: Label 'A whole number', Comment = 'is-IS=Heiltala';
        BooleanValuesLbl: Label 'true or false', Comment = 'is-IS=true eða false';
        GuidFormatLbl: Label 'A GUID, for example 00000000-0000-0000-0000-000000000000', Comment = 'is-IS=GUID, til dæmis 00000000-0000-0000-0000-000000000000';
        FixInputLbl: Label 'Correct the parameter and repeat the call.', Comment = 'is-IS=Leiðréttu færibreytuna og endurtaktu kallið.';
        DescriptionLbl: Label 'Lists active and expiring time-bound elevated access records (who, which permission set, until when, why). Read only.', Comment = 'is-IS=Birtir virkar og brátt útrunnar tímabundnar færslur hækkaðs aðgangs (hver, hvaða heimildasamstæða, til hvenær, hvers vegna). Les eingöngu.';
        KeywordsLbl: Label 'elevated access, temporary SUPER, expiring access, time-bound permission, access review, CSP', Comment = 'is-IS=hækkaður aðgangur, tímabundið SUPER, aðgangur að renna út, tímabundin heimild, yfirferð aðgangs, CSP';
        SelectionLbl: Label 'Use to see which users hold time-bound elevated access and when it ends.', Comment = 'is-IS=Notaðu til að sjá hvaða notendur eru með tímabundinn hækkaðan aðgang og hvenær hann endar.';

    /// <summary>Visible only to Support/CSP users.</summary>
    /// <returns>True when the CSP gate passes.</returns>
    procedure IsEnabled(): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        exit(CspGate.IsEnabled());
    end;

    /// <summary>The type has no filter table.</summary>
    /// <returns>Zero.</returns>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Describes this message type.</summary>
    /// <returns>The description in the current language.</returns>
    procedure GetDescription(): Text[250]
    begin
        exit(CopyStr(DescriptionLbl, 1, 250));
    end;

    /// <summary>Search keywords for Discovery.</summary>
    /// <returns>The keywords.</returns>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Selection text for Discovery.</summary>
    /// <returns>The selection description.</returns>
    procedure GetSelectionDescription(): Text
    begin
        exit(SelectionLbl);
    end;

    /// <summary>This message reads data.</summary>
    /// <returns>Outbound.</returns>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Supplies the envelope chapter.</summary>
    /// <param name="Envelope">Out: the envelope chapter.</param>
    /// <returns>True.</returns>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
        Forms: JsonArray;
    begin
        Clear(Envelope);
        Subject.Add('use', 'notUsed');
        Subject.Add('forms', Forms);
        Subject.Add('description', 'The filters are named in data; the message has no subject record.');
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', false);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'text/json');
        exit(true);
    end;

    /// <summary>No target chapter.</summary>
    /// <param name="Target">Unchanged.</param>
    /// <returns>False.</returns>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Supplies the parameters chapter.</summary>
    /// <param name="Parameters">Out: the parameter list.</param>
    /// <returns>True.</returns>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Parameters);
        Parameters.Add(ContractMgt.Parameter('userSecurityId', 'string', false, 'Only the records of this user.'));
        Parameters.Add(ContractMgt.Parameter('includeClosed', 'boolean', false, 'True also returns Expired, Revoked and Extended records. Default false: only Active records.'));
        Parameters.Add(ContractMgt.Parameter('expiringWithinMinutes', 'integer', false, 'Only Active records that end within this many minutes from now. A whole number; a JSON number with decimals is rounded to a whole number.'));
        Parameters.Add(ContractMgt.Parameter('limit', 'integer', false, 'Maximum number of records to return. Default 100. A whole number; a JSON number with decimals is rounded to a whole number first. A value below 1 is used as 1, and a value above 500 is used as 500.'));
        exit(true);
    end;

    /// <summary>Supplies the response chapter.</summary>
    /// <param name="Response">Out: the response chapter.</param>
    /// <returns>True.</returns>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
    begin
        Clear(Response);
        Response.Add('contentType', 'text/json');
        Response.Add('description', 'The matching elevated access records, soonest end time first.');
        Response.Add('status', 'Success');
        Response.Add('payloadPath', 'data');
        Fields.Add(ContractMgt.ResponseField('count', 'integer', 'The number of records returned.'));
        Fields.Add(ContractMgt.ResponseField('truncated', 'boolean', 'True when more records match than limit.'));
        Fields.Add(ContractMgt.ResponseField('now', 'string', 'The time used to judge expiry (ISO 8601).'));
        Fields.Add(ContractMgt.ResponseField('records', 'array', 'The records: entryNo, requestId, userSecurityId, userName, roleId, scope, appId, companyName, status, grantedBy, grantedAt, firstGrantedAt (the first grant of the chain; extensions keep it), latestEnd (only for SUPER and SECURITY: firstGrantedAt plus 8 hours), expiresAt, secondsRemaining, expiring, reason, ticketReference, reminderMinutes, autoRevokeApproved, closedAt, closedBy, finding.'));
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Supplies the errors chapter.</summary>
    /// <param name="Errors">Out: the error list.</param>
    /// <returns>True.</returns>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Errors);
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user (no BIFROST CSP ori or BIFROST CSPFull ori, and no all-company SUPER).', 'Ask a user administrator to assign BIFROST CSP ori, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, 'userSecurityId is not a GUID, includeClosed is not a boolean, or expiringWithinMinutes or limit cannot be read as a whole number (for example the text x, 1.5 sent as text, an empty text or null).', 'Correct the parameter and repeat the call.'));
        Gate.AddUnknownParameterError(Errors);
        exit(true);
    end;

    /// <summary>Supplies the effect chapter: read only.</summary>
    /// <param name="Effect">Out: the effect chapter.</param>
    /// <returns>True.</returns>
    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Preconditions: JsonArray;
    begin
        Clear(Effect);
        Effect.Add('effect', 'read');
        Effect.Add('changes', 'Nothing. The call does not apply, revoke or change any permission and writes no record.');
        Effect.Add('idempotent', true);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        Preconditions.Add('The caller passes the CSP gate (BIFROST CSP ori, BIFROST CSPFull ori or all-company SUPER).');
        Effect.Add('preconditions', Preconditions);
        exit(true);
    end;

    /// <summary>No metering chapter.</summary>
    /// <param name="Metering">Unchanged.</param>
    /// <returns>False.</returns>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>No related chapter.</summary>
    /// <param name="Related">Unchanged.</param>
    /// <returns>False.</returns>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>No workflow chapter.</summary>
    /// <param name="Workflow">Unchanged.</param>
    /// <returns>False.</returns>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Supplies one example.</summary>
    /// <param name="Examples">Out: the examples.</param>
    /// <returns>True.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Examples);
        Examples.Add(ContractMgt.Example('List access ending within an hour', '{"expiringWithinMinutes":60}',
            '{"status":"Success","data":{"count":1,"truncated":false,"records":[{"entryNo":1,"userName":"ANNA","roleId":"SUPER","status":"Active","expiresAt":"2026-12-05T16:00:00Z","secondsRemaining":1800,"expiring":true,"reason":"Fix posting setup","ticketReference":"INC-1042"}]}}'));
        exit(true);
    end;

    /// <summary>Supplies the English overview.</summary>
    /// <param name="Overview">Out: the overview text.</param>
    /// <returns>True.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Lists time-bound elevated access granted through CSP.AccessControl.Prepare (validUntil). By default only Active records are returned; expiring is true when the end time is within the reminder window of the record. ' +
            'The call is read only. Expiry is applied by a job queue entry that removes the permission set at the end time, because the approver of the grant also approved the scheduled revoke.';
        exit(true);
    end;

    /// <summary>Supplies the notes chapter.</summary>
    /// <param name="Notes">Out: the notes text.</param>
    /// <returns>True.</returns>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Early revoke and extension are normal staged requests (CSP.AccessControl.Prepare with action Remove or Extend). The auto-revoke never removes the last enabled SUPER user; it records a finding instead.';
        exit(true);
    end;

    /// <summary>Checks the gate, reads the filters and returns the records.</summary>
    /// <param name="Argument">In: the request. Out: the records or an error response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Elevated: Record "CSP Elevated Access ori";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        CspGate: Codeunit "CSP Gate ori";
        DeclaredParameters: JsonArray;
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        Data: JsonObject;
        Records: JsonArray;
        UserSid: Guid;
        IncludeClosed: Boolean;
        WithinMinutes: Integer;
        Limit: Integer;
        Token: JsonToken;
        Returned: Integer;
        Truncated: Boolean;
        HasUser: Boolean;
        HasWithin: Boolean;
    begin
        Argument.AssertVersion1();
        Argument.AssertIsLicensed();
        if CspGate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if CspGate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        RequestJson := Argument.GetRequestJson();
        Limit := 100;
        if RequestJson.Get('userSecurityId', Token) then
            if TokenText(Token) <> '' then begin
                if not Evaluate(UserSid, TokenText(Token)) then begin
                    Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadGuidErr, 'userSecurityId'), 'userSecurityId', TokenText(Token), GuidFormatLbl, FixInputLbl);
                    exit;
                end;
                HasUser := true;
            end;
        if RequestJson.Get('includeClosed', Token) then
            if not TryBoolean(Token, IncludeClosed) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadBooleanErr, 'includeClosed'), 'includeClosed', TokenText(Token), BooleanValuesLbl, FixInputLbl);
                exit;
            end;
        if RequestJson.Get('expiringWithinMinutes', Token) then begin
            if not TryInteger(Token, WithinMinutes) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadIntegerErr, 'expiringWithinMinutes'), 'expiringWithinMinutes', TokenText(Token), WholeNumberLbl, FixInputLbl);
                exit;
            end;
            HasWithin := true;
        end;
        if RequestJson.Get('limit', Token) then
            if not TryInteger(Token, Limit) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadIntegerErr, 'limit'), 'limit', TokenText(Token), WholeNumberLbl, FixInputLbl);
                exit;
            end;
        if Limit < 1 then
            Limit := 1;
        if Limit > 500 then
            Limit := 500;

        Elevated.SetCurrentKey(Status, "Expires At");
        if HasUser then
            Elevated.SetRange("User Security ID", UserSid);
        if not IncludeClosed then
            Elevated.SetRange(Status, Elevated.Status::Active);
        if HasWithin then begin
            Elevated.SetRange(Status, Elevated.Status::Active);
            Elevated.SetFilter("Expires At", '<=%1', ElevationMgt.Now() + WithinMinutes * 60000);
        end;
        Returned := 0;
        if Elevated.FindSet() then
            repeat
                if Returned >= Limit then
                    Truncated := true
                else begin
                    Records.Add(RecordJson(Elevated, ElevationMgt.Now()));
                    Returned += 1;
                end;
            until Truncated or (Elevated.Next() = 0);

        Data.Add('count', Returned);
        Data.Add('truncated', Truncated);
        Data.Add('now', Format(ElevationMgt.Now(), 0, 9));
        Data.Add('records', Records);
        ResponseJson.Add('status', 'Success');
        ResponseJson.Add('data', Data);
        Argument.SetResponseJson(ResponseJson);
    end;

    local procedure RecordJson(Elevated: Record "CSP Elevated Access ori"; Now: DateTime): JsonObject
    var
        User: Record User;
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Item: JsonObject;
        Remaining: BigInteger;
        UserName: Text;
    begin
        if User.Get(Elevated."User Security ID") then
            UserName := User."User Name";
        Item.Add('entryNo', Elevated."Entry No.");
        Item.Add('requestId', LowerCase(Format(Elevated."Grant Request Id", 0, 4)));
        Item.Add('userSecurityId', LowerCase(Format(Elevated."User Security ID", 0, 4)));
        Item.Add('userName', UserName);
        Item.Add('roleId', Elevated."Role ID");
        if Elevated.Scope = Elevated.Scope::Tenant then
            Item.Add('scope', 'Tenant')
        else
            Item.Add('scope', 'System');
        if IsNullGuid(Elevated."App ID") then
            Item.Add('appId', '')
        else
            Item.Add('appId', LowerCase(Format(Elevated."App ID", 0, 4)));
        Item.Add('companyName', Elevated."Company Name");
        Item.Add('status', Elevated.Status.Names().Get(Elevated.Status.Ordinals().IndexOf(Elevated.Status.AsInteger())));
        Item.Add('grantedBy', Elevated."Granted By");
        Item.Add('grantedAt', Format(Elevated."Granted At", 0, 9));
        Item.Add('firstGrantedAt', Format(ElevationMgt.GetFirstGrantedAt(Elevated), 0, 9));
        if ElevationMgt.IsPrivilegedRole(Elevated."Role ID") then
            Item.Add('latestEnd', Format(ElevationMgt.GetLatestEnd(ElevationMgt.GetFirstGrantedAt(Elevated)), 0, 9));
        Item.Add('expiresAt', Format(Elevated."Expires At", 0, 9));
        Remaining := (Elevated."Expires At" - Now) div 1000;
        if Elevated.Status <> Elevated.Status::Active then
            Remaining := 0;
        if Remaining < 0 then
            Remaining := 0;
        Item.Add('secondsRemaining', Remaining);
        Item.Add('expiring', (Elevated.Status = Elevated.Status::Active) and (Now >= Elevated."Expires At" - Elevated."Reminder Minutes" * 60000));
        Item.Add('reason', Elevated.Reason);
        Item.Add('ticketReference', Elevated."Ticket Reference");
        Item.Add('reminderMinutes', Elevated."Reminder Minutes");
        Item.Add('autoRevokeApproved', Elevated."Auto Revoke Approved");
        if Elevated."Closed At" = 0DT then
            Item.Add('closedAt', '')
        else
            Item.Add('closedAt', Format(Elevated."Closed At", 0, 9));
        Item.Add('closedBy', Elevated."Closed By");
        Item.Add('finding', Elevated.Finding);
        exit(Item);
    end;

    [TryFunction]
    local procedure TryBoolean(Token: JsonToken; var Value: Boolean)
    begin
        Value := Token.AsValue().AsBoolean();
    end;

    [TryFunction]
    local procedure TryInteger(Token: JsonToken; var Value: Integer)
    begin
        Value := Token.AsValue().AsInteger();
    end;

    local procedure TokenText(Token: JsonToken): Text
    begin
        if not Token.IsValue() then
            exit('');
        if Token.AsValue().IsNull() then
            exit('');
        exit(Token.AsValue().AsText());
    end;
}

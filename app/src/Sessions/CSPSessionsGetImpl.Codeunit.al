namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Diagnostics;
using System.Environment;

/// <summary>
/// CSP.Sessions.Get. Lists active sessions for a Support/CSP user.
/// The call reads only. It never stops a session and never writes a change request.
/// </summary>
codeunit 73741119 "CSP Sessions Get Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions =
        tabledata "Active Session" = r,
        tabledata "Database Locks" = r;

    var
        NoneTok: Label 'none', Locked = true;
        DatabaseLocksTok: Label 'Database Locks', Locked = true;
        NotExposedTok: Label 'notExposed', Locked = true;
        UnknownKeyErr: Label 'Parameter ''%1'' is not declared by this message type. Nothing was read.', Comment = '%1 = parameter name||is-IS=Færibreytan ''%1'' er ekki skilgreind af þessari skilaboðagerð. Ekkert var lesið.';
        UnknownKeyWhenLbl: Label 'The request contains a key other than sessionId, userId, clientType or includeBackground.', Comment = 'is-IS=Beiðnin inniheldur annan lykil en sessionId, userId, clientType eða includeBackground.';
        UnknownKeyFixLbl: Label 'Remove the unknown key. The declared parameters are sessionId, userId, clientType and includeBackground.', Comment = 'is-IS=Fjarlægðu óþekkta lykilinn. Skilgreindar færibreytur eru sessionId, userId, clientType og includeBackground.';
        KnownKeysExpectedLbl: Label 'sessionId, userId, clientType or includeBackground', Comment = 'is-IS=sessionId, userId, clientType eða includeBackground';
        ClientTypeMembersTok: Label 'Windows Client,SharePoint Client,Web Service,Client Service,NAS,Background,Management Client,Web Client,Unknown,Tablet,Phone,Desktop,Teams,Child Session', Locked = true;
        RequestStatusMembersTok: Label 'Granted,Converting,Waiting,Unknown', Locked = true;


    procedure IsEnabled(): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        exit(CspGate.IsEnabled());
    end;

    procedure GetFilterTableNo(): Integer
    begin
        exit(Database::"Active Session");
    end;

    procedure GetDescription(): Text[250]
    var
        DescriptionLbl: Label 'Lists active sessions with the user, client, login time and server instance, and a database lock when the platform shows one. It does not stop a session.', Comment = 'is-IS=Listar virkar lotur með notanda, biðlara, innskráningartíma og þjónustutilviki, og gagnagrunnslás þegar vettvangurinn sýnir hann. Það stöðvar ekki lotu.';
    begin
        exit(DescriptionLbl);
    end;

    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'active sessions, signed-in users, client type, server instance, database lock, support diagnostics', Comment = 'is-IS=virkar lotur, innskráðir notendur, tegund biðlara, þjónustutilvik, gagnagrunnslás, stoðgreining';
    begin
        exit(KeywordsLbl);
    end;

    procedure GetSelectionDescription(): Text
    var
        SelectionLbl: Label 'Reads active sessions and does not change them. It cannot stop a session.', Comment = 'is-IS=Les virkar lotur og breytir þeim ekki. Það getur ekki stöðvað lotu.';
    begin
        exit(SelectionLbl);
    end;

    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
    begin
        Subject.Add('use', 'notUsed');
        Subject.Add('description', 'This type does not use subject. The optional filters are the data keys sessionId, userId, clientType and includeBackground.');
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', false);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'text/json');
        exit(true);
    end;

    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(false);
    end;

    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        SessionId: JsonObject;
        IncludeBackground: JsonObject;
    begin
        SessionId := ContractMgt.Parameter('sessionId', 'integer', false, 'When set, only the active session with this session ID is returned. Any session ID from the answer can be sent back, also a negative one. Unknown IDs return an empty list.');
        Parameters.Add(SessionId);
        Parameters.Add(ContractMgt.Parameter('userId', 'string', false, 'When set, only sessions whose user ID equals this value are returned. At most 132 characters.'));
        Parameters.Add(ContractMgt.Parameter('clientType', 'string', false, 'When set, only sessions of this Active Session client type are returned, for example Web Client or Background.'));
        IncludeBackground := ContractMgt.Parameter('includeBackground', 'boolean', false, 'When false, background sessions are left out. Default true.');
        IncludeBackground.Add('default', true);
        Parameters.Add(IncludeBackground);
        exit(true);
    end;

    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
        Platform: JsonObject;
        PlatformChildren: JsonArray;
        Sessions: JsonObject;
        SessionChildren: JsonArray;
        Activity: JsonObject;
        ActivityChildren: JsonArray;
    begin
        Fields.Add(ContractMgt.ResponseField('count', 'integer', 'How many sessions are in sessions.'));
        Fields.Add(ContractMgt.ResponseField('callerCompany', 'string', 'The company of this call. Active Session does not store a company on other sessions.'));
        PlatformChildren.Add(ContractMgt.ResponseField('companyOnOtherSessions', 'boolean', 'Always false. The platform does not store the company of another session.'));
        PlatformChildren.Add(ContractMgt.ResponseField('sqlStatementExposed', 'boolean', 'Always false. Active Session and Database Locks do not include the SQL text.'));
        Platform := ContractMgt.ResponseField('platform', 'object', 'What this platform exposes beyond the session row.');
        Platform.Add('children', PlatformChildren);
        Fields.Add(Platform);
        ActivityChildren.Add(ContractMgt.ResponseField('exposed', 'boolean', 'True when a database lock row was attached.'));
        ActivityChildren.Add(ContractMgt.ResponseField('source', 'string', 'none, Database Locks, or notExposed when the lock table could not be read.'));
        ActivityChildren.Add(ContractMgt.ResponseField('alObjectType', 'string', 'Null. The platform option has members this app cannot read without failing the call, so the type is not returned. Use alObjectId and alObjectName.'));
        ActivityChildren.Add(ContractMgt.ResponseField('alObjectId', 'integer', 'The AL object id of the lock, when exposed.'));
        ActivityChildren.Add(ContractMgt.ResponseField('alObjectName', 'string', 'The AL object name of the lock, when exposed.'));
        ActivityChildren.Add(ContractMgt.ResponseField('alMethodScope', 'string', 'The AL method of the lock, when exposed.'));
        ActivityChildren.Add(ContractMgt.ResponseField('lockedObjectName', 'string', 'The database object name of the lock. Never a record value.'));
        ActivityChildren.Add(ContractMgt.ResponseField('requestStatus', 'string', 'The lock request status, when exposed.'));
        ActivityChildren.Add(ContractMgt.ResponseField('sqlStatement', 'string', 'Always null. The platform does not expose the SQL text on these tables.'));
        Activity := ContractMgt.ResponseField('activity', 'object', 'The database lock the session holds, if the platform shows one. No record values.');
        Activity.Add('children', ActivityChildren);
        SessionChildren.Add(ContractMgt.ResponseField('sessionId', 'integer', 'The session ID from Active Session. Business Central gives web service sessions a negative ID.'));
        SessionChildren.Add(ContractMgt.ResponseField('sessionUniqueId', 'string', 'The session unique ID, without braces.'));
        SessionChildren.Add(ContractMgt.ResponseField('userSid', 'string', 'The user security ID, without braces.'));
        SessionChildren.Add(ContractMgt.ResponseField('userId', 'string', 'The user ID of the session.'));
        SessionChildren.Add(ContractMgt.ResponseField('clientType', 'string', 'The client type name.'));
        SessionChildren.Add(ContractMgt.ResponseField('clientComputerName', 'string', 'The client computer name from Active Session. Blank when the platform sends none.'));
        SessionChildren.Add(ContractMgt.ResponseField('loginDatetime', 'string', 'The login date and time, ISO format.'));
        SessionChildren.Add(ContractMgt.ResponseField('serverInstanceId', 'integer', 'The server instance ID.'));
        SessionChildren.Add(ContractMgt.ResponseField('serverInstanceName', 'string', 'The server instance name.'));
        SessionChildren.Add(ContractMgt.ResponseField('serverComputerName', 'string', 'The server computer name from Active Session.'));
        SessionChildren.Add(ContractMgt.ResponseField('databaseName', 'string', 'The database name from Active Session.'));
        SessionChildren.Add(ContractMgt.ResponseField('companyName', 'string', 'The company of this call when the row is the caller''s own session. Null for every other session, and for the shared row of web service calls.'));
        SessionChildren.Add(Activity);
        Sessions := ContractMgt.ResponseField('sessions', 'array', 'One object per active session that matched the filters.');
        Sessions.Add('children', SessionChildren);
        Fields.Add(Sessions);
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller does not hold BIFROST CSP ori or BIFROST CSPFull ori.', 'Ask an administrator to assign BIFROST CSP ori, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownKeyErr, UnknownKeyWhenLbl, UnknownKeyFixLbl));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, 'clientType is not a client type on Active Session, or sessionId is zero.', 'Send a client type name such as Web Client, or a sessionId from the answer, or leave the filter out.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, 'sessionId, userId, clientType, includeBackground or data has the wrong JSON shape.', 'Send sessionId as a whole number, userId and clientType as strings, includeBackground as a boolean, and data as an object.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::BusinessCentralError, 'The platform did not return the Active Session table.', 'Run the call again. If it still fails, this service does not expose active sessions to the app.'));
        exit(true);
    end;

    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Preconditions: JsonArray;
    begin
        Preconditions.Add('The caller holds BIFROST CSP ori or BIFROST CSPFull ori.');
        Effect.Add('effect', 'read');
        Effect.Add('changes', 'Nothing. The call does not stop a session, does not write a CSP change request and does not write a CSP audit row.');
        Effect.Add('idempotent', true);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        Effect.Add('preconditions', Preconditions);
        exit(true);
    end;

    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        exit(false);
    end;

    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Steps: JsonArray;
    begin
        Steps.Add(ContractMgt.WorkflowStep('CSP.Sessions.Get', 'See who is signed in and what lock a session holds. The call cannot stop a session.'));
        Workflow.Add('steps', Steps);
        Workflow.Add('text', 'Call CSP.Sessions.Get. Filter with sessionId, userId or clientType when the list is longer than you need. Ending a session is not this message type.');
        exit(true);
    end;

    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Examples.Add(ContractMgt.Example(
            'All active sessions. Pass this empty object as data to CSP.Sessions.Get, version 1.0. Do not wrap it in a data key: a data key inside data is UnknownParameter for data.',
            '{}',
            '{"status":"Success","count":1,"callerCompany":"CRONUS International Ltd.","platform":{"companyOnOtherSessions":false,"sqlStatementExposed":false},"sessions":[{"sessionId":100,"sessionUniqueId":"00000000-0000-0000-0000-000000000001","userSid":"00000000-0000-0000-0000-000000000002","userId":"ADMIN","clientType":"Web Client","clientComputerName":"","loginDatetime":"2026-12-02T10:00:00Z","serverInstanceId":1,"serverInstanceName":"BC","serverComputerName":"BC","databaseName":"BC","companyName":"CRONUS International Ltd.","activity":{"exposed":false,"source":"none","sqlStatement":null}}]}'));
        exit(true);
    end;

    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Returns the active Business Central sessions from the Active Session table: session ID, user, client type, login time and server instance. The caller''s own session includes the company of this call, when Business Central lists that session; see the notes for web service calls. Other sessions have no company, because the platform does not store one. When Database Locks has a row for the session, the answer attaches that lock (AL object id and name, and the database object name) and never a record value. The object type is null: reading it fails the call when the platform value is outside the option list. The SQL text is not on these tables, so sqlStatement is null. The call does not stop a session.';
        exit(true);
    end;

    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Filters are optional data keys: sessionId, userId, clientType and includeBackground (default true). A key this type does not declare is refused and nothing is read. An unknown sessionId returns Success with count 0. Business Central does not list the session of a web service call, such as a call through an MCP connection, on its own: the web service calls of a user share one row with client type Web Service, a negative session ID and the login time of an earlier call. To find your own calls, look for your user ID and client type Web Service. companyName is null on that row, because it stands for more than one call. This was seen on Business Central 29 on a local server; an online environment can differ. clientType must be an Active Session option name, such as Web Client or Background. includeBackground false leaves background sessions out; asking for clientType Background at the same time returns an empty list. The caller must pass CSP Gate ori. BIFROST CSPRead ori does not pass that gate. The answer never includes a SQL statement and never includes values from a locked record. Stopping a session is not this message type.';
        exit(true);
    end;

    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        CspGate: Codeunit "CSP Gate ori";
        Response: JsonObject;
        Platform: JsonObject;
        Sessions: JsonArray;
        Failure: Text;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if CspGate.RefuseIfNotCsp(Argument) then
            exit;
        if not CollectSessions(Argument, Sessions, Failure) then begin
            if Failure <> '' then
                RespondUnavailable(Argument, Failure);
            exit;
        end;

        Platform.Add('companyOnOtherSessions', false);
        Platform.Add('sqlStatementExposed', false);
        Response.Add('status', 'Success');
        Response.Add('count', Sessions.Count());
        Response.Add('callerCompany', CompanyName());
        Response.Add('platform', Platform);
        Response.Add('sessions', Sessions);
        Argument.SetResponseJson(Response);
        Argument."Content Type" := Argument.GetContentTypeJson();
    end;

    /// <summary>True when sessions were collected. False with an empty failure means the error response is already set.</summary>
    local procedure CollectSessions(var Argument: Record "Message Argument ori"; var Sessions: JsonArray; var Failure: Text): Boolean
    var
        ActiveSession: Record "Active Session";
        ClientTypeHolder: Record "Active Session";
        SessionIdFilter: Integer;
        HasSessionId: Boolean;
        HasClientType: Boolean;
        IncludeBackground: Boolean;
        UserIdFilter: Text[132];
    begin
        Clear(Sessions);
        Failure := '';
        if not ParseFilters(Argument, SessionIdFilter, HasSessionId, UserIdFilter, HasClientType, ClientTypeHolder, IncludeBackground) then
            exit(false);
        if HasClientType and (not IncludeBackground) and (ClientTypeHolder."Client Type" = ClientTypeHolder."Client Type"::Background) then
            exit(true);
        if not TryReadSessions(SessionIdFilter, HasSessionId, UserIdFilter, HasClientType, ClientTypeHolder, IncludeBackground, ActiveSession, Sessions) then begin
            Failure := GetLastErrorText();
            exit(false);
        end;
        exit(true);
    end;

    [TryFunction]
    local procedure TryReadSessions(SessionIdFilter: Integer; HasSessionId: Boolean; UserIdFilter: Text[132]; HasClientType: Boolean; ClientTypeHolder: Record "Active Session"; IncludeBackground: Boolean; var ActiveSession: Record "Active Session"; var Sessions: JsonArray)
    begin
        ActiveSession.ReadIsolation := IsolationLevel::ReadUncommitted;
        ActiveSession.SetLoadFields("User SID", "Server Instance ID", "Session ID", "Server Instance Name", "Server Computer Name", "User ID", "Client Type", "Client Computer Name", "Login Datetime", "Database Name", "Session Unique ID");
        if HasSessionId then
            ActiveSession.SetRange("Session ID", SessionIdFilter);
        if UserIdFilter <> '' then
            ActiveSession.SetRange("User ID", UserIdFilter);
        if HasClientType then
            ActiveSession.SetRange("Client Type", ClientTypeHolder."Client Type")
        else
            if not IncludeBackground then
                ActiveSession.SetFilter("Client Type", '<>%1', ActiveSession."Client Type"::Background);
        if ActiveSession.FindSet() then
            repeat
                Sessions.Add(SessionJson(ActiveSession));
            until ActiveSession.Next() = 0;
    end;

    local procedure ParseFilters(var Argument: Record "Message Argument ori"; var SessionIdFilter: Integer; var HasSessionId: Boolean; var UserIdFilter: Text[132]; var HasClientType: Boolean; var ClientTypeHolder: Record "Active Session"; var IncludeBackground: Boolean): Boolean
    var
        RequestJson: JsonObject;
        Token: JsonToken;
    begin
        HasSessionId := false;
        HasClientType := false;
        IncludeBackground := true;
        UserIdFilter := '';
        RequestJson := Argument.GetRequestJson();
        if RefuseUnknownKeys(RequestJson, Argument) then
            exit(false);
        if RequestJson.Get('sessionId', Token) then
            if not ReadSessionId(Argument, Token, SessionIdFilter, HasSessionId) then
                exit(false);
        if RequestJson.Get('userId', Token) then
            if not ReadUserId(Argument, Token, UserIdFilter) then
                exit(false);
        if RequestJson.Get('clientType', Token) then
            if not ReadClientType(Argument, Token, ClientTypeHolder, HasClientType) then
                exit(false);
        if RequestJson.Get('includeBackground', Token) then
            if not ReadIncludeBackground(Argument, Token, IncludeBackground) then
                exit(false);
        exit(true);
    end;

    local procedure RefuseUnknownKeys(RequestJson: JsonObject; var Argument: Record "Message Argument ori"): Boolean
    var
        RequestKey: Text;
    begin
        foreach RequestKey in RequestJson.Keys() do
            if not (RequestKey in ['sessionId', 'userId', 'clientType', 'includeBackground']) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::UnknownParameter, StrSubstNo(UnknownKeyErr, RequestKey), RequestKey, '', KnownKeysExpectedLbl, UnknownKeyFixLbl);
                exit(true);
            end;
        exit(false);
    end;

    local procedure ReadSessionId(var Argument: Record "Message Argument ori"; Token: JsonToken; var SessionIdFilter: Integer; var HasSessionId: Boolean): Boolean
    var
        Raw: Text;
        SessionIdFormatErr: Label 'Session ID must be a whole number.', Comment = 'is-IS=Lotukenni verður að vera heiltala.';
        SessionIdRangeErr: Label 'Session ID must not be zero.', Comment = 'is-IS=Lotukenni má ekki vera núll.';
        ExpectedSessionIdTxt: Label 'A whole number other than zero, for example 100 or -100.', Comment = 'is-IS=Heiltala önnur en núll, til dæmis 100 eða -100.';
        NextStepSessionIdTxt: Label 'Send a sessionId from the answer of CSP.Sessions.Get, or leave it out.', Comment = 'is-IS=Sendu sessionId úr svari CSP.Sessions.Get, eða slepptu því.';
    begin
        if IsJsonNull(Token) then
            exit(true);
        Raw := TokenText(Token);
        if not IsJsonNumberOrString(Token) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, SessionIdFormatErr, 'sessionId', Raw, ExpectedSessionIdTxt, NextStepSessionIdTxt);
            exit(false);
        end;
        if not Evaluate(SessionIdFilter, Unquote(Raw), 9) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, SessionIdFormatErr, 'sessionId', Raw, ExpectedSessionIdTxt, NextStepSessionIdTxt);
            exit(false);
        end;
        if SessionIdFilter = 0 then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, SessionIdRangeErr, 'sessionId', Raw, ExpectedSessionIdTxt, NextStepSessionIdTxt);
            exit(false);
        end;
        HasSessionId := true;
        exit(true);
    end;

    local procedure ReadUserId(var Argument: Record "Message Argument ori"; Token: JsonToken; var UserIdFilter: Text[132]): Boolean
    var
        Value: Text;
        UserIdFormatErr: Label 'userId must be text.', Comment = 'is-IS=userId verður að vera texti.';
        UserIdLengthErr: Label 'userId is longer than 132 characters.', Comment = 'is-IS=userId er lengra en 132 stafir.';
        ExpectedUserIdTxt: Label 'The user ID from Active Session, at most 132 characters.', Comment = 'is-IS=Notandaauðkennið úr Active Session, í mesta lagi 132 stafir.';
        NextStepUserIdTxt: Label 'Send a shorter userId, or leave it out to list every session.', Comment = 'is-IS=Sendu styttra userId, eða slepptu því til að lista allar lotur.';
    begin
        if IsJsonNull(Token) then
            exit(true);
        if not IsJsonString(Token) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, UserIdFormatErr, 'userId', TokenText(Token), ExpectedUserIdTxt, NextStepUserIdTxt);
            exit(false);
        end;
        Value := Token.AsValue().AsText().Trim();
        if Value = '' then
            exit(true);
        if StrLen(Value) > MaxStrLen(UserIdFilter) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, UserIdLengthErr, 'userId', CopyStr(Value, 1, 80), ExpectedUserIdTxt, NextStepUserIdTxt);
            exit(false);
        end;
        UserIdFilter := CopyStr(Value, 1, MaxStrLen(UserIdFilter));
        exit(true);
    end;

    local procedure ReadClientType(var Argument: Record "Message Argument ori"; Token: JsonToken; var ClientTypeHolder: Record "Active Session"; var HasClientType: Boolean): Boolean
    var
        Value: Text;
        ClientTypeFormatErr: Label 'clientType must be text.', Comment = 'is-IS=clientType verður að vera texti.';
        UnknownClientTypeErr: Label 'Client type %1 is not a client type on Active Session.', Comment = 'is-IS=Tegund biðlara %1 er ekki tegund biðlara í Active Session.';
        ExpectedClientTypeTxt: Label 'A client type name from Active Session, such as Web Client, Background or Desktop.', Comment = 'is-IS=Heiti tegundar biðlara úr Active Session, til dæmis Web Client, Background eða Desktop.';
        NextStepClientTypeTxt: Label 'Send clientType as one of those names, or leave it out to list every session.', Comment = 'is-IS=Sendu clientType sem eitt af þessum heitum, eða slepptu því til að lista allar lotur.';
    begin
        if IsJsonNull(Token) then
            exit(true);
        if not IsJsonString(Token) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, ClientTypeFormatErr, 'clientType', TokenText(Token), ExpectedClientTypeTxt, NextStepClientTypeTxt);
            exit(false);
        end;
        Value := Token.AsValue().AsText().Trim();
        if Value = '' then
            exit(true);
        if not TrySetClientType(Value, ClientTypeHolder) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, StrSubstNo(UnknownClientTypeErr, Value), 'clientType', Value, ExpectedClientTypeTxt, NextStepClientTypeTxt);
            exit(false);
        end;
        HasClientType := true;
        exit(true);
    end;

    /// <summary>Maps an English Active Session option name. Captions are translated, so Evaluate is not used.</summary>
    local procedure TrySetClientType(Value: Text; var ClientTypeHolder: Record "Active Session"): Boolean
    begin
        case LowerCase(Value) of
            'windows client':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::"Windows Client";
            'sharepoint client':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::"SharePoint Client";
            'web service':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::"Web Service";
            'client service':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::"Client Service";
            'nas':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::NAS;
            'background':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::Background;
            'management client':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::"Management Client";
            'web client':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::"Web Client";
            'unknown':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::Unknown;
            'tablet':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::Tablet;
            'phone':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::Phone;
            'desktop':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::Desktop;
            'teams':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::Teams;
            'child session':
                ClientTypeHolder."Client Type" := ClientTypeHolder."Client Type"::"Child Session";
            else
                exit(false);
        end;
        exit(true);
    end;

    local procedure ReadIncludeBackground(var Argument: Record "Message Argument ori"; Token: JsonToken; var IncludeBackground: Boolean): Boolean
    var
        Raw: Text;
        BooleanFormatErr: Label 'includeBackground must be true or false.', Comment = 'is-IS=includeBackground verður að vera true eða false.';
        ExpectedBooleanTxt: Label 'true or false.', Comment = 'is-IS=true eða false.';
        NextStepBooleanTxt: Label 'Send includeBackground as a JSON boolean, or leave it out. The default is true.', Comment = 'is-IS=Sendu includeBackground sem JSON-boolean, eða slepptu því. Sjálfgefið er true.';
    begin
        if IsJsonNull(Token) then
            exit(true);
        Raw := LowerCase(TokenText(Token));
        if (Raw <> 'true') and (Raw <> 'false') then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, BooleanFormatErr, 'includeBackground', TokenText(Token), ExpectedBooleanTxt, NextStepBooleanTxt);
            exit(false);
        end;
        IncludeBackground := Raw = 'true';
        exit(true);
    end;

    local procedure SessionJson(ActiveSession: Record "Active Session") Session: JsonObject
    var
        Activity: JsonObject;
    begin
        Session.Add('sessionId', ActiveSession."Session ID");
        Session.Add('sessionUniqueId', Format(ActiveSession."Session Unique ID", 0, 4).ToLower());
        Session.Add('userSid', Format(ActiveSession."User SID", 0, 4).ToLower());
        Session.Add('userId', ActiveSession."User ID");
        Session.Add('clientType', SelectStr(ActiveSession."Client Type" + 1, ClientTypeMembersTok));
        Session.Add('clientComputerName', ActiveSession."Client Computer Name");
        Session.Add('loginDatetime', Format(ActiveSession."Login Datetime", 0, 9));
        Session.Add('serverInstanceId', ActiveSession."Server Instance ID");
        Session.Add('serverInstanceName', ActiveSession."Server Instance Name");
        Session.Add('serverComputerName', ActiveSession."Server Computer Name");
        Session.Add('databaseName', ActiveSession."Database Name");
        if IsCallerSession(ActiveSession) then
            Session.Add('companyName', CompanyName())
        else
            AddNull(Session, 'companyName');
        if not TryActivity(ActiveSession."Session ID", Activity) then
            Activity := NotExposedActivity();
        Session.Add('activity', Activity);
    end;

    local procedure IsCallerSession(ActiveSession: Record "Active Session"): Boolean
    begin
        exit((ActiveSession."Session ID" = SessionId()) and (ActiveSession."Server Instance ID" = ServiceInstanceId()));
    end;

    [TryFunction]
    local procedure TryActivity(SessionIdFilter: Integer; var Activity: JsonObject)
    var
        DatabaseLocks: Record "Database Locks";
    begin
        DatabaseLocks.ReadIsolation := IsolationLevel::ReadUncommitted;
        // AL Object Type is an option with gaps. A lock on a type outside that list throws
        // InvalidCastException out of a TryFunction and fails the whole read, so the type is not loaded.
        DatabaseLocks.SetLoadFields("Session ID", "AL Object Id", "AL Object Name", "AL Method Scope", "Object Name", "Request Status");
        DatabaseLocks.SetRange("Session ID", SessionIdFilter);
        if not DatabaseLocks.FindFirst() then begin
            Activity := EmptyActivity();
            exit;
        end;
        Activity.Add('exposed', true);
        Activity.Add('source', DatabaseLocksTok);
        AddNull(Activity, 'alObjectType');
        Activity.Add('alObjectId', DatabaseLocks."AL Object Id");
        Activity.Add('alObjectName', DatabaseLocks."AL Object Name");
        Activity.Add('alMethodScope', DatabaseLocks."AL Method Scope");
        Activity.Add('lockedObjectName', DatabaseLocks."Object Name");
        Activity.Add('requestStatus', SelectStr(DatabaseLocks."Request Status" + 1, RequestStatusMembersTok));
        AddNull(Activity, 'sqlStatement');
    end;

    local procedure EmptyActivity() Activity: JsonObject
    begin
        Activity.Add('exposed', false);
        Activity.Add('source', NoneTok);
        AddNull(Activity, 'sqlStatement');
    end;

    local procedure NotExposedActivity() Activity: JsonObject
    begin
        Activity.Add('exposed', false);
        Activity.Add('source', NotExposedTok);
        AddNull(Activity, 'sqlStatement');
    end;

    local procedure RespondUnavailable(var Argument: Record "Message Argument ori"; Failure: Text)
    var
        SessionsUnavailableErr: Label 'Active sessions could not be read on this service.', Comment = 'is-IS=Ekki tókst að lesa virkar lotur á þessari þjónustu.';
        ExpectedUnavailableTxt: Label 'A readable Active Session table.', Comment = 'is-IS=Lesanleg tafla Active Session.';
        NextStepUnavailableTxt: Label 'Run the call again. If it still fails, this platform does not expose active sessions to the app.', Comment = 'is-IS=Keyrðu kallið aftur. Ef það mistekst áfram sýnir þessi vettvangur ekki virkar lotur í forritinu.';
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::BusinessCentralError, SessionsUnavailableErr, 'sessions', CopyStr(Failure, 1, 200), ExpectedUnavailableTxt, NextStepUnavailableTxt);
    end;

    local procedure AddNull(var Parent: JsonObject; KeyName: Text)
    var
        NullValue: JsonValue;
    begin
        NullValue.SetValueToNull();
        Parent.Add(KeyName, NullValue);
    end;

    local procedure IsJsonNull(Token: JsonToken): Boolean
    begin
        if not Token.IsValue() then
            exit(false);
        exit(Token.AsValue().IsNull());
    end;

    local procedure IsJsonString(Token: JsonToken): Boolean
    begin
        exit(TokenText(Token).StartsWith('"'));
    end;

    local procedure IsJsonNumberOrString(Token: JsonToken): Boolean
    var
        Raw: Text;
    begin
        Raw := TokenText(Token);
        exit(Raw.StartsWith('"') or ((Raw <> '') and (Raw[1] in ['0' .. '9', '-'])));
    end;

    local procedure Unquote(Raw: Text): Text
    begin
        if Raw.StartsWith('"') and Raw.EndsWith('"') and (StrLen(Raw) >= 2) then
            exit(CopyStr(Raw, 2, StrLen(Raw) - 2));
        exit(Raw);
    end;

    local procedure TokenText(Token: JsonToken) Raw: Text
    begin
        Token.WriteTo(Raw);
        Raw := CopyStr(Raw, 1, 80);
    end;
}

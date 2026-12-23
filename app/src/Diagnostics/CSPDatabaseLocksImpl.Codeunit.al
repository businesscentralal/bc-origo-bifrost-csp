namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Diagnostics;

/// <summary>Reads a bounded snapshot of database locks without changing data or ending sessions.</summary>
codeunit 73741139 "CSP Database Locks Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;

    /// <summary>Uses the shared Support/CSP discovery gate.</summary>
    procedure IsEnabled(): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        exit(CspGate.IsEnabled());
    end;

    /// <summary>No generic table filtering is supported.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Describes the snapshot in the current language.</summary>
    procedure GetDescription(): Text[250]
    var
        DescriptionLbl: Label 'Read current database locks, lock modes, waiting requests and their sessions. Support/CSP access required.', Comment = 'is-IS=Les núverandi gagnagrunnslæsingar, læsingarham, beiðnir í bið og setur þeirra. Krefst aðgangs að stoðþjónustu/CSP.';
    begin
        exit(DescriptionLbl);
    end;

    /// <summary>Provides localized diagnostics search terms.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'database locks, SQL locks, blocking, waiting sessions, lock contention', Comment = 'is-IS=gagnagrunnslæsingar, SQL-læsingar, læst tafla, setur í bið, læsingarárekstrar';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Distinguishes this read from session and index diagnostics.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>This operation reads diagnostics only.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Checks access before reading a bounded snapshot under the caller's permissions.</summary>
    /// <param name="Argument">The request and response carrier.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        DatabaseLocks: Record "Database Locks";
        CspGate: Codeunit "CSP Gate ori";
        DeclaredParameters: JsonArray;
        MaxCount: Integer;
        Locks: JsonArray;
        Response: JsonObject;
        Truncated: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if CspGate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if CspGate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        if not ReadMaxCount(Argument, MaxCount) then
            exit;
        if not DatabaseLocks.ReadPermission() then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PermissionDenied, PermissionErr, '', '', PermissionExpectedTxt, PermissionNextStepTxt);
            exit;
        end;
        if not TryReadSnapshot(MaxCount, Locks, Truncated) then begin
            ClearLastError();
            Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, UnavailableErr, '', '', AvailableExpectedTxt, AvailableNextStepTxt);
            exit;
        end;
        Response.Add('locks', Locks);
        Response.Add('count', Locks.Count());
        Response.Add('truncated', Truncated);
        Response.Add('waitDurationAvailable', false);
        Argument.SetResponseJson(Response);
    end;

    local procedure ReadMaxCount(var Argument: Record "Message Argument ori"; var MaxCount: Integer): Boolean
    var
        Request: JsonObject;
        Token: JsonToken;
        Literal: Text;
    begin
        MaxCount := 100;
        Request := Argument.GetRequestJson();
        if not Request.Get('maxCount', Token) then
            exit(true);
        Token.WriteTo(Literal);
        if Token.IsValue() then
            if Evaluate(MaxCount, Literal, 9) then
                if (MaxCount >= 1) and (MaxCount <= 1000) then
                    exit(true);
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, LimitErr, 'maxCount', '', LimitExpectedTxt, LimitNextStepTxt);
        exit(false);
    end;

    [TryFunction]
    local procedure TryReadSnapshot(MaxCount: Integer; var Locks: JsonArray; var Truncated: Boolean)
    var
        DatabaseLocks: Record "Database Locks";
    begin
        // This virtual table is a platform snapshot. Never lock or read the affected business records.
        if DatabaseLocks.FindSet() then
            repeat
                if Locks.Count() = MaxCount then begin
                    Truncated := true;
                    exit;
                end;
                Locks.Add(LockJson(DatabaseLocks));
            until DatabaseLocks.Next() = 0;
    end;

    /// <summary>Serializes only diagnostic fields; option names remain stable in every language.</summary>
    /// <param name="DatabaseLocks">One platform snapshot row.</param>
    /// <returns>The public lock row without business record values or SQL statements.</returns>
    internal procedure LockJson(DatabaseLocks: Record "Database Locks") Lock: JsonObject
    var
        NullValue: JsonValue;
    begin
        NullValue.SetValueToNull();
        Lock.Add('transactionId', Format(DatabaseLocks."Transaction ID", 0, 9));
        Lock.Add('objectName', DatabaseLocks."Object Name");
        Lock.Add('resourceType', DatabaseLocks."Resource Type");
        Lock.Add('requestMode', SelectStr(DatabaseLocks."Request Mode" + 1, 'Shared,Update,Exclusive,Bulk Update,Unknown'));
        Lock.Add('requestStatus', SelectStr(DatabaseLocks."Request Status" + 1, 'Granted,Converting,Waiting,Unknown'));
        Lock.Add('userName', DatabaseLocks."User Name");
        Lock.Add('sqlSessionId', DatabaseLocks."SQL Session ID");
        Lock.Add('sessionId', DatabaseLocks."Session ID");
        Lock.Add('alObjectId', DatabaseLocks."AL Object Id");
        Lock.Add('alObjectName', DatabaseLocks."AL Object Name");
        Lock.Add('waitDurationMs', NullValue);
    end;

    /// <summary>Declares an optional data object and no subject.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"notUsed","forms":[],"description":"No record identifier is needed."},"dataRequired":false,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>No target business record is read.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(true);
    end;

    /// <summary>Declares the bounded snapshot size.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
    begin
        Parameter := ContractMgt.Parameter('maxCount', 'integer', false, 'Maximum lock rows returned, from 1 to 1000. No paging: a repeat call takes a new snapshot.');
        Parameter.Add('default', 100);
        Parameter.Add('minimum', 1);
        Parameter.Add('maximum', 1000);
        Parameters.Add(Parameter);
        exit(true);
    end;

    /// <summary>Declares all response fields, including unavailable wait duration.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    begin
        Response.ReadFrom('{"contentType":"text/json","fields":[{"name":"locks","type":"array","description":"Current database-lock snapshot. Empty is a valid success.","children":[{"name":"transactionId","type":"string","description":"64-bit SQL transaction ID, serialized without loss of precision."},{"name":"objectName","type":"string","description":"Database object or table name exposed by the platform."},{"name":"resourceType","type":"string","description":"SQL resource type."},{"name":"requestMode","type":"string","description":"Shared, Update, Exclusive, Bulk Update or Unknown; language-neutral."},{"name":"requestStatus","type":"string","description":"Granted, Converting, Waiting or Unknown; language-neutral."},{"name":"userName","type":"string","description":"User exposed by the platform; may be empty."},{"name":"sqlSessionId","type":"integer","description":"SQL session ID; may be zero when unavailable."},{"name":"sessionId","type":"integer","description":"BC session ID; may be zero when unavailable."},{"name":"alObjectId","type":"integer","description":"AL object ID exposed by the platform."},{"name":"alObjectName","type":"string","description":"AL object name exposed by the platform."},{"name":"waitDurationMs","type":"null","description":"Unavailable: the public table has no per-lock wait duration."}]},{"name":"count","type":"integer","description":"Number of returned rows."},{"name":"truncated","type":"boolean","description":"More rows existed than maxCount."},{"name":"waitDurationAvailable","type":"boolean","description":"Always false on the supported public table."}]}');
        exit(true);
    end;

    /// <summary>Declares access, input and platform availability errors.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        Errors.ReadFrom('[{"code":"PermissionDenied","when":"The CSP gate refuses the user or the user cannot read Database Locks.","fix":"Ask an administrator for CSP access and permission to read database diagnostics."},{"code":"InvalidParameter","when":"maxCount is not a JSON integer from 1 to 1000.","fix":"Omit maxCount or send an integer from 1 to 1000."},{"code":"PreconditionFailed","when":"The platform refuses or cannot expose the database-lock snapshot.","fix":"Ask an administrator to check the Database Locks page and platform availability; retry later."}]');
        Gate.AddUnknownParameterError(Errors);
        exit(true);
    end;

    /// <summary>Declares a read with no business-data writes or permission elevation.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"read","changes":"None. Reads only the Database Locks virtual table; never changes business data, releases locks or stops sessions.","idempotent":true,"permissionSet":"BIFROST CSP ori or BIFROST CSPFull ori","preconditions":["The shared CSP gate permits the caller.","The caller can read Database Locks and the platform exposes the snapshot."]}');
        exit(true);
    end;

    /// <summary>The app adds no meters.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>No dependency on another diagnostics message type.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        exit(true);
    end;

    /// <summary>Describes the diagnostic workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.DatabaseLocks.Get","purpose":"Inspect the current locks and correlate the session IDs with the Database Locks page."}],"text":"Read the snapshot while investigating blocking. Repeat for a fresh snapshot; this operation never releases a lock."}');
        exit(true);
    end;

    /// <summary>Shows a valid empty snapshot.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Read current locks","request":{"type":"CSP.DatabaseLocks.Get","data":{"maxCount":100}},"response":{"status":"Success","locks":[],"count":0,"truncated":false,"waitDurationAvailable":false}}]');
        exit(true);
    end;

    /// <summary>Provides localized runtime help.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := OverviewTxt;
        exit(true);
    end;

    /// <summary>Explains snapshot and platform limits in the current language.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := NotesTxt;
        exit(true);
    end;

    var
        LimitErr: Label 'maxCount must be a JSON integer from 1 to 1000.', Comment = 'is-IS=maxCount verður að vera JSON-heiltala frá 1 til 1000.';
        LimitExpectedTxt: Label 'An integer from 1 to 1000.', Comment = 'is-IS=Heiltala frá 1 til 1000.';
        LimitNextStepTxt: Label 'Omit maxCount or send an integer from 1 to 1000.', Comment = 'is-IS=Slepptu maxCount eða sendu heiltölu frá 1 til 1000.';
        PermissionErr: Label 'You do not have permission to read database locks.', Comment = 'is-IS=Þú hefur ekki heimild til að lesa gagnagrunnslæsingar.';
        PermissionExpectedTxt: Label 'Read permission on Database Locks.', Comment = 'is-IS=Lesheimild á gagnagrunnslæsingar.';
        PermissionNextStepTxt: Label 'Ask an administrator to grant access to database diagnostics, then repeat the call.', Comment = 'is-IS=Biddu stjórnanda um að veita aðgang að greiningu gagnagrunns og endurtaktu kallið.';
        UnavailableErr: Label 'The platform could not provide a database-lock snapshot.', Comment = 'is-IS=Ekki tókst að sækja stöðumynd af gagnagrunnslæsingum frá kerfinu.';
        AvailableExpectedTxt: Label 'A platform that exposes Database Locks to the calling user.', Comment = 'is-IS=Kerfi sem veitir notandanum aðgang að gagnagrunnslæsingum.';
        AvailableNextStepTxt: Label 'Ask an administrator to check the Database Locks page and platform availability, then retry later.', Comment = 'is-IS=Biddu stjórnanda um að athuga síðuna Gagnagrunnslæsingar og aðgengi kerfisins og reyndu aftur síðar.';
        OverviewTxt: Label 'Read current database locks for support diagnostics. Returns the database object, lock mode and status, user and session IDs. No business record values are read or returned. Send {} or {"maxCount":100}.', Comment = 'is-IS=Les núverandi gagnagrunnslæsingar fyrir bilanagreiningu stoðþjónustu. Skilar gagnagrunnshlut, læsingarham og stöðu, notanda og auðkennum setu. Engin viðskiptagögn eru lesin eða birt. Sendu {} eða {"maxCount":100}.';
        NotesTxt: Label 'This is a changing snapshot, not a blocking wait or a history. Empty locks is a valid success. truncated means more rows existed than maxCount; repeated calls are new snapshots, not pages. BC 28 exposes no per-lock wait duration: waitDurationMs is null and waitDurationAvailable is false. Transaction IDs are strings to preserve 64-bit precision. SQL statements and locked record values are never returned. SaaS and on-premises use the same public virtual table; when the platform refuses the read, the response is PreconditionFailed. The app never elevates permissions.', Comment = 'is-IS=Þetta er breytileg stöðumynd, ekki bið eða ferill. Tómur locks-listi er gilt svar. truncated merkir að fleiri færslur voru til en maxCount; endurtekin köll sækja nýja stöðumynd, ekki næstu síðu. BC 28 birtir ekki biðtíma hverrar læsingar: waitDurationMs er null og waitDurationAvailable er false. Auðkenni færslna eru strengir til að varðveita 64 bita nákvæmni. SQL-fyrirspurnir og gildi læstra gagna eru aldrei birt. SaaS og staðbundin kerfi nota sömu opinberu sýndartöflu; ef kerfið hafnar lestri er svarið PreconditionFailed. Forritið hækkar aldrei aðgangsheimildir.';
}

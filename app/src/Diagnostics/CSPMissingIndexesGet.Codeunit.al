namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Diagnostics;

/// <summary>
/// CSP.MissingIndexes.Get. Reads the SQL missing-index suggestions that Business Central shows on the
/// Database Missing Indexes page (virtual table 2000000236), sorted by estimated benefit.
/// Suggestions only: the type never creates an index and never writes. Only Support/CSP users see and run it.
/// </summary>
codeunit 73741138 "CSP Missing Indexes Get ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentEntitlements = X;
    InherentPermissions = X;
    Permissions = tabledata "Database Missing Indexes" = r;

    var
        TableNameTok: Label 'tableName', Locked = true;
        ExtensionIdTok: Label 'extensionId', Locked = true;
        TopTok: Label 'top', Locked = true;
        PermissionSetTok: Label 'BIFROST CSPRead ori', Locked = true;
        DescriptionLbl: Label 'Returns the SQL missing-index suggestions from the Database Missing Indexes page, sorted by estimated benefit. Support/CSP users only.', MaxLength = 250, Comment = 'is-IS=Skilar tillögum SQL um vantandi vísa af síðunni Vantandi vísar gagnagrunns, raðað eftir áætluðum ávinningi. Aðeins fyrir stoðþjónustu/CSP-notendur.';
        KeywordsLbl: Label 'missing index, SQL index, index suggestion, performance, slow, database, diagnostics, support, CSP', Comment = 'is-IS=vantandi vísir, SQL-vísir, tillaga að vísi, afköst, hægvirkt, gagnagrunnur, greining, stoðþjónusta, CSP';
        SelectionLbl: Label 'Use it to find which tables would gain most from a new key. It only reads suggestions; adding a key is a code change in the app that owns the table.', Comment = 'is-IS=Notaðu hana til að finna hvaða töflur myndu græða mest á nýjum lykli. Hún les aðeins tillögur; nýr lykill er kóðabreyting í appinu sem á töfluna.';
        OverviewLbl: Label 'Reads the missing-index suggestions that SQL Server has collected for this environment, the same data as the Database Missing Indexes page in Business Central. Each row names the table, the extension that owns it, the equality, inequality and include columns of the suggested index, how often queries would have used it (seeks and scans), the average query cost and impact, and the estimated benefit. Rows are sorted by estimated benefit, highest first, and the top parameter limits how many are returned. tableName and extensionId narrow the list.', Comment = 'is-IS=Les tillögur um vantandi vísa sem SQL Server hefur safnað fyrir þetta umhverfi, sömu gögn og síðan Vantandi vísar gagnagrunns sýnir í Business Central. Hver lína nefnir töfluna, viðbótina sem á hana, jafnaðar-, ójafnaðar- og viðbótardálka tillögðu vísisins, hve oft fyrirspurnir hefðu notað hann (leitir og skannanir), meðalkostnað og meðaláhrif fyrirspurna, og áætlaðan ávinning. Línum er raðað eftir áætluðum ávinningi, hæsta fyrst, og færibreytan top takmarkar hve margar eru skilaðar. tableName og extensionId þrengja listann.';
        NotesLbl: Label 'Read only and idempotent: nothing is inserted, modified or deleted, and no index is created. A new key is a code change in the app that owns the table. The suggestions come from SQL Server and are reset when the database restarts, so an empty list is a valid answer. The type is hidden from Discovery and refused with PermissionDenied for users who are not Support/CSP users. The response holds table and column names only, never data values. Unknown request keys are refused before anything is read.', Comment = 'is-IS=Eingöngu lestur og endurtekið: engu er bætt við, breytt eða eytt og enginn vísir er stofnaður. Nýr lykill er kóðabreyting í appinu sem á töfluna. Tillögurnar koma frá SQL Server og núllstillast þegar gagnagrunnurinn endurræsist, svo tómur listi er gilt svar. Tegundin er falin í Discovery og hafnað með PermissionDenied fyrir notendur sem eru ekki stoðþjónustu/CSP-notendur. Svarið inniheldur aðeins nöfn taflna og dálka, aldrei gagnagildi. Óþekktum lyklum beiðni er hafnað áður en nokkuð er lesið.';
        UnknownKeyErr: Label 'Parameter ''%1'' is not declared by this message type. Nothing was read.', Comment = '%1 = parameter name||is-IS=Færibreytan ''%1'' er ekki skilgreind fyrir þessa skilaboðategund. Ekkert var lesið.';
        UnknownKeyWhenLbl: Label 'The request contains a key other than tableName, extensionId or top.', Comment = 'is-IS=Beiðnin inniheldur annan lykil en tableName, extensionId eða top.';
        UnknownKeyFixLbl: Label 'Remove the unknown key. The declared parameters are listed by Help.Implementation.Get.', Comment = 'is-IS=Fjarlægðu óþekkta lykilinn. Skilgreindar færibreytur eru taldar upp af Help.Implementation.Get.';
        KnownKeysExpectedLbl: Label 'tableName, extensionId or top', Comment = 'is-IS=tableName, extensionId eða top';
        InvalidFormatErr: Label 'The value of %1 has the wrong JSON type or format.', Comment = '%1 = parameter name||is-IS=Gildi %1 er af rangri JSON-gerð eða sniði.';
        InvalidFormatWhenLbl: Label 'tableName is not text, extensionId is not a GUID, or top is not a whole number.', Comment = 'is-IS=tableName er ekki texti, extensionId er ekki GUID, eða top er ekki heiltala.';
        InvalidFormatFixLbl: Label 'Send tableName as text, extensionId as a GUID and top as a whole number.', Comment = 'is-IS=Sendu tableName sem texta, extensionId sem GUID og top sem heiltölu.';
        TextExpectedLbl: Label 'text of at most 128 characters', Comment = 'is-IS=texti sem er í mesta lagi 128 stafir';
        GuidExpectedLbl: Label 'a GUID, for example 437dbf0e-84ff-417a-965d-ed2bb9650972', Comment = 'is-IS=GUID, til dæmis 437dbf0e-84ff-417a-965d-ed2bb9650972';
        TopExpectedLbl: Label 'a whole number from 1 to 1000', Comment = 'is-IS=heiltala frá 1 til 1000';
        TableNameTooLongErr: Label 'tableName is longer than 128 characters.', Comment = 'is-IS=tableName er lengra en 128 stafir.';
        TableNameTooLongWhenLbl: Label 'tableName has more than 128 characters.', Comment = 'is-IS=tableName hefur fleiri en 128 stafi.';
        TableNameTooLongFixLbl: Label 'Send part of the table name, at most 128 characters.', Comment = 'is-IS=Sendu hluta af heiti töflunnar, í mesta lagi 128 stafi.';
        TopOutOfRangeErr: Label 'top must be from 1 to 1000. The value %1 is outside that range.', Comment = '%1 = the value sent||is-IS=top verður að vera frá 1 til 1000. Gildið %1 er utan þess bils.';
        TopOutOfRangeWhenLbl: Label 'top is less than 1 or more than 1000.', Comment = 'is-IS=top er minna en 1 eða meira en 1000.';
        TopOutOfRangeFixLbl: Label 'Send top from 1 to 1000, or leave it out to get the 100 suggestions with the highest benefit.', Comment = 'is-IS=Sendu top frá 1 til 1000, eða slepptu henni til að fá þær 100 tillögur sem hafa mestan ávinning.';
        PermissionDeniedErr: Label 'You do not have read permission for Database Missing Indexes.', Comment = 'is-IS=Þú hefur ekki lesheimild á Vantandi vísa gagnagrunns.';
        PermissionDeniedWhenLbl: Label 'The caller is a Support/CSP user but cannot read the Database Missing Indexes virtual table.', Comment = 'is-IS=Kallandinn er stoðþjónustu/CSP-notandi en getur ekki lesið sýndartöfluna Vantandi vísar gagnagrunns.';
        PermissionDeniedFixLbl: Label 'Ask a user administrator to assign the permission set BIFROST CSPRead ori (or BIFROST CSPFull ori) to your user, then repeat the call.', Comment = 'is-IS=Biddu notendastjóra um að úthluta heimildasamstæðunni BIFROST CSPRead ori (eða BIFROST CSPFull ori) á notandann þinn og endurtaktu kallið.';
        NotCspWhenLbl: Label 'The caller does not hold BIFROST CSP ori or BIFROST CSPFull ori.', Comment = 'is-IS=Kallandinn hefur ekki BIFROST CSP ori eða BIFROST CSPFull ori.';
        NotCspFixLbl: Label 'Ask a user administrator to assign the permission set BIFROST CSP ori (or BIFROST CSPFull ori) to your user, then repeat the call.', Comment = 'is-IS=Biddu notendastjóra um að úthluta heimildasamstæðunni BIFROST CSP ori (eða BIFROST CSPFull ori) á notandann þinn og endurtaktu kallið.';
        NotExposedErr: Label 'Business Central could not read the missing-index suggestions: %1', Comment = '%1 = the platform error||is-IS=Business Central gat ekki lesið tillögur um vantandi vísa: %1';
        NotExposedWhenLbl: Label 'The platform does not expose the SQL missing-index data here, for example when the database login lacks VIEW SERVER STATE on-premises.', Comment = 'is-IS=Kerfið birtir ekki gögn SQL um vantandi vísa hér, til dæmis þegar innskráning gagnagrunns hefur ekki VIEW SERVER STATE á staðbundnu kerfi.';
        NotExposedFixLbl: Label 'Open the Database Missing Indexes page in Business Central to check whether the data is available, or ask the database administrator for VIEW SERVER STATE on-premises.', Comment = 'is-IS=Opnaðu síðuna Vantandi vísar gagnagrunns í Business Central til að athuga hvort gögnin séu aðgengileg, eða biddu gagnagrunnsstjóra um VIEW SERVER STATE á staðbundnu kerfi.';

    /// <summary>Visible in Discovery only for Support/CSP users (CSP Gate ori).</summary>
    procedure IsEnabled(): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        exit(CspGate.IsEnabled(GateSession.Get()));
    end;

    /// <summary>The virtual table this type reads.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(Database::"Database Missing Indexes");
    end;

    /// <summary>Short description shown in the message type catalogue.</summary>
    procedure GetDescription(): Text[250]
    begin
        exit(DescriptionLbl);
    end;

    /// <summary>Search words for the catalogue, in the session language.</summary>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>When to choose this type.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(SelectionLbl);
    end;

    /// <summary>The call takes optional filters in data and does not use the envelope subject.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
    begin
        Subject.Add('use', 'notUsed');
        Subject.Add('description', 'The envelope subject is not used. Filters are optional keys under data.');
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', false);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'application/json');
        exit(true);
    end;

    /// <summary>No single record is targeted; the whole suggestion list is read.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Optional request parameters under data.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Parameters.Add(ContractMgt.Parameter(TableNameTok, 'string', false, 'Part of the table name, case-insensitive. Only suggestions whose table name contains it are returned. At most 128 characters.'));
        Parameters.Add(ContractMgt.Parameter(ExtensionIdTok, 'string', false, 'GUID of the extension that owns the table. Only suggestions for that extension''s tables are returned.'));
        Parameters.Add(ContractMgt.Parameter(TopTok, 'integer', false, 'How many suggestions to return, highest estimated benefit first. From 1 to 1000. Default 100.'));
        exit(true);
    end;

    /// <summary>Success response: counts and one object per suggestion.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
        IndexFields: JsonArray;
        IndexesField: JsonObject;
    begin
        Response.Add('contentType', 'application/json');
        Fields.Add(ContractMgt.ResponseField('status', 'string', 'Success.'));
        Fields.Add(ContractMgt.ResponseField('totalCount', 'integer', 'Number of suggestions that match the filters.'));
        Fields.Add(ContractMgt.ResponseField('count', 'integer', 'Number of suggestions returned in indexes. At most top.'));
        Fields.Add(ContractMgt.ResponseField('truncated', 'boolean', 'True when totalCount is larger than count, so top cut the list.'));
        IndexFields.Add(ContractMgt.ResponseField('indexHandle', 'integer', 'SQL Server''s handle of the suggestion.'));
        IndexFields.Add(ContractMgt.ResponseField('tableName', 'string', 'Table the index is suggested for.'));
        IndexFields.Add(ContractMgt.ResponseField('extensionId', 'string', 'GUID of the extension that owns the table.'));
        IndexFields.Add(ContractMgt.ResponseField('equalityColumns', 'string', 'Columns used in equality predicates (=).'));
        IndexFields.Add(ContractMgt.ResponseField('inequalityColumns', 'string', 'Columns used in other predicates (<, >, <>).'));
        IndexFields.Add(ContractMgt.ResponseField('includeColumns', 'string', 'Columns the query also reads, suggested as included columns.'));
        IndexFields.Add(ContractMgt.ResponseField('statement', 'string', 'SQL table the suggestion applies to, as SQL Server names it.'));
        IndexFields.Add(ContractMgt.ResponseField('userSeeks', 'integer', 'Seeks that would have used the index.'));
        IndexFields.Add(ContractMgt.ResponseField('userScans', 'integer', 'Scans that would have used the index.'));
        IndexFields.Add(ContractMgt.ResponseField('averageTotalUserCost', 'number', 'Average cost of the queries that would gain.'));
        IndexFields.Add(ContractMgt.ResponseField('averageUserImpact', 'number', 'Average percent of that cost the index would save.'));
        IndexFields.Add(ContractMgt.ResponseField('estimatedBenefit', 'number', 'Estimated benefit as Business Central calculates it. The list is sorted by this value, highest first.'));
        IndexesField := ContractMgt.ResponseField('indexes', 'array', 'Suggestions, highest estimated benefit first.');
        IndexesField.Add('children', IndexFields);
        Fields.Add(IndexesField);
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Refusals this type returns. Codes are Foundation error codes.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, NotCspWhenLbl, NotCspFixLbl));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, PermissionDeniedErr, PermissionDeniedWhenLbl, PermissionDeniedFixLbl));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownKeyErr, UnknownKeyWhenLbl, UnknownKeyFixLbl));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, InvalidFormatErr, InvalidFormatWhenLbl, InvalidFormatFixLbl));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, TableNameTooLongErr, TableNameTooLongWhenLbl, TableNameTooLongFixLbl));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, TopOutOfRangeErr, TopOutOfRangeWhenLbl, TopOutOfRangeFixLbl));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::BusinessCentralError, NotExposedErr, NotExposedWhenLbl, NotExposedFixLbl));
        exit(true);
    end;

    /// <summary>Read-only effect.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Preconditions: JsonArray;
    begin
        Preconditions.Add('The caller is a Support/CSP user: holds BIFROST CSP ori or BIFROST CSPFull ori.');
        Preconditions.Add('The caller can read the Database Missing Indexes virtual table (BIFROST CSPRead ori, included in BIFROST CSPFull ori).');
        Effect.Add('effect', 'read');
        Effect.Add('changes', 'Nothing is inserted, modified or deleted, and no index is created.');
        Effect.Add('idempotent', true);
        Effect.Add('permissionSet', PermissionSetTok);
        Effect.Add('preconditions', Preconditions);
        exit(true);
    end;

    /// <summary>This app adds no meter of its own.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>No sibling type reads the same data.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>No multi-step workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>One example with a CRONUS-style table.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        Example: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
        Index: JsonObject;
        Indexes: JsonArray;
    begin
        Request.Add(TableNameTok, 'Sales Line');
        Request.Add(TopTok, 1);
        Response.Add('status', 'Success');
        Response.Add('totalCount', 2);
        Response.Add('count', 1);
        Response.Add('truncated', true);
        Index.Add('indexHandle', 1207);
        Index.Add('tableName', 'Sales Line');
        Index.Add('extensionId', '437dbf0e-84ff-417a-965d-ed2bb9650972');
        Index.Add('equalityColumns', '[Document Type], [Sell-to Customer No_]');
        Index.Add('inequalityColumns', '[Shipment Date]');
        Index.Add('includeColumns', '[Outstanding Quantity]');
        Index.Add('statement', '[CRONUS].[dbo].[CRONUS International Ltd_$Sales Line$437dbf0e-84ff-417a-965d-ed2bb9650972]');
        Index.Add('userSeeks', 412);
        Index.Add('userScans', 0);
        Index.Add('averageTotalUserCost', 1.84);
        Index.Add('averageUserImpact', 92.5);
        Index.Add('estimatedBenefit', 701.5);
        Indexes.Add(Index);
        Response.Add('indexes', Indexes);
        Example.Add('title', 'Read the best suggestion for the Sales Line table');
        Example.Add('request', Request);
        Example.Add('response', Response);
        Examples.Add(Example);
        exit(true);
    end;

    /// <summary>What the type does.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := OverviewLbl;
        exit(true);
    end;

    /// <summary>Edge cases a caller should know.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := NotesLbl;
        exit(true);
    end;

    /// <summary>The answer leaves Business Central. The call writes nothing.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit(Enum::"Msg Direction ori"::Outbound);
    end;

    /// <summary>Gate, then read the suggestions into the response. Refusals are status Error.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        CspGate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if CspGate.RefuseIfNotCsp(Argument, GateSession.Get()) then
            exit;
        ReadMissingIndexes(Argument);
    end;

    local procedure ReadMissingIndexes(var Argument: Record "Message Argument ori")
    var
        DatabaseMissingIndexes: Record "Database Missing Indexes";
        RequestJson: JsonObject;
        Indexes: JsonArray;
        Benefits: List of [Decimal];
        Result: JsonObject;
        TableNameFilter: Text;
        ExtensionIdFilter: Guid;
        HasExtensionId: Boolean;
        Top: Integer;
        TotalCount: Integer;
    begin
        RequestJson := Argument.GetRequestJson();
        if RefuseUnknownKeys(RequestJson, Argument) then
            exit;
        if not ReadTableName(RequestJson, Argument, TableNameFilter) then
            exit;
        if not ReadExtensionId(RequestJson, Argument, ExtensionIdFilter, HasExtensionId) then
            exit;
        if not ReadTop(RequestJson, Argument, Top) then
            exit;
        if not DatabaseMissingIndexes.ReadPermission() then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PermissionDenied, PermissionDeniedErr, '', '', PermissionSetTok, PermissionDeniedFixLbl);
            exit;
        end;

        ClearLastError();
        if not TryCollect(TableNameFilter.ToLower(), ExtensionIdFilter, HasExtensionId, Top, Indexes, Benefits, TotalCount) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::BusinessCentralError, StrSubstNo(NotExposedErr, GetLastErrorText()), '', '', '', NotExposedFixLbl);
            exit;
        end;

        Result.Add('status', 'Success');
        Result.Add('totalCount', TotalCount);
        Result.Add('count', Indexes.Count());
        Result.Add('truncated', TotalCount > Indexes.Count());
        Result.Add('indexes', Indexes);
        Argument.SetResponseJson(Result);
    end;

    [TryFunction]
    local procedure TryCollect(TableNameFilter: Text; ExtensionIdFilter: Guid; HasExtensionId: Boolean; Top: Integer; var Indexes: JsonArray; var Benefits: List of [Decimal]; var TotalCount: Integer)
    var
        DatabaseMissingIndexes: Record "Database Missing Indexes";
    begin
        TotalCount := 0;
        if not DatabaseMissingIndexes.FindSet() then
            exit;
        repeat
            if Matches(DatabaseMissingIndexes, TableNameFilter, ExtensionIdFilter, HasExtensionId) then begin
                TotalCount += 1;
                InsertSorted(DatabaseMissingIndexes, Top, Indexes, Benefits);
            end;
        until DatabaseMissingIndexes.Next() = 0;
    end;

    local procedure Matches(var DatabaseMissingIndexes: Record "Database Missing Indexes"; TableNameFilter: Text; ExtensionIdFilter: Guid; HasExtensionId: Boolean): Boolean
    begin
        if HasExtensionId then
            if DatabaseMissingIndexes."Extension Id" <> ExtensionIdFilter then
                exit(false);
        if TableNameFilter = '' then
            exit(true);
        exit(DatabaseMissingIndexes."Table Name".ToLower().Contains(TableNameFilter));
    end;

    /// <summary>Keeps at most Top rows, sorted by estimated benefit, highest first. Equal benefits keep read order.</summary>
    local procedure InsertSorted(var DatabaseMissingIndexes: Record "Database Missing Indexes"; Top: Integer; var Indexes: JsonArray; var Benefits: List of [Decimal])
    var
        Position: Integer;
        Benefit: Decimal;
    begin
        Benefit := DatabaseMissingIndexes."Estimated Benefit";
        // AL does not short-circuit 'and', so the bounds check and the List.Get must stay separate.
        Position := Benefits.Count();
        while Position > 0 do
            if Benefits.Get(Position) < Benefit then
                Position -= 1
            else
                break;
        if Position >= Top then
            exit;
        if Position = Benefits.Count() then begin
            Benefits.Add(Benefit);
            Indexes.Add(ToJson(DatabaseMissingIndexes));
        end else begin
            Benefits.Insert(Position + 1, Benefit);
            Indexes.Insert(Position, ToJson(DatabaseMissingIndexes));
        end;
        if Benefits.Count() > Top then begin
            Benefits.RemoveAt(Benefits.Count());
            Indexes.RemoveAt(Indexes.Count() - 1);
        end;
    end;

    local procedure ToJson(var DatabaseMissingIndexes: Record "Database Missing Indexes") Index: JsonObject
    begin
        Index.Add('indexHandle', DatabaseMissingIndexes."Index Handle");
        Index.Add('tableName', DatabaseMissingIndexes."Table Name");
        Index.Add('extensionId', Format(DatabaseMissingIndexes."Extension Id", 0, 4).ToLower());
        Index.Add('equalityColumns', DatabaseMissingIndexes."Index Equality Columns");
        Index.Add('inequalityColumns', DatabaseMissingIndexes."Index Inequality Columns");
        Index.Add('includeColumns', DatabaseMissingIndexes."Index Include Columns");
        Index.Add('statement', DatabaseMissingIndexes.Statement);
        Index.Add('userSeeks', DatabaseMissingIndexes."User Seeks");
        Index.Add('userScans', DatabaseMissingIndexes."User Scans");
        Index.Add('averageTotalUserCost', DatabaseMissingIndexes."Average Total User Cost");
        Index.Add('averageUserImpact', DatabaseMissingIndexes."Average User Impact");
        Index.Add('estimatedBenefit', DatabaseMissingIndexes."Estimated Benefit");
    end;

    local procedure RefuseUnknownKeys(RequestJson: JsonObject; var Argument: Record "Message Argument ori"): Boolean
    var
        RequestKey: Text;
    begin
        foreach RequestKey in RequestJson.Keys() do
            if not (RequestKey in [TableNameTok, ExtensionIdTok, TopTok]) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::UnknownParameter, StrSubstNo(UnknownKeyErr, RequestKey), RequestKey, '', KnownKeysExpectedLbl, UnknownKeyFixLbl);
                exit(true);
            end;
        exit(false);
    end;

    local procedure ReadTableName(RequestJson: JsonObject; var Argument: Record "Message Argument ori"; var TableNameFilter: Text): Boolean
    var
        Token: JsonToken;
    begin
        TableNameFilter := '';
        if not RequestJson.Get(TableNameTok, Token) then
            exit(true);
        if IsNull(Token) then
            exit(true);
        if not IsTextValue(Token) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidFormatErr, TableNameTok), TableNameTok, Format(Token), TextExpectedLbl, InvalidFormatFixLbl);
            exit(false);
        end;
        TableNameFilter := Token.AsValue().AsText().Trim();
        if StrLen(TableNameFilter) > 128 then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, TableNameTooLongErr, TableNameTok, CopyStr(TableNameFilter, 1, 250), TextExpectedLbl, TableNameTooLongFixLbl);
            exit(false);
        end;
        exit(true);
    end;

    local procedure ReadExtensionId(RequestJson: JsonObject; var Argument: Record "Message Argument ori"; var ExtensionIdFilter: Guid; var HasExtensionId: Boolean): Boolean
    var
        Token: JsonToken;
        ExtensionIdText: Text;
    begin
        HasExtensionId := false;
        if not RequestJson.Get(ExtensionIdTok, Token) then
            exit(true);
        if IsNull(Token) then
            exit(true);
        if IsTextValue(Token) then
            ExtensionIdText := Token.AsValue().AsText().Trim();
        if ExtensionIdText = '' then
            exit(RefuseGuid(Argument, Format(Token)));
        if not Evaluate(ExtensionIdFilter, ExtensionIdText) then
            exit(RefuseGuid(Argument, ExtensionIdText));
        HasExtensionId := true;
        exit(true);
    end;

    local procedure RefuseGuid(var Argument: Record "Message Argument ori"; Received: Text): Boolean
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidFormatErr, ExtensionIdTok), ExtensionIdTok, CopyStr(Received, 1, 250), GuidExpectedLbl, InvalidFormatFixLbl);
        exit(false);
    end;

    local procedure ReadTop(RequestJson: JsonObject; var Argument: Record "Message Argument ori"; var Top: Integer): Boolean
    var
        Token: JsonToken;
        TopDecimal: Decimal;
    begin
        Top := 100;
        if not RequestJson.Get(TopTok, Token) then
            exit(true);
        if IsNull(Token) then
            exit(true);
        if not TryReadNumber(Token, TopDecimal) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidFormatErr, TopTok), TopTok, Format(Token), TopExpectedLbl, InvalidFormatFixLbl);
            exit(false);
        end;
        if TopDecimal <> Round(TopDecimal, 1) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidFormatErr, TopTok), TopTok, Format(Token), TopExpectedLbl, InvalidFormatFixLbl);
            exit(false);
        end;
        if (TopDecimal < 1) or (TopDecimal > 1000) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, StrSubstNo(TopOutOfRangeErr, Format(Token)), TopTok, Format(Token), TopExpectedLbl, TopOutOfRangeFixLbl);
            exit(false);
        end;
        Top := TopDecimal;
        exit(true);
    end;

    [TryFunction]
    local procedure TryReadNumber(Token: JsonToken; var Value: Decimal)
    begin
        // A JSON string such as "5" is a format error: AsDecimal would convert it, so check the raw form first.
        if IsTextValue(Token) then
            Error('');
        Value := Token.AsValue().AsDecimal();
    end;

    local procedure IsNull(Token: JsonToken): Boolean
    begin
        if not Token.IsValue() then
            exit(false);
        exit(Token.AsValue().IsNull());
    end;

    local procedure IsTextValue(Token: JsonToken): Boolean
    var
        Raw: Text;
    begin
        if not Token.IsValue() then
            exit(false);
        Token.WriteTo(Raw);
        exit(Raw.StartsWith('"'));
    end;
}

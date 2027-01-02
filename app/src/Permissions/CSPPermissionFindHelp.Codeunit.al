namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Bilingual calling contract for the permission-set reverse lookup.</summary>
codeunit 73741152 "CSP Permission Find Help ori"
{
    Access = Internal;

    var
        OverviewTxt: Label 'Find permission sets for an object and required operations, or parse an English or Icelandic permission error. The result is a read-only recommendation; it never grants permissions.', Comment = 'is-IS=Finndu heimildasamstæður fyrir hlut og nauðsynlegar aðgerðir, eða greindu heimildavillu á ensku eða íslensku. Niðurstaðan er aðeins tillaga; hún veitir aldrei heimildir.';
        ObjectTypeTxt: Label 'TableData, Table, Page, Report, Codeunit, XMLport, Query or System. Required without errorText.', Comment = 'is-IS=TableData, Table, Page, Report, Codeunit, XMLport, Query eða System. Áskilið án errorText.';
        ObjectIdTxt: Label 'Positive existing object ID. Supply exactly one of objectId and objectName.', Comment = 'is-IS=Jákvætt auðkenni hlutar sem er til. Tilgreindu annaðhvort objectId eða objectName.';
        ObjectNameTxt: Label 'Exact AL object name within objectType, not a filter or translated caption.', Comment = 'is-IS=Nákvæmt AL-heiti hlutar innan objectType, ekki sía eða þýddur titill.';
        PermissionTxt: Label 'One operation, a comma-separated string, or an array: read, insert, modify, delete, execute. Non-TableData objects accept execute only. Required without errorText.', Locked = true;
        ErrorTextTxt: Label 'Instead of object fields and permission: error text ending in TableData 18 Customer: Read, or TableData 18 Viðskiptamaður: Lesa. For insert: TableData 18 Customer: Insert, or TableData 18 Viðskiptamaður: Setja inn. Table, Page, Report and Codeunit errors accept Execute/Keyra. Maximum 4096 characters. Unrecognized text is refused.', Comment = 'is-IS=Í stað hlutareita og permission: villutexti sem endar á TableData 18 Customer: Read eða TableData 18 Viðskiptamaður: Lesa. Fyrir innsetningu: TableData 18 Customer: Insert eða TableData 18 Viðskiptamaður: Setja inn. Villur fyrir Table, Page, Report og Codeunit samþykkja Execute/Keyra. Hámark 4096 stafir. Óþekktum texta er hafnað.';
        ScopeTxt: Label 'Optional system, extension or tenant. Extension means System scope with an app ID. Omission includes all.', Comment = 'is-IS=Valfrjálst system, extension eða tenant. Extension merkir System-gildissvið með forritsauðkenni. Sé því sleppt eru öll tekin með.';
        AppTxt: Label 'Optional exact app GUID, including the empty GUID for non-app sets.', Comment = 'is-IS=Valfrjálst nákvæmt GUID-auðkenni forrits, þar á meðal tómt GUID fyrir heimildasamstæður án forrits.';
        TakeTxt: Label 'Page size 1..100; default 20. Paging applies to the combined ranked direct and indirect collections.', Comment = 'is-IS=Síðustærð 1..100; sjálfgefið 20. Síðuskipting gildir um sameinaðan raðaðan lista beinna og óbeinna heimilda.';
        SkipTxt: Label 'Number of ranked candidates to skip, 0..1000000; default 0.', Comment = 'is-IS=Fjöldi raðaðra tillagna sem sleppt er, 0..1000000; sjálfgefið 0.';
        UserTxt: Label 'Optional user name or user security id. Marks candidates the user already has (alreadyAssigned), adds the shared CSP.EffectivePermissions.Check diagnosis per requested permission and, when access is missing, a CSP.AccessControl.Prepare proposal for the best candidate. Nothing is staged or written.', Comment = 'is-IS=Valfrjálst notandanafn eða öryggiskenni notanda. Merkir tillögur sem notandinn hefur nú þegar (alreadyAssigned), bætir við sameiginlegri greiningu CSP.EffectivePermissions.Check fyrir hverja umbeðna heimild og, ef aðgang vantar, tillögu að CSP.AccessControl.Prepare fyrir bestu tillöguna. Engu er breytt eða það undirbúið.';
        CompanyTxt: Label 'Optional company name for the user diagnosis; defaults to the current company. Requires user.', Comment = 'is-IS=Valfrjálst heiti fyrirtækis fyrir greiningu notandans; sjálfgefið er núverandi fyrirtæki. Krefst user.';
        SetsTxt: Label 'Direct candidates with roleId, name, scope, app id/name/publisher, grantingEntries with include/exclude paths and Direct/Indirect/None permissions, excluded, objectCount, broad and effectivePermissions.', Comment = 'is-IS=Beinar tillögur með roleId, name, scope, auðkenni/heiti/útgefanda forrits, grantingEntries með slóðum innifalinna/undanskilinna samstæðna og Direct/Indirect/None heimildum, excluded, objectCount, broad og effectivePermissions.';
        IndirectTxt: Label 'Candidates requiring indirect access for at least one requested operation. These permit access through authorized code, not direct user access.', Comment = 'is-IS=Tillögur sem krefjast óbeins aðgangs fyrir að minnsta kosti eina umbeðna aðgerð. Þær heimila aðgang gegnum heimilaðan kóða, ekki beinan aðgang notanda.';
        ParsedTxt: Label 'Resolved objectType, objectId, objectName and canonical permissions.', Comment = 'is-IS=Greind objectType, objectId, objectName og stöðluð permissions.';
        PartialTxt: Label 'True when a source cannot be read or a relation tree exceeds the traversal bound; notAvailable identifies the missing source. Incomplete results are not proof that no grant exists.', Comment = 'is-IS=Satt þegar ekki er hægt að lesa uppruna eða venslatré fer yfir leitarmörk; notAvailable tilgreinir upprunann sem vantar. Ófullkomnar niðurstöður sanna ekki að heimild sé engin.';
        NotesTxt: Label 'SUPER and SECURITY are flagged and ranked last. Non-excluded direct grants precede indirect grants; exact operations precede extra rights, then object count and the object app. Object count is an indicator: wildcard entries count all objects of that type and can overlap exact entries. Include paths are bounded to 32 levels and cycles mark partial. Scope+appId+roleId identifies a set. Source security-filter values are never disclosed. Results reflect a live snapshot. User-specific diagnosis reuses CSP.EffectivePermissions.Check. Proposals contain a CSP.AccessControl.Prepare request; Find never stages or applies it.', Comment = 'is-IS=SUPER og SECURITY eru merkt og raðast síðast. Beinar heimildir sem eru ekki undanskildar koma á undan óbeinum; nákvæmar aðgerðir koma á undan umframheimildum, síðan fjöldi hluta og forrit hlutarins. Fjöldi hluta er vísbending: algildar færslur telja alla hluti af gerðinni og geta skarast við nákvæmar færslur. Slóðir eru takmarkaðar við 32 stig og hringir merkja partial. Scope+appId+roleId auðkennir heimildasamstæðu. Gildi öryggissía eru aldrei birt. Niðurstöður endurspegla núverandi stöðu. Greining fyrir notanda endurnýtir CSP.EffectivePermissions.Check. Tillögur innihalda CSP.AccessControl.Prepare-beiðni; Find undirbýr hana aldrei né framkvæmir.';
        InvalidTxt: Label 'Invalid input. Use the documented object/permission or errorText shape and parameter bounds.', Comment = 'is-IS=Ógilt inntak. Notaðu skjalfest form object/permission eða errorText og mörk færibreyta.';
        MissingWhenTxt: Label 'errorText is not sent, and objectType, both objectId and objectName, or permission is missing.', Locked = true;
        MissingFixTxt: Label 'Send objectType, one of objectId and objectName, and permission; or send only errorText.', Locked = true;
        NotFoundWhenTxt: Label 'The user in user or the company in company does not exist. For a company, parameter in the answer is companyName.', Locked = true;
        NotFoundFixTxt: Label 'Use an existing user name or user security id in user, and an existing company name in company.', Locked = true;
        AdminErrorTok: Label 'Microsoft admin permission error', Locked = true;
        AdminWhenTxt: Label 'Caller cannot manage users and requests another user.', Locked = true;
        AdminFixTxt: Label 'Ask a SUPER or SECURITY administrator, or check your own permissions.', Locked = true;
        GateTxt: Label 'The caller must pass CSP Gate ori using an approved CSP role or all-companies SUPER. Source access uses existing caller permissions.', Comment = 'is-IS=Notandi verður að standast CSP Gate ori með samþykktu CSP-hlutverki eða SUPER fyrir öll fyrirtæki. Uppruni er lesinn með núverandi heimildum notandans.';
        EffectTxt: Label 'Reads permission metadata only. Does not change users, assignments, staging, licences or business data.', Comment = 'is-IS=Les aðeins lýsigögn heimilda. Breytir ekki notendum, úthlutunum, undirbúnum breytingum, leyfum eða viðskiptagögnum.';
        WorkflowTxt: Label 'Inspect narrow direct candidates and their exclusions before requesting a separately reviewed staged grant.', Comment = 'is-IS=Skoðaðu þröngar beinar tillögur og undanþágur þeirra áður en óskað er eftir sérstaklega yfirfarinni undirbúinni úthlutun.';
        ExampleTxt: Label 'Find Customer table read permission sets', Comment = 'is-IS=Finna heimildasamstæður með lesheimild á viðskiptamannatöflu';

    /// <summary>Documents the JSON request envelope.</summary>
    procedure GetEnvelope(MessageType: Enum "Message Type ori"; var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"notUsed"},"dataRequired":true,"version":"1.0","contentType":"application/json"}');
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>No subject target is used.</summary>
    procedure GetTarget(MessageType: Enum "Message Type ori"; var Target: JsonArray): Boolean
    begin
        Clear(Target);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Describes the accepted request parameters in the session language.</summary>
    procedure GetParameters(MessageType: Enum "Message Type ori"; var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Parameters.Add(ContractMgt.Parameter('objectType', 'string', false, ObjectTypeTxt));
        Parameters.Add(ContractMgt.Parameter('objectId', 'integer', false, ObjectIdTxt));
        Parameters.Add(ContractMgt.Parameter('objectName', 'string', false, ObjectNameTxt));
        Parameters.Add(ContractMgt.Parameter('permission', 'string or array', false, PermissionTxt));
        Parameters.Add(ContractMgt.Parameter('errorText', 'string', false, ErrorTextTxt));
        Parameters.Add(ContractMgt.Parameter('scope', 'string', false, ScopeTxt));
        Parameters.Add(ContractMgt.Parameter('appId', 'string', false, AppTxt));
        Parameters.Add(ContractMgt.Parameter('take', 'integer', false, TakeTxt));
        Parameters.Add(ContractMgt.Parameter('skip', 'integer', false, SkipTxt));
        Parameters.Add(ContractMgt.Parameter('user', 'string', false, UserTxt));
        Parameters.Add(ContractMgt.Parameter('company', 'string', false, CompanyTxt));
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Describes both candidate collections and completeness markers.</summary>
    procedure GetResponse(MessageType: Enum "Message Type ori"; var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        AddField(Fields, 'parsed', 'object', ParsedTxt);
        AddField(Fields, 'permissionSets', 'array', SetsTxt);
        AddField(Fields, 'indirectPermissionSets', 'array', IndirectTxt);
        AddField(Fields, 'partial', 'boolean', PartialTxt);
        AddField(Fields, 'notAvailable', 'array', PartialTxt);
        AddField(Fields, 'count', 'integer', TakeTxt);
        AddField(Fields, 'totalCount', 'integer', SetsTxt);
        AddField(Fields, 'hasMore', 'boolean', TakeTxt);
        AddField(Fields, 'nextSkip', 'integer', SkipTxt);
        AddField(Fields, 'user', 'object', UserTxt);
        AddField(Fields, 'allowed', 'boolean', UserTxt);
        AddField(Fields, 'diagnosis', 'array', UserTxt);
        AddField(Fields, 'missingReasons', 'array', UserTxt);
        AddField(Fields, 'proposal', 'object', UserTxt);
        Response.Add('contentType', 'application/json');
        Response.Add('fields', Fields);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Documents structured validation and gate failures.</summary>
    procedure GetErrors(MessageType: Enum "Message Type ori"; var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
        Entry: JsonObject;
    begin
        Entry.Add('code', 'InvalidParameter');
        Entry.Add('when', InvalidTxt);
        Entry.Add('fix', InvalidTxt);
        Errors.Add(Entry);
        Clear(Entry);
        Entry.Add('code', 'MissingParameter');
        Entry.Add('when', MissingWhenTxt);
        Entry.Add('fix', MissingFixTxt);
        Errors.Add(Entry);
        Clear(Entry);
        Entry.Add('code', 'PermissionDenied');
        Entry.Add('when', GateTxt);
        Entry.Add('fix', GateTxt);
        Errors.Add(Entry);
        Clear(Entry);
        Entry.Add('error', AdminErrorTok);
        Entry.Add('when', AdminWhenTxt);
        Entry.Add('fix', AdminFixTxt);
        Errors.Add(Entry);
        Clear(Entry);
        Entry.Add('code', 'RecordNotFound');
        Entry.Add('when', NotFoundWhenTxt);
        Entry.Add('fix', NotFoundFixTxt);
        Errors.Add(Entry);
        Gate.AddUnknownParameterError(Errors);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Declares the read-only effect.</summary>
    procedure GetEffect(MessageType: Enum "Message Type ori"; var Effect: JsonObject): Boolean
    begin
        Effect.Add('effect', 'read');
        Effect.Add('changes', EffectTxt);
        Effect.Add('idempotent', true);
        Effect.Add('permissionSet', GateTxt);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>No additional meters.</summary>
    procedure GetMetering(MessageType: Enum "Message Type ori"; var Metering: JsonObject): Boolean
    begin
        Clear(Metering);
        exit(MessageType.AsInteger() = 0);
    end;

    /// <summary>Points to existing effective permission and staged grant messages.</summary>
    procedure GetRelated(MessageType: Enum "Message Type ori"; var Related: JsonArray): Boolean
    var
        Entry: JsonObject;
    begin
        Entry.Add('name', 'CSP.UserPermissions.Get');
        Entry.Add('useInsteadWhen', ParsedTxt);
        Related.Add(Entry);
        Clear(Entry);
        Entry.Add('name', 'CSP.AccessControl.Prepare');
        Entry.Add('useInsteadWhen', WorkflowTxt);
        Related.Add(Entry);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Explains the separately authorized grant workflow.</summary>
    procedure GetWorkflow(MessageType: Enum "Message Type ori"; var Workflow: JsonObject): Boolean
    begin
        Workflow.Add('text', WorkflowTxt);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Shows a complete minimal request.</summary>
    procedure GetExamples(MessageType: Enum "Message Type ori"; var Examples: JsonArray): Boolean
    var
        Example: JsonObject;
        Request: JsonObject;
    begin
        Request.ReadFrom('{"type":"CSP.PermissionSets.Find","version":"1.0","data":{"objectType":"TableData","objectId":18,"permission":"read","take":20}}');
        Example.Add('title', ExampleTxt);
        Example.Add('request', Request);
        Examples.Add(Example);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Explains when to use the lookup.</summary>
    procedure GetOverview(MessageType: Enum "Message Type ori"; var Overview: Text): Boolean
    begin
        Overview := OverviewTxt;
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Documents ordering, source privacy, indirect grants and traversal bounds.</summary>
    procedure GetNotes(MessageType: Enum "Message Type ori"; var Notes: Text): Boolean
    begin
        Notes := NotesTxt;
        exit(MessageType.AsInteger() <> 0);
    end;

    local procedure AddField(var Fields: JsonArray; Name: Text; TypeName: Text; Description: Text)
    var
        Entry: JsonObject;
    begin
        Entry.Add('name', Name);
        Entry.Add('type', TypeName);
        Entry.Add('description', Description);
        Fields.Add(Entry);
    end;
}

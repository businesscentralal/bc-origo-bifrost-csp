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
        ParsedTxt: Label 'Resolved objectType, objectId, objectName and canonical permissions.', Comment = 'is-IS=Greind objectType, objectId, objectName og stöðluð permissions.';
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

    /// <summary>Describes the candidates, the user diagnosis and the completeness markers, in English in every language.</summary>
    procedure GetResponse(MessageType: Enum "Message Type ori"; var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        AddParent(Fields, 'parsed', 'object', 'The object and the operations that were looked up, also when they came from errorText.', ParsedFields());
        AddParent(Fields, 'permissionSets', 'array', 'Permission sets on this page that grant every requested operation directly, best match first. Sets in which an exclusion removes the right are included, with excluded true.', CandidateFields());
        AddParent(Fields, 'indirectPermissionSets', 'array', 'Permission sets on this page that grant at least one requested operation only indirectly: through code that has the right, not directly to the user. The fields are the same as in permissionSets.', CandidateFields());
        AddField(Fields, 'count', 'integer', 'Number of permission sets on this page, in permissionSets and indirectPermissionSets together.');
        AddField(Fields, 'totalCount', 'integer', 'Number of permission sets found on all pages.');
        AddField(Fields, 'hasMore', 'boolean', 'True when there are more permission sets after this page.');
        AddField(Fields, 'nextSkip', 'integer', 'Only when hasMore is true: the skip value that reads the next page.');
        AddField(Fields, 'partial', 'boolean', 'True when a source could not be read or a tree of included sets was too deep. An incomplete result is not proof that no permission set grants the right.');
        AddParent(Fields, 'notAvailable', 'array', 'The sources or values that are missing. Empty when partial is false.', NotAvailableFields());
        AddParent(Fields, 'user', 'object', 'Only when user is sent: the user the diagnosis is for.', UserFields());
        AddField(Fields, 'allowed', 'boolean', 'Only when user is sent: true when the user has every requested operation directly in the company.');
        AddParent(Fields, 'diagnosis', 'array', 'Only when user is sent: one entry for each requested operation, as CSP.EffectivePermissions.Check explains it.', DiagnosisFields());
        AddParent(Fields, 'missingReasons', 'array', 'Only when user is sent: the reasons from diagnosis for the operations that are not allowed, each once. Empty when allowed is true.', ReasonFields());
        AddParent(Fields, 'proposal', 'object', 'Only when user is sent, allowed is false and permissionSets on this page has a set to propose: one that is not excluded, broad or already assigned. A request to grant the best such set. Nothing is staged.', ProposalFields());
        Response.Add('contentType', 'application/json');
        Response.Add('fields', Fields);
        exit(MessageType.AsInteger() <> 0);
    end;

    // The fields of parsed.
    local procedure ParsedFields() Children: JsonArray
    begin
        AddField(Children, 'objectType', 'string', 'Object type: TableData, Table, Page, Report, Codeunit, XMLport, Query or System.');
        AddField(Children, 'objectId', 'integer', 'ID of the object.');
        AddField(Children, 'objectName', 'string', 'AL name of the object.');
        AddField(Children, 'permissions', 'array', 'The requested operations as text: read, insert, modify, delete or execute.');
    end;

    // The fields of one candidate in permissionSets or indirectPermissionSets.
    local procedure CandidateFields() Children: JsonArray
    begin
        AddField(Children, 'roleId', 'string', 'ID of the permission set.');
        AddField(Children, 'name', 'string', 'Name of the permission set.');
        AddField(Children, 'scope', 'string', 'System for a set that comes with an app or the platform, Tenant for a set created in this environment.');
        AddParent(Children, 'app', 'object', 'The app that owns the permission set.', AppFields());
        AddParent(Children, 'grantingEntries', 'array', 'The permission lines that concern a requested operation on the object, in this set and in the sets it includes or excludes.', EntryFields());
        AddField(Children, 'excluded', 'boolean', 'True when the set has a matching line but an exclusion removes the right, so that assigning the set does not grant it.');
        AddField(Children, 'indirectOnly', 'boolean', 'True when at least one requested operation is granted only indirectly.');
        AddField(Children, 'objectCount', 'integer', 'Indicator of how wide the set is: its permission lines, where a line for all objects counts every object of that type.');
        AddField(Children, 'broad', 'boolean', 'True for SUPER and SECURITY, which are ranked last.');
        AddParent(Children, 'effectivePermissions', 'object', 'What the set grants on the object after inclusions and exclusions.', RightFields());
        AddField(Children, 'alreadyAssigned', 'boolean', 'Only when user is sent: true when the user already has the set for the company, directly or from another source in diagnosis.');
    end;

    // The fields of app.
    local procedure AppFields() Children: JsonArray
    begin
        AddField(Children, 'id', 'string', 'ID of the app; an all-zero GUID when no app owns the permission set.');
        AddField(Children, 'name', 'string', 'Name of the app; empty when no app owns the permission set.');
        AddField(Children, 'publisher', 'string', 'Publisher of the app; empty when no app owns the permission set. Absent when it cannot be read; notAvailable then lists app.publisher.');
    end;

    // The fields of one entry in grantingEntries.
    local procedure EntryFields() Children: JsonArray
    begin
        AddField(Children, 'objectId', 'integer', 'Object ID on the permission line; 0 when the line covers all objects of the type.');
        AddField(Children, 'wildcard', 'boolean', 'True when the line covers all objects of the type.');
        AddField(Children, 'excluded', 'boolean', 'True when the line, or the way the set is included, removes rights instead of granting them.');
        AddParent(Children, 'path', 'array', 'The permission sets from the candidate down to the set that has the line. One entry when the candidate has the line itself.', PathFields());
        AddParent(Children, 'permissions', 'object', 'The rights on the permission line.', RightFields());
    end;

    // The fields of one permission set in path.
    local procedure PathFields() Children: JsonArray
    begin
        AddField(Children, 'roleId', 'string', 'ID of the permission set.');
        AddField(Children, 'appId', 'string', 'ID of the app that owns the permission set; an all-zero GUID when no app owns it.');
        AddField(Children, 'scope', 'string', 'System or Tenant.');
        AddField(Children, 'excluded', 'boolean', 'True when the set is reached through an exclusion.');
    end;

    // One field for each operation.
    local procedure RightFields() Children: JsonArray
    begin
        AddField(Children, 'read', 'string', 'Read right: Direct, Indirect or None.');
        AddField(Children, 'insert', 'string', 'Insert right: Direct, Indirect or None.');
        AddField(Children, 'modify', 'string', 'Modify right: Direct, Indirect or None.');
        AddField(Children, 'delete', 'string', 'Delete right: Direct, Indirect or None.');
        AddField(Children, 'execute', 'string', 'Execute right: Direct, Indirect or None.');
    end;

    // The fields of user.
    local procedure UserFields() Children: JsonArray
    begin
        AddField(Children, 'userSecurityId', 'string', 'Security ID of the user.');
        AddField(Children, 'userName', 'string', 'User name.');
        AddField(Children, 'companyName', 'string', 'Company the diagnosis is for: the company sent, or the current company.');
    end;

    // The fields of one entry in diagnosis; the same values as in CSP.EffectivePermissions.Check.
    local procedure DiagnosisFields() Children: JsonArray
    begin
        AddField(Children, 'permission', 'string', 'The operation this entry is about: read, insert, modify, delete or execute.');
        AddField(Children, 'effectiveRight', 'string', 'The right the user has in the company: Yes, Indirect or None.');
        AddField(Children, 'allowed', 'boolean', 'True only when effectiveRight is Yes.');
        AddField(Children, 'indirectOnly', 'boolean', 'True when effectiveRight is Indirect: only through code that has the right.');
        AddParent(Children, 'grantingSources', 'array', 'The sources that give the user the right. Empty when there are none.', SourceFields());
        AddParent(Children, 'reasons', 'array', 'Why access is missing or limited. Empty when nothing limits it.', ReasonFields());
        AddParent(Children, 'suggestedFix', 'object', 'Only when allowed is false: what can give the user the right.', FixFields());
        AddField(Children, 'partial', 'boolean', 'True when exclusions could not be read, so that reasons can be incomplete.');
    end;

    // The fields of one entry in grantingSources.
    local procedure SourceFields() Children: JsonArray
    begin
        AddField(Children, 'source', 'string', 'PermissionSet, Entitlement, SecurityGroup or Inherent.');
        AddField(Children, 'permissionSet', 'string', 'ID of the permission set or entitlement; can be empty for an inherent right.');
        AddField(Children, 'permissionSetType', 'string', 'UserDefined, Extension or System.');
        AddField(Children, 'appId', 'string', 'ID of the app that owns the source; an all-zero GUID when no app owns it.');
        AddField(Children, 'right', 'string', 'The right this source gives: Yes or Indirect.');
        AddField(Children, 'hasSecurityFilter', 'boolean', 'True when the source limits the records with a security filter. The filter itself is never returned.');
    end;

    // The fields of one reason, in diagnosis and in missingReasons.
    local procedure ReasonFields() Children: JsonArray
    begin
        AddField(Children, 'reason', 'string', 'MissingPermission, ExcludeEntry, SecurityFilter or Entitlement.');
        AddField(Children, 'permissionSet', 'string', 'The permission set that removes the right when reason is ExcludeEntry; empty otherwise.');
        AddField(Children, 'detail', 'string', 'Explanation for people, in the language of the call. Do not parse it; read reason.');
    end;

    // The fields of suggestedFix.
    local procedure FixFields() Children: JsonArray
    begin
        AddField(Children, 'action', 'string', 'AssignPermissionSet, EditPermissionSet or ReviewEntitlement.');
        AddField(Children, 'detail', 'string', 'Explanation for people, in the language of the call. Do not parse it; read action.');
        AddField(Children, 'messageType', 'string', 'Only when action is AssignPermissionSet: CSP.AccessControl.Prepare.');
        AddParent(Children, 'request', 'object', 'Only when action is AssignPermissionSet: a request template for messageType. Fill in roleId before you send it.', RequestFields(false));
    end;

    // The fields of proposal.
    local procedure ProposalFields() Children: JsonArray
    begin
        AddField(Children, 'messageType', 'string', 'The message type that takes the request: CSP.AccessControl.Prepare.');
        AddParent(Children, 'request', 'object', 'The data to send to messageType.', RequestFields(true));
        AddField(Children, 'detail', 'string', 'Explanation for people, in the language of the call.');
    end;

    // The fields of a CSP.AccessControl.Prepare request; only the proposal has chosen a permission set.
    local procedure RequestFields(WithSet: Boolean) Children: JsonArray
    begin
        AddField(Children, 'action', 'string', 'Always Add.');
        AddField(Children, 'userSecurityId', 'string', 'Security ID of the user who gets the permission set.');
        AddField(Children, 'companyName', 'string', 'Company of the assignment.');
        if not WithSet then begin
            AddField(Children, 'roleId', 'string', 'Always empty: choose the permission set yourself.');
            exit;
        end;
        AddField(Children, 'roleId', 'string', 'ID of the proposed permission set.');
        AddField(Children, 'scope', 'string', 'Scope of the proposed permission set: System or Tenant.');
        AddField(Children, 'appId', 'string', 'ID of the app that owns the proposed permission set; an all-zero GUID when no app owns it.');
    end;

    // The fields of one entry in notAvailable; here path is text, unlike path in grantingEntries.
    local procedure NotAvailableFields() Children: JsonArray
    begin
        AddField(Children, 'path', 'string', 'Name of the source or field that is missing, as text: for example permissionSets, grantingEntries, tenantPermissions or app.publisher.');
        AddField(Children, 'reason', 'string', 'Stable English reason code: PermissionDenied, SourceReadFailed, CycleOrDepthLimit or NotAvailable.');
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

    local procedure AddParent(var Fields: JsonArray; Name: Text; JsonType: Text; Description: Text; Children: JsonArray)
    var
        ResponseField: JsonObject;
    begin
        ResponseField.Add('name', Name);
        ResponseField.Add('type', JsonType);
        ResponseField.Add('description', Description);
        ResponseField.Add('children', Children);
        Fields.Add(ResponseField);
    end;
}

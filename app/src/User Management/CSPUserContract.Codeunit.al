namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Bilingual contracts shared by the three approved user reads.</summary>
codeunit 73741105 "CSP User Contract ori"
{
    Access = Internal;

    var
        SubjectTxt: Label 'Not used. Supply user selectors and filters in data.', Comment = 'is-IS=Ekki notað. Settu notandaval og síur í data.';
        PageSizeTxt: Label 'Maximum users, 1..200; default 50.', Comment = 'is-IS=Hámarksfjöldi notenda, 1..200; sjálfgefið 50.';
        CursorTxt: Label 'Exclusive user security GUID from nextCursor. Preserve filters between pages. Ordered by the BC User Security ID key. Changes are not a snapshot.', Comment = 'is-IS=Síðasta GUID-öryggisauðkenni úr nextCursor, undanskilið. Haltu síum óbreyttum milli síðna. Röðun er eftir öryggisauðkenni í BC. Niðurstaðan er ekki stöðumynd.';
        CompanyTxt: Label 'Existing company, maximum 30 characters. Match direct permission assignments for that company or all companies. Activity and settings are read in the current company.', Comment = 'is-IS=Fyrirtæki sem er til, að hámarki 30 stafir. Velur beinar heimildaúthlutanir fyrir það fyrirtæki eða öll fyrirtæki. Virkni og stillingar eru lesnar í núverandi fyrirtæki.';
        SearchTxt: Label 'Case-insensitive literal substring in user name, full name or authentication email; maximum 250 characters.', Comment = 'is-IS=Bókstaflegur undirstrengur í notandanafni, fullu nafni eða auðkenningarnetfangi, án tillits til hástafa; að hámarki 250 stafir.';
        UserNameTxt: Label 'Exact user name, maximum 50 characters. Get requires this or userSecurityId; both must match when provided together.', Comment = 'is-IS=Nákvæmt notandanafn, að hámarki 50 stafir. Get krefst þess eða userSecurityId; bæði verða að passa þegar bæði eru gefin.';
        FullNameTxt: Label 'Case-insensitive literal substring of full name, maximum 80 characters.', Comment = 'is-IS=Bókstaflegur undirstrengur í fullu nafni, án tillits til hástafa; að hámarki 80 stafir.';
        EmailTxt: Label 'Exact authentication email, case-insensitive, maximum 250 characters.', Comment = 'is-IS=Nákvæmt auðkenningarnetfang, án tillits til hástafa, að hámarki 250 stafir.';
        StateTxt: Label 'Enabled or Disabled; empty means both.', Comment = 'is-IS=Enabled eða Disabled; tómt merkir bæði.';
        LicenseTxt: Label 'Stable English license option name, for example Full User, Limited User or Application.', Comment = 'is-IS=Stöðugt enskt heiti leyfisflokks, til dæmis Full User, Limited User eða Application.';
        PlanTxt: Label 'Exact plan GUID. Checks local assignment using the public Cloud API. No plan refresh or Graph call.', Comment = 'is-IS=Nákvæmt GUID-auðkenni áskriftar. Athugar staðbundna úthlutun með opinberu Cloud API. Engin uppfærsla áskrifta eða Graph-köll.';
        SuperTxt: Label 'True or false for a direct all-companies System SUPER assignment. Not an effective-permission or Entra administrator check.', Comment = 'is-IS=True eða false fyrir beina System SUPER-úthlutun í öllum fyrirtækjum. Ekki athugun á virkum heimildum eða Entra-stjórnanda.';
        SidTxt: Label 'User security GUID without braces. No credential fields are returned.', Comment = 'is-IS=GUID-öryggisauðkenni notanda án slaufusviga. Engum auðkennisleyndarmálum er skilað.';
        DaysTxt: Label 'Inactivity threshold, 1..36500 days, default 90. Compared with the same per-company login date as CSP.SuperUsers.Get (the previous sign-in). No previous recorded sign-in (never signed in, or only one sign-in) is dormant. An unreadable login date is never dormant.', Comment = 'is-IS=Mörk óvirkni, 1..36500 dagar, sjálfgefið 90. Borið saman við sömu innskráningardagsetningu fyrirtækis og CSP.SuperUsers.Get (fyrri innskráning). Engin skráð fyrri innskráning (aldrei skráð inn eða aðeins ein innskráning) telst óvirkni. Ólæsileg innskráningardagsetning telst aldrei óvirkni.';
        NoChangesTxt: Label 'Read only. No users, settings, permissions, login history or licenses are modified.', Comment = 'is-IS=Aðeins lestur. Notendum, stillingum, heimildum, innskráningarsögu eða leyfum er ekki breytt.';
        GateTxt: Label 'Requires CSP Gate ori and existing source read permissions; no source permissions are granted by these readers.', Comment = 'is-IS=Krefst CSP Gate ori og fyrirliggjandi lesheimilda á uppruna; þessir lesarar veita engar upprunaheimildir.';
        PartialTxt: Label 'partial and notAvailable report missing source areas and stable reason codes. Missing fields or empty lists are not proof of absence.', Comment = 'is-IS=partial og notAvailable sýna óaðgengilega uppruna og stöðuga ástæðukóða. Reitir sem vantar eða tómir listar sanna ekki að upplýsingar séu ekki til.';
        LoginNotesTxt: Label 'Users.Get and DormantUsers.Get read the same per-company login date as CSP.SuperUsers.Get: the previous recorded sign-in, returned as lastLoginDateTime. No previous recorded sign-in (never signed in, or only one sign-in) counts as dormant. When the login date cannot be read, the user is not dormant and notAvailable lists lastLogin with SourceReadFailed.', Comment = 'is-IS=Users.Get og DormantUsers.Get lesa sömu innskráningardagsetningu fyrirtækis og CSP.SuperUsers.Get: fyrri skráðu innskráningu, skilað sem lastLoginDateTime. Engin skráð fyrri innskráning (aldrei skráð inn eða aðeins ein innskráning) telst óvirkni. Ef ekki er hægt að lesa innskráningardagsetningu telst notandinn ekki óvirkur og notAvailable tilgreinir lastLogin með SourceReadFailed.';
        NotesTailTxt: Label 'Security-group membership would require an external identity lookup and is unavailable. Plans use the local read-only API and list recognized Essentials, Premium, Team Member, Device, External Accountant, Delegated Administrator, BC Administrator, Global Administrator and Microsoft 365 plan IDs. Plan names and enumeration of other plans are explicitly unavailable. The plan filter can check any supplied plan GUID. Company filtering uses direct assignments, not effective access through groups. Activity counts and approval setup refer to the current company. A missing settings or approval row yields an empty object. No price estimate is made. Application, group, device, agent, blank-name, SYSTEM and NT AUTHORITY accounts are excluded from dormant candidates. Other service accounts cannot reliably be distinguished from human accounts by local license type.', Comment = 'is-IS=Aðild að öryggishópum krefst ytri auðkennisfyrirspurnar og er óaðgengileg. Áskriftir nota staðbundið les-API og birta þekkt auðkenni Essentials, Premium, Team Member, Device, External Accountant, Delegated Administrator, BC Administrator, Global Administrator og Microsoft 365. Áskriftarheiti og upptalning annarra áskrifta eru sérstaklega merkt óaðgengileg. Áskriftarsían getur athugað hvaða gefna GUID-auðkenni sem er. Fyrirtækjasía notar beinar úthlutanir, ekki virkan aðgang gegnum hópa. Virknifjöldi og samþykktaruppsetning eiga við núverandi fyrirtæki. Vanti stillinga- eða samþykktarfærslu er skilað tómum hlut. Ekkert verð er áætlað. Application-, hópa-, tækja-, agent-, nafnlausir, SYSTEM- og NT AUTHORITY-reikningar eru undanskildir óvirknimati. Aðra þjónustureikninga er ekki hægt að greina örugglega frá mannlegum notendum með staðbundnum leyfisflokki.';
        StatusNoteTxt: Label 'Bifrost CSP reports its status through Help.Apps.Get, needs no setup and is ready once it is installed.', Locked = true;
        PermissionWhenTxt: Label 'The caller does not pass the shared CSP gate.', Comment = 'is-IS=Notandinn stenst ekki sameiginlega CSP-aðgangsprófun.';
        PermissionFixTxt: Label 'Use an approved CSP role or all-companies SUPER.', Comment = 'is-IS=Notaðu samþykkt CSP-hlutverk eða SUPER í öllum fyrirtækjum.';
        InvalidWhenTxt: Label 'A parameter type, value or bound is invalid.', Comment = 'is-IS=Gerð, gildi eða mörk færibreytu eru ógild.';
        InvalidFixTxt: Label 'Correct the request using the parameter contract.', Comment = 'is-IS=Leiðréttu beiðnina samkvæmt færibreytulýsingu.';
        MissingUserWhenTxt: Label 'Neither userName nor userSecurityId is sent, or userSecurityId is sent empty or null.', Locked = true;
        MissingUserFixTxt: Label 'Send userName or userSecurityId.', Locked = true;
        MissingSidWhenTxt: Label 'userSecurityId is sent empty or null.', Locked = true;
        MissingSidFixTxt: Label 'Send a user security GUID, or leave userSecurityId out.', Locked = true;
        FormatWhenTxt: Label 'userSecurityId is not a GUID, for example other text, an object or an array, or cursor or plan is text within its length limit that is not a GUID.', Locked = true;
        FormatFixTxt: Label 'Send a user security GUID in userSecurityId, the nextCursor value in cursor and a plan GUID in plan.', Locked = true;
        NotFoundWhenTxt: Label 'No user matches userName, userSecurityId and the other filters sent.', Locked = true;
        NotFoundFixTxt: Label 'Check the selector and the filters, for example with CSP.Users.List.', Locked = true;
        ExampleTxt: Label 'Read users', Comment = 'is-IS=Lesa notendur';
        WorkflowTxt: Label 'Inspect availability first. Use CSP.Sessions.Get with userId for sessions and CSP.UserPermissions.Get for effective permission details.', Comment = 'is-IS=Skoðaðu aðgengi fyrst. Notaðu CSP.Sessions.Get með userId fyrir lotur og CSP.UserPermissions.Get fyrir nákvæmar virkar heimildir.';

    /// <summary>Describes the envelope.</summary>
    procedure GetEnvelope(MessageType: Enum "Message Type ori"; var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
    begin
        Subject.Add('use', 'notUsed');
        Subject.Add('description', SubjectTxt);
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', false);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'application/json');
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>These reads do not require a target record.</summary>
    procedure GetTarget(MessageType: Enum "Message Type ori"; var Target: JsonArray): Boolean
    begin
        Clear(Target);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Describes supported paging, filtering and diagnostic parameters.</summary>
    procedure GetParameters(MessageType: Enum "Message Type ori"; var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Parameters.Add(ContractMgt.Parameter('top', 'integer', false, PageSizeTxt));
        Parameters.Add(ContractMgt.Parameter('cursor', 'string', false, CursorTxt));
        Parameters.Add(ContractMgt.Parameter('search', 'string', false, SearchTxt));
        Parameters.Add(ContractMgt.Parameter('userName', 'string', false, UserNameTxt));
        Parameters.Add(ContractMgt.Parameter('userSecurityId', 'string', false, SidTxt));
        Parameters.Add(ContractMgt.Parameter('fullName', 'string', false, FullNameTxt));
        Parameters.Add(ContractMgt.Parameter('authenticationEmail', 'string', false, EmailTxt));
        Parameters.Add(ContractMgt.Parameter('state', 'string', false, StateTxt));
        Parameters.Add(ContractMgt.Parameter('licenseType', 'string', false, LicenseTxt));
        Parameters.Add(ContractMgt.Parameter('plan', 'string', false, PlanTxt));
        Parameters.Add(ContractMgt.Parameter('company', 'string', false, CompanyTxt));
        Parameters.Add(ContractMgt.Parameter('isSuper', 'boolean', false, SuperTxt));
        Parameters.Add(ContractMgt.Parameter('days', 'integer', false, DaysTxt));
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Describes the exact returned field names and JSON types, in English in every language.</summary>
    procedure GetResponse(MessageType: Enum "Message Type ori"; var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        AddField(Fields, 'count', 'integer', 'Number of users in items.');
        AddField(Fields, 'partial', 'boolean', 'True when notAvailable has entries. Missing fields and empty lists are then not proof that nothing exists.');
        AddParent(Fields, 'notAvailable', 'array', 'What could not be read or is not exposed, one entry for each area. Empty when everything was read.', NotAvailableFields());
        // Users.Get stops at its first match, so it never has a next page.
        if MessageType = "Message Type ori"::"CSP.Users.Get" then
            AddField(Fields, 'hasMore', 'boolean', 'Always false for this type, which returns at most one user.')
        else begin
            AddField(Fields, 'hasMore', 'boolean', 'True when more users match after this page.');
            AddField(Fields, 'nextCursor', 'string', 'Only when hasMore is true: the security ID of the last user in items. Send it as cursor, with the same filters, to read the next page.');
        end;
        AddField(Fields, 'observedAt', 'string', 'Date and time of the read, in UTC.');
        AddField(Fields, 'company', 'string', 'Company in which the call ran. Activity and settings are read there.');
        if MessageType = "Message Type ori"::"CSP.DormantUsers.Get" then
            AddField(Fields, 'days', 'integer', 'Inactivity threshold in days that was used: the days sent, or 90.');
        AddParent(Fields, 'items', 'array', 'The users that match, ordered by security ID.', UserFields(MessageType));
        Response.Add('contentType', 'application/json');
        Response.Add('fields', Fields);
        exit(MessageType.AsInteger() <> 0);
    end;

    // The fields of one user in items.
    local procedure UserFields(MessageType: Enum "Message Type ori") Children: JsonArray
    begin
        AddField(Children, 'userSecurityId', 'string', 'Security ID of the user, a GUID without braces.');
        AddField(Children, 'userName', 'string', 'User name used to sign in.');
        AddField(Children, 'fullName', 'string', 'Full name of the user; empty when it is not filled in.');
        AddField(Children, 'contactEmail', 'string', 'Contact email address; empty when it is not filled in.');
        AddField(Children, 'authenticationEmail', 'string', 'Email address of the Microsoft Entra account; empty when it is not filled in.');
        AddField(Children, 'state', 'string', 'Enabled or Disabled.');
        AddField(Children, 'licenseType', 'string', 'License type of the user: Full User, Limited User, Device Only User, Windows Group, External User, External Administrator, External Accountant, Application, AAD Group, Agent or Unknown.');
        AddField(Children, 'serviceOrSystem', 'boolean', 'True for a user that is not treated as a person: an application, group, device or agent, a blank name, SYSTEM or NT AUTHORITY.');
        AddParent(Children, 'permissionSets', 'array', 'Permission sets assigned directly to the user, in every company. Absent when assignments cannot be read; notAvailable then lists permissionSets.', PermissionSetFields());
        AddField(Children, 'isSuper', 'boolean', 'True when SUPER is assigned directly for all companies. Absent when assignments cannot be read; notAvailable then lists permissionSets.');
        AddField(Children, 'plans', 'array', 'IDs (GUIDs as text) of the recognized plans assigned to the user. Names and other plans are not available. Empty also when plans cannot be read; notAvailable then lists plans.');
        // Users.List leaves the reader before the fields below are added.
        if MessageType = "Message Type ori"::"CSP.Users.List" then
            exit;
        AddParent(Children, 'settings', 'object', 'Personal settings of the user. An empty object when the user has no settings record. Absent when settings cannot be read; notAvailable then lists settings.', SettingsFields());
        AddField(Children, 'currentSessionsCount', 'integer', 'Number of sessions the user has now. Absent when sessions cannot be read; notAvailable then lists currentSessionsCount.');
        AddParent(Children, 'approvalSetup', 'object', 'Approval setup of the user in the current company. An empty object when the user has no User Setup record. Absent when it cannot be read; notAvailable then lists approvalSetup.', ApprovalFields());
        AddField(Children, 'lastLoginDateTime', 'string', 'Date and time of the previous recorded sign-in in the current company, in UTC. Absent when no previous sign-in is recorded or the date cannot be read; see loginHistoryKnown.');
        AddField(Children, 'loginHistoryKnown', 'boolean', 'True when the login date was read, also when no previous sign-in is recorded. False when it could not be read; notAvailable then lists lastLogin.');
        AddField(Children, 'licenseCostHint', 'string', 'Always ReviewAssignedPlansNoPriceEstimate: review the assigned plans; no price is estimated.');
    end;

    // The fields of one direct assignment.
    local procedure PermissionSetFields() Children: JsonArray
    begin
        AddField(Children, 'roleId', 'string', 'ID of the permission set.');
        AddField(Children, 'company', 'string', 'Company the assignment is for; empty means all companies.');
        AddField(Children, 'appId', 'string', 'ID of the app that owns the permission set; an all-zero GUID when no app owns it.');
        AddField(Children, 'scope', 'string', 'Number as text: 0 for a set that comes with an app or the platform, 1 for a set created in this environment.');
    end;

    // The fields of settings, present only when the user has a settings record.
    local procedure SettingsFields() Children: JsonArray
    begin
        AddField(Children, 'languageId', 'integer', 'Windows language ID, for example 1033 for English (United States) or 1039 for Icelandic; 0 when not chosen.');
        AddField(Children, 'localeId', 'integer', 'Windows locale ID for the region format; 0 when not chosen.');
        AddField(Children, 'timeZone', 'string', 'Windows time zone ID; empty when not chosen.');
        AddField(Children, 'profileId', 'string', 'ID of the profile (role) of the user; empty when not chosen.');
        AddField(Children, 'profileAppId', 'string', 'ID of the app that owns the profile; an all-zero GUID when no app is recorded.');
        AddField(Children, 'company', 'string', 'Company the user opens at sign-in; empty when not chosen.');
    end;

    // The fields of approvalSetup, present only when the user has a User Setup record.
    local procedure ApprovalFields() Children: JsonArray
    begin
        AddField(Children, 'approverId', 'string', 'User ID of the approver; empty when none is set.');
        AddField(Children, 'substitute', 'string', 'User ID of the substitute approver; empty when none is set.');
        AddField(Children, 'approvalAdministrator', 'boolean', 'True when the user is an approval administrator.');
    end;

    // The fields of one entry in notAvailable.
    local procedure NotAvailableFields() Children: JsonArray
    begin
        AddField(Children, 'area', 'string', 'The field or source that is missing, for example permissionSets, settings, lastLogin or securityGroups.');
        AddField(Children, 'reason', 'string', 'Stable English reason code: PermissionDenied, SourceReadFailed, NotExposedToCloudAL or ExternalLookupExcluded.');
    end;

    /// <summary>Describes input and access errors.</summary>
    procedure GetErrors(MessageType: Enum "Message Type ori"; var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Gate: Codeunit "CSP Gate ori";
        Entry: JsonObject;
    begin
        Entry.Add('code', 'PermissionDenied');
        Entry.Add('when', PermissionWhenTxt);
        Entry.Add('fix', PermissionFixTxt);
        Errors.Add(Entry);
        Clear(Entry);
        Entry.Add('code', 'InvalidParameter');
        Entry.Add('when', InvalidWhenTxt);
        Entry.Add('fix', InvalidFixTxt);
        Errors.Add(Entry);
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, FormatWhenTxt, FormatFixTxt));
        // All three reads answer MissingParameter for an empty or null userSecurityId. Only Get needs a selector,
        // so only its texts ask for one; only Get answers RecordNotFound.
        if MessageType = "Message Type ori"::"CSP.Users.Get" then begin
            Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::MissingParameter, MissingUserWhenTxt, MissingUserFixTxt));
            Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, NotFoundWhenTxt, NotFoundFixTxt));
        end else
            Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::MissingParameter, MissingSidWhenTxt, MissingSidFixTxt));
        Gate.AddUnknownParameterError(Errors);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Declares a read effect and the shared gate.</summary>
    procedure GetEffect(MessageType: Enum "Message Type ori"; var Effect: JsonObject): Boolean
    var
        Preconditions: JsonArray;
    begin
        Preconditions.Add(GateTxt);
        Effect.Add('effect', 'read');
        Effect.Add('changes', NoChangesTxt);
        Effect.Add('idempotent', true);
        Effect.Add('permissionSet', 'BIFROST CSP ori or all-companies SUPER');
        Effect.Add('preconditions', Preconditions);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Adds no app-specific metering.</summary>
    procedure GetMetering(MessageType: Enum "Message Type ori"; var Metering: JsonObject): Boolean
    begin
        Clear(Metering);
        exit(MessageType.AsInteger() = 0);
    end;

    /// <summary>Links to existing session and permission reads.</summary>
    procedure GetRelated(MessageType: Enum "Message Type ori"; var Related: JsonArray): Boolean
    var
        Entry: JsonObject;
    begin
        Entry.Add('name', 'CSP.Sessions.Get');
        Entry.Add('useInsteadWhen', WorkflowTxt);
        Related.Add(Entry);
        Clear(Entry);
        Entry.Add('name', 'CSP.UserPermissions.Get');
        Entry.Add('useInsteadWhen', WorkflowTxt);
        Related.Add(Entry);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Describes how to interpret the result.</summary>
    procedure GetWorkflow(MessageType: Enum "Message Type ori"; var Workflow: JsonObject): Boolean
    begin
        Workflow.Add('text', WorkflowTxt);
        exit(MessageType.AsInteger() <> 0);
    end;

    /// <summary>Provides a request example without environment-specific identifiers.</summary>
    procedure GetExamples(MessageType: Enum "Message Type ori"; var Examples: JsonArray): Boolean
    var
        Entry: JsonObject;
        Request: JsonObject;
        Data: JsonObject;
    begin
        if MessageType = "Message Type ori"::"CSP.Users.Get" then
            Data.Add('userName', 'DEMO')
        else
            Data.Add('top', 20);
        Request.Add('type', MessageType.Names().Get(MessageType.Ordinals().IndexOf(MessageType.AsInteger())));
        Request.Add('data', Data);
        Entry.Add('title', ExampleTxt);
        Entry.Add('request', Request);
        Examples.Add(Entry);
        exit(true);
    end;

    /// <summary>Returns the type's localized description and availability guidance.</summary>
    procedure GetOverview(MessageType: Enum "Message Type ori"; var Overview: Text): Boolean
    var
        Implementation: Interface "Msg Interface ori";
    begin
        Implementation := MessageType;
        Overview := Implementation.GetDescription() + ' ' + PartialTxt;
        exit(true);
    end;

    /// <summary>Documents ordering, permission gaps and limits.</summary>
    procedure GetNotes(MessageType: Enum "Message Type ori"; var Notes: Text): Boolean
    begin
        // Login guidance belongs to the detail types. List does not return lastLoginDateTime.
        // List is the type a caller starts with, so it names where the app reports its status.
        if MessageType = "Message Type ori"::"CSP.Users.List" then
            Notes := NotesTailTxt + ' ' + StatusNoteTxt
        else
            Notes := LoginNotesTxt + ' ' + NotesTailTxt;
        exit(MessageType.AsInteger() <> 0);
    end;

    local procedure AddField(var Fields: JsonArray; Name: Text; JsonType: Text; Description: Text)
    var
        ResponseField: JsonObject;
    begin
        ResponseField.Add('name', Name);
        ResponseField.Add('type', JsonType);
        ResponseField.Add('description', Description);
        Fields.Add(ResponseField);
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

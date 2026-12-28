namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Bilingual contracts shared by the seven read-only environment messages.</summary>
codeunit 73741140 "CSP Environment Contract ori"
{
    Access = Internal;

    var
        SubjectTxt: Label 'Not used. Supply filters in data.', Comment = 'is-IS=Ekki notað. Settu síur í data.';
        PageSizeTxt: Label 'Maximum rows per collection, 1..100; default 20.', Comment = 'is-IS=Hámarksfjöldi færslna í hverju safni, 1..100; sjálfgefið 20.';
        OffsetTxt: Label 'Rows to skip in each collection, 0..100000; default 0.', Comment = 'is-IS=Fjöldi færslna sem sleppt er í hverju safni, 0..100000; sjálfgefið 0.';
        CompanyTxt: Label 'Existing company name; defaults to the current company. Permissions are never elevated.', Comment = 'is-IS=Heiti fyrirtækis sem er til; sjálfgefið er núverandi fyrirtæki. Aðgangsheimildir eru aldrei auknar.';
        NoChangesTxt: Label 'Reads only. No business records, settings, permissions or licenses are changed.', Comment = 'is-IS=Aðeins lestur. Engum viðskiptafærslum, stillingum, heimildum eða leyfum er breytt.';
        GateTxt: Label 'CSP Gate ori must admit the calling user. Source tables are read using that user''s existing permissions.', Comment = 'is-IS=CSP Gate ori verður að heimila aðgang notandans. Upprunatöflur eru lesnar með núverandi heimildum hans.';
        PartialTxt: Label 'partial is true when a source or field is unavailable. notAvailable lists paths and stable reason codes; an empty collection is not proof that no records exist when partial is true.', Comment = 'is-IS=partial er satt þegar uppruni eða reitur er óaðgengilegur. notAvailable birtir slóðir og stöðuga ástæðukóða; tómt safn sannar ekki að engar færslur séu til þegar partial er satt.';
        NotesTxt: Label 'No Admin Center API calls. TableSizes returns an empty items collection with NotExposedToCloudAL because table-size sources are OnPrem or internal. Published but uninstalled apps and retention logs are also unavailable to this Cloud-target app. Times are UTC. Options and enum names are stable API values. Lists use primary-key order; table sizes use descending sizeKB then tableId. Pagination is not a snapshot: source changes can move rows. hasMore applies to any returned collection. The name filter also applies to app operation descriptions. A company applies only to company-specific sources. License limits and environment fields not exposed by AL are explicitly unavailable. Retention logs cannot reliably identify a policy''s last run. Missing feature update status means no status row. SourceReadFailed means the source could not be read; do not interpret it as an empty result.', Comment = 'is-IS=Engin köll í Admin Center API. TableSizes skilar tómu items-safni með NotExposedToCloudAL vegna þess að uppruni töflustærða er OnPrem eða innri. Útgefnar en óuppsettar viðbætur og varðveisluskrár eru einnig óaðgengilegar þessu Cloud-forriti. Tímar eru UTC. Heiti valkosta og upptalninga eru stöðug API-gildi. Listar raðast eftir aðallykli; töflustærðir eftir lækkandi sizeKB og tableId. Síðuskipting er ekki stöðumynd: breytingar geta fært færslur. hasMore á við hvaða safn sem er í svarinu. Heitissían á einnig við lýsingar uppsetningaraðgerða. Fyrirtæki á aðeins við fyrirtækjasértækan uppruna. Leyfismörk og umhverfisreitir sem AL birtir ekki eru sérstaklega merkt óaðgengileg. Varðveisluskrár geta ekki ákvarðað síðustu keyrslu reglu með vissu. Vanti dataUpdateStatus er engin stöðufærsla. SourceReadFailed merkir að ekki tókst að lesa uppruna; ekki túlka það sem tóma niðurstöðu.';
        PermissionWhenTxt: Label 'The calling user does not pass the shared CSP gate.', Comment = 'is-IS=Notandinn stenst ekki sameiginlega CSP-aðgangsprófun.';
        PermissionFixTxt: Label 'Ask an administrator for the approved CSP permission set or an all-companies SUPER assignment.', Comment = 'is-IS=Biddu stjórnanda um samþykkta CSP-heimildasamstæðu eða SUPER-úthlutun fyrir öll fyrirtæki.';
        InvalidWhenTxt: Label 'A parameter has the wrong type, exceeds its bounds, or names an invalid company.', Comment = 'is-IS=Færibreyta er af rangri gerð, utan marka eða nefnir ógilt fyrirtæki.';
        InvalidFixTxt: Label 'Use the types and bounds in parameters and repeat the call.', Comment = 'is-IS=Notaðu gerðir og mörk sem koma fram í parameters og endurtaktu kallið.';
        ExampleTxt: Label 'Read the first page', Comment = 'is-IS=Lesa fyrstu síðu';
        WorkflowTxt: Label 'Inspect the response and its availability markers before deciding on a separate staged change.', Comment = 'is-IS=Skoðaðu svarið og merkingar um aðgengi áður en ákvörðun er tekin um sérstaka undirbúna breytingu.';

        SingleObjectSubjectTxt: Label 'Not used. This type takes no filters.', Locked = true;
        NoEffectTopTxt: Label 'Integer 1..100. Accepted, has no effect on this type. An invalid value is refused.', Locked = true;
        NoEffectOffsetTxt: Label 'Integer 0..100000. Accepted, has no effect on this type. An invalid value is refused.', Locked = true;
        NoEffectCompanyTxt: Label 'Existing company name. Accepted, has no effect on this type: the answer is for the current company. An invalid value is refused.', Locked = true;
        NoEffectAnyCompanyTxt: Label 'Existing company name. Accepted, has no effect on this type. An invalid value is refused.', Locked = true;
        NoEffectFilterTxt: Label 'BC text filter. Accepted, has no effect on this type. An invalid value is refused.', Locked = true;
        AppsFilterTxt: Label 'BC text filter on the app name for items and on the description for operations.', Locked = true;
        CompaniesFilterTxt: Label 'BC text filter on the company name. The display name is returned but not searched.', Locked = true;
        FeaturesFilterTxt: Label 'BC text filter on the feature ID. The description is returned but not searched.', Locked = true;
        RetentionFilterTxt: Label 'BC text filter on the table name. Logs are not filtered.', Locked = true;
        PlansFilterTxt: Label 'BC text filter on the plan name.', Locked = true;
        FilterSyntaxTxt: Label 'Omitted or empty returns all rows, within top and offset. Text without wildcards must match the whole value. * matches any text. Upper and lower case can matter; a leading @ ignores case. Example: @*accel* matches every value that contains accel in any case.', Locked = true;
        SingleHasMoreTxt: Label 'Does not apply to a single object; always false.', Locked = true;
        SingleOffsetTxt: Label 'Does not apply to a single object; returns the offset sent, or 0.', Locked = true;
        SingleTopTxt: Label 'Does not apply to a single object; returns the top sent, or 20.', Locked = true;
        SingleExampleTxt: Label 'Read the environment', Locked = true;
        TableSizesExampleTxt: Label 'Read the availability of table sizes', Locked = true;

    /// <summary>Describes the envelope.</summary>
    procedure GetEnvelope(MessageType: Enum "Message Type ori"; var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
    begin
        Subject.Add('use', 'notUsed');
        if MessageType = "Message Type ori"::"CSP.Environment.Get" then
            Subject.Add('description', SingleObjectSubjectTxt)
        else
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
    begin
        // CSP.Environment.Get returns one object. The keys stay declared because released callers send them (issue 160).
        if MessageType = "Message Type ori"::"CSP.Environment.Get" then begin
            AddField(Parameters, 'top', 'integer', NoEffectTopTxt);
            AddField(Parameters, 'offset', 'integer', NoEffectOffsetTxt);
            AddField(Parameters, 'company', 'string', NoEffectCompanyTxt);
            AddField(Parameters, 'nameFilter', 'string', NoEffectFilterTxt);
            exit(true);
        end;
        // CSP.TableSizes.Get always returns an empty list, so none of the released keys has an effect (issue 171).
        if MessageType = "Message Type ori"::"CSP.TableSizes.Get" then begin
            AddField(Parameters, 'top', 'integer', NoEffectTopTxt);
            AddField(Parameters, 'offset', 'integer', NoEffectOffsetTxt);
            AddField(Parameters, 'company', 'string', NoEffectAnyCompanyTxt);
            AddField(Parameters, 'nameFilter', 'string', NoEffectFilterTxt);
            exit(true);
        end;
        AddField(Parameters, 'top', 'integer', PageSizeTxt);
        AddField(Parameters, 'offset', 'integer', OffsetTxt);
        // Plans and their users are shared by all companies, so company does not change the license answer (issue 171).
        if MessageType = "Message Type ori"::"CSP.License.Get" then
            AddField(Parameters, 'company', 'string', NoEffectAnyCompanyTxt)
        else
            AddField(Parameters, 'company', 'string', CompanyTxt);
        AddField(Parameters, 'nameFilter', 'string', GetNameFilterHelp(MessageType));
        exit(true);
    end;

    /// <summary>Describes the exact returned field names and JSON types.</summary>
    procedure GetResponse(MessageType: Enum "Message Type ori"; var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
        Children: JsonArray;
        Collection: JsonObject;
    begin
        AddField(Fields, 'partial', 'boolean', PartialTxt);
        AddField(Fields, 'notAvailable', 'array', PartialTxt);
        AddField(Fields, 'observedAt', 'string', 'UTC');
        if MessageType = "Message Type ori"::"CSP.Environment.Get" then begin
            AddField(Fields, 'hasMore', 'boolean', SingleHasMoreTxt);
            AddField(Fields, 'offset', 'integer', SingleOffsetTxt);
            AddField(Fields, 'top', 'integer', SingleTopTxt);
        end else begin
            AddField(Fields, 'hasMore', 'boolean', PageSizeTxt);
            AddField(Fields, 'offset', 'integer', OffsetTxt);
            AddField(Fields, 'top', 'integer', PageSizeTxt);
        end;
        AddSchema(Children, GetSchema(MessageType));
        if MessageType = "Message Type ori"::"CSP.Environment.Get" then begin
            Collection.Add('name', 'environment');
            Collection.Add('type', 'object');
        end else begin
            Collection.Add('name', 'items');
            Collection.Add('type', 'array');
        end;
        Collection.Add('children', Children);
        Fields.Add(Collection);
        if MessageType = "Message Type ori"::"CSP.Apps.List" then begin
            Clear(Children);
            AddSchema(Children, 'id:string;startedOn:string;operationType:string;status:string;description:string');
            Clear(Collection);
            Collection.Add('name', 'operations');
            Collection.Add('type', 'array');
            Collection.Add('children', Children);
            Fields.Add(Collection);
        end;
        if MessageType = "Message Type ori"::"CSP.RetentionPolicies.List" then begin
            Clear(Children);
            AddSchema(Children, 'entryNo:integer;message:string;createdAt:string;messageType:string');
            Clear(Collection);
            Collection.Add('name', 'logs');
            Collection.Add('type', 'array');
            Collection.Add('children', Children);
            Fields.Add(Collection);
        end;
        Response.Add('contentType', 'application/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Describes input and access errors.</summary>
    procedure GetErrors(MessageType: Enum "Message Type ori"; var Errors: JsonArray): Boolean
    var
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

    /// <summary>Links to the environment overview.</summary>
    procedure GetRelated(MessageType: Enum "Message Type ori"; var Related: JsonArray): Boolean
    var
        Entry: JsonObject;
    begin
        if MessageType <> "Message Type ori"::"CSP.Environment.Get" then begin
            Entry.Add('name', 'CSP.Environment.Get');
            Entry.Add('useInsteadWhen', WorkflowTxt);
            Related.Add(Entry);
        end;
        exit(true);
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
        Request.Add('type', MessageType.Names().Get(MessageType.Ordinals().IndexOf(MessageType.AsInteger())));
        case MessageType of
            "Message Type ori"::"CSP.Environment.Get":
                Entry.Add('title', SingleExampleTxt);
            "Message Type ori"::"CSP.TableSizes.Get":
                Entry.Add('title', TableSizesExampleTxt);
            else begin
                Data.Add('top', 20);
                Request.Add('data', Data);
                Entry.Add('title', ExampleTxt);
            end;
        end;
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
        Notes := NotesTxt;
        exit(MessageType.AsInteger() <> 0);
    end;

    local procedure GetNameFilterHelp(MessageType: Enum "Message Type ori"): Text
    begin
        // Each reader filters one field per collection (issue 166). Keep these texts in step with CSP Environment Reader ori.
        case MessageType of
            "Message Type ori"::"CSP.Apps.List":
                exit(AppsFilterTxt + ' ' + FilterSyntaxTxt);
            "Message Type ori"::"CSP.Companies.List":
                exit(CompaniesFilterTxt + ' ' + FilterSyntaxTxt);
            "Message Type ori"::"CSP.Features.List":
                exit(FeaturesFilterTxt + ' ' + FilterSyntaxTxt);
            "Message Type ori"::"CSP.RetentionPolicies.List":
                exit(RetentionFilterTxt + ' ' + FilterSyntaxTxt);
            "Message Type ori"::"CSP.License.Get":
                exit(PlansFilterTxt + ' ' + FilterSyntaxTxt);
        end;
        exit(NoEffectFilterTxt);
    end;

    local procedure AddField(var Fields: JsonArray; Name: Text; JsonType: Text; Description: Text)
    var
        Field: JsonObject;
    begin
        Field.Add('name', Name);
        Field.Add('type', JsonType);
        Field.Add('description', Description);
        Fields.Add(Field);
    end;

    local procedure AddSchema(var Fields: JsonArray; Schema: Text)
    var
        Entries: List of [Text];
        Pair: List of [Text];
        Entry: Text;
    begin
        Entries := Schema.Split(';');
        foreach Entry in Entries do begin
            Pair := Entry.Split(':');
            AddField(Fields, Pair.Get(1), Pair.Get(2), '');
        end;
    end;

    local procedure GetSchema(MessageType: Enum "Message Type ori"): Text
    begin
        case MessageType of
            "Message Type ori"::"CSP.Environment.Get":
                exit('name:string;production:boolean;sandbox:boolean;saas:boolean;tenantId:string;applicationVersion:string;platformVersion:string;timeZone:string;localeId:integer;company:string');
            "Message Type ori"::"CSP.Apps.List":
                exit('packageId:string;id:string;name:string;publisher:string;versionMajor:integer;versionMinor:integer;versionBuild:integer;versionRevision:integer;scope:string;installed:boolean;dependencies:array;dependents:array');
            "Message Type ori"::"CSP.Companies.List":
                exit('name:string;evaluation:boolean;displayName:string;id:string');
            "Message Type ori"::"CSP.Features.List":
                exit('id:string;enabled:string;description:string;dataUpdateRequired:boolean;dataUpdateStatus:string');
            "Message Type ori"::"CSP.RetentionPolicies.List":
                exit('tableId:integer;tableName:string;period:string;enabled:boolean;allRecords:boolean;manual:boolean');
            "Message Type ori"::"CSP.TableSizes.Get":
                exit('company:string;tableId:integer;tableName:string;sizeKB:integer;recordCount:integer');
            "Message Type ori"::"CSP.License.Get":
                exit('id:string;name:string;userCount:integer');
        end;
    end;
}

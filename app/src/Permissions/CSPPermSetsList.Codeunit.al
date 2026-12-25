namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>Lists system, extension and tenant permission sets with their included sets and permission counts (CSP#52, from #19).</summary>
codeunit 73741171 "CSP Perm Sets List ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "Aggregate Permission Set" = r,
                  tabledata "Tenant Permission" = r,
                  tabledata "Metadata Permission" = r,
                  tabledata "Tenant Permission Set Rel." = r,
                  tabledata "Metadata Permission Set Rel." = r;

    var
        DescriptionTxt: Label 'List system, extension and tenant permission sets with included sets and permission counts.', Comment = 'is-IS=Birta kerfis-, viðbóta- og leigjendaheimildasamstæður með inniföldum samstæðum og fjölda heimilda.';
        KeywordsTxt: Label 'support, permission sets, permissions, included sets, roles', Comment = 'is-IS=stoðþjónusta, heimildasamstæður, heimildir, innifaldar samstæður, hlutverk';

    /// <summary>Hides the type unless the current user passes the shared CSP gate.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>Parameters are documented in the contract; no implicit table filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized description.</summary>
    procedure GetDescription(): Text[250]
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>This message reads data.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Returns localized discovery keywords.</summary>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsTxt);
    end;

    /// <summary>Returns the distinguishing description.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Runs the gated read using the caller's permissions.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Aggregate: Record "Aggregate Permission Set";
        Gate: Codeunit "CSP Gate ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        Sets: JsonArray;
        AppId: Guid;
        NameFilter: Text;
        IncludeTree: Boolean;
        ScopeIndex: Integer;
        Limit: Integer;
        Offset: Integer;
        Total: Integer;
        Written: Integer;
    begin
        Written := 0;
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Request := Argument.GetRequestJson();
        if not Helper.ParseScope(Request, ScopeIndex, Argument) then
            exit;
        if not Helper.ReadGuid(Request, 'appId', AppId, Argument) then
            exit;
        if not Helper.ReadText(Request, 'name', NameFilter, Argument) then
            exit;
        if not Helper.ReadBoolean(Request, 'includeTree', IncludeTree, Argument) then
            exit;
        if not Helper.ReadPaging(Request, Limit, Offset, Argument) then
            exit;
        if ScopeIndex = 0 then
            Aggregate.SetRange(Scope, Aggregate.Scope::System);
        if ScopeIndex = 1 then
            Aggregate.SetRange(Scope, Aggregate.Scope::Tenant);
        if not IsNullGuid(AppId) then
            Aggregate.SetRange("App ID", AppId);
        if Aggregate.FindSet() then
            repeat
                if Matches(Aggregate, NameFilter) then begin
                    Total += 1;
                    if (Total > Offset) and (Written < Limit) then begin
                        Sets.Add(BuildEntry(Aggregate, IncludeTree));
                        Written += 1;
                    end;
                end;
            until Aggregate.Next() = 0;
        Result.Add('count', Written);
        Result.Add('totalCount', Total);
        Result.Add('offset', Offset);
        Result.Add('limit', Limit);
        Result.Add('truncated', Total > Offset + Written);
        Result.Add('sets', Sets);
        Result.Add('partial', false);
        Argument.SetResponseJson(Result);
    end;

    local procedure Matches(Aggregate: Record "Aggregate Permission Set"; NameFilter: Text): Boolean
    begin
        if NameFilter = '' then
            exit(true);
        exit((StrPos(UpperCase(Aggregate."Role ID"), UpperCase(NameFilter)) > 0) or (StrPos(UpperCase(Aggregate.Name), UpperCase(NameFilter)) > 0));
    end;

    local procedure BuildEntry(Aggregate: Record "Aggregate Permission Set"; IncludeTree: Boolean) Entry: JsonObject
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        Includes: JsonArray;
        Closure: JsonArray;
        Keys: List of [Text];
        IsTenant: Boolean;
        ClosureTruncated: Boolean;
    begin
        IsTenant := Aggregate.Scope = Aggregate.Scope::Tenant;
        AddIncludes(IsTenant, Aggregate."App ID", Aggregate."Role ID", Includes, Keys);
        Entry.Add('roleId', Aggregate."Role ID");
        Entry.Add('name', Aggregate.Name);
        Entry.Add('scope', Helper.ScopeName(IsTenant));
        Entry.Add('appId', Format(Aggregate."App ID", 0, 4));
        Entry.Add('appName', Aggregate."App Name");
        Entry.Add('permissionCount', CountPermissions(IsTenant, Aggregate."App ID", Aggregate."Role ID"));
        Entry.Add('includes', Includes);
        if IncludeTree then begin
            BuildClosure(IsTenant, Aggregate."App ID", Aggregate."Role ID", Closure, ClosureTruncated);
            Entry.Add('allIncludedSets', Closure);
            Entry.Add('allIncludedSetsTruncated', ClosureTruncated);
        end;
    end;

    local procedure CountPermissions(IsTenant: Boolean; AppId: Guid; RoleId: Text): Integer
    var
        TenantPermission: Record "Tenant Permission";
        MetadataPermission: Record "Metadata Permission";
    begin
        if IsTenant then begin
            TenantPermission.SetRange("App ID", AppId);
            TenantPermission.SetRange("Role ID", RoleId);
            exit(TenantPermission.Count());
        end;
        MetadataPermission.SetRange("App ID", AppId);
        MetadataPermission.SetRange("Role ID", RoleId);
        exit(MetadataPermission.Count());
    end;

    local procedure AddIncludes(IsTenant: Boolean; AppId: Guid; RoleId: Text; var Includes: JsonArray; var Keys: List of [Text])
    var
        TenantRel: Record "Tenant Permission Set Rel.";
        MetadataRel: Record "Metadata Permission Set Rel.";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Entry: JsonObject;
        RelatedTenant: Boolean;
    begin
        if IsTenant then begin
            TenantRel.SetRange("App ID", AppId);
            TenantRel.SetRange("Role ID", RoleId);
            if TenantRel.FindSet() then
                repeat
                    RelatedTenant := TenantRel."Related Scope" = TenantRel."Related Scope"::Tenant;
                    Clear(Entry);
                    Entry.Add('roleId', TenantRel."Related Role ID");
                    Entry.Add('scope', Helper.ScopeName(RelatedTenant));
                    Entry.Add('appId', Format(TenantRel."Related App ID", 0, 4));
                    Entry.Add('type', RelType(TenantRel.Type = TenantRel.Type::Exclude));
                    Includes.Add(Entry);
                    if TenantRel.Type = TenantRel.Type::Include then
                        Keys.Add(Helper.PermissionSetKey(RelatedTenant, TenantRel."Related App ID", TenantRel."Related Role ID"));
                until TenantRel.Next() = 0;
            exit;
        end;
        MetadataRel.SetRange("App ID", AppId);
        MetadataRel.SetRange("Role ID", RoleId);
        if MetadataRel.FindSet() then
            repeat
                Clear(Entry);
                Entry.Add('roleId', MetadataRel."Related Role ID");
                Entry.Add('scope', Helper.ScopeName(false));
                Entry.Add('appId', Format(MetadataRel."Related App ID", 0, 4));
                Entry.Add('type', RelType(MetadataRel.Type = MetadataRel.Type::Exclude));
                Includes.Add(Entry);
                if MetadataRel.Type = MetadataRel.Type::Include then
                    Keys.Add(Helper.PermissionSetKey(false, MetadataRel."Related App ID", MetadataRel."Related Role ID"));
            until MetadataRel.Next() = 0;
    end;

    local procedure RelType(IsExclude: Boolean): Text
    begin
        if IsExclude then
            exit('Exclude');
        exit('Include');
    end;

    local procedure BuildClosure(IsTenant: Boolean; AppId: Guid; RoleId: Text; var Closure: JsonArray; var Truncated: Boolean)
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        Queue: List of [Text];
        Direct: JsonArray;
        Keys: List of [Text];
        Entry: JsonObject;
        RelatedKey: Text;
        CurrentScope: Text;
        CurrentAppText: Text;
        CurrentRoleId: Text;
        CurrentApp: Guid;
        Index: Integer;
    begin
        Queue.Add(Helper.PermissionSetKey(IsTenant, AppId, RoleId));
        Index := 1;
        while Index <= Queue.Count() do begin
            Helper.ReadPermissionSetKey(Queue.Get(Index), CurrentScope, CurrentAppText, CurrentRoleId);
            Index += 1;
            Clear(Direct);
            Clear(Keys);
            Evaluate(CurrentApp, CurrentAppText);
            AddIncludes(CurrentScope = 'Tenant', CurrentApp, CurrentRoleId, Direct, Keys);
            foreach RelatedKey in Keys do
                if not Queue.Contains(RelatedKey) then begin
                    if Queue.Count() > 200 then begin
                        Truncated := true;
                        exit;
                    end;
                    Queue.Add(RelatedKey);
                    Helper.ReadPermissionSetKey(RelatedKey, CurrentScope, CurrentAppText, CurrentRoleId);
                    Clear(Entry);
                    Entry.Add('roleId', CurrentRoleId);
                    Entry.Add('scope', CurrentScope);
                    Entry.Add('appId', CurrentAppText);
                    Closure.Add(Entry);
                end;
        end;
    end;

    /// <summary>Declares version 1.0, JSON and the optional subject identifier.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"optional","forms":["userName","guid"],"description":"Not used."},"dataRequired":false,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>Documents identifier precedence.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.ReadFrom('[{"source":"data","form":"filters","description":"No target record; filters scope, appId and name narrow the list."}]');
        exit(true);
    end;

    /// <summary>Declares every accepted request parameter and its bounds.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
    begin
        Parameter := ContractMgt.Parameter('scope', 'string', false, 'System or Tenant. Omitted, both.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('appId', 'string', false, 'Only permission sets of this app (guid).');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('name', 'string', false, 'Case-insensitive text contained in the permission set id or name.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('includeTree', 'boolean', false, 'True adds allIncludedSets, every set reached through Include links (at most about 200).');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('limit', 'integer', false, 'Maximum number of records, 1 to 500 (default 100).');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('offset', 'integer', false, 'Number of matching records to skip, 0 or more (default 0).');
        Parameters.Add(Parameter);
        exit(true);
    end;

    /// <summary>Describes the response fields.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    begin
        Response.ReadFrom('{"contentType":"text/json","fields":[{"name":"sets","type":"array","description":"Permission sets ordered by scope, app and id.","children":[{"name":"roleId","type":"string"},{"name":"name","type":"string"},{"name":"scope","type":"string","description":"System or Tenant."},{"name":"appId","type":"string"},{"name":"appName","type":"string"},{"name":"permissionCount","type":"integer","description":"Permission entries of the set itself, not counting included sets."},{"name":"includes","type":"array","description":"Direct links: roleId, scope, appId and type Include or Exclude."},{"name":"allIncludedSets","type":"array","description":"Only with includeTree: every set reached through Include links."},{"name":"allIncludedSetsTruncated","type":"boolean"}]},{"name":"count","type":"integer","description":"Records in this response."},{"name":"totalCount","type":"integer","description":"Records that match the filters."},{"name":"offset","type":"integer"},{"name":"limit","type":"integer"},{"name":"truncated","type":"boolean","description":"True when more records match after this page; repeat with offset + count."},{"name":"partial","type":"boolean","description":"True when a source could not be read by the caller."}]}');
        exit(true);
    end;

    /// <summary>Documents validation and authorization failures.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        Errors.ReadFrom('[{"code":"PermissionDenied","when":"Caller fails the shared CSP gate.","fix":"Assign BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies)."},{"code":"InvalidParameterFormat","when":"A parameter has the wrong type or is outside its bounds.","fix":"Correct the named parameter."},{"code":"MissingParameter","when":"A required parameter is missing.","fix":"Send the named parameter."},{"code":"RecordNotFound","when":"A named user or company does not exist.","fix":"Use an existing user or company."}]');
        Gate.AddUnknownParameterError(Errors);
        exit(true);
    end;

    /// <summary>Declares a read without changes.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"read","changes":"None. Nothing is written or staged. Foundation request logging and metering follow Foundation policy.","idempotent":true,"permissionSet":"BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)","preconditions":["CSP gate passes"]}');
        exit(true);
    end;

    /// <summary>No app-specific meters supplement Foundation metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Points to related types.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        Related.ReadFrom('[{"name":"CSP.PermissionSetAssignments.List","useInsteadWhen":"List who holds a permission set."},{"name":"CSP.UserPermissions.Get","useInsteadWhen":"Read the effective permissions of one user."},{"name":"Help.Implementation.Get","useInsteadWhen":"Read the complete calling contract for this type."}]');
        exit(true);
    end;

    /// <summary>Describes the workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.PermissionSets.List","purpose":"Find a permission set and what it includes."}],"text":"This type changes no permissions."}');
        exit(true);
    end;

    /// <summary>Shows an example request and response.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Find sets with BASIC in the name","request":{"type":"CSP.PermissionSets.List","version":"1.0","data":{"name":"BASIC","limit":5}},"response":{"status":"Success","count":1,"totalCount":1,"offset":0,"limit":5,"truncated":false,"sets":[{"roleId":"D365 BASIC","name":"Dynamics 365 Basic","scope":"System","appId":"437dbf0e-84ff-417a-965d-ed2bb9650972","appName":"Base Application","permissionCount":120,"includes":[]}],"partial":false}}]');
        exit(true);
    end;

    /// <summary>Explains the read.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'List the permission sets of the tenant: system and extension sets (scope System) and tenant sets (scope Tenant), with the sets each includes and how many permission entries each has. Read only; permission entries and security filter values are not returned.';
        exit(true);
    end;

    /// <summary>Explains limits of the read.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Rights, scope and link type names are invariant English tokens in both locales. permissionCount counts the entries of the set itself; use CSP.UserPermissions.Get or CSP.EffectivePermissions.Check for what a user gets. allIncludedSets follows Include links only and stops after about 200 sets.';
        exit(true);
    end;
}

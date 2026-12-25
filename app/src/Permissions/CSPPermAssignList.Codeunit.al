namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;
using System.Security.User;

/// <summary>Lists permission set assignments per user and company, direct or through a security group (CSP#52, from #19).</summary>
codeunit 73741172 "CSP Perm Assign List ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata User = r,
                  tabledata "Access Control" = r,
                  tabledata "Aggregate Permission Set" = r;

    var
        TempGroup: Record "Security Group Buffer" temporary;
        TempMember: Record "Security Group Member Buffer" temporary;
        DescriptionTxt: Label 'List permission set assignments per user and company, direct or through a security group.', Comment = 'is-IS=Birta úthlutanir heimildasamstæðna á notendur og fyrirtæki, beint eða í gegnum öryggishóp.';
        KeywordsTxt: Label 'support, permission set assignments, access control, user permissions, security groups', Comment = 'is-IS=stoðþjónusta, úthlutun heimildasamstæðna, aðgangsstýring, heimildir notanda, öryggishópar';
        Rows: JsonArray;
        NullGuid: Guid;
        PageLimit: Integer;
        PageOffset: Integer;
        Total: Integer;
        Written: Integer;
        GroupsLoaded: Boolean;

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
        AccessControl: Record "Access Control";
        TargetUser: Record User;
        Gate: Codeunit "CSP Gate ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        RequestedCompany: Text;
        RoleFilter: Text;
        AppId: Guid;
        ScopeIndex: Integer;
        UserFound: Integer;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Request := Argument.GetRequestJson();
        if not Helper.ReadText(Request, 'companyName', RequestedCompany, Argument) then
            exit;
        if Request.Contains('companyName') then
            if not Helper.ValidateCompany(RequestedCompany, Argument) then
                exit;
        if not Helper.ReadText(Request, 'roleId', RoleFilter, Argument) then
            exit;
        if not Helper.ReadGuid(Request, 'appId', AppId, Argument) then
            exit;
        if not Helper.ParseScope(Request, ScopeIndex, Argument) then
            exit;
        if not Helper.ReadPaging(Request, PageLimit, PageOffset, Argument) then
            exit;
        UserFound := Helper.ResolveUser(Request, Argument, 'userSecurityId', 'userName', true, TargetUser);
        if UserFound < 0 then
            exit;
        GroupsLoaded := Helper.LoadGroups(TempGroup, TempMember);
        if UserFound = 1 then begin
            SetFilters(AccessControl, TargetUser."User Security ID", RequestedCompany, RoleFilter, AppId, ScopeIndex);
            EmitRows(AccessControl, TargetUser, 'Direct', '');
            if GroupsLoaded then begin
                TempMember.SetRange("User Security ID", TargetUser."User Security ID");
                if TempMember.FindSet() then
                    repeat
                        if TempGroup.Get(TempMember."Security Group Code") then begin
                            Clear(AccessControl);
                            SetFilters(AccessControl, TempGroup."Group User SID", RequestedCompany, RoleFilter, AppId, ScopeIndex);
                            EmitRows(AccessControl, TargetUser, 'SecurityGroup', TempGroup.Code);
                        end;
                    until TempMember.Next() = 0;
            end;
        end else begin
            SetFilters(AccessControl, NullGuid, RequestedCompany, RoleFilter, AppId, ScopeIndex);
            EmitRows(AccessControl, TargetUser, '', '');
        end;
        Result.Add('count', Written);
        Result.Add('totalCount', Total);
        Result.Add('offset', PageOffset);
        Result.Add('limit', PageLimit);
        Result.Add('truncated', Total > PageOffset + Written);
        Result.Add('assignments', Rows);
        Result.Add('partial', not GroupsLoaded);
        Argument.SetResponseJson(Result);
    end;

    local procedure SetFilters(var AccessControl: Record "Access Control"; HolderSid: Guid; RequestedCompany: Text; RoleFilter: Text; AppId: Guid; ScopeIndex: Integer)
    begin
        if not IsNullGuid(HolderSid) then
            AccessControl.SetRange("User Security ID", HolderSid);
        if RequestedCompany <> '' then
            AccessControl.SetFilter("Company Name", '%1|%2', '', CopyStr(RequestedCompany, 1, 30));
        if RoleFilter <> '' then
            AccessControl.SetRange("Role ID", CopyStr(RoleFilter, 1, MaxStrLen(AccessControl."Role ID")));
        if not IsNullGuid(AppId) then
            AccessControl.SetRange("App ID", AppId);
        if ScopeIndex = 0 then
            AccessControl.SetRange(Scope, AccessControl.Scope::System);
        if ScopeIndex = 1 then
            AccessControl.SetRange(Scope, AccessControl.Scope::Tenant);
    end;

    /// <summary>
    /// Classifies the holder of an assignment row read without a user: SecurityGroup when the holder is a security group's user,
    /// Direct otherwise, and Unknown when the security groups could not be read (a group's row cannot then be told from a user's).
    /// </summary>
    procedure HolderSource(HolderSid: Guid; GroupsAvailable: Boolean; var Groups: Record "Security Group Buffer" temporary; var GroupCode: Text) RowSource: Text
    begin
        GroupCode := '';
        if not GroupsAvailable then
            exit('Unknown');
        RowSource := 'Direct';
        Groups.SetRange("Group User SID", HolderSid);
        if Groups.FindFirst() then begin
            RowSource := 'SecurityGroup';
            GroupCode := Groups.Code;
        end;
        Groups.Reset();
    end;

    // Source blank: read each row as stored; a row held by a security group's user is reported as SecurityGroup.
    local procedure EmitRows(var AccessControl: Record "Access Control"; ReportUser: Record User; Source: Text; GroupCode: Text)
    var
        Helper: Codeunit "CSP Perm Read Helper ori";
        Entry: JsonObject;
        RowSource: Text;
        RowGroup: Text;
    begin
        if not AccessControl.FindSet() then
            exit;
        repeat
            Total += 1;
            if (Total > PageOffset) and (Written < PageLimit) then begin
                AccessControl.CalcFields("User Name", "Role Name", "App Name");
                RowSource := Source;
                RowGroup := GroupCode;
                if RowSource = '' then
                    RowSource := HolderSource(AccessControl."User Security ID", GroupsLoaded, TempGroup, RowGroup);
                Clear(Entry);
                if Source = '' then begin
                    Entry.Add('userSecurityId', Format(AccessControl."User Security ID", 0, 4));
                    Entry.Add('userName', AccessControl."User Name");
                end else begin
                    Entry.Add('userSecurityId', Format(ReportUser."User Security ID", 0, 4));
                    Entry.Add('userName', ReportUser."User Name");
                end;
                Entry.Add('roleId', AccessControl."Role ID");
                Entry.Add('roleName', AccessControl."Role Name");
                Entry.Add('scope', Helper.ScopeName(AccessControl.Scope = AccessControl.Scope::Tenant));
                Entry.Add('appId', Format(AccessControl."App ID", 0, 4));
                Entry.Add('appName', AccessControl."App Name");
                Entry.Add('companyName', AccessControl."Company Name");
                Entry.Add('allCompanies', AccessControl."Company Name" = '');
                Entry.Add('source', RowSource);
                if RowSource = 'SecurityGroup' then
                    Entry.Add('securityGroup', RowGroup);
                Rows.Add(Entry);
                Written += 1;
            end;
        until AccessControl.Next() = 0;
    end;

    /// <summary>Declares version 1.0, JSON and the optional subject identifier.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"optional","forms":["userName","guid"],"description":"User name or security ID when data does not identify the user; without any user the assignments of all users are listed."},"dataRequired":false,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>Documents identifier precedence.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.ReadFrom('[{"source":"data.userSecurityId","form":"guid","description":"Exact User Security ID; takes precedence."},{"source":"data.userName","form":"string","description":"Exact user name; used when userSecurityId is absent."},{"source":"subject","form":"userName or guid","description":"Used when both data identifiers are absent. Without any identifier all assignments are listed."}]');
        exit(true);
    end;

    /// <summary>Declares every accepted request parameter and its bounds.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
    begin
        Parameter := ContractMgt.Parameter('userSecurityId', 'string', false, 'Exact security ID of one user.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('userName', 'string', false, 'Exact user name, used without userSecurityId.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('companyName', 'string', false, 'Only assignments that apply to this company: for this company or for all companies. Omitted, every company.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('roleId', 'string', false, 'Only this permission set id.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('scope', 'string', false, 'System or Tenant. Omitted, both.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('appId', 'string', false, 'Only permission sets of this app (guid).');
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
        Response.ReadFrom('{"contentType":"text/json","fields":[{"name":"assignments","type":"array","description":"Assignments ordered by user, company, scope, app and role.","children":[{"name":"userSecurityId","type":"string"},{"name":"userName","type":"string"},{"name":"roleId","type":"string"},{"name":"roleName","type":"string"},{"name":"scope","type":"string","description":"System or Tenant."},{"name":"appId","type":"string"},{"name":"appName","type":"string"},{"name":"companyName","type":"string","description":"Empty for all companies."},{"name":"allCompanies","type":"boolean"},{"name":"source","type":"string","description":"Direct, SecurityGroup, or Unknown when security groups could not be read and the holder may be a group."},{"name":"securityGroup","type":"string","description":"Security group code, only when source is SecurityGroup."}]},{"name":"count","type":"integer","description":"Records in this response."},{"name":"totalCount","type":"integer","description":"Records that match the filters."},{"name":"offset","type":"integer"},{"name":"limit","type":"integer"},{"name":"truncated","type":"boolean","description":"True when more records match after this page; repeat with offset + count."},{"name":"partial","type":"boolean","description":"True when a source could not be read by the caller."}]}');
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
        Related.ReadFrom('[{"name":"CSP.PermissionSets.List","useInsteadWhen":"Find permission sets and their contents."},{"name":"CSP.AccessControl.Prepare","useInsteadWhen":"Stage an assignment change."},{"name":"CSP.PermissionDiff.Get","useInsteadWhen":"Compare the assignments of two users."}]');
        exit(true);
    end;

    /// <summary>Describes the workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.PermissionSetAssignments.List","purpose":"See who holds which permission set and why."}],"text":"This type changes no permissions."}');
        exit(true);
    end;

    /// <summary>Shows an example request and response.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"What does a user hold?","request":{"type":"CSP.PermissionSetAssignments.List","version":"1.0","subject":"CSP-DEMO","data":{"limit":20}},"response":{"status":"Success","count":1,"totalCount":1,"offset":0,"limit":20,"truncated":false,"assignments":[{"userSecurityId":"00000000-0000-0000-0000-000000000001","userName":"CSP-DEMO","roleId":"D365 BASIC","roleName":"Dynamics 365 Basic","scope":"System","appId":"437dbf0e-84ff-417a-965d-ed2bb9650972","appName":"Base Application","companyName":"","allCompanies":true,"source":"Direct"}],"partial":false}}]');
        exit(true);
    end;

    /// <summary>Explains the read.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'List the permission set assignments (Access Control) of one user or of every user, per company. For one user the rows granted through the security groups of the user are included and marked source SecurityGroup. Read only.';
        exit(true);
    end;

    /// <summary>Explains limits of the read.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Source, scope and error names are invariant English tokens in both locales. Without a user, rows held by a security group are reported as the group, not expanded to its members. partial is true when security groups could not be read by the caller; then a row listed without a user has source Unknown, because a group row cannot be told from a user row. Security filter values are not part of assignments and are never returned.';
        exit(true);
    end;
}

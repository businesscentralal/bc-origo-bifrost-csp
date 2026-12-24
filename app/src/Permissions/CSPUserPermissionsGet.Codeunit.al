namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Environment;
using System.Reflection;
using System.Security.AccessControl;

/// <summary>Reads effective object permissions and their sources through Microsoft's permission management API.</summary>
codeunit 73741130 "CSP User Permissions Get ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;

    var
        InvalidInputErr: Label 'The value of %1 is invalid.', Comment = '%1 = request parameter; is-IS=Gildi %1 er ógilt.';
        ExpectedTxt: Label 'A valid user, company and object filter, as described in the message contract.', Comment = 'is-IS=Gildur notandi, fyrirtæki og hlutasía eins og lýst er í skilaboðasamningnum.';
        NextStepTxt: Label 'Correct the named parameter and repeat the read. Use Help.Implementation.Get for CSP.UserPermissions.Get.', Comment = 'is-IS=Leiðréttu tilgreinda færibreytu og endurtaktu lesturinn. Notaðu Help.Implementation.Get fyrir CSP.UserPermissions.Get.';
        NotFoundErr: Label 'The requested user, company or object does not exist.', Comment = 'is-IS=Umbeðinn notandi, fyrirtæki eða hlutur er ekki til.';
        MissingUserErr: Label 'Specify a user name or user security ID.', Comment = 'is-IS=Tilgreindu notandanafn eða öryggisauðkenni notanda.';

    /// <summary>Hides the type unless the current user passes the shared CSP gate.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>This read does not accept a Foundation table filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized catalogue description.</summary>
    procedure GetDescription(): Text[250]
    var
        DescriptionTxt: Label 'Read a user''s effective permissions in a company, with the permission sets and entitlements for a selected object.', Comment = 'is-IS=Lesa virkar heimildir notanda í fyrirtæki, ásamt heimildasamstæðum og réttindum fyrir valinn hlut.';
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>Declares an outbound read.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Returns localized permission troubleshooting terms.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'effective permissions, user permissions, permission source, permission sets, entitlements, access denied, security groups, object permissions', Comment = 'is-IS=virkar heimildir, notandaheimildir, uppruni heimilda, heimildasamstæður, réttindi, aðgangi hafnað, öryggishópar, hlutaheimildir';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains when to choose this read.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Validates the request, preserves Microsoft's other-user admin check, and reads temporary permission buffers.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        TargetUser: Record User;
        Gate: Codeunit "CSP Gate ori";
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        Permissions: JsonArray;
        RequestedCompany: Text;
        ObjectType: Integer;
        ObjectId: Integer;
        PageSize: Integer;
        PageSkip: Integer;
        HasMore: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Request := Argument.GetRequestJson();
        if not ResolveUser(Request, Argument, TargetUser) then
            exit;
        EffectivePermissionsMgt.DisallowViewingEffectivePermissionsForNonAdminUsers(TargetUser."User Security ID");
        RequestedCompany := CompanyName();
        if not ReadText(Request, 'companyName', RequestedCompany, Argument) then
            exit;
        if not ValidateCompany(RequestedCompany, Argument) then
            exit;
        ObjectType := -1;
        PageSize := 100;
        if not ReadInteger(Request, 'objectType', ObjectType, Argument) then
            exit;
        if not ReadInteger(Request, 'objectId', ObjectId, Argument) then
            exit;
        if not ReadInteger(Request, 'top', PageSize, Argument) then
            exit;
        if not ReadInteger(Request, 'skip', PageSkip, Argument) then
            exit;
        if not ValidateFilters(ObjectType, ObjectId, PageSize, PageSkip, Argument) then
            exit;
        if not ReadPermissions(TargetUser."User Security ID", CopyStr(RequestedCompany, 1, 50), ObjectType, ObjectId, PageSize, PageSkip, Permissions, HasMore, Argument) then
            exit;
        Result.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Result.Add('userName', TargetUser."User Name");
        Result.Add('companyName', RequestedCompany);
        Result.Add('permissions', Permissions);
        Result.Add('count', Permissions.Count());
        Result.Add('hasMore', HasMore);
        if HasMore then
            Result.Add('nextSkip', PageSkip + Permissions.Count());
        Argument.SetResponseJson(Result);
    end;

    local procedure ResolveUser(Request: JsonObject; var Argument: Record "Message Argument ori"; var TargetUser: Record User): Boolean
    var
        Identifier: Text;
        SecurityId: Guid;
    begin
        if Request.Contains('userSecurityId') then begin
            if not Argument.TryReadSystemId(Request, 'userSecurityId', true, SecurityId) then
                exit(false);
            if TargetUser.Get(SecurityId) then
                exit(true);
        end else begin
            if not ReadText(Request, 'userName', Identifier, Argument) then
                exit(false);
            if not Request.Contains('userName') then
                Identifier := Argument.Subject;
            if Identifier = '' then begin
                Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, MissingUserErr, 'userName', '', ExpectedTxt, NextStepTxt);
                exit(false);
            end;
            if Evaluate(SecurityId, Identifier) then begin
                if TargetUser.Get(SecurityId) then
                    exit(true);
            end else begin
                TargetUser.SetRange("User Name", Identifier);
                if TargetUser.FindFirst() then
                    exit(true);
            end;
        end;
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'userName', '', ExpectedTxt, NextStepTxt);
        exit(false);
    end;

    local procedure ValidateCompany(RequestedCompany: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Company: Record Company;
    begin
        if (RequestedCompany <> '') and (StrLen(RequestedCompany) <= 50) then
            if Company.Get(RequestedCompany) then
                exit(true);
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'companyName', RequestedCompany, ExpectedTxt, NextStepTxt);
        exit(false);
    end;

    local procedure ValidateFilters(ObjectType: Integer; ObjectId: Integer; PageSize: Integer; PageSkip: Integer; var Argument: Record "Message Argument ori"): Boolean
    begin
        if not (ObjectType in [-1, 0, 1, 3, 5, 6, 7, 8, 9, 10]) then
            exit(Invalid('objectType', Argument));
        if (ObjectId < 0) or ((ObjectId > 0) and (ObjectType = -1)) then
            exit(Invalid('objectId', Argument));
        if (PageSize < 1) or (PageSize > 500) then
            exit(Invalid('top', Argument));
        if (PageSkip < 0) or (PageSkip > 1000000) then
            exit(Invalid('skip', Argument));
        exit(true);
    end;

    local procedure ReadPermissions(SecurityId: Guid; RequestedCompany: Text[50]; ObjectType: Integer; ObjectId: Integer; PageSize: Integer; PageSkip: Integer; var Permissions: JsonArray; var HasMore: Boolean; var Argument: Record "Message Argument ori"): Boolean
    var
        Object: Record AllObj;
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        PermissionRef: RecordRef;
        PermissionValue: Variant;
        Entry: JsonObject;
        Sources: JsonArray;
        RowsSkipped: Integer;
    begin
        RowsSkipped := 0;
        Object.SetFilter("Object Type", '0|1|3|5|6|7|8|9|10');
        if ObjectType <> -1 then
            Object.SetRange("Object Type", ObjectType);
        if ObjectId > 0 then
            Object.SetRange("Object ID", ObjectId);
        if not Object.FindSet() then begin
            if ObjectId > 0 then begin
                Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'objectId', Format(ObjectId, 0, 9), ExpectedTxt, NextStepTxt);
                exit(false);
            end;
            exit(true);
        end;
        repeat
            if RowsSkipped < PageSkip then
                RowsSkipped += 1
            else begin
                if Permissions.Count() = PageSize then begin
                    HasMore := true;
                    exit(true);
                end;
                // The public Microsoft API takes the legacy Permission record. A temporary
                // RecordRef-backed variant keeps the API usable across BC 28/29 without
                // a compile-time dependency on that platform record's changing scope.
                PermissionRef.Open(2000000005, true);
                PermissionValue := PermissionRef;
                PermissionRef.SetTable(PermissionValue);
                Clear(Entry);
                EffectivePermissionsMgt.PopulatePermissionRecordWithEffectivePermissionsForObject(PermissionValue, SecurityId, RequestedCompany, Object."Object Type", Object."Object ID");
                Entry.Add('objectType', Object."Object Type");
                Entry.Add('objectId', Object."Object ID");
                Entry.Add('objectName', Object."Object Name");
                PermissionRef.GetTable(PermissionValue);
                AddRights(Entry, PermissionRef.Field(6).Value(), PermissionRef.Field(7).Value(), PermissionRef.Field(8).Value(), PermissionRef.Field(9).Value(), PermissionRef.Field(10).Value());
                PermissionRef.Close();
                if ObjectId > 0 then begin
                    Clear(Sources);
                    ReadSources(SecurityId, RequestedCompany, ObjectType, ObjectId, Sources);
                    Entry.Add('sources', Sources);
                end;
                Permissions.Add(Entry);
            end;
        until Object.Next() = 0;
        exit(true);
    end;

    local procedure ReadSources(SecurityId: Guid; RequestedCompany: Text[50]; ObjectType: Integer; ObjectId: Integer; var Sources: JsonArray)
    var
        TempBuffer: Record "Permission Buffer" temporary;
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        Entry: JsonObject;
    begin
        EffectivePermissionsMgt.PopulatePermissionBuffer(TempBuffer, SecurityId, RequestedCompany, ObjectType, ObjectId);
        if TempBuffer.FindSet() then
            repeat
                Clear(Entry);
                Entry.Add('source', SelectStr(TempBuffer.Source + 1, 'PermissionSet,Entitlement,SecurityGroup,Inherent'));
                Entry.Add('permissionSet', TempBuffer."Permission Set");
                Entry.Add('permissionSetType', SelectStr(TempBuffer.Type + 1, 'UserDefined,Extension,System'));
                Entry.Add('appId', Format(TempBuffer."App ID", 0, 4));
                Entry.Add('securityFilter', Format(TempBuffer."Security Filter"));
                AddRights(Entry, TempBuffer."Read Permission", TempBuffer."Insert Permission", TempBuffer."Modify Permission", TempBuffer."Delete Permission", TempBuffer."Execute Permission");
                Sources.Add(Entry);
            until TempBuffer.Next() = 0;
    end;

    local procedure AddRights(var Entry: JsonObject; ReadRight: Integer; InsertRight: Integer; ModifyRight: Integer; DeleteRight: Integer; ExecuteRight: Integer)
    begin
        Entry.Add('read', RightName(ReadRight));
        Entry.Add('insert', RightName(InsertRight));
        Entry.Add('modify', RightName(ModifyRight));
        Entry.Add('delete', RightName(DeleteRight));
        Entry.Add('execute', RightName(ExecuteRight));
    end;

    local procedure RightName(Right: Integer): Text
    begin
        case Right of
            1:
                exit('Yes');
            2:
                exit('Indirect');
        end;
        exit('None');
    end;

    local procedure ReadText(Request: JsonObject; ParameterName: Text; var Value: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Serialized.StartsWith('"') then
            exit(Invalid(ParameterName, Argument));
        Value := Token.AsValue().AsText();
        exit(true);
    end;

    local procedure ReadInteger(Request: JsonObject; ParameterName: Text; var Value: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Evaluate(Value, Serialized, 9) then
            exit(Invalid(ParameterName, Argument));
        exit(true);
    end;

    local procedure Invalid(ParameterName: Text; var Argument: Record "Message Argument ori"): Boolean
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidInputErr, ParameterName), ParameterName, '', ExpectedTxt, NextStepTxt);
        exit(false);
    end;

    /// <summary>Declares version 1.0, JSON and the optional subject identifier.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"optional","forms":["userName","guid"],"description":"User name or security ID when data does not identify the user."},"dataRequired":false,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>Documents identifier precedence.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.ReadFrom('[{"source":"data.userSecurityId","form":"guid","description":"Exact User Security ID; takes precedence."},{"source":"data.userName","form":"string","description":"Exact user name; used when userSecurityId is absent."},{"source":"subject","form":"userName or guid","description":"Used when both data identifiers are absent. No fallback after an invalid supplied identifier."}]');
        exit(true);
    end;

    /// <summary>Declares every accepted request parameter and its bounds.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
        Allowed: JsonArray;
    begin
        Parameter := ContractMgt.Parameter('userSecurityId', 'string', false, 'Exact security ID; required if neither userName nor subject identifies a user.');
        Parameter.Add('format', 'guid');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('userName', 'string', false, 'Exact user name; used only without userSecurityId.');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('companyName', 'string', false, 'Exact existing company name; nonempty, at most 50 characters.');
        Parameter.Add('default', 'current company');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('objectType', 'integer', false, '-1 all, 0 TableData, 1 Table, 3 Report, 5 Codeunit, 6 XMLport, 7 MenuSuite, 8 Page, 9 Query, 10 System.');
        Parameter.Add('default', -1);
        Allowed.ReadFrom('[-1, 0, 1, 3, 5, 6, 7, 8, 9, 10]');
        Parameter.Add('allowed', Allowed);
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('objectId', 'integer', false, '0 lists objects; a positive ID requires objectType and includes sources for that single object.');
        Parameter.Add('default', 0);
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('top', 'integer', false, 'Page size from 1 through 500.');
        Parameter.Add('default', 100);
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('skip', 'integer', false, 'Objects to skip, from 0 through 1000000; use nextSkip for the next page.');
        Parameter.Add('default', 0);
        Parameters.Add(Parameter);
        exit(true);
    end;

    /// <summary>Describes rights, source breakdown and pagination.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    begin
        Response.ReadFrom('{"contentType":"text/json","fields":[{"name":"userSecurityId","type":"string","description":"Resolved user security ID."},{"name":"userName","type":"string","description":"Resolved user name."},{"name":"companyName","type":"string","description":"Company whose effective permissions were calculated."},{"name":"count","type":"integer","description":"Number of objects returned."},{"name":"hasMore","type":"boolean","description":"Whether more objects exist."},{"name":"nextSkip","type":"integer","description":"Present only when hasMore is true."},{"name":"permissions","type":"array","description":"Objects in object type and ID order, including objects with no rights.","children":[{"name":"objectType","type":"integer"},{"name":"objectId","type":"integer"},{"name":"objectName","type":"string"},{"name":"read","type":"string","description":"None, Yes or Indirect; stable across languages."},{"name":"insert","type":"string"},{"name":"modify","type":"string"},{"name":"delete","type":"string"},{"name":"execute","type":"string"},{"name":"sources","type":"array","description":"Present only with a positive objectId. Assigned rights by source; effective rights remain authoritative and may be reduced by entitlements.","children":[{"name":"source","type":"string","description":"PermissionSet, Entitlement, SecurityGroup or Inherent."},{"name":"permissionSet","type":"string"},{"name":"permissionSetType","type":"string","description":"UserDefined, Extension or System."},{"name":"appId","type":"string"},{"name":"securityFilter","type":"string"},{"name":"read","type":"string"},{"name":"insert","type":"string"},{"name":"modify","type":"string"},{"name":"delete","type":"string"},{"name":"execute","type":"string"}]}]}]}');
        exit(true);
    end;

    /// <summary>Documents validation and authorization failures.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        Errors.ReadFrom('[{"code":"PermissionDenied","when":"Caller fails the shared CSP gate.","fix":"Assign BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies)."},{"error":"Microsoft admin permission error","when":"Caller cannot manage users and requests another user.","fix":"Ask a SUPER or SECURITY administrator, or read your own permissions."},{"code":"MissingParameter","when":"No user identifier is supplied.","fix":"Supply userSecurityId, userName or subject."},{"code":"InvalidParameterFormat","when":"An identifier, JSON type or filter is invalid or outside its bounds.","fix":"Follow the parameter contract."},{"code":"RecordNotFound","when":"The selected user, company or single object is absent.","fix":"Use an existing identifier."},{"error":"Unsupported version","when":"The message version is not 1.0.","fix":"Use version 1.0."}]');
        Gate.AddUnknownParameterError(Errors);
        exit(true);
    end;

    /// <summary>Declares a read without changes to users, assignments or staging.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"read","changes":"None. Only temporary permission buffers are populated. Foundation request logging and metering follow Foundation policy.","idempotent":true,"permissionSet":"BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)","preconditions":["CSP gate passes","Microsoft permits viewing the selected user"]}');
        exit(true);
    end;

    /// <summary>No app-specific meters supplement Foundation metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Points to the contract lookup.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        Related.ReadFrom('[{"name":"Help.Implementation.Get","useInsteadWhen":"Read the complete calling contract for this type."}]');
        exit(true);
    end;

    /// <summary>Describes permission troubleshooting as a read-only workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.UserPermissions.Get","purpose":"List object permissions, then repeat with objectType and objectId for the source breakdown."}],"text":"Compare the effective rights with source rights and security filters. This type changes no permissions."}');
        exit(true);
    end;

    /// <summary>Shows an exact single-object request with representative output.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Read Customer table data for a demo user. Pass this object as data to CSP.UserPermissions.Get, version 1.0. Substitute userName with an existing demo user. CSP-DEMO is only a placeholder. Subject stays supported and is not required when data names the user.","request":{"userName":"CSP-DEMO","objectType":0,"objectId":18},"response":{"status":"Success","userName":"CSP-DEMO","companyName":"CRONUS International Ltd.","count":1,"hasMore":false,"permissions":[{"objectType":0,"objectId":18,"objectName":"Customer","read":"Yes","insert":"None","modify":"None","delete":"None","execute":"None","sources":[{"source":"PermissionSet","permissionSet":"DEMO CUSTOMER READ","permissionSetType":"UserDefined","appId":"00000000-0000-0000-0000-000000000000","securityFilter":"","read":"Yes","insert":"None","modify":"None","delete":"None","execute":"None"}]}]}}]');
        exit(true);
    end;

    /// <summary>Explains the public read route.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Read a user''s effective permissions in one company using codeunit 9852 Effective Permissions Mgt. Use objectType and a positive objectId to include permission-set, security-group, inherent and entitlement sources. Microsoft still restricts viewing another user to administrators.';
        exit(true);
    end;

    /// <summary>Explains pagination, licensing and snapshot limits.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Object type and ID are stable numeric BC object identifiers. Rights and source names are invariant English tokens in both locales. List pages include objects with no rights. Entitlement sources are returned only where Microsoft exposes them (SaaS). Sources show assigned rights; effective rights may be lower. A page is a current snapshot, so changes between calls can affect pagination. No user, permission, staging or audit record is modified by this implementation.';
        exit(true);
    end;
}

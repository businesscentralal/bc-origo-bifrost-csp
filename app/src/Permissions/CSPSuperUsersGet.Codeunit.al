namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Environment;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Security.User;

/// <summary>Lists every user holding SUPER or SECURITY, directly or through a security group, so support can audit administrators.</summary>
codeunit 73741154 "CSP Super Users Get ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "Access Control" = r,
                  tabledata User = r;

    var
        InvalidInputErr: Label 'The value of %1 is invalid.', Comment = '%1 = request parameter; is-IS=Gildi %1 er ógilt.';
        ExpectedTxt: Label 'An optional existing company name and an optional whole number of dormant days, as described in the message contract.', Comment = 'is-IS=Valfrjálst fyrirtækisnafn sem er til og valfrjáls heiltala fyrir daga án innskráningar eins og lýst er í skilaboðasamningnum.';
        NextStepTxt: Label 'Correct the named parameter and repeat the read. Use Help.Implementation.Get for CSP.SuperUsers.Get.', Comment = 'is-IS=Leiðréttu tilgreinda færibreytu og endurtaktu lesturinn. Notaðu Help.Implementation.Get fyrir CSP.SuperUsers.Get.';
        NotFoundErr: Label 'The requested company does not exist.', Comment = 'is-IS=Umbeðið fyrirtæki er ekki til.';
        RoleFilterTok: Label 'SUPER|SECURITY', Locked = true;
        LastLoginFieldDescTxt: Label 'Per-company previous sign-in, the same source as CSP.DormantUsers.Get. Absent when there is no previous recorded sign-in (never signed in, or only one sign-in); such a user is dormant. Absent with dormant false and partial true when the date cannot be read.', Comment = 'is-IS=Fyrri innskráning í fyrirtækinu, sami uppruni og CSP.DormantUsers.Get. Reiturinn vantar þegar engin fyrri innskráning er skráð (aldrei skráð inn eða aðeins ein innskráning); slíkur notandi er óvirkur. Reiturinn vantar, með dormant false og partial true, þegar dagsetningin er ólæsileg.';
        PartialWhenUnreadableTxt: Label 'True when a login date could not be read.', Comment = 'is-IS=True þegar ekki er hægt að lesa innskráningardagsetningu.';
        ResponseJsonTok: Label '{"contentType":"text/json","fields":[{"name":"companyName","type":"string"},{"name":"dormantDays","type":"integer"},{"name":"count","type":"integer","description":"Number of users returned."},{"name":"users","type":"array","children":[{"name":"userSecurityId","type":"string"},{"name":"userName","type":"string"},{"name":"state","type":"string","description":"Enabled or Disabled."},{"name":"roles","type":"array","description":"SUPER and/or SECURITY."},{"name":"allCompanies","type":"boolean","description":"True when a grant has a blank company."},{"name":"companies","type":"array","description":"Companies named by company-limited grants."},{"name":"grantedVia","type":"array","description":"Direct and/or SecurityGroup."},{"name":"securityGroups","type":"array","description":"Codes of the groups that grant it."},{"name":"lastLoginDateTime","type":"string","description":"%1"},{"name":"dormant","type":"boolean"}]},{"name":"warnings","type":"array","description":"DormantSuperUsers and ManySuperUsers (more than 5), each with a count."},{"name":"partial","type":"boolean","description":"%2"}]}', Locked = true, Comment = '%1 = lastLoginDateTime description; %2 = partial description.';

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
        DescriptionTxt: Label 'Audit SUPER and SECURITY: every user holding them directly or through a security group, with company, state, last login and dormant flag.', Comment = 'is-IS=Úttekt á SUPER og SECURITY: allir notendur sem hafa þær beint eða í gegnum öryggishóp, með fyrirtæki, stöðu, síðustu innskráningu og merki um óvirkni.';
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>Declares an outbound read.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Returns localized audit terms.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'super users, administrators, security audit, SUPER, SECURITY, dormant administrators, security groups, admin list', Comment = 'is-IS=ofurnotendur, kerfisstjórar, öryggisúttekt, SUPER, SECURITY, óvirkir stjórnendur, öryggishópar, listi stjórnenda';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains when to choose this read.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Validates the request and lists SUPER and SECURITY holders with their grant route.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Company: Record Company;
        Gate: Codeunit "CSP Gate ori";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        Users: JsonArray;
        Warnings: JsonArray;
        RequestedCompany: Text;
        DormantDays: Integer;
        DormantCount: Integer;
        UserCount: Integer;
        LoginUnreadable: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        GetParameters(DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Request := Argument.GetRequestJson();
        DormantDays := 90;
        if not ReadText(Request, 'companyName', RequestedCompany, Argument) then
            exit;
        if not ReadInteger(Request, 'dormantDays', DormantDays, Argument) then
            exit;
        if (DormantDays < 1) or (DormantDays > 3650) then begin
            Invalid('dormantDays', Argument);
            exit;
        end;
        if RequestedCompany <> '' then
            if (StrLen(RequestedCompany) > 50) or not Company.Get(RequestedCompany) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'companyName', RequestedCompany, ExpectedTxt, NextStepTxt);
                exit;
            end;
        UserCount := WriteUsers(RequestedCompany, DormantDays, Users, DormantCount, LoginUnreadable);
        if DormantCount > 0 then
            Warnings.Add(Warning('DormantSuperUsers', DormantCount));
        if UserCount > 5 then
            Warnings.Add(Warning('ManySuperUsers', UserCount));
        Result.Add('companyName', RequestedCompany);
        Result.Add('dormantDays', DormantDays);
        Result.Add('count', UserCount);
        Result.Add('users', Users);
        Result.Add('warnings', Warnings);
        Result.Add('partial', LoginUnreadable);
        Argument.SetResponseJson(Result);
    end;

    local procedure WriteUsers(RequestedCompany: Text; DormantDays: Integer; var Users: JsonArray; var DormantCount: Integer; var LoginUnreadable: Boolean) UserCount: Integer
    var
        TargetUser: Record User;
        TempMember: Record "Security Group Member Buffer" temporary;
        TempGroup: Record "Security Group Buffer" temporary;
        SecurityGroupMgt: Codeunit "Security Group";
        Candidates: Dictionary of [Guid, Boolean];
        GroupSids: Dictionary of [Text, Guid];
        Entry: JsonObject;
        Handled: Boolean;
    begin
        OnReadSecurityGroups(TempGroup, TempMember, Handled);
        if not Handled then begin
            SecurityGroupMgt.GetGroups(TempGroup, false);
            SecurityGroupMgt.GetMembers(TempMember);
        end;
        if TempGroup.FindSet() then
            repeat
                GroupSids.Add(TempGroup.Code, TempGroup."Group User SID");
            until TempGroup.Next() = 0;
        CollectCandidates(RequestedCompany, TempMember, GroupSids, Candidates);
        TargetUser.SetCurrentKey("User Name");
        if TargetUser.FindSet() then
            repeat
                if Candidates.ContainsKey(TargetUser."User Security ID") then begin
                    Clear(Entry);
                    if BuildEntry(TargetUser, RequestedCompany, DormantDays, TempMember, GroupSids, Entry, LoginUnreadable) then
                        DormantCount += 1;
                    Users.Add(Entry);
                    UserCount += 1;
                end;
            until TargetUser.Next() = 0;
    end;

    local procedure CollectCandidates(RequestedCompany: Text; var TempMember: Record "Security Group Member Buffer" temporary; GroupSids: Dictionary of [Text, Guid]; var Candidates: Dictionary of [Guid, Boolean])
    var
        AccessControl: Record "Access Control";
        TargetUser: Record User;
        GroupUserSids: List of [Guid];
        GroupCode: Text;
    begin
        GroupUserSids := GroupSids.Values();
        SetHolderFilters(AccessControl, RequestedCompany);
        if AccessControl.FindSet() then
            repeat
                // A group's backing User row is a grant principal, not a person to audit.
                if not GroupUserSids.Contains(AccessControl."User Security ID") then
                    if TargetUser.Get(AccessControl."User Security ID") then
                        AddCandidate(Candidates, TargetUser);
                foreach GroupCode in GroupSids.Keys() do
                    if GroupSids.Get(GroupCode) = AccessControl."User Security ID" then begin
                        TempMember.SetRange("Security Group Code", CopyStr(GroupCode, 1, MaxStrLen(TempMember."Security Group Code")));
                        if TempMember.FindSet() then
                            repeat
                                if TargetUser.Get(TempMember."User Security ID") then
                                    AddCandidate(Candidates, TargetUser);
                            until TempMember.Next() = 0;
                        TempMember.Reset();
                    end;
            until AccessControl.Next() = 0;
    end;

    [InternalEvent(false)]
    local procedure OnReadSecurityGroups(var TempGroup: Record "Security Group Buffer" temporary; var TempMember: Record "Security Group Member Buffer" temporary; var Handled: Boolean)
    begin
    end;

    local procedure AddCandidate(var Candidates: Dictionary of [Guid, Boolean]; TargetUser: Record User)
    begin
        if not Candidates.ContainsKey(TargetUser."User Security ID") then
            Candidates.Add(TargetUser."User Security ID", true);
    end;

    local procedure SetHolderFilters(var AccessControl: Record "Access Control"; RequestedCompany: Text)
    begin
        AccessControl.SetFilter("Role ID", RoleFilterTok);
        if RequestedCompany <> '' then
            AccessControl.SetFilter("Company Name", '%1|%2', '', CopyStr(RequestedCompany, 1, 30));
    end;

    /// <returns>True when the user is dormant.</returns>
    local procedure BuildEntry(TargetUser: Record User; RequestedCompany: Text; DormantDays: Integer; var TempMember: Record "Security Group Member Buffer" temporary; GroupSids: Dictionary of [Text, Guid]; var Entry: JsonObject; var LoginUnreadable: Boolean) Dormant: Boolean
    var
        UserReader: Codeunit "CSP User Reader ori";
        LastLogin: DateTime;
        Roles: List of [Text];
        Companies: List of [Text];
        Groups: List of [Text];
        Routes: List of [Text];
        RoleArray: JsonArray;
        CompanyArray: JsonArray;
        GroupArray: JsonArray;
        RouteArray: JsonArray;
        Item: Text;
        AllCompanies: Boolean;
    begin
        AddGrants(TargetUser."User Security ID", RequestedCompany, Roles, Companies, AllCompanies);
        if Roles.Count() > 0 then
            Routes.Add('Direct');
        TempMember.SetRange("User Security ID", TargetUser."User Security ID");
        if TempMember.FindSet() then
            repeat
                if GroupSids.ContainsKey(TempMember."Security Group Code") then
                    if AddGrants(GroupSids.Get(TempMember."Security Group Code"), RequestedCompany, Roles, Companies, AllCompanies) then begin
                        if not Groups.Contains(TempMember."Security Group Code") then
                            Groups.Add(TempMember."Security Group Code");
                        if not Routes.Contains('SecurityGroup') then
                            Routes.Add('SecurityGroup');
                    end;
            until TempMember.Next() = 0;
        TempMember.Reset();
        foreach Item in Roles do
            RoleArray.Add(Item);
        foreach Item in Companies do
            CompanyArray.Add(Item);
        foreach Item in Groups do
            GroupArray.Add(Item);
        foreach Item in Routes do
            RouteArray.Add(Item);
        Entry.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Entry.Add('userName', TargetUser."User Name");
        if TargetUser.State = TargetUser.State::Enabled then
            Entry.Add('state', 'Enabled')
        else
            Entry.Add('state', 'Disabled');
        Entry.Add('roles', RoleArray);
        Entry.Add('allCompanies', AllCompanies);
        Entry.Add('companies', CompanyArray);
        Entry.Add('grantedVia', RouteArray);
        Entry.Add('securityGroups', GroupArray);
        // Shared with CSP.DormantUsers.Get; an unreadable date is never dormant and makes the read partial.
        if UserReader.ReadLastLogin(TargetUser."User Security ID", LastLogin) then begin
            if LastLogin <> 0DT then
                Entry.Add('lastLoginDateTime', LastLogin);
            Dormant := UserReader.IsDormant(LastLogin, DormantDays);
        end else
            LoginUnreadable := true;
        Entry.Add('dormant', Dormant);
    end;

    /// <returns>True when the holder SID has at least one SUPER or SECURITY row in scope.</returns>
    local procedure AddGrants(HolderSid: Guid; RequestedCompany: Text; var Roles: List of [Text]; var Companies: List of [Text]; var AllCompanies: Boolean) Found: Boolean
    var
        AccessControl: Record "Access Control";
    begin
        SetHolderFilters(AccessControl, RequestedCompany);
        AccessControl.SetRange("User Security ID", HolderSid);
        if AccessControl.FindSet() then
            repeat
                Found := true;
                if not Roles.Contains(AccessControl."Role ID") then
                    Roles.Add(AccessControl."Role ID");
                if AccessControl."Company Name" = '' then
                    AllCompanies := true
                else
                    if not Companies.Contains(AccessControl."Company Name") then
                        Companies.Add(AccessControl."Company Name");
            until AccessControl.Next() = 0;
    end;

    local procedure Warning(Code: Text; Count: Integer) Result: JsonObject
    begin
        Result.Add('code', Code);
        Result.Add('count', Count);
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

    /// <summary>Declares version 1.0 and JSON; no subject is used.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"none"},"dataRequired":false,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>No target identifier applies.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Declares every accepted request parameter and its bounds.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
    begin
        Parameter := ContractMgt.Parameter('companyName', 'string', false, 'Exact existing company name. Only SUPER and SECURITY rows for all companies or this company count. Default all companies.');
        Parameter.Add('default', 'all companies');
        Parameters.Add(Parameter);
        Parameter := ContractMgt.Parameter('dormantDays', 'integer', false, 'A user without a login in this many days (or never) is flagged dormant. 1 to 3650.');
        Parameter.Add('default', 90);
        Parameters.Add(Parameter);
        exit(true);
    end;

    /// <summary>Describes the user list and warnings.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    begin
        Response.ReadFrom(StrSubstNo(ResponseJsonTok, LastLoginFieldDescTxt, PartialWhenUnreadableTxt));
        exit(true);
    end;

    /// <summary>Documents authorization failures.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        Errors.ReadFrom('[{"code":"PermissionDenied","when":"Caller fails the shared CSP gate.","fix":"Assign BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)."},{"code":"RecordNotFound","when":"companyName does not exist.","fix":"Use an exact company name."},{"code":"InvalidParameterFormat","when":"dormantDays is not a whole number from 1 to 3650.","fix":"Correct the value."}]');
        Gate.AddUnknownParameterError(Errors);
        exit(true);
    end;

    /// <summary>Declares a read without changes.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"read","changes":"None. Foundation request logging and metering follow Foundation policy.","idempotent":true,"permissionSet":"BIFROST CSP ori"}');
        exit(true);
    end;

    /// <summary>No app-specific meters supplement Foundation metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Points to the detailed permission reads and the staged change.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        Related.ReadFrom('[{"name":"CSP.UserPermissions.Get","useInsteadWhen":"Read the rights of one user."},{"name":"CSP.AccessControl.Prepare","useInsteadWhen":"Stage removing SUPER from a user found here."}]');
        exit(true);
    end;

    /// <summary>Describes the audit workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.SuperUsers.Get","purpose":"List administrators and flag dormant ones."},{"messageType":"CSP.AccessControl.Prepare","purpose":"Optional: stage removing SUPER from a dormant user; apply is a separate confirmed step."}]}');
        exit(true);
    end;

    /// <summary>Shows an audit request.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Which users are administrators and dormant for 180 days?","request":{"type":"CSP.SuperUsers.Get","version":"1.0","data":{"dormantDays":180}},"response":{"status":"Success","companyName":"","dormantDays":180,"count":1,"users":[{"userSecurityId":"5f1c2d3e-0000-4000-8000-000000000001","userName":"ADMIN","state":"Enabled","roles":["SUPER"],"allCompanies":true,"companies":[],"grantedVia":["Direct"],"securityGroups":[],"lastLoginDateTime":"2026-12-05T08:00:00Z","dormant":false}],"warnings":[],"partial":false}}]');
        exit(true);
    end;

    /// <summary>Explains the route of the audit.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'SUPER audit. Reads Access Control rows for SUPER and SECURITY, including rows granted to security groups, and resolves group members. Flags users without a login in dormantDays and warns when more than 5 users hold them.';
        exit(true);
    end;

    /// <summary>Explains limits of the audit.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'SUPER (DATA) is not listed. Role names, states, routes and warning codes are invariant English tokens in both locales. A delegated-admin flag is not returned because Business Central has no public API for it. Last login comes from the User Login table and is empty for users that never signed in.';
        exit(true);
    end;
}

namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>
/// Applies a permission set add or remove for a user. Payload: <c>action</c> (Add or Remove), <c>userSecurityId</c>,
/// <c>roleId</c>, and optionally <c>appId</c>, <c>scope</c> (System or Tenant) and <c>companyName</c>.
/// The last enabled SUPER user can never lose SUPER, and SUPER or SECURITY grants carry a warning.
/// </summary>
codeunit 73741113 "CSP AccessControl Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;
    Permissions = tabledata "Access Control" = r,
                  tabledata User = r;

    var
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;
        AddTok: Label 'Add', Locked = true;
        RemoveTok: Label 'Remove', Locked = true;
        ExtendTok: Label 'Extend', Locked = true;
        BadActionErr: Label 'The action must be Add, Remove or Extend.', Comment = 'is-IS=Aðgerðin verður að vera Add, Remove eða Extend.';
        MissingErr: Label 'The payload must contain %1.', Comment = '%1 = the property name, is-IS=Gögnin verða að innihalda %1.';
        NoUserErr: Label 'The user does not exist.', Comment = 'is-IS=Notandinn er ekki til.';
        AlreadyErr: Label 'The user already has this permission set.', Comment = 'is-IS=Notandinn er þegar með þessa heimildasamstæðu.';
        NotAssignedErr: Label 'The user does not have this permission set.', Comment = 'is-IS=Notandinn er ekki með þessa heimildasamstæðu.';
        LastSuperErr: Label 'The last enabled SUPER user cannot lose SUPER.', Comment = 'is-IS=Síðasti virki SUPER notandinn getur ekki misst SUPER.';
        NotTimeBoundErr: Label 'SUPER and SECURITY can only be granted time-bound: send reason and approveAutoRevoke (true); the access ends 2 hours after Apply, at most 8 hours after the first grant.', Comment = 'is-IS=SUPER og SECURITY er aðeins veitt tímabundið: sendu reason og approveAutoRevoke (true); aðgangur endar 2 klukkustundum eftir að beiðnin er framkvæmd, í mesta lagi 8 klukkustundum eftir fyrstu veitingu.';
        NoPermissionErr: Label 'You need permission to change user permission sets.', Comment = 'is-IS=Þú þarft heimild til að breyta heimildasamstæðum notenda.';
        DescriptionLbl: Label 'Permission set %1 for user %2', Comment = '%1 = role id, %2 = user name, is-IS=Heimildasamstæða %1 fyrir notandann %2';
        AssignedLbl: Label 'Assigned', Comment = 'is-IS=Úthlutað';
        NotAssignedLbl: Label 'Not assigned', Comment = 'is-IS=Ekki úthlutað';
        WarningLbl: Label 'WARNING: this grants full control (%1).', Comment = '%1 = SUPER or SECURITY, is-IS=VIÐVÖRUN: þetta veitir full yfirráð (%1).';
        RemoveWarningLbl: Label 'WARNING: this removes full control (%1).', Comment = '%1 = SUPER or SECURITY, is-IS=VIÐVÖRUN: þetta fjarlægir full yfirráð (%1).';
        UserLbl: Label 'User', Comment = 'is-IS=Notandi';
        CompanyLbl: Label 'Company', Comment = 'is-IS=Fyrirtæki';
        AllCompaniesLbl: Label 'All companies', Comment = 'is-IS=Öll fyrirtæki';
        DefaultEndLbl: Label '2 hours after Apply', Comment = 'is-IS=2 klukkustundir eftir að beiðnin er framkvæmd';
        LatestEndAddLbl: Label '8 hours after Apply', Comment = 'is-IS=8 klukkustundir eftir að beiðnin er framkvæmd';
        LatestEndLbl: Label 'Latest possible end', Comment = 'is-IS=Síðasti mögulegi lokatími';
        ExpiresLbl: Label 'Access ends (auto-revoke approved with this request)', Comment = 'is-IS=Aðgangur endar (sjálfvirk afturköllun samþykkt með þessari beiðni)';
        StateFingerprintTok: Label 'Assigned=%1;Supers=%2;UserEnabled=%3', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        AccessControl: Record "Access Control";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Payload: JsonObject;
        Action: Text;
        UserSid: Guid;
        RoleId: Text;
    begin
        Payload := Request.GetPayload();
        Action := GetText(Payload, 'action');
        if not (Action in [AddTok, RemoveTok, ExtendTok]) then
            Error(BadActionErr);
        UserSid := GetUserSid(Payload);
        RoleId := GetRoleId(Payload);
        if not UserExists(UserSid) then
            Error(NoUserErr);
        FilterAssignment(AccessControl, Payload, UserSid, RoleId);
        case Action of
            ExtendTok:
                begin
                    if AccessControl.IsEmpty() then
                        Error(NotAssignedErr);
                    ElevationMgt.ValidateExtend(Payload);
                end;
            AddTok:
                begin
                    if not AccessControl.IsEmpty() then
                        Error(AlreadyErr);
                    if ElevationMgt.IsPrivilegedRole(RoleId) and not ElevationMgt.IsTimeBound(Payload) then
                        Error(NotTimeBoundErr);
                    if ElevationMgt.IsTimeBound(Payload) then
                        ElevationMgt.ValidatePrepare(Payload);
                end;
            else begin
                if AccessControl.IsEmpty() then
                    Error(NotAssignedErr);
                if IsSuper(RoleId) and (CountOtherEnabledSupers(UserSid) = 0) then
                    Error(LastSuperErr);
            end;
        end;
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        AccessControl: Record "Access Control";
    begin
        if not (AccessControl.WritePermission() and AccessControl.ReadPermission()) then
            Error(NoPermissionErr);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        AccessControl: Record "Access Control";
        Payload: JsonObject;
        UserSid: Guid;
        RoleId: Text;
        Assigned: Integer;
        UserEnabled: Integer;
    begin
        Payload := Request.GetPayload();
        UserSid := GetUserSid(Payload);
        RoleId := GetRoleId(Payload);
        FilterAssignment(AccessControl, Payload, UserSid, RoleId);
        if not AccessControl.IsEmpty() then
            Assigned := 1;
        if IsEnabled(UserSid) then
            UserEnabled := 1;
        exit(StrSubstNo(StateFingerprintTok, Format(Assigned, 0, 9), Format(CountOtherEnabledSupers(CreateGuid()), 0, 9), Format(UserEnabled, 0, 9)));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        AccessControl: Record "Access Control";
        User: Record User;
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Payload: JsonObject;
        UserSid: Guid;
        RoleId: Text;
        IsAdd: Boolean;
        IsExtend: Boolean;
        UserName: Text;
        CompanyText: Text;
    begin
        Payload := Request.GetPayload();
        UserSid := GetUserSid(Payload);
        RoleId := GetRoleId(Payload);
        IsAdd := GetText(Payload, 'action') = AddTok;
        IsExtend := GetText(Payload, 'action') = ExtendTok;
        if User.Get(UserSid) then
            UserName := User."User Name";
        FilterAssignment(AccessControl, Payload, UserSid, RoleId);
        Lines.AddLine(UserLbl, UserName, UserName, false);
        case true of
            IsExtend:
                Lines.AddLine(StrSubstNo(DescriptionLbl, RoleId, UserName), AssignedLbl, AssignedLbl, false);
            IsAdd:
                Lines.AddLine(StrSubstNo(DescriptionLbl, RoleId, UserName), NotAssignedLbl, AssignedLbl, false);
            else
                Lines.AddLine(StrSubstNo(DescriptionLbl, RoleId, UserName), AssignedLbl, NotAssignedLbl, false);
        end;
        CompanyText := GetText(Payload, 'companyName', false);
        if CompanyText = '' then
            CompanyText := AllCompaniesLbl;
        Lines.AddLine(CompanyLbl, CompanyText, CompanyText, false);
        if ElevationMgt.IsTimeBound(Payload) then begin
            if ElevationMgt.UsesDefaultEnd(Payload) then
                Lines.AddLine(ExpiresLbl, '', DefaultEndLbl, false)
            else
                Lines.AddLine(ExpiresLbl, '', Format(ElevationMgt.GetValidUntil(Payload), 0, 9), false);
            if IsPrivileged(RoleId) then
                if IsExtend then
                    Lines.AddLine(LatestEndLbl, '', Format(ElevationMgt.GetExtendLatestEnd(Payload), 0, 9), false)
                else
                    Lines.AddLine(LatestEndLbl, '', LatestEndAddLbl, false);
        end;
        if IsPrivileged(RoleId) then
            if IsAdd or IsExtend then
                Lines.AddLine(StrSubstNo(WarningLbl, UpperCase(RoleId)), '', '', true)
            else
                Lines.AddLine(StrSubstNo(RemoveWarningLbl, UpperCase(RoleId)), '', '', true);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        AccessControl: Record "Access Control";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Payload: JsonObject;
        UserSid: Guid;
        RoleId: Text;
    begin
        Payload := Request.GetPayload();
        UserSid := GetUserSid(Payload);
        RoleId := GetRoleId(Payload);
        if GetText(Payload, 'action') = ExtendTok then begin
            ElevationMgt.RecordExtend(Request, Payload);
            exit;
        end;
        if GetText(Payload, 'action') = AddTok then begin
            AccessControl.Init();
            AccessControl."User Security ID" := UserSid;
            AccessControl."Role ID" := CopyStr(RoleId, 1, MaxStrLen(AccessControl."Role ID"));
            AccessControl."Company Name" := CopyStr(GetText(Payload, 'companyName', false), 1, MaxStrLen(AccessControl."Company Name"));
            AccessControl.Scope := GetScope(Payload);
            AccessControl."App ID" := GetAppId(Payload);
            AccessControl.Insert(true);
            if ElevationMgt.IsTimeBound(Payload) then
                ElevationMgt.RecordGrant(Request, Payload);
        end else begin
            FilterAssignment(AccessControl, Payload, UserSid, RoleId);
            AccessControl.DeleteAll(true);
            ElevationMgt.RecordRevoked(Payload);
        end;
    end;

    local procedure FilterAssignment(var AccessControl: Record "Access Control"; Payload: JsonObject; UserSid: Guid; RoleId: Text)
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", CopyStr(RoleId, 1, MaxStrLen(AccessControl."Role ID")));
        AccessControl.SetRange("Company Name", CopyStr(GetText(Payload, 'companyName', false), 1, MaxStrLen(AccessControl."Company Name")));
        AccessControl.SetRange(Scope, GetScope(Payload));
        AccessControl.SetRange("App ID", GetAppId(Payload));
    end;

    internal procedure CountOtherEnabledSupers(ExceptUserSid: Guid): Integer
    var
        AccessControl: Record "Access Control";
        Count: Integer;
    begin
        AccessControl.SetRange("Role ID", SuperTok);
        AccessControl.SetRange("Company Name", '');
        if AccessControl.FindSet() then
            repeat
                if (AccessControl."User Security ID" <> ExceptUserSid) and IsEnabled(AccessControl."User Security ID") then
                    Count += 1;
            until AccessControl.Next() = 0;
        exit(Count);
    end;

    local procedure IsSuper(RoleId: Text): Boolean
    begin
        exit(UpperCase(RoleId) = SuperTok);
    end;

    local procedure IsPrivileged(RoleId: Text): Boolean
    begin
        exit(UpperCase(RoleId) in [SuperTok, SecurityTok]);
    end;

    local procedure UserExists(UserSid: Guid): Boolean
    var
        User: Record User;
    begin
        exit(User.Get(UserSid));
    end;

    local procedure IsEnabled(UserSid: Guid): Boolean
    var
        User: Record User;
    begin
        exit(User.Get(UserSid) and (User.State = User.State::Enabled));
    end;

    local procedure GetUserSid(Payload: JsonObject): Guid
    var
        Result: Guid;
    begin
        if not Evaluate(Result, GetText(Payload, 'userSecurityId')) then
            Error(MissingErr, 'userSecurityId');
        exit(Result);
    end;

    local procedure GetRoleId(Payload: JsonObject): Text
    begin
        exit(GetText(Payload, 'roleId'));
    end;

    local procedure GetAppId(Payload: JsonObject): Guid
    var
        Result: Guid;
        AppText: Text;
    begin
        AppText := GetText(Payload, 'appId', false);
        if AppText <> '' then
            Evaluate(Result, AppText);
        exit(Result);
    end;

    local procedure GetScope(Payload: JsonObject): Option System,Tenant
    var
        AccessControl: Record "Access Control";
    begin
        if LowerCase(GetText(Payload, 'scope', false)) = 'tenant' then
            exit(AccessControl.Scope::Tenant);
        exit(AccessControl.Scope::System);
    end;

    local procedure GetText(Payload: JsonObject; PropertyName: Text): Text
    begin
        exit(GetText(Payload, PropertyName, true));
    end;

    local procedure GetText(Payload: JsonObject; PropertyName: Text; Required: Boolean): Text
    var
        Token: JsonToken;
    begin
        if Payload.Get(PropertyName, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    if Token.AsValue().AsText() <> '' then
                        exit(Token.AsValue().AsText());
        if Required then
            Error(MissingErr, PropertyName);
        exit('');
    end;
}

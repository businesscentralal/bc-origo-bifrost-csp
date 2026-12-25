namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;
using System.Security.Encryption;

/// <summary>
/// Copies permission set assignments and user settings from a template user to a target user, as
/// Business Central's Copy User does. Payload: <c>userSecurityId</c> (the target) and <c>templateUserSecurityId</c>.
/// Only what the target does not have yet is copied; a request that would copy nothing is refused.
/// The fingerprint is the sorted missing assignments (role, company, scope, app) and the setting values
/// that would be copied, so a swap that keeps the same counts is still stale.
/// </summary>
codeunit 73741143 "CSP User Copy Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        Helper: Codeunit "CSP User Helper ori";
        SettingsApplier: Codeunit "CSP User Settings Applier ori";
        SameUserErr: Label 'The template user and the target user must be different.', Comment = 'is-IS=Fyrirmyndarnotandinn og markmiðsnotandinn verða að vera ólíkir.';
        NothingErr: Label 'The target user already has everything the template user has. Nothing would be copied.', Comment = 'is-IS=Markmiðsnotandinn er þegar með allt sem fyrirmyndarnotandinn er með. Engu yrði afritað.';
        NoPermissionErr: Label 'You need permission to change users, permission sets and security groups.', Comment = 'is-IS=Þú þarft heimild til að breyta notendum, heimildasamstæðum og öryggishópum.';
        UserLbl: Label 'User', Comment = 'is-IS=Notandi';
        PermissionSetLbl: Label 'Permission set %1 %2', Comment = '%1 = role id, %2 = company, is-IS=Heimildasamstæða %1 %2';
        SettingLbl: Label 'Setting %1', Comment = '%1 = property name, is-IS=Stilling %1';
        NotAssignedLbl: Label 'Not assigned', Comment = 'is-IS=Ekki úthlutað';
        AssignedLbl: Label 'Assigned', Comment = 'is-IS=Úthlutað';
        WarningLbl: Label 'WARNING: this grants full control (%1).', Comment = '%1 = SUPER or SECURITY, is-IS=VIÐVÖRUN: þetta veitir full yfirráð (%1).';
        ExpiresLbl: Label 'Access ends (auto-revoke approved with this request)', Comment = 'is-IS=Aðgangur endar (sjálfvirk afturköllun samþykkt með þessari beiðni)';
        DefaultEndLbl: Label '2 hours after Apply', Comment = 'is-IS=2 klukkustundir eftir að beiðnin er framkvæmd';
        LatestEndAddLbl: Label '8 hours after Apply', Comment = 'is-IS=8 klukkustundir eftir að beiðnin er framkvæmd';
        LatestEndLbl: Label 'Latest possible end', Comment = 'is-IS=Síðasti mögulegi lokatími';
        PermissionTokenTok: Label 'P|%1|%2|%3|%4', Locked = true;
        SettingTokenTok: Label 'S|%1|%2', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Target: Guid;
        Template: Guid;
    begin
        GetUsers(Request, Target, Template);
        if Target = Template then
            Error(SameUserErr);
        if (CountMissingPermissions(Target, Template) + CountSettingChanges(Target, Template)) = 0 then
            Error(NothingErr);
        if GrantsPrivileged(Request) then
            ElevationMgt.ValidatePrepare(GetElevationPayload(Request, 'SUPER'));
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        AccessControl: Record "Access Control";
        User: Record User;
    begin
        if not (AccessControl.ReadPermission() and AccessControl.WritePermission() and User.ReadPermission() and User.WritePermission()) then
            Error(NoPermissionErr);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        CryptographyManagement: Codeunit "Cryptography Management";
        Tokens: List of [Text];
        Target: Guid;
        Template: Guid;
        PropertyName: Text;
        Canonical: Text;
    begin
        GetUsers(Request, Target, Template);
        AppendMissingPermissionTokens(Target, Template, Tokens);
        foreach PropertyName in CopiedSettings() do
            if ChangesSetting(Target, Template, PropertyName) then
                Tokens.Add(StrSubstNo(SettingTokenTok, PropertyName, SettingsApplier.GetCurrent(Template, PropertyName)));
        Canonical := JoinSorted(Tokens);
        // Text[250] is the stored fingerprint. Hash a longer list so a change past the cut is still stale.
        if StrLen(Canonical) <= MaxStrLen(Request.Fingerprint) then
            exit(Canonical);
        exit(CopyStr('H:' + CryptographyManagement.GenerateHash(Canonical, 2), 1, MaxStrLen(Request.Fingerprint)));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Source: Record "Access Control";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Target: Guid;
        Template: Guid;
        PropertyName: Text;
        ShownExpires: Boolean;
    begin
        GetUsers(Request, Target, Template);
        Lines.AddLine(UserLbl, Helper.GetUserName(Template), Helper.GetUserName(Target), false);
        Source.SetRange("User Security ID", Template);
        if Source.FindSet() then
            repeat
                if not HasAssignment(Target, Source) then begin
                    Lines.AddLine(StrSubstNo(PermissionSetLbl, Source."Role ID", Source."Company Name"), NotAssignedLbl, AssignedLbl, false);
                    if Helper.IsPrivileged(Source."Role ID") then begin
                        if not ShownExpires then begin
                            ShownExpires := true;
                            if ElevationMgt.UsesDefaultEnd(GetElevationPayload(Request, 'SUPER')) then
                                Lines.AddLine(ExpiresLbl, '', DefaultEndLbl, false)
                            else
                                Lines.AddLine(ExpiresLbl, '', Format(ElevationMgt.GetValidUntil(GetElevationPayload(Request, 'SUPER')), 0, 9), false);
                            Lines.AddLine(LatestEndLbl, '', LatestEndAddLbl, false);
                        end;
                        Lines.AddLine(StrSubstNo(WarningLbl, UpperCase(Source."Role ID")), '', '', true);
                    end;
                end;
            until Source.Next() = 0;
        foreach PropertyName in CopiedSettings() do
            if ChangesSetting(Target, Template, PropertyName) then
                Lines.AddLine(StrSubstNo(SettingLbl, PropertyName), SettingsApplier.GetCurrent(Target, PropertyName), SettingsApplier.GetCurrent(Template, PropertyName), false);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Source: Record "Access Control";
        NewAssignment: Record "Access Control";
        TempPropertyRequest: Record "CSP Change Request ori" temporary;
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Payload: JsonObject;
        Target: Guid;
        Template: Guid;
        PropertyName: Text;
    begin
        GetUsers(Request, Target, Template);
        Source.SetRange("User Security ID", Template);
        if Source.FindSet() then
            repeat
                if not HasAssignment(Target, Source) then begin
                    NewAssignment.Init();
                    NewAssignment."User Security ID" := Target;
                    NewAssignment."Role ID" := Source."Role ID";
                    NewAssignment."Company Name" := Source."Company Name";
                    NewAssignment.Scope := Source.Scope;
                    NewAssignment."App ID" := Source."App ID";
                    NewAssignment.Insert(true);
                    if Helper.IsPrivileged(NewAssignment."Role ID") then
                        ElevationMgt.RecordGrant(Request, GetGrantPayload(Request, NewAssignment));
                end;
            until Source.Next() = 0;
        Payload.Add('userSecurityId', Format(Target, 0, 4));
        foreach PropertyName in CopiedSettings() do
            if ChangesSetting(Target, Template, PropertyName) then
                Payload.Add(PropertyName, SettingsApplier.GetCurrent(Template, PropertyName));
        if Payload.Keys().Count() > 1 then begin
            TempPropertyRequest.Id := CreateGuid();
            TempPropertyRequest.SetPayload(Payload);
            TempPropertyRequest.Insert();
            SettingsApplier.Apply(TempPropertyRequest);
        end;
    end;

    /// <summary>True when the request would grant SUPER or SECURITY to the target user.</summary>
    /// <param name="Request">The request.</param>
    /// <returns>True when the template holds a privileged permission set the target lacks.</returns>
    procedure GrantsPrivileged(var Request: Record "CSP Change Request ori"): Boolean
    var
        Source: Record "Access Control";
        Target: Guid;
        Template: Guid;
    begin
        GetUsers(Request, Target, Template);
        Source.SetRange("User Security ID", Template);
        if Source.FindSet() then
            repeat
                if Helper.IsPrivileged(Source."Role ID") and not HasAssignment(Target, Source) then
                    exit(true);
            until Source.Next() = 0;
    end;

    local procedure GetElevationPayload(var Request: Record "CSP Change Request ori"; RoleId: Text) ElevationPayload: JsonObject
    var
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Payload: JsonObject;
    begin
        // The request payload carries the optional elevation fields; without validUntil the 2 h default applies.
        Payload := Request.GetPayload();
        ElevationPayload.Add('action', 'Add');
        ElevationPayload.Add('roleId', RoleId);
        ElevationMgt.AddElevationFields(Payload, ElevationPayload);
    end;

    local procedure GetGrantPayload(var Request: Record "CSP Change Request ori"; Assignment: Record "Access Control") GrantPayload: JsonObject
    begin
        GrantPayload := GetElevationPayload(Request, Assignment."Role ID");
        GrantPayload.Add('userSecurityId', Format(Assignment."User Security ID", 0, 4));
        GrantPayload.Add('appId', Format(Assignment."App ID", 0, 4));
        GrantPayload.Add('companyName', Assignment."Company Name");
        if Assignment.Scope = Assignment.Scope::Tenant then
            GrantPayload.Add('scope', 'Tenant');
    end;

    local procedure GetUsers(var Request: Record "CSP Change Request ori"; var Target: Guid; var Template: Guid)
    var
        Payload: JsonObject;
    begin
        Payload := Request.GetPayload();
        Target := Helper.GetUserSid(Payload, 'userSecurityId');
        Template := Helper.GetUserSid(Payload, 'templateUserSecurityId');
    end;

    local procedure HasAssignment(Target: Guid; Source: Record "Access Control"): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", Target);
        AccessControl.SetRange("Role ID", Source."Role ID");
        AccessControl.SetRange("Company Name", Source."Company Name");
        AccessControl.SetRange(Scope, Source.Scope);
        AccessControl.SetRange("App ID", Source."App ID");
        exit(not AccessControl.IsEmpty());
    end;

    local procedure CountMissingPermissions(Target: Guid; Template: Guid): Integer
    var
        Source: Record "Access Control";
        Count: Integer;
    begin
        Source.SetRange("User Security ID", Template);
        if Source.FindSet() then
            repeat
                if not HasAssignment(Target, Source) then
                    Count += 1;
            until Source.Next() = 0;
        exit(Count);
    end;

    local procedure CountSettingChanges(Target: Guid; Template: Guid): Integer
    var
        PropertyName: Text;
        Count: Integer;
    begin
        foreach PropertyName in CopiedSettings() do
            if ChangesSetting(Target, Template, PropertyName) then
                Count += 1;
        exit(Count);
    end;

    local procedure AppendMissingPermissionTokens(Target: Guid; Template: Guid; var Tokens: List of [Text])
    var
        Source: Record "Access Control";
    begin
        Source.SetRange("User Security ID", Template);
        if Source.FindSet() then
            repeat
                if not HasAssignment(Target, Source) then
                    Tokens.Add(StrSubstNo(PermissionTokenTok, Source."Role ID", Source."Company Name", Format(Source.Scope, 0, 9), Format(Source."App ID", 0, 4)));
            until Source.Next() = 0;
    end;

    local procedure JoinSorted(Tokens: List of [Text]) Result: Text
    var
        Sorted: List of [Text];
        Token: Text;
        Index: Integer;
        Placed: Boolean;
    begin
        foreach Token in Tokens do begin
            Placed := false;
            for Index := 1 to Sorted.Count() do
                if not Placed then
                    if Token < Sorted.Get(Index) then begin
                        Sorted.Insert(Index, Token);
                        Placed := true;
                    end;
            if not Placed then
                Sorted.Add(Token);
        end;
        foreach Token in Sorted do
            Result += Token + ';';
    end;

    local procedure ChangesSetting(Target: Guid; Template: Guid; PropertyName: Text): Boolean
    var
        Value: Text;
    begin
        Value := SettingsApplier.GetCurrent(Template, PropertyName);
        exit((Value <> '') and (Value <> SettingsApplier.GetCurrent(Target, PropertyName)));
    end;

    local procedure CopiedSettings() Result: List of [Text]
    begin
        Result.Add('languageId');
        Result.Add('localeId');
        Result.Add('timeZone');
        Result.Add('profileId');
        Result.Add('company');
    end;
}

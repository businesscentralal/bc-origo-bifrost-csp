namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>
/// Copies permission set assignments and user settings from a template user to a target user, as
/// Business Central's Copy User does. Payload: <c>userSecurityId</c> (the target) and <c>templateUserSecurityId</c>.
/// Only what the target does not have yet is copied; a request that would copy nothing is refused.
/// </summary>
codeunit 73741139 "CSP User Copy Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        Helper: Codeunit "CSP User Helper ori";
        SettingsApplier: Codeunit "CSP User Settings Applier ori";
        SameUserErr: Label 'The template user and the target user must be different.', Comment = 'is-IS=Fyrirmyndarnotandinn og markmiðsnotandinn verða að vera ólíkir.';
        NothingErr: Label 'The target user already has everything the template user has. Nothing would be copied.', Comment = 'is-IS=Markmiðsnotandinn er þegar með allt sem fyrirmyndarnotandinn er með. Engu yrði afritað.';
        NoPermissionErr: Label 'You need permission to change users, permission sets and security groups.', Comment = 'is-IS=Þú þarft heimild til að breyta notendum, heimildasettum og öryggishópum.';
        UserLbl: Label 'User', Comment = 'is-IS=Notandi';
        PermissionSetLbl: Label 'Permission set %1 %2', Comment = '%1 = role id, %2 = company, is-IS=Heimildasett %1 %2';
        SettingLbl: Label 'Setting %1', Comment = '%1 = property name, is-IS=Stilling %1';
        NotAssignedLbl: Label 'Not assigned', Comment = 'is-IS=Ekki úthlutað';
        AssignedLbl: Label 'Assigned', Comment = 'is-IS=Úthlutað';
        WarningLbl: Label 'WARNING: this grants full control (%1).', Comment = '%1 = SUPER or SECURITY, is-IS=VIÐVÖRUN: þetta veitir full yfirráð (%1).';
        FingerprintTok: Label 'Perms=%1;Settings=%2;', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Target: Guid;
        Template: Guid;
    begin
        GetUsers(Request, Target, Template);
        if Target = Template then
            Error(SameUserErr);
        if (CountMissingPermissions(Target, Template) + CountSettingChanges(Target, Template)) = 0 then
            Error(NothingErr);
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
        Target: Guid;
        Template: Guid;
    begin
        GetUsers(Request, Target, Template);
        exit(StrSubstNo(FingerprintTok, CountMissingPermissions(Target, Template), CountSettingChanges(Target, Template)));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Source: Record "Access Control";
        Target: Guid;
        Template: Guid;
        PropertyName: Text;
    begin
        GetUsers(Request, Target, Template);
        Lines.AddLine(UserLbl, Helper.GetUserName(Template), Helper.GetUserName(Target), false);
        Source.SetRange("User Security ID", Template);
        if Source.FindSet() then
            repeat
                if not HasAssignment(Target, Source) then begin
                    Lines.AddLine(StrSubstNo(PermissionSetLbl, Source."Role ID", Source."Company Name"), NotAssignedLbl, AssignedLbl, false);
                    if Helper.IsPrivileged(Source."Role ID") then
                        Lines.AddLine(StrSubstNo(WarningLbl, UpperCase(Source."Role ID")), '', '', true);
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

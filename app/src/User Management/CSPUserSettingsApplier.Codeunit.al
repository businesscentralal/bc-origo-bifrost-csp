namespace Origo.Bifrost.CSP;

using System.Environment;
using System.Environment.Configuration;
using System.Reflection;
using System.Security.AccessControl;

/// <summary>
/// Changes user settings. Payload: <c>userSecurityId</c> and at least one of <c>fullName</c>, <c>contactEmail</c>,
/// <c>languageId</c>, <c>localeId</c> (region), <c>timeZone</c>, <c>profileId</c> (role center) and <c>company</c>.
/// </summary>
codeunit 73741137 "CSP User Settings Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        Helper: Codeunit "CSP User Helper ori";
        NothingErr: Label 'The payload must contain at least one setting to change.', Comment = 'is-IS=Gögnin verða að innihalda að minnsta kosti eina stillingu til að breyta.';
        NoChangeErr: Label 'The user already has these settings.', Comment = 'is-IS=Notandinn er þegar með þessar stillingar.';
        BadNumberErr: Label '%1 must be a whole number.', Comment = '%1 = the property name, is-IS=%1 verður að vera heiltala.';
        BadProfileErr: Label 'The profile %1 does not exist.', Comment = '%1 = profile id, is-IS=Sniðið %1 er ekki til.';
        BadCompanyErr: Label 'The company %1 does not exist.', Comment = '%1 = company name, is-IS=Fyrirtækið %1 er ekki til.';
        NoPermissionErr: Label 'You need permission to change users.', Comment = 'is-IS=Þú þarft heimild til að breyta notendum.';
        UserLbl: Label 'User', Comment = 'is-IS=Notandi';
        FingerprintTok: Label '%1=%2;', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Payload: JsonObject;
        UserSid: Guid;
        PropertyName: Text;
        Value: Text;
        Changed: Boolean;
    begin
        Payload := Request.GetPayload();
        UserSid := Helper.GetUserSid(Payload, 'userSecurityId');
        foreach PropertyName in Properties() do begin
            Value := Helper.GetText(Payload, PropertyName, false);
            if Value <> '' then begin
                CheckValue(PropertyName, Value);
                if GetCurrent(UserSid, PropertyName) <> Value then
                    Changed := true;
            end;
        end;
        if not HasAny(Payload) then
            Error(NothingErr);
        if not Changed then
            Error(NoChangeErr);
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        User: Record User;
    begin
        if not (User.ReadPermission() and User.WritePermission()) then
            Error(NoPermissionErr);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        Payload: JsonObject;
        UserSid: Guid;
        PropertyName: Text;
        Result: Text;
    begin
        Payload := Request.GetPayload();
        UserSid := Helper.GetUserSid(Payload, 'userSecurityId');
        foreach PropertyName in Properties() do
            if Helper.GetText(Payload, PropertyName, false) <> '' then
                Result += StrSubstNo(FingerprintTok, PropertyName, GetCurrent(UserSid, PropertyName));
        exit(Result);
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Payload: JsonObject;
        UserSid: Guid;
        UserName: Text;
        PropertyName: Text;
        Value: Text;
    begin
        Payload := Request.GetPayload();
        UserSid := Helper.GetUserSid(Payload, 'userSecurityId');
        UserName := Helper.GetUserName(UserSid);
        Lines.AddLine(UserLbl, UserName, UserName, false);
        foreach PropertyName in Properties() do begin
            Value := Helper.GetText(Payload, PropertyName, false);
            if Value <> '' then
                Lines.AddLine(PropertyName, GetCurrent(UserSid, PropertyName), Value, false);
        end;
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Payload: JsonObject;
        UserSid: Guid;
        PropertyName: Text;
        Value: Text;
    begin
        Payload := Request.GetPayload();
        UserSid := Helper.GetUserSid(Payload, 'userSecurityId');
        foreach PropertyName in Properties() do begin
            Value := Helper.GetText(Payload, PropertyName, false);
            if Value <> '' then
                SetValue(UserSid, PropertyName, Value);
        end;
    end;

    /// <summary>The property names this change type understands.</summary>
    /// <returns>The names.</returns>
    procedure Properties() Result: List of [Text]
    begin
        Result.Add('fullName');
        Result.Add('contactEmail');
        Result.Add('languageId');
        Result.Add('localeId');
        Result.Add('timeZone');
        Result.Add('profileId');
        Result.Add('company');
    end;

    /// <summary>Returns the current value of one property for a user.</summary>
    /// <param name="UserSid">The user security id.</param>
    /// <param name="PropertyName">One of the names returned by Properties.</param>
    /// <returns>The value as text.</returns>
    procedure GetCurrent(UserSid: Guid; PropertyName: Text): Text
    var
        User: Record User;
        UserPersonalization: Record "User Personalization";
    begin
        User.Get(UserSid);
        case PropertyName of
            'fullName':
                exit(User."Full Name");
            'contactEmail':
                exit(User."Contact Email");
        end;
        // Read the table directly: Codeunit User Settings creates a record when none exists, and a read must not write.
        if not UserPersonalization.Get(UserSid) then
            exit('');
        case PropertyName of
            'languageId':
                exit(Format(UserPersonalization."Language ID", 0, 9));
            'localeId':
                exit(Format(UserPersonalization."Locale ID", 0, 9));
            'timeZone':
                exit(UserPersonalization."Time Zone");
            'profileId':
                exit(UserPersonalization."Profile ID");
            'company':
                exit(UserPersonalization.Company);
        end;
    end;

    local procedure SetValue(UserSid: Guid; PropertyName: Text; Value: Text)
    var
        User: Record User;
        AllProfile: Record "All Profile";
        TempUserSettings: Record "User Settings" temporary;
        UserSettings: Codeunit "User Settings";
        Number: Integer;
    begin
        case PropertyName of
            'fullName', 'contactEmail':
                begin
                    User.Get(UserSid);
                    if PropertyName = 'fullName' then
                        User."Full Name" := CopyStr(Value, 1, MaxStrLen(User."Full Name"))
                    else
                        User."Contact Email" := CopyStr(Value, 1, MaxStrLen(User."Contact Email"));
                    User.Modify(true);
                end;
            else begin
                UserSettings.GetUserSettings(UserSid, TempUserSettings);
                case PropertyName of
                    'languageId':
                        begin
                            Evaluate(Number, Value);
                            TempUserSettings."Language ID" := Number;
                        end;
                    'localeId':
                        begin
                            Evaluate(Number, Value);
                            TempUserSettings."Locale ID" := Number;
                        end;
                    'timeZone':
                        TempUserSettings."Time Zone" := CopyStr(Value, 1, MaxStrLen(TempUserSettings."Time Zone"));
                    'profileId':
                        begin
                            AllProfile.SetRange("Profile ID", CopyStr(Value, 1, MaxStrLen(AllProfile."Profile ID")));
                            AllProfile.FindFirst();
                            TempUserSettings."Profile ID" := AllProfile."Profile ID";
                            TempUserSettings."App ID" := AllProfile."App ID";
                            TempUserSettings.Scope := AllProfile.Scope;
                        end;
                    'company':
                        TempUserSettings.Company := CopyStr(Value, 1, MaxStrLen(TempUserSettings.Company));
                end;
                UserSettings.UpdateUserSettings(TempUserSettings);
            end;
        end;
    end;

    local procedure HasAny(Payload: JsonObject): Boolean
    var
        PropertyName: Text;
    begin
        foreach PropertyName in Properties() do
            if Helper.GetText(Payload, PropertyName, false) <> '' then
                exit(true);
    end;

    local procedure CheckValue(PropertyName: Text; Value: Text)
    var
        AllProfile: Record "All Profile";
        Company: Record Company;
        Number: Integer;
    begin
        case PropertyName of
            'languageId', 'localeId':
                if not Evaluate(Number, Value) then
                    Error(BadNumberErr, PropertyName);
            'profileId':
                begin
                    AllProfile.SetRange("Profile ID", CopyStr(Value, 1, MaxStrLen(AllProfile."Profile ID")));
                    if AllProfile.IsEmpty() then
                        Error(BadProfileErr, Value);
                end;
            'company':
                if not Company.Get(CopyStr(Value, 1, MaxStrLen(Company.Name))) then
                    Error(BadCompanyErr, Value);
        end;
    end;
}

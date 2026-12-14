namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>
/// Enables or disables a user. Payload: <c>userSecurityId</c>, <c>state</c> (Enabled or Disabled) and, to disable the
/// calling user's own account, <c>acknowledgeSelf</c> = true. The last enabled SUPER user is never disabled.
/// </summary>
codeunit 73741136 "CSP User State Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        Helper: Codeunit "CSP User Helper ori";
        EnabledTok: Label 'Enabled', Locked = true;
        DisabledTok: Label 'Disabled', Locked = true;
        BadStateErr: Label 'The state must be Enabled or Disabled.', Comment = 'is-IS=Staðan verður að vera Enabled eða Disabled.';
        SameStateErr: Label 'The user is already %1.', Comment = '%1 = the state, is-IS=Notandinn er þegar %1.';
        LastSuperErr: Label 'The last enabled SUPER user cannot be disabled.', Comment = 'is-IS=Ekki er hægt að gera síðasta virka SUPER notandann óvirkan.';
        SelfErr: Label 'You are disabling your own account. Repeat the request with acknowledgeSelf set to true to confirm that this is intended.', Comment = 'is-IS=Þú ert að gera þinn eigin aðgang óvirkan. Endurtaktu beiðnina með acknowledgeSelf stillt á true til að staðfesta að þetta sé ætlunin.';
        NoPermissionErr: Label 'You need permission to change users.', Comment = 'is-IS=Þú þarft heimild til að breyta notendum.';
        UserLbl: Label 'User', Comment = 'is-IS=Notandi';
        StateLbl: Label 'State of user %1', Comment = '%1 = user name, is-IS=Staða notandans %1';
        SuperWarningLbl: Label 'WARNING: this user holds SUPER.', Comment = 'is-IS=VIÐVÖRUN: þessi notandi er með SUPER.';
        SelfWarningLbl: Label 'WARNING: this is your own account.', Comment = 'is-IS=VIÐVÖRUN: þetta er þinn eigin aðgangur.';
        FingerprintTok: Label 'State=%1;Supers=%2', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Payload: JsonObject;
        UserSid: Guid;
        NewState: Text;
    begin
        Payload := Request.GetPayload();
        UserSid := Helper.GetUserSid(Payload, 'userSecurityId');
        NewState := GetState(Payload);
        if (NewState = EnabledTok) = Helper.IsEnabled(UserSid) then
            Error(SameStateErr, LowerCase(NewState));
        if NewState = DisabledTok then begin
            if Helper.IsSuperUser(UserSid) and (Helper.CountOtherEnabledSupers(UserSid) = 0) then
                Error(LastSuperErr);
            if (UserSid = UserSecurityId()) and (LowerCase(Helper.GetText(Payload, 'acknowledgeSelf', false)) <> 'true') then
                Error(SelfErr);
        end;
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
        UserSid: Guid;
        StateValue: Integer;
    begin
        UserSid := Helper.GetUserSid(Request.GetPayload(), 'userSecurityId');
        if Helper.IsEnabled(UserSid) then
            StateValue := 1;
        exit(StrSubstNo(FingerprintTok, Format(StateValue, 0, 9), Format(Helper.CountOtherEnabledSupers(CreateGuid()), 0, 9)));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Payload: JsonObject;
        UserSid: Guid;
        UserName: Text;
        NewState: Text;
    begin
        Payload := Request.GetPayload();
        UserSid := Helper.GetUserSid(Payload, 'userSecurityId');
        UserName := Helper.GetUserName(UserSid);
        NewState := GetState(Payload);
        Lines.AddLine(UserLbl, UserName, UserName, false);
        if NewState = EnabledTok then
            Lines.AddLine(StrSubstNo(StateLbl, UserName), DisabledTok, EnabledTok, false)
        else
            Lines.AddLine(StrSubstNo(StateLbl, UserName), EnabledTok, DisabledTok, false);
        if Helper.IsSuperUser(UserSid) then
            Lines.AddLine(SuperWarningLbl, '', '', true);
        if UserSid = UserSecurityId() then
            Lines.AddLine(SelfWarningLbl, '', '', true);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        User: Record User;
        Payload: JsonObject;
    begin
        Payload := Request.GetPayload();
        User.Get(Helper.GetUserSid(Payload, 'userSecurityId'));
        if GetState(Payload) = EnabledTok then
            User.Validate(State, User.State::Enabled)
        else
            User.Validate(State, User.State::Disabled);
        User.Modify(true);
    end;

    local procedure GetState(Payload: JsonObject): Text
    var
        Value: Text;
    begin
        Value := Helper.GetText(Payload, 'state');
        case LowerCase(Value) of
            'enabled':
                exit(EnabledTok);
            'disabled':
                exit(DisabledTok);
        end;
        Error(BadStateErr);
    end;
}

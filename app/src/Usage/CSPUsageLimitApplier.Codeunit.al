namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>
/// Change type UsageLimit: sets the company quota, the initial-user quota, or one user's quota through the
/// Foundation message-quota facade. 0 means unlimited. A negative value is refused. Nothing here reads or grants
/// Foundation setup tabledata.
/// </summary>
codeunit 73741192 "CSP Usage Limit Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;
    Permissions = tabledata User = r;

    var
        NegativeErr: Label 'The monthly message quota cannot be negative. Use 0 for unlimited.', Comment = 'is-IS=Mánaðarlegur skilaboðakvóti má ekki vera neikvæður. Notaðu 0 fyrir ótakmarkaðan kvóta.';
        NoneErr: Label 'Name at least one of companyQuota, initialUserQuota or userQuota.', Comment = 'is-IS=Nefndu að minnsta kosti eitt af companyQuota, initialUserQuota eða userQuota.';
        PairErr: Label 'userSecurityId and userQuota must be sent together.', Comment = 'is-IS=userSecurityId og userQuota verða að fylgjast að.';
        BadIntegerErr: Label 'The property %1 must be an integer of 0 or more.', Comment = '%1 = property name, is-IS=Eigindin %1 verður að vera heiltala sem er 0 eða hærri.';
        BadUserErr: Label 'The property userSecurityId must be the security id of a user.', Comment = 'is-IS=Eigindin userSecurityId verður að vera öryggisauðkenni notanda.';
        UnknownUserErr: Label 'The user %1 does not exist.', Comment = '%1 = user security id, is-IS=Notandinn %1 er ekki til.';
        UnknownKeyErr: Label 'The property %1 is not a parameter of this change.', Comment = '%1 = property name, is-IS=Eigindin %1 er ekki færibreyta þessarar breytingar.';
        CompanyLbl: Label 'Company monthly quota', Comment = 'is-IS=Mánaðarlegur kvóti fyrirtækis';
        InitialLbl: Label 'Initial user monthly quota', Comment = 'is-IS=Upphaflegur mánaðarlegur kvóti notanda';
        UserLbl: Label 'User monthly quota', Comment = 'is-IS=Mánaðarlegur kvóti notanda';
        UnlimitedLbl: Label '%1 (unlimited)', Comment = '%1 = zero, is-IS=%1 (ótakmarkað)';
        SummaryLbl: Label 'Usage limits', Comment = 'is-IS=Notkunarmörk';
        FingerprintTok: Label 'C=%1;I=%2;U=%3:%4', Locked = true;
        CompanyKeyTok: Label 'companyQuota', Locked = true;
        InitialKeyTok: Label 'initialUserQuota', Locked = true;
        UserKeyTok: Label 'userSecurityId', Locked = true;
        UserQuotaKeyTok: Label 'userQuota', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    begin
        CheckPayload(Request.GetPayload());
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    begin
        // The Foundation facade carries its own inherent permissions. The CSP gate already limited who could stage.
        Request.TestField(Type, Request.Type::UsageLimit);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        Payload: JsonObject;
        UserSid: Guid;
        HasCompany: Boolean;
        HasInitial: Boolean;
        HasUser: Boolean;
        CompanyQuota: Integer;
        InitialQuota: Integer;
        UserQuota: Integer;
    begin
        Payload := Request.GetPayload();
        ReadPayload(Payload, HasCompany, CompanyQuota, HasInitial, InitialQuota, HasUser, UserSid, UserQuota);
        exit(StrSubstNo(FingerprintTok, FingerPart(HasCompany, CompanyQuota), FingerPart(HasInitial, InitialQuota),
            FingerUser(HasUser, UserSid), FingerPart(HasUser, UserQuota)));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Quota: Codeunit "Message Quota ori";
        Payload: JsonObject;
        UserSid: Guid;
        HasCompany: Boolean;
        HasInitial: Boolean;
        HasUser: Boolean;
        CompanyQuota: Integer;
        InitialQuota: Integer;
        UserQuota: Integer;
    begin
        Payload := Request.GetPayload();
        ReadPayload(Payload, HasCompany, CompanyQuota, HasInitial, InitialQuota, HasUser, UserSid, UserQuota);
        if HasCompany then
            Lines.AddLine(CompanyLbl, FormatQuota(Quota.GetCompanyMonthlyQuota()), FormatQuota(CompanyQuota), false);
        if HasInitial then
            Lines.AddLine(InitialLbl, FormatQuota(Quota.GetInitialUserMonthlyQuota()), FormatQuota(InitialQuota), false);
        if HasUser then
            Lines.AddLine(UserLbl, FormatQuota(Quota.GetUserMonthlyQuota(UserSid)), FormatQuota(UserQuota), false);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Quota: Codeunit "Message Quota ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Payload: JsonObject;
        UserSid: Guid;
        HasCompany: Boolean;
        HasInitial: Boolean;
        HasUser: Boolean;
        CompanyQuota: Integer;
        InitialQuota: Integer;
        UserQuota: Integer;
        Before: Integer;
    begin
        Payload := Request.GetPayload();
        ReadPayload(Payload, HasCompany, CompanyQuota, HasInitial, InitialQuota, HasUser, UserSid, UserQuota);
        if HasCompany then begin
            Before := Quota.GetCompanyMonthlyQuota();
            Quota.SetCompanyMonthlyQuota(CompanyQuota);
            Mgt.LogChange(Request.Id, CompanyLbl, FormatQuota(Before), FormatQuota(CompanyQuota), true, 0);
        end;
        if HasInitial then begin
            Before := Quota.GetInitialUserMonthlyQuota();
            Quota.SetInitialUserMonthlyQuota(InitialQuota);
            Mgt.LogChange(Request.Id, InitialLbl, FormatQuota(Before), FormatQuota(InitialQuota), true, 0);
        end;
        if HasUser then begin
            Before := Quota.GetUserMonthlyQuota(UserSid);
            Quota.SetUserMonthlyQuota(UserSid, UserQuota);
            Mgt.LogChange(Request.Id, UserLbl, FormatQuota(Before), FormatQuota(UserQuota), true, 0);
        end;
    end;

    /// <summary>Checks a request object and returns the payload stored on the change request.</summary>
    /// <param name="RequestJson">The message data.</param>
    /// <param name="Payload">Receives companyQuota, initialUserQuota and or userSecurityId plus userQuota.</param>
    procedure BuildPayload(RequestJson: JsonObject; var Payload: JsonObject)
    var
        UserSid: Guid;
        HasCompany: Boolean;
        HasInitial: Boolean;
        HasUser: Boolean;
        CompanyQuota: Integer;
        InitialQuota: Integer;
        UserQuota: Integer;
        KeyName: Text;
    begin
        Clear(Payload);
        foreach KeyName in RequestJson.Keys() do
            if not (KeyName in [CompanyKeyTok, InitialKeyTok, UserKeyTok, UserQuotaKeyTok]) then
                Error(UnknownKeyErr, KeyName);
        ReadOptionalQuota(RequestJson, 'companyQuota', HasCompany, CompanyQuota);
        ReadOptionalQuota(RequestJson, 'initialUserQuota', HasInitial, InitialQuota);
        ReadOptionalQuota(RequestJson, 'userQuota', HasUser, UserQuota);
        if HasCompany then
            Payload.Add(CompanyKeyTok, CompanyQuota);
        if HasInitial then
            Payload.Add(InitialKeyTok, InitialQuota);
        if RequestJson.Contains('userSecurityId') or HasUser then begin
            UserSid := ReadUserSid(RequestJson);
            Payload.Add(UserKeyTok, Format(UserSid, 0, 4));
            if not HasUser then
                Error(PairErr);
            Payload.Add(UserQuotaKeyTok, UserQuota);
        end;
        CheckPayload(Payload);
    end;

    /// <summary>Short text for the change-request list.</summary>
    /// <returns>Usage limits.</returns>
    procedure GetSummary(): Text
    begin
        exit(SummaryLbl);
    end;

    local procedure CheckPayload(Payload: JsonObject)
    var
        UserSid: Guid;
        HasCompany: Boolean;
        HasInitial: Boolean;
        HasUser: Boolean;
        CompanyQuota: Integer;
        InitialQuota: Integer;
        UserQuota: Integer;
    begin
        ReadPayload(Payload, HasCompany, CompanyQuota, HasInitial, InitialQuota, HasUser, UserSid, UserQuota);
        if not (HasCompany or HasInitial or HasUser) then
            Error(NoneErr);
        if HasCompany and (CompanyQuota < 0) then
            Error(NegativeErr);
        if HasInitial and (InitialQuota < 0) then
            Error(NegativeErr);
        if HasUser and (UserQuota < 0) then
            Error(NegativeErr);
        if HasUser and not UserExists(UserSid) then
            Error(UnknownUserErr, Format(UserSid, 0, 4));
    end;

    local procedure ReadPayload(Payload: JsonObject; var HasCompany: Boolean; var CompanyQuota: Integer; var HasInitial: Boolean; var InitialQuota: Integer; var HasUser: Boolean; var UserSid: Guid; var UserQuota: Integer)
    begin
        HasCompany := ReadStoredQuota(Payload, CompanyKeyTok, CompanyQuota);
        HasInitial := ReadStoredQuota(Payload, InitialKeyTok, InitialQuota);
        HasUser := Payload.Contains(UserKeyTok);
        if HasUser then begin
            UserSid := ReadUserSid(Payload);
            if not ReadStoredQuota(Payload, UserQuotaKeyTok, UserQuota) then
                Error(PairErr);
        end;
    end;

    local procedure ReadOptionalQuota(Payload: JsonObject; Name: Text; var Present: Boolean; var QuotaValue: Integer)
    var
        Token: JsonToken;
    begin
        Present := false;
        QuotaValue := 0;
        if not Payload.Get(Name, Token) then
            exit;
        if not TryReadQuota(Token, QuotaValue) then
            Error(BadIntegerErr, Name);
        if QuotaValue < 0 then
            Error(NegativeErr);
        Present := true;
    end;

    local procedure ReadStoredQuota(Payload: JsonObject; Name: Text; var QuotaValue: Integer): Boolean
    var
        Token: JsonToken;
    begin
        QuotaValue := 0;
        if not Payload.Get(Name, Token) then
            exit(false);
        if not TryReadQuota(Token, QuotaValue) then
            Error(BadIntegerErr, Name);
        exit(true);
    end;

    local procedure ReadUserSid(Payload: JsonObject): Guid
    var
        Token: JsonToken;
        UserSid: Guid;
        UserText: Text;
    begin
        if not Payload.Get(UserKeyTok, Token) or not Token.IsValue() or Token.AsValue().IsNull() then
            Error(PairErr);
        UserText := Token.AsValue().AsText();
        if not Evaluate(UserSid, UserText) or IsNullGuid(UserSid) then
            Error(BadUserErr);
        exit(UserSid);
    end;

    [TryFunction]
    local procedure TryReadQuota(Token: JsonToken; var QuotaValue: Integer)
    var
        DecimalValue: Decimal;
    begin
        DecimalValue := Token.AsValue().AsDecimal();
        if DecimalValue <> Round(DecimalValue, 1) then
            Error('');
        QuotaValue := DecimalValue;
    end;

    local procedure UserExists(UserSid: Guid): Boolean
    var
        User: Record User;
    begin
        exit(User.Get(UserSid));
    end;

    local procedure FormatQuota(QuotaValue: Integer): Text
    begin
        if QuotaValue = 0 then
            exit(StrSubstNo(UnlimitedLbl, 0));
        exit(Format(QuotaValue));
    end;

    local procedure FingerPart(Present: Boolean; QuotaValue: Integer): Text
    begin
        if not Present then
            exit('-');
        exit(Format(QuotaValue, 0, 9));
    end;

    local procedure FingerUser(Present: Boolean; UserSid: Guid): Text
    begin
        if not Present then
            exit('-');
        exit(Format(UserSid, 0, 4));
    end;
}

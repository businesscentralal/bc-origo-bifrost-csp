namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// CSP.UsageLimit.Get and CSP.UsageLimit.Prepare. Quotas are restored to the values captured on the first test.
/// </summary>
codeunit 98471 "CSP Usage Limit Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        RunnerSetupCreated: Boolean;
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        CompanyKeyTok: Label 'csp50-company', Locked = true;
        InitialKeyTok: Label 'csp50-initial', Locked = true;
        UserKeyTok: Label 'csp50-user', Locked = true;
        UserKnownKeyTok: Label 'csp50-user-known', Locked = true;
        CompanyAndUserRequestTok: Label '{"companyQuota":%1,"userSecurityId":"%2","userQuota":%3}', Locked = true;
        InitialAndUserRequestTok: Label '{"initialUserQuota":%1,"userSecurityId":"%2","userQuota":%3}', Locked = true;
        UserGetRequestTok: Label '{"userSecurityId":"%1"}', Locked = true;
        UserAndQuotaRequestTok: Label '{"userSecurityId":"%1","userQuota":%2}', Locked = true;
        OneValueRequestTok: Label '{"%1":%2}', Locked = true;
        TestSetTok: Label 'CSP Setup Test ori', Locked = true;
        CompanyRequestTok: Label '{"companyQuota":%1}', Locked = true;

    /// <summary>A CSP user stages a company quota above the current count and Apply writes it.</summary>
    [Test]
    procedure Scenario_Happy_CompanyQuota_1033()
    begin
        VerifyCompanyQuota(1033, 'Open confirmUrl', 'Company monthly quota');
    end;

    /// <summary>The same apply flow returns the Icelandic next step.</summary>
    [Test]
    procedure Scenario_Happy_CompanyQuota_1039()
    begin
        VerifyCompanyQuota(1039, 'Opnaðu confirmUrl', 'Mánaðarlegur kvóti fyrirtækis');
    end;

    /// <summary>A negative quota is refused and the stored quota stays unchanged.</summary>
    [Test]
    procedure Scenario_Invalid_Negative_1033()
    begin
        VerifyNegative(1033, 'cannot be negative');
    end;

    /// <summary>The negative-quota refusal is Icelandic.</summary>
    [Test]
    procedure Scenario_Invalid_Negative_1039()
    begin
        VerifyNegative(1039, 'má ekki vera neikvæður');
    end;

    /// <summary>A negative quota names its key and the sent value (AC1). Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_Negative_1033()
    begin
        VerifyNegativeKeys(1033);
    end;

    /// <summary>A negative quota names its key and the sent value (AC1). Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_Negative_1039()
    begin
        VerifyNegativeKeys(1039);
    end;

    /// <summary>A fraction, a text, a null, an array and an object name the key (AC2). Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_NotInteger_1033()
    begin
        VerifyNotIntegerKeys(1033);
    end;

    /// <summary>A fraction, a text, a null, an array and an object name the key (AC2). Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_NotInteger_1039()
    begin
        VerifyNotIntegerKeys(1039);
    end;

    /// <summary>With one valid and one invalid quota only the invalid key is named (AC3). Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_OnlyInvalidKey_1033()
    begin
        VerifyOnlyInvalidKey(1033);
    end;

    /// <summary>With one valid and one invalid quota only the invalid key is named (AC3). Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_OnlyInvalidKey_1039()
    begin
        VerifyOnlyInvalidKey(1039);
    end;

    /// <summary>An invalid, unknown or missing user, and a missing user quota, name the key (AC4). Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_User_1033()
    begin
        VerifyUserKeys(1033);
    end;

    /// <summary>An invalid, unknown or missing user, and a missing user quota, name the key (AC4). Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_User_1039()
    begin
        VerifyUserKeys(1039);
    end;

    /// <summary>An unknown key is named and its value is not echoed (AC5). Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_UnknownKey_1033()
    begin
        VerifyUnknownKey(1033);
    end;

    /// <summary>An unknown key is named and its value is not echoed (AC5). Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_UnknownKey_1039()
    begin
        VerifyUnknownKey(1039);
    end;

    /// <summary>An empty request names no key (AC6). Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_Empty_1033()
    begin
        VerifyEmptyRequest(1033);
    end;

    /// <summary>An empty request names no key (AC6). Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_Empty_1039()
    begin
        VerifyEmptyRequest(1039);
    end;

    /// <summary>Only the first failure is reported, in a fixed order (Clarifications 2). Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_Order_1033()
    begin
        VerifyRefusalOrder(1033);
    end;

    /// <summary>Only the first failure is reported, in a fixed order (Clarifications 2). Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_Order_1039()
    begin
        VerifyRefusalOrder(1039);
    end;

    /// <summary>A refusal works with only the CSP permission set. Call language 1033.</summary>
    [Test]
    procedure Scenario_Refused_CspSetOnly_1033()
    begin
        VerifyRefusedCspSetOnly(1033);
    end;

    /// <summary>A refusal works with only the CSP permission set. Call language 1039.</summary>
    [Test]
    procedure Scenario_Refused_CspSetOnly_1039()
    begin
        VerifyRefusedCspSetOnly(1039);
    end;

    /// <summary>Zero is stored as unlimited and a chargeable read still succeeds.</summary>
    [Test]
    procedure Scenario_Edge_ZeroIsUnlimited()
    var
        Response: JsonObject;
    begin
        PrepareScenario();
        ApplyCompanyQuota(1033, 0);
        Assert.AreEqual(0, CompanyQuota(), '0 must be stored as unlimited.');
        Response := Call("Message Type ori"::"CSP.UsageLimit.Get", 1033, '{}');
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'A chargeable read must succeed when the quota is unlimited.');
        Assert.AreEqual(0, IntegerAt(DataAt(Response), 'companyQuota'), 'Get must return 0.');
        Finish();
    end;

    /// <summary>A caller who is not a Support/CSP user is refused in English, with a next step.</summary>
    [Test]
    procedure Scenario_Permission_Refused_1033()
    begin
        VerifyRefused(1033, 'Support/CSP users');
    end;

    /// <summary>The same refusal is Icelandic and still carries a next step.</summary>
    [Test]
    procedure Scenario_Permission_Refused_1039()
    begin
        VerifyRefused(1039, 'CSP-notendur');
    end;

    /// <summary>Get is chargeable: the company count increases by at least one.</summary>
    [Test]
    procedure Scenario_Chargeable_CountIncreases()
    var
        Before: Integer;
        Response: JsonObject;
    begin
        PrepareScenario();
        SetCompanyQuota(0);
        Before := CompanyCount();
        Response := Call("Message Type ori"::"CSP.UsageLimit.Get", 1033, '{}');
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Get must succeed while the quota is unlimited.');
        Assert.IsTrue(CompanyCount() >= Before + 1, 'Get must be chargeable.');
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", 1033, '{"companyQuota":0}');
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Prepare must succeed while the quota is unlimited.');
        Assert.IsTrue(CompanyCount() >= Before + 2, 'Prepare must be chargeable.');
        Finish();
    end;

    /// <summary>
    /// The stored cap is the company count. Outside a sandbox the Foundation gate refuses the next chargeable call
    /// with QUOTA_EXHAUSTED. In a sandbox that gate does not enforce monthly quotas. Help still succeeds either way.
    /// </summary>
    [Test]
    procedure Scenario_OverCap_HelpStillSucceeds()
    var
        EnvironmentInformation: Codeunit "Environment Information";
        Response: JsonObject;
        ResponseText: Text;
        HelpText: Text;
        Cap: Integer;
    begin
        PrepareScenario();
        SetUserQuotaUnlimited();
        SetInitialQuota(0);
        if CompanyCount() = 0 then begin
            SetCompanyQuota(1);
            Response := Call("Message Type ori"::"CSP.UsageLimit.Get", 1033, '{}');
            Assert.AreEqual('Success', TextAt(Response, 'status'), 'The first chargeable call under quota 1 must succeed.');
        end;
        Cap := CompanyCount();
        SetCompanyQuota(Cap);
        Assert.AreEqual(Cap, CompanyQuota(), 'The company cap must be the current chargeable count.');
        Response := Call("Message Type ori"::"CSP.UsageLimit.Get", 1033, '{}');
        Response.WriteTo(ResponseText);
        if EnvironmentInformation.IsSandbox() then
            Assert.AreEqual('Success', TextAt(Response, 'status'),
                'Foundation does not enforce monthly quotas in a sandbox. ' + CopyStr(ResponseText, 1, 300))
        else begin
            Assert.AreEqual('Error', TextAt(Response, 'status'), 'The Foundation gate must refuse the call. ' + CopyStr(ResponseText, 1, 300));
            Assert.AreEqual('QUOTA_EXHAUSTED', TextAt(Response, 'code'), 'The refusal must be the existing quota response.');
            Assert.AreEqual('company', TextAt(Response, 'quotaScope'), 'The company cap must be the scope that refuses.');
        end;
        Response := Call("Message Type ori"::"Help.Implementation.Get", 1033, '{"messageTypes":["CSP.UsageLimit.Get"]}', 'CSP.UsageLimit.Get', false);
        Response.WriteTo(HelpText);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Help must succeed over the cap. ' + CopyStr(HelpText, 1, 300));
        Assert.IsTrue(HelpText.Contains('CSP.UsageLimit.Get'), 'Help must include the type.');
        Finish();
    end;

    /// <summary>A user without Bifrost user setup is refused by Prepare and nothing is staged.</summary>
    [Test]
    procedure Scenario_Edge_MissingUserSetup_1033()
    begin
        VerifyMissingUserSetup(1033, 'User %1 has no Bifrost user setup. Add the user in Bifrost User Setup first.',
            'Add the user in Bifrost User Setup, then repeat the call.', 'Send 0 for unlimited');
    end;

    /// <summary>The refusal of a user without Bifrost user setup is Icelandic.</summary>
    [Test]
    procedure Scenario_Edge_MissingUserSetup_1039()
    begin
        VerifyMissingUserSetup(1039, 'Notandi %1 er ekki með notandauppsetningu í Bifröst. Bættu notandanum fyrst við í Notandauppsetningu Bifröst.',
            'Bættu notandanum við í Notandauppsetningu Bifröst og endurtaktu síðan kallið.', 'Sendu 0 fyrir ótakmarkað');
    end;

    /// <summary>The CSP role alone, without rights to the Foundation user setup, tells missing setup from a quota of 0.</summary>
    [Test]
    procedure Scenario_Edge_UserSetup_CspSetOnly()
    var
        WithoutSetup: Record User;
        WithSetup: Record User;
        ChangeRequest: Record "CSP Change Request ori";
        RequestId: Guid;
        RequestsBefore: Integer;
    begin
        PrepareScenario();
        RequestsBefore := ChangeRequest.Count();
        CreateDisabledUser(WithoutSetup);
        CreateDisabledUser(WithSetup);
        InsertUserSetup(WithSetup."User Security ID");
        PermissionsMock.Set(CspRoleTok);
        PermissionsMock.Assign(TestSetTok);
        VerifyRefusal(1033, UserQuotaRequest(WithoutSetup), 'userSecurityId', Format(WithoutSetup."User Security ID", 0, 4), 'has no Bifrost user setup');
        RequestId := StageUserQuota(1033, UserQuotaRequest(WithSetup));
        PermissionsMock.Set('SUPER');
        ChangeRequest.Get(RequestId);
        ChangeRequest.Delete(false);
        DeleteUserAndSetup(WithoutSetup);
        DeleteUserAndSetup(WithSetup);
        Assert.AreEqual(RequestsBefore, ChangeRequest.Count(), 'The test must remove its own change request.');
        Finish();
    end;

    /// <summary>A user whose setup has quota 0 (unlimited) is accepted, and Apply writes the new quota.</summary>
    [Test]
    procedure Scenario_Edge_SetupWithZeroQuota()
    var
        Target: Record User;
        ChangeRequest: Record "CSP Change Request ori";
        Quota: Codeunit "Message Quota ori";
        Response: JsonObject;
        RequestId: Guid;
        RequestsBefore: Integer;
    begin
        PrepareScenario();
        RequestsBefore := ChangeRequest.Count();
        CreateDisabledUser(Target);
        InsertUserSetup(Target."User Security ID");
        Assert.AreEqual(0, Quota.GetUserMonthlyQuota(Target."User Security ID"), 'The user must start with quota 0.');
        Response := ApplyQuotas(1033, UserQuotaRequest(Target));
        Evaluate(RequestId, TextAt(Response, 'requestId'));
        Assert.AreEqual(4, Quota.GetUserMonthlyQuota(Target."User Security ID"), 'Apply must write the user quota.');
        ChangeRequest.Get(RequestId);
        ChangeRequest.Delete(false);
        DeleteUserAndSetup(Target);
        Assert.AreEqual(RequestsBefore, ChangeRequest.Count(), 'The test must remove its own change request.');
        Finish();
    end;

    /// <summary>Setup removed after Prepare ends the request as Failed, and the company quota in it is not written.</summary>
    [Test]
    procedure Scenario_Edge_SetupRemovedBeforeApply_1033()
    begin
        VerifySetupRemovedBeforeApply(1033, 'User %1 has no Bifrost user setup. Add the user in Bifrost User Setup first.');
    end;

    /// <summary>The recorded result of the failed request is Icelandic.</summary>
    [Test]
    procedure Scenario_Edge_SetupRemovedBeforeApply_1039()
    begin
        VerifySetupRemovedBeforeApply(1039, 'Notandi %1 er ekki með notandauppsetningu í Bifröst. Bættu notandanum fyrst við í Notandauppsetningu Bifröst.');
    end;

    /// <summary>The help names the user setup in the notes, errors, parameters and preconditions. It is English in every language.</summary>
    [Test]
    procedure Scenario_Help_NamesUserSetup()
    begin
        PrepareScenario();
        VerifyHelpNamesUserSetup(1033);
        VerifyHelpNamesUserSetup(1039);
        Finish();
    end;

    /// <summary>Initial-user and current-user quotas round-trip through Prepare and Get.</summary>
    [Test]
    procedure Scenario_Happy_InitialAndUser()
    var
        Response: JsonObject;
        Data: JsonObject;
        Marker: Integer;
    begin
        PrepareScenario();
        if not UserQuotaKnown() then
            Error('The signed-in user has no Bifrost user setup, so the user quota cannot be round-tripped.');
        Marker := CompanyCount() + 25;
        ApplyQuotas(1033, StrSubstNo(InitialAndUserRequestTok,
            Marker, Format(UserSecurityId(), 0, 4), Marker + 1));
        Response := Call("Message Type ori"::"CSP.UsageLimit.Get", 1033,
            StrSubstNo(UserGetRequestTok, Format(UserSecurityId(), 0, 4)));
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Get must return the user.');
        Data := DataAt(Response);
        Assert.AreEqual(Marker, IntegerAt(Data, 'initialUserQuota'), 'Initial quota must round-trip.');
        Assert.AreEqual(Marker + 1, IntegerAt(Data, 'userQuota'), 'User quota must round-trip.');
        Finish();
    end;

    local procedure VerifyMissingUserSetup(LanguageId: Integer; ExpectedText: Text; ExpectedNextStep: Text; QuotaNextStep: Text)
    var
        Target: Record User;
        ChangeRequest: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestText: Text;
        SavedCompany: Integer;
        RequestsBefore: Integer;
    begin
        PrepareScenario();
        CreateDisabledUser(Target);
        SavedCompany := CompanyQuota();
        RequestsBefore := ChangeRequest.Count();
        RequestText := UserQuotaRequest(Target);
        VerifyRefusal(LanguageId, RequestText, 'userSecurityId', Format(Target."User Security ID", 0, 4), StrSubstNo(ExpectedText, Format(Target."User Security ID", 0, 4)));
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId, RequestText);
        Assert.AreEqual(ExpectedNextStep, TextAt(Response, 'nextStep'), 'The next step must name Bifrost User Setup.');
        // A valid company quota in the same request is not staged either.
        VerifyRefusal(LanguageId, StrSubstNo(CompanyAndUserRequestTok, SavedCompany + 7, Format(Target."User Security ID", 0, 4), 4),
            'userSecurityId', Format(Target."User Security ID", 0, 4), StrSubstNo(ExpectedText, Format(Target."User Security ID", 0, 4)));
        // A quota error is reported before the missing setup and keeps its own next step.
        VerifyRefusal(LanguageId, StrSubstNo(UserAndQuotaRequestTok, Format(Target."User Security ID", 0, 4), -1), 'userQuota', '-1', NegativeText(LanguageId, 'userQuota'));
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId, StrSubstNo(UserAndQuotaRequestTok, Format(CreateGuid(), 0, 4), 4));
        Assert.IsTrue(TextAt(Response, 'nextStep').Contains(QuotaNextStep), 'An unknown user keeps the present next step. ' + TextAt(Response, 'nextStep'));
        Assert.AreEqual(RequestsBefore, ChangeRequest.Count(), 'Nothing may be staged.');
        Assert.AreEqual(SavedCompany, CompanyQuota(), 'The company quota must not change.');
        DeleteUserAndSetup(Target);
        Finish();
    end;

    local procedure VerifySetupRemovedBeforeApply(LanguageId: Integer; ExpectedText: Text)
    var
        Target: Record User;
        UserSetup: Record "User Setup ori";
        ChangeRequest: Record "CSP Change Request ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestId: Guid;
        ResultText: Text;
        SavedCompany: Integer;
        SavedLanguage: Integer;
        Applied: Boolean;
    begin
        PrepareScenario();
        SavedCompany := CompanyQuota();
        CreateDisabledUser(Target);
        InsertUserSetup(Target."User Security ID");
        RequestId := StageUserQuota(LanguageId, StrSubstNo(CompanyAndUserRequestTok, SavedCompany + 7, Format(Target."User Security ID", 0, 4), 4));
        UserSetup.Get(Target."User Security ID");
        UserSetup.Delete(false);
        Commit();
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Applied := Mgt.ConfirmAndRecord(RequestId, ResultText);
        GlobalLanguage(SavedLanguage);
        Assert.IsFalse(Applied, 'Apply must refuse a user without Bifrost user setup. ' + ResultText);
        Assert.IsTrue(ResultText.Contains(StrSubstNo(ExpectedText, Format(Target."User Security ID", 0, 4))), 'Unexpected result. ' + ResultText);
        ChangeRequest.Get(RequestId);
        Assert.AreEqual(ChangeRequest.Status::Failed, ChangeRequest.Status, 'The request must end as Failed.');
        Assert.AreEqual(SavedCompany, CompanyQuota(), 'The company quota in the same request must not be written.');
        ChangeRequest.Delete(false);
        DeleteUserAndSetup(Target);
        Finish();
    end;

    local procedure VerifyHelpNamesUserSetup(LanguageId: Integer)
    var
        Response: JsonObject;
        HelpText: Text;
    begin
        Response := Call("Message Type ori"::"Help.Implementation.Get", LanguageId, '{"messageTypes":["CSP.UsageLimit.Prepare"]}', 'CSP.UsageLimit.Prepare', false);
        Response.WriteTo(HelpText);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Help must succeed. ' + CopyStr(HelpText, 1, 300));
        Assert.IsTrue(HelpText.Contains('A user without Bifrost user setup is refused and nothing is staged'), 'The notes must name the refusal.');
        Assert.IsTrue(HelpText.Contains('The user in userSecurityId has no Bifrost user setup.'), 'The errors must name the refusal.');
        Assert.IsTrue(HelpText.Contains('The user must have Bifrost user setup.'), 'The parameter must name the requirement.');
        Assert.IsTrue(HelpText.Contains('With userSecurityId, the user has Bifrost user setup.'), 'The preconditions must name the requirement.');
    end;

    local procedure StageUserQuota(LanguageId: Integer; RequestText: Text) RequestId: Guid
    var
        Response: JsonObject;
    begin
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId, RequestText);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Prepare must accept a user with setup. ' + TextAt(Response, 'error'));
        Evaluate(RequestId, TextAt(Response, 'requestId'));
    end;

    local procedure UserQuotaRequest(Target: Record User): Text
    begin
        exit(StrSubstNo(UserAndQuotaRequestTok, Format(Target."User Security ID", 0, 4), 4));
    end;

    local procedure InsertUserSetup(UserSid: Guid)
    var
        UserSetup: Record "User Setup ori";
    begin
        UserSetup.Init();
        UserSetup."User Security ID" := UserSid;
        UserSetup.Insert(false);
    end;

    local procedure DeleteUserAndSetup(var Target: Record User)
    var
        UserSetup: Record "User Setup ori";
    begin
        if UserSetup.Get(Target."User Security ID") then
            UserSetup.Delete(false);
        if Target.Get(Target."User Security ID") then
            Target.Delete(true);
    end;

    local procedure VerifyCompanyQuota(LanguageId: Integer; ExpectedText: Text; ExpectedPreview: Text)
    var
        Response: JsonObject;
        PreviewToken: JsonToken;
        LineToken: JsonToken;
        Marker: Integer;
    begin
        PrepareScenario();
        Marker := CompanyCount() + 40;
        Response := ApplyCompanyQuota(LanguageId, Marker);
        Assert.IsTrue(TextAt(Response, 'nextStep').Contains(ExpectedText), 'Unexpected next step. ' + TextAt(Response, 'nextStep'));
        Assert.AreEqual('Pending', TextAt(Response, 'requestStatus'), 'The status is the contract name in every language.');
        Assert.IsTrue(Response.Get('preview', PreviewToken), 'Prepare must return the preview.');
        Assert.AreEqual(1, PreviewToken.AsArray().Count(), 'One quota gives one preview line.');
        PreviewToken.AsArray().Get(0, LineToken);
        Assert.AreEqual(ExpectedPreview, TextAt(LineToken.AsObject(), 'description'), 'The preview must be in the call language.');
        Assert.AreEqual(Marker, CompanyQuota(), 'Apply must write the company quota through the facade.');
        Response := Call("Message Type ori"::"CSP.UsageLimit.Get", LanguageId, '{}');
        Assert.AreEqual(Marker, IntegerAt(DataAt(Response), 'companyQuota'), 'Get must return the applied quota.');
        Finish();
    end;

    local procedure VerifyNegative(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        Saved: Integer;
    begin
        PrepareScenario();
        Saved := CompanyQuota();
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId, '{"companyQuota":-1}');
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'A negative quota must be an error.');
        Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'The refusal must be InvalidParameter.');
        Assert.IsTrue(TextAt(Response, 'error').Contains(ExpectedText), 'Unexpected error. ' + TextAt(Response, 'error'));
        Assert.AreEqual('companyQuota', TextAt(Response, 'parameter'), 'The refusal must name the refused key.');
        Assert.AreEqual('-1', TextAt(Response, 'received'), 'The refusal must return the sent value.');
        Assert.IsTrue(Response.Contains('nextStep'), 'The refusal must include a next step.');
        Assert.AreEqual(Saved, CompanyQuota(), 'A refusal must not change the quota.');
        Finish();
    end;

    local procedure VerifyNegativeKeys(LanguageId: Integer)
    begin
        PrepareScenario();
        VerifyRefusal(LanguageId, '{"companyQuota":-1}', 'companyQuota', '-1', NegativeText(LanguageId, 'companyQuota'));
        VerifyRefusal(LanguageId, '{"initialUserQuota":-2}', 'initialUserQuota', '-2', NegativeText(LanguageId, 'initialUserQuota'));
        VerifyRefusal(LanguageId, StrSubstNo(UserAndQuotaRequestTok, Format(UserSecurityId(), 0, 4), '-3'),
            'userQuota', '-3', NegativeText(LanguageId, 'userQuota'));
        Finish();
    end;

    local procedure VerifyNotIntegerKeys(LanguageId: Integer)
    var
        LongText: Text;
        KeyName: Text;
    begin
        PrepareScenario();
        LongText := PadStr('', 300, 'x');
        foreach KeyName in QuotaKeys() do begin
            VerifyRefusal(LanguageId, StrSubstNo(OneValueRequestTok, KeyName, '1.5'), KeyName, '1.5', IntegerText(LanguageId, KeyName));
            VerifyRefusal(LanguageId, StrSubstNo(OneValueRequestTok, KeyName, '"abc"'), KeyName, 'abc', IntegerText(LanguageId, KeyName));
            VerifyRefusal(LanguageId, StrSubstNo(OneValueRequestTok, KeyName, '""'), KeyName, '', IntegerText(LanguageId, KeyName));
            VerifyRefusal(LanguageId, StrSubstNo(OneValueRequestTok, KeyName, 'null'), KeyName, '', IntegerText(LanguageId, KeyName));
            VerifyRefusal(LanguageId, StrSubstNo(OneValueRequestTok, KeyName, '[1, 2]'), KeyName, '[1,2]', IntegerText(LanguageId, KeyName));
            VerifyRefusal(LanguageId, StrSubstNo(OneValueRequestTok, KeyName, '{"a": 1}'), KeyName, '{"a":1}', IntegerText(LanguageId, KeyName));
            VerifyRefusal(LanguageId, StrSubstNo(OneValueRequestTok, KeyName, '"' + LongText + '"'), KeyName,
                CopyStr(LongText, 1, 250), IntegerText(LanguageId, KeyName));
        end;
        Finish();
    end;

    local procedure VerifyOnlyInvalidKey(LanguageId: Integer)
    begin
        PrepareScenario();
        VerifyRefusal(LanguageId, '{"companyQuota":5,"initialUserQuota":-1}', 'initialUserQuota', '-1', NegativeText(LanguageId, 'initialUserQuota'));
        VerifyRefusal(LanguageId, '{"companyQuota":1.5,"initialUserQuota":5}', 'companyQuota', '1.5', IntegerText(LanguageId, 'companyQuota'));
        Finish();
    end;

    local procedure VerifyUserKeys(LanguageId: Integer)
    var
        UnknownUser: Text;
    begin
        PrepareScenario();
        UnknownUser := Format(CreateGuid(), 0, 4);
        VerifyRefusal(LanguageId, StrSubstNo(UserAndQuotaRequestTok, 'abc', '4'), 'userSecurityId', 'abc',
            ByLanguage(LanguageId, 'must be the security id of a user', 'verður að vera öryggisauðkenni notanda'));
        VerifyRefusal(LanguageId, StrSubstNo(UserAndQuotaRequestTok, UnknownUser, '4'), 'userSecurityId', UnknownUser,
            ByLanguage(LanguageId, 'does not exist', 'er ekki til'));
        VerifyRefusal(LanguageId, '{"userQuota":4}', 'userSecurityId', '', PairText(LanguageId));
        VerifyRefusal(LanguageId, '{"userSecurityId":null,"userQuota":4}', 'userSecurityId', '', PairText(LanguageId));
        VerifyRefusal(LanguageId, '{"userSecurityId":["a"],"userQuota":4}', 'userSecurityId', '["a"]', PairText(LanguageId));
        VerifyRefusal(LanguageId, StrSubstNo(UserGetRequestTok, Format(UserSecurityId(), 0, 4)), 'userQuota', '', PairText(LanguageId));
        Finish();
    end;

    local procedure VerifyUnknownKey(LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        PrepareScenario();
        // The Foundation dispatcher refuses an undeclared key of a write type before the CSP code runs.
        Response := VerifyDispatcherUnknownKey(LanguageId, '{"companyQuota":5,"monthlyQuota":7}', 'monthlyQuota');
        Assert.AreEqual('monthlyQuota', TextAt(Response, 'parameter'), 'The refusal must name the unknown key.');
        VerifyDispatcherUnknownKey(LanguageId, '{"companyQuota":-1,"second":1,"first":1}', 'second');
        // The CSP check behind it names the key and does not echo the value.
        VerifyBuilderUnknownKey(LanguageId, '{"companyQuota":5,"monthlyQuota":7}', 'monthlyQuota');
        Finish();
    end;

    local procedure VerifyDispatcherUnknownKey(LanguageId: Integer; RequestText: Text; ExpectedKey: Text) Response: JsonObject
    var
        ChangeRequest: Record "CSP Change Request ori";
        RequestsBefore: Integer;
    begin
        RequestsBefore := ChangeRequest.Count();
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId, RequestText);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'An unknown key must be refused: ' + RequestText);
        Assert.AreEqual('UnknownParameter', TextAt(Response, 'code'), 'The dispatcher must refuse the unknown key: ' + RequestText);
        Assert.IsTrue(TextAt(Response, 'error').Contains(ByLanguage(LanguageId, 'Nothing was executed', 'Ekkert var keyrt')),
            'The refusal must follow the call language. ' + TextAt(Response, 'error'));
        Assert.IsTrue(TextAt(Response, 'error').Contains(ExpectedKey), 'The text must name the unknown key. ' + TextAt(Response, 'error'));
        Assert.AreEqual(RequestsBefore, ChangeRequest.Count(), 'A refusal must not create a change request: ' + RequestText);
    end;

    local procedure VerifyBuilderUnknownKey(LanguageId: Integer; RequestText: Text; ExpectedKey: Text)
    var
        RequestJson: JsonObject;
        RefusedKey: Text;
        ReceivedValue: Text;
        SavedLanguage: Integer;
        Built: Boolean;
    begin
        RequestJson.ReadFrom(RequestText);
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Built := TryBuildPayload(RequestJson, RefusedKey, ReceivedValue);
        GlobalLanguage(SavedLanguage);
        Assert.IsFalse(Built, 'An unknown key must be refused: ' + RequestText);
        Assert.AreEqual(ExpectedKey, RefusedKey, 'Unexpected refused key for ' + RequestText);
        Assert.AreEqual('', ReceivedValue, 'The value of an unknown key must not be echoed: ' + RequestText);
        Assert.IsTrue(GetLastErrorText().Contains(ByLanguage(LanguageId, 'is not a parameter of this change', 'er ekki færibreyta þessarar breytingar')),
            'Unexpected error. ' + GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryBuildPayload(RequestJson: JsonObject; var RefusedKey: Text; var ReceivedValue: Text)
    var
        Applier: Codeunit "CSP Usage Limit Applier ori";
        Payload: JsonObject;
        UserSetupMissing: Boolean;
    begin
        Applier.BuildPayload(RequestJson, Payload, RefusedKey, ReceivedValue, UserSetupMissing);
    end;

    local procedure VerifyEmptyRequest(LanguageId: Integer)
    begin
        PrepareScenario();
        VerifyRefusal(LanguageId, '{}', '', '', ByLanguage(LanguageId, 'Name at least one of', 'Nefndu að minnsta kosti eitt'));
        Finish();
    end;

    local procedure VerifyRefusalOrder(LanguageId: Integer)
    var
        UnknownUser: Text;
    begin
        PrepareScenario();
        UnknownUser := Format(CreateGuid(), 0, 4);
        VerifyBuilderUnknownKey(LanguageId, '{"companyQuota":-1,"second":1,"first":1}', 'second');
        VerifyRefusal(LanguageId, '{"userQuota":-3,"initialUserQuota":1.5,"companyQuota":-1}', 'companyQuota', '-1', NegativeText(LanguageId, 'companyQuota'));
        VerifyRefusal(LanguageId, '{"userQuota":-3,"initialUserQuota":1.5}', 'initialUserQuota', '1.5', IntegerText(LanguageId, 'initialUserQuota'));
        VerifyRefusal(LanguageId, '{"userQuota":-3}', 'userQuota', '-3', NegativeText(LanguageId, 'userQuota'));
        VerifyRefusal(LanguageId, StrSubstNo(UserAndQuotaRequestTok, 'abc', '-3'), 'userQuota', '-3', NegativeText(LanguageId, 'userQuota'));
        VerifyRefusal(LanguageId, StrSubstNo(UserGetRequestTok, 'abc'), 'userSecurityId', 'abc',
            ByLanguage(LanguageId, 'must be the security id of a user', 'verður að vera öryggisauðkenni notanda'));
        VerifyRefusal(LanguageId, StrSubstNo(UserGetRequestTok, UnknownUser), 'userQuota', '', PairText(LanguageId));
        Finish();
    end;

    local procedure VerifyRefusedCspSetOnly(LanguageId: Integer)
    begin
        PrepareScenario();
        PermissionsMock.Set(CspRoleTok);
        PermissionsMock.Assign(TestSetTok);
        VerifyRefusal(LanguageId, '{"companyQuota":-1}', 'companyQuota', '-1', NegativeText(LanguageId, 'companyQuota'));
        PermissionsMock.Set('SUPER');
        Finish();
    end;

    local procedure VerifyRefusal(LanguageId: Integer; RequestText: Text; ExpectedKey: Text; ExpectedReceived: Text; ExpectedText: Text)
    var
        ChangeRequest: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestsBefore: Integer;
    begin
        RequestsBefore := ChangeRequest.Count();
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId, RequestText);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'The request must be refused: ' + RequestText);
        Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'Unexpected code for ' + RequestText);
        Assert.AreEqual(ExpectedKey, TextAt(Response, 'parameter'), 'Unexpected parameter for ' + RequestText);
        Assert.AreEqual(ExpectedReceived, TextAt(Response, 'received'), 'Unexpected received for ' + RequestText);
        Assert.AreEqual(ExpectedReceived <> '', Response.Contains('received'), 'received must be left out when it is empty: ' + RequestText);
        Assert.IsTrue(TextAt(Response, 'error').Contains(ExpectedText), 'Unexpected error for ' + RequestText + ' ' + TextAt(Response, 'error'));
        Assert.AreEqual(RequestsBefore, ChangeRequest.Count(), 'A refusal must not create a change request: ' + RequestText);
    end;

    local procedure QuotaKeys() Keys: List of [Text]
    begin
        Keys.Add('companyQuota');
        Keys.Add('initialUserQuota');
        Keys.Add('userQuota');
    end;

    local procedure NegativeText(LanguageId: Integer; KeyName: Text): Text
    begin
        exit(KeyName + ' ' + ByLanguage(LanguageId, 'cannot be negative', 'má ekki vera neikvæður'));
    end;

    local procedure IntegerText(LanguageId: Integer; KeyName: Text): Text
    begin
        exit(KeyName + ' ' + ByLanguage(LanguageId, 'must be an integer', 'verður að vera heiltala'));
    end;

    local procedure PairText(LanguageId: Integer): Text
    begin
        exit(ByLanguage(LanguageId, 'must be sent together', 'verða að fylgjast að'));
    end;

    local procedure ByLanguage(LanguageId: Integer; EnglishText: Text; IcelandicText: Text): Text
    begin
        if LanguageId = 1039 then
            exit(IcelandicText);
        exit(EnglishText);
    end;

    local procedure VerifyRefused(LanguageId: Integer; ExpectedText: Text)
    var
        AccessControl: Record "Access Control";
        TempAssignments: Record "Access Control" temporary;
        MessageType: Enum "Message Type ori";
        Response: JsonObject;
        Types: List of [Enum "Message Type ori"];
    begin
        PrepareScenario();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", 'BIFROST CSP ori|BIFROST CSPFull ori|SUPER');
        if AccessControl.FindSet() then
            repeat
                TempAssignments := AccessControl;
                TempAssignments.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        Types.Add("Message Type ori"::"CSP.UsageLimit.Get");
        Types.Add("Message Type ori"::"CSP.UsageLimit.Prepare");
        foreach MessageType in Types do begin
            Response := Call(MessageType, LanguageId, '{}', true);
            Assert.AreEqual('Error', TextAt(Response, 'status'), 'The gate must return a structured error.');
            Assert.AreEqual('PermissionDenied', TextAt(Response, 'code'), 'The gate must refuse the caller.');
            Assert.IsTrue(TextAt(Response, 'error').Contains(ExpectedText), 'Unexpected refusal. ' + TextAt(Response, 'error'));
            Assert.IsTrue(Response.Contains('nextStep'), 'The refusal must include a next step.');
            Assert.IsFalse(Response.Contains('companyQuota'), 'A refusal must not return quotas.');
        end;
        if TempAssignments.FindSet() then
            repeat
                AccessControl := TempAssignments;
                AccessControl.Insert();
            until TempAssignments.Next() = 0;
        Finish();
    end;

    local procedure ApplyCompanyQuota(LanguageId: Integer; QuotaValue: Integer): JsonObject
    begin
        exit(ApplyQuotas(LanguageId, StrSubstNo(CompanyRequestTok, QuotaValue)));
    end;

    local procedure ApplyQuotas(LanguageId: Integer; RequestText: Text) Response: JsonObject
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        AssignCspRole();
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId, RequestText);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Prepare must succeed. ' + TextAt(Response, 'error'));
        Assert.IsFalse(BooleanAt(Response, 'highRisk'), 'A quota change is not high risk.');
        Assert.IsTrue(BooleanAt(Response, 'reversible'), 'A quota change is reversible.');
        Evaluate(RequestId, TextAt(Response, 'requestId'));
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Apply must succeed. ' + ResultText);
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text): JsonObject
    begin
        exit(Call(MessageType, LanguageId, RequestText, 'X-CSP50-test', false));
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text; GateRefusal: Boolean): JsonObject
    begin
        exit(Call(MessageType, LanguageId, RequestText, 'X-CSP50-test', GateRefusal));
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text; Subject: Text[250]; GateRefusal: Boolean) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseInStream: InStream;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        if GateRefusal then begin
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", Subject, '', '',
                RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
            ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
            ResponseContent.Read(ResponseInStream);
        end else
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", Subject, '', '',
                RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON. ' + CopyStr(ResponseText, 1, 300));
    end;

    local procedure PrepareScenario()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        EnsureRunnerSetup();
        RememberBaseline();
        RestoreBaseline();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
        AssignCspRole();
    end;

    local procedure EnsureRunnerSetup()
    var
        UserSetup: Record "User Setup ori";
    begin
        RunnerSetupCreated := false;
        if UserSetup.Get(UserSecurityId()) then
            exit;
        // A fresh CI runner has no Foundation setup; this record belongs to the test.
        UserSetup.Init();
        UserSetup."User Security ID" := UserSecurityId();
        UserSetup.Insert(false);
        RunnerSetupCreated := true;
    end;

    local procedure AssignCspRole()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        if not AccessControl.IsEmpty() then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := CspRoleTok;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure RememberBaseline()
    var
        Quota: Codeunit "Message Quota ori";
        UserQuota: Integer;
    begin
        if IsolatedStorage.Contains(CompanyKeyTok, DataScope::Module) then
            exit;
        IsolatedStorage.Set(CompanyKeyTok, Format(Quota.GetCompanyMonthlyQuota(), 0, 9), DataScope::Module);
        IsolatedStorage.Set(InitialKeyTok, Format(Quota.GetInitialUserMonthlyQuota(), 0, 9), DataScope::Module);
        UserQuota := Quota.GetUserMonthlyQuota(UserSecurityId());
        Quota.SetUserMonthlyQuota(UserSecurityId(), UserQuota);
        IsolatedStorage.Set(UserKeyTok, Format(UserQuota, 0, 9), DataScope::Module);
        IsolatedStorage.Set(UserKnownKeyTok, '1', DataScope::Module);
    end;

    local procedure RestoreBaseline()
    var
        Quota: Codeunit "Message Quota ori";
        Stored: Text;
    begin
        if not IsolatedStorage.Get(CompanyKeyTok, DataScope::Module, Stored) then
            exit;
        Quota.SetCompanyMonthlyQuota(StoredInteger(Stored));
        IsolatedStorage.Get(InitialKeyTok, DataScope::Module, Stored);
        Quota.SetInitialUserMonthlyQuota(StoredInteger(Stored));
        if UserQuotaKnown() then begin
            IsolatedStorage.Get(UserKeyTok, DataScope::Module, Stored);
            Quota.SetUserMonthlyQuota(UserSecurityId(), StoredInteger(Stored));
        end;
    end;

    local procedure UserQuotaKnown(): Boolean
    var
        Stored: Text;
    begin
        if not IsolatedStorage.Get(UserKnownKeyTok, DataScope::Module, Stored) then
            exit(false);
        exit(Stored = '1');
    end;

    local procedure CompanyQuota(): Integer
    var
        Quota: Codeunit "Message Quota ori";
    begin
        exit(Quota.GetCompanyMonthlyQuota());
    end;

    local procedure CompanyCount(): Integer
    var
        Quota: Codeunit "Message Quota ori";
    begin
        exit(Quota.GetCompanyChargeableThisMonth());
    end;

    local procedure SetCompanyQuota(QuotaValue: Integer)
    var
        Quota: Codeunit "Message Quota ori";
    begin
        Quota.SetCompanyMonthlyQuota(QuotaValue);
    end;

    local procedure SetInitialQuota(QuotaValue: Integer)
    var
        Quota: Codeunit "Message Quota ori";
    begin
        Quota.SetInitialUserMonthlyQuota(QuotaValue);
    end;

    local procedure SetUserQuota(UserSid: Guid; QuotaValue: Integer)
    var
        Quota: Codeunit "Message Quota ori";
    begin
        Quota.SetUserMonthlyQuota(UserSid, QuotaValue);
    end;

    local procedure SetUserQuotaUnlimited()
    begin
        if UserQuotaKnown() then
            SetUserQuota(UserSecurityId(), 0);
    end;

    local procedure StoredInteger(Stored: Text) Value: Integer
    begin
        Evaluate(Value, Stored, 9);
    end;

    local procedure CreateDisabledUser(var Target: Record User)
    begin
        Clear(Target);
        Target."User Security ID" := CreateGuid();
        Target."User Name" := CopyStr('CSP50-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(Target."User Name"));
        Target.State := Target.State::Disabled;
        Target.Insert(true);
    end;

    local procedure DataAt(Response: JsonObject): JsonObject
    var
        Token: JsonToken;
    begin
        if not Response.Get('data', Token) then
            exit(Response);
        if not Token.IsObject() then
            exit(Response);
        if not Token.AsObject().Contains('companyQuota') then
            exit(Response);
        exit(Token.AsObject());
    end;

    local procedure TextAt(Value: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if not Value.Get(Name, Token) or not Token.IsValue() or Token.AsValue().IsNull() then
            exit('');
        exit(Token.AsValue().AsText());
    end;

    local procedure IntegerAt(Value: JsonObject; Name: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure BooleanAt(Value: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure Finish()
    var
        UserSetup: Record "User Setup ori";
    begin
        RestoreBaseline();
        DeleteBaseline();
        if RunnerSetupCreated then
            if UserSetup.Get(UserSecurityId()) then
                UserSetup.Delete(false);
        RunnerSetupCreated := false;
    end;

    local procedure DeleteBaseline()
    begin
        if IsolatedStorage.Contains(CompanyKeyTok, DataScope::Module) then
            IsolatedStorage.Delete(CompanyKeyTok, DataScope::Module);
        if IsolatedStorage.Contains(InitialKeyTok, DataScope::Module) then
            IsolatedStorage.Delete(InitialKeyTok, DataScope::Module);
        if IsolatedStorage.Contains(UserKeyTok, DataScope::Module) then
            IsolatedStorage.Delete(UserKeyTok, DataScope::Module);
        if IsolatedStorage.Contains(UserKnownKeyTok, DataScope::Module) then
            IsolatedStorage.Delete(UserKnownKeyTok, DataScope::Module);
    end;
}

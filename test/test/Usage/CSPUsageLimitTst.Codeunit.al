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
        UserQuotaRequestTok: Label '{"userSecurityId":"%1","userQuota":4}', Locked = true;
        InitialAndUserRequestTok: Label '{"initialUserQuota":%1,"userSecurityId":"%2","userQuota":%3}', Locked = true;
        UserGetRequestTok: Label '{"userSecurityId":"%1"}', Locked = true;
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

    /// <summary>Applying a quota for a user without Bifrost user setup is refused and the company quota stays.</summary>
    [Test]
    procedure Scenario_Edge_MissingUserSetup()
    var
        Target: Record User;
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestId: Guid;
        Response: JsonObject;
        ResultText: Text;
        Saved: Integer;
    begin
        PrepareScenario();
        Saved := CompanyQuota();
        CreateDisabledUser(Target);
        Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", 1033,
            StrSubstNo(UserQuotaRequestTok, Format(Target."User Security ID", 0, 4)));
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Prepare must stage the request. ' + TextAt(Response, 'error'));
        Evaluate(RequestId, TextAt(Response, 'requestId'));
        Assert.IsFalse(Mgt.ConfirmAndRecord(RequestId, ResultText), 'Apply must refuse a user without Bifrost user setup. ' + ResultText);
        Assert.AreEqual(Saved, CompanyQuota(), 'A refused user quota must not change the company quota.');
        if Target.Get(Target."User Security ID") then
            Target.Delete(true);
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
        Assert.IsTrue(Response.Contains('nextStep'), 'The refusal must include a next step.');
        Assert.AreEqual(Saved, CompanyQuota(), 'A refusal must not change the quota.');
        Finish();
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

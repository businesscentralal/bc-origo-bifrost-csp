namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Exercises CSP.SuperUsers.Get (CSP#19, AC4) through Dispatcher with isolated demo users.</summary>
codeunit 98445 "CSP Super Users Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        TargetUser: Record User;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        GroupMock: Codeunit "CSP Super Group Mock ori";
        LastResponse: Text;

    /// <summary>A user holding SUPER directly is listed with grantedVia Direct and a dormant flag. Language 1033.</summary>
    [Test]
    procedure Scenario_AC04_DirectSuper_Listed1033()
    begin
        // [SCENARIO] A user holding SUPER directly is listed with grantedVia Direct and a dormant flag.
        Initialize();
        VerifyDirect(1033);
        Cleanup();
    end;

    /// <summary>A user holding SUPER directly is listed with grantedVia Direct and a dormant flag. Language 1039.</summary>
    [Test]
    procedure Scenario_AC04_DirectSuper_Listed1039()
    begin
        // [SCENARIO] A user holding SUPER directly is listed with grantedVia Direct and a dormant flag.
        Initialize();
        VerifyDirect(1039);
        Cleanup();
    end;

    /// <summary>A company filter keeps the named company grants and reports companies. Language 1033.</summary>
    [Test]
    procedure Scenario_AC04_CompanyFilter_LimitsRows1033()
    begin
        // [SCENARIO] A company filter keeps the named company grants and reports companies.
        Initialize();
        VerifyCompanyFilter(1033);
        Cleanup();
    end;

    /// <summary>A company filter keeps the named company grants and reports companies. Language 1039.</summary>
    [Test]
    procedure Scenario_AC04_CompanyFilter_LimitsRows1039()
    begin
        // [SCENARIO] A company filter keeps the named company grants and reports companies.
        Initialize();
        VerifyCompanyFilter(1039);
        Cleanup();
    end;

    /// <summary>Invalid dormantDays and an unknown company are refused. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_InvalidInput_Refused1033()
    begin
        // [SCENARIO] Invalid dormantDays and an unknown company are refused.
        Initialize();
        VerifyInvalid(1033);
        Cleanup();
    end;

    /// <summary>Invalid dormantDays and an unknown company are refused. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_InvalidInput_Refused1039()
    begin
        // [SCENARIO] Invalid dormantDays and an unknown company are refused.
        Initialize();
        VerifyInvalid(1039);
        Cleanup();
    end;

    /// <summary>A user outside the CSP gate is refused with PermissionDenied. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_PlainUser_Refused1033()
    begin
        // [SCENARIO] A user outside the CSP gate is refused with PermissionDenied.
        Initialize();
        VerifyGate(1033);
        Cleanup();
    end;

    /// <summary>A user outside the CSP gate is refused with PermissionDenied. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_PlainUser_Refused1039()
    begin
        // [SCENARIO] A user outside the CSP gate is refused with PermissionDenied.
        Initialize();
        VerifyGate(1039);
        Cleanup();
    end;

    /// <summary>The help contract publishes the parameters and response fields. Language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Contract_Published1033()
    begin
        // [SCENARIO] The help contract publishes the parameters and response fields.
        Initialize();
        VerifyContract(1033);
        Cleanup();
    end;

    /// <summary>The help contract publishes the parameters and response fields. Language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Contract_Published1039()
    begin
        // [SCENARIO] The help contract publishes the parameters and response fields.
        Initialize();
        VerifyContract(1039);
        Cleanup();
    end;

    /// <summary>A group with its own User row grants SUPER to its member. Language 1033.</summary>
    [Test]
    procedure Scenario_AC04_GroupSuper_Listed1033()
    begin
        // [SCENARIO] Group membership expands even when the group has a User record.
        Initialize();
        VerifyGroup(1033);
        Cleanup();
    end;

    /// <summary>A group with its own User row grants SUPER to its member. Language 1039.</summary>
    [Test]
    procedure Scenario_AC04_GroupSuper_Listed1039()
    begin
        // [SCENARIO] Group membership expands even when the group has a User record.
        Initialize();
        VerifyGroup(1039);
        Cleanup();
    end;

    local procedure VerifyGroup(LanguageId: Integer)
    var
        GroupUser: Record User;
        AccessControl: Record "Access Control";
        Response: JsonObject;
        Entry: JsonObject;
        Token: JsonToken;
        EntryText: Text;
        BaselineCount: Integer;
        BaselineDormantCount: Integer;
    begin
        // [GIVEN] BC represents a security group by a User row with a SUPER grant.
        GroupUser."User Security ID" := CreateGuid();
        GroupUser."User Name" := CopyStr('CSP-GRP-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(GroupUser."User Name"));
        GroupUser.State := GroupUser.State::Disabled;
        GroupUser.Insert();
        GroupMock.Set(TargetUser."User Security ID", GroupUser."User Security ID");
        BindSubscription(GroupMock);
        Response := Call(NewRequest(), LanguageId);
        AssertSuccess(Response);
        Response.Get('count', Token);
        BaselineCount := Token.AsValue().AsInteger();
        BaselineDormantCount := WarningCount(Response, 'DormantSuperUsers');
        AssignRole(GroupUser."User Security ID", 'SUPER', false);
        // [WHEN] Dispatcher reads group membership from the isolated directory mock.
        Response := Call(NewRequest(), LanguageId);
        UnbindSubscription(GroupMock);
        // [THEN] The member is listed with the granting group and route, without a direct grant.
        AssertSuccess(Response);
        Assert.IsTrue(FindUser(Response, Entry), LastResponse);
        Entry.WriteTo(EntryText);
        Assert.IsTrue(EntryText.Contains('"roles":["SUPER"]'), EntryText);
        Assert.IsTrue(EntryText.Contains('"grantedVia":["SecurityGroup"]'), EntryText);
        Assert.IsTrue(EntryText.Contains('"securityGroups":["CSP-TEST-SUPER"]'), EntryText);
        Assert.IsTrue(BoolValue(Entry, 'allCompanies'), EntryText);
        Assert.IsTrue(BoolValue(Entry, 'dormant'), EntryText);
        // The backing group is absent, so only the member increases holder and dormant counts.
        Assert.IsFalse(LastResponse.Contains(Format(GroupUser."User Security ID", 0, 4)), LastResponse);
        Response.Get('count', Token);
        Assert.AreEqual(BaselineCount + 1, Token.AsValue().AsInteger(), LastResponse);
        Assert.AreEqual(BaselineDormantCount + 1, WarningCount(Response, 'DormantSuperUsers'), LastResponse);
        if BaselineCount + 1 > 5 then
            Assert.AreEqual(BaselineCount + 1, WarningCount(Response, 'ManySuperUsers'), LastResponse)
        else
            Assert.AreEqual(0, WarningCount(Response, 'ManySuperUsers'), LastResponse);
        AccessControl.SetRange("User Security ID", GroupUser."User Security ID");
        AccessControl.DeleteAll();
        GroupUser.Delete();
    end;

    local procedure WarningCount(Response: JsonObject; WarningCode: Text): Integer
    var
        Token: JsonToken;
        Warnings: JsonArray;
        WarningEntry: JsonObject;
    begin
        Response.Get('warnings', Token);
        Warnings := Token.AsArray();
        foreach Token in Warnings do begin
            WarningEntry := Token.AsObject();
            if TextValue(WarningEntry, 'code') = WarningCode then begin
                WarningEntry.Get('count', Token);
                exit(Token.AsValue().AsInteger());
            end;
        end;
        exit(0);
    end;

    /// <summary>An all-companies SUPER caller without CSP membership can read the audit. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_SuperCaller_Allowed1033()
    begin
        Initialize();
        VerifySuperCaller(1033);
        Cleanup();
    end;

    /// <summary>An all-companies SUPER caller without CSP membership can read the audit. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_SuperCaller_Allowed1039()
    begin
        Initialize();
        VerifySuperCaller(1039);
        Cleanup();
    end;

    local procedure VerifySuperCaller(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        TempSavedCsp: Record "Access Control" temporary;
    begin
        // [GIVEN] Only the caller's all-companies SUPER qualifies for the gate.
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'BIFROST CSP ori', 'BIFROST CSPFull ori');
        if AccessControl.FindSet() then
            repeat
                TempSavedCsp := AccessControl;
                TempSavedCsp.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        // [WHEN] The caller reads through Dispatcher. [THEN] SUPER is accepted.
        AssertSuccess(Call(NewRequest(), LanguageId));
        if TempSavedCsp.FindSet() then
            repeat
                AccessControl := TempSavedCsp;
                AccessControl.Insert();
            until TempSavedCsp.Next() = 0;
    end;

    /// <summary>Issue 72: a failed login read sets partial true and never flags the user dormant. Language 1033.</summary>
    [Test]
    procedure Scenario_AC13_ReadFails_SuperPartial1033()
    begin
        Initialize();
        VerifyReadFails(1033);
        Cleanup();
    end;

    /// <summary>Issue 72: a failed login read sets partial true and never flags the user dormant. Language 1039.</summary>
    [Test]
    procedure Scenario_AC13_ReadFails_SuperPartial1039()
    begin
        Initialize();
        VerifyReadFails(1039);
        Cleanup();
    end;

    /// <summary>Issue 72 amend: login and partial descriptions are translated labels. Language 1033.</summary>
    [Test]
    procedure Scenario_LoginFieldDesc_Translated1033()
    begin
        VerifyLoginFieldDesc(1033);
    end;

    /// <summary>Issue 72 amend: login and partial descriptions are translated labels. Language 1039.</summary>
    [Test]
    procedure Scenario_LoginFieldDesc_Translated1039()
    begin
        VerifyLoginFieldDesc(1039);
    end;

    local procedure VerifyLoginFieldDesc(LanguageId: Integer)
    var
        Contract: Interface "Msg Contract ori";
        Request: JsonObject;
        Response: JsonObject;
        Schema: Text;
        SavedLanguage: Integer;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Contract := "Message Type ori"::"CSP.SuperUsers.Get";
        Assert.IsTrue(Contract.GetResponse(Response), 'Response schema is supplied.');
        Response.WriteTo(Schema);
        GlobalLanguage(SavedLanguage);
        Assert.IsTrue(Schema.Contains('CSP.DormantUsers.Get'), 'The login description names the shared source.');
        if LanguageId = 1033 then begin
            Assert.IsTrue(Schema.Contains('previous sign-in'), 'English login description.');
            Assert.IsTrue(Schema.Contains('could not be read'), 'English partial description.');
        end else begin
            Assert.IsTrue(Schema.Contains('Fyrri innskráning'), 'Icelandic login description.');
            Assert.IsTrue(Schema.Contains('ólæsileg'), 'Icelandic unreadable-date wording.');
            Assert.IsTrue(Schema.Contains('ekki er hægt að lesa innskráningardagsetningu'), 'Icelandic partial description.');
        end;
        Request.Add('messageType', 'CSP.SuperUsers.Get');
        Dispatch("Message Type ori"::"Help.Implementation.Get", Request, 'CSP.SuperUsers.Get', LanguageId);
        Assert.IsTrue(LastResponse.Contains('CSP.DormantUsers.Get'), 'Served help uses the login description.');
        Assert.IsTrue(
            LastResponse.Contains('previous sign-in') or LastResponse.Contains('Fyrri innskráning'),
            'Served help carries the label text.');
    end;

    local procedure VerifyReadFails(LanguageId: Integer)
    var
        LoginMock: Codeunit "CSP Login Mock ori";
        Response: JsonObject;
        Entry: JsonObject;
    begin
        // [GIVEN] A SUPER holder whose login date cannot be read.
        AssignRole(TargetUser."User Security ID", 'SUPER', false);
        LoginMock.SetFail(TargetUser."User Security ID");
        BindSubscription(LoginMock);
        // [WHEN] The audit is read.
        Response := Call(NewRequest(), LanguageId);
        UnbindSubscription(LoginMock);
        // [THEN] The read is partial, the user is listed without a date and is not dormant.
        AssertSuccess(Response);
        Assert.IsTrue(BoolValue(Response, 'partial'), LastResponse);
        Assert.IsTrue(FindUser(Response, Entry), LastResponse);
        Assert.IsFalse(Entry.Contains('lastLoginDateTime'), LastResponse);
        Assert.IsFalse(BoolValue(Entry, 'dormant'), LastResponse);
    end;

    local procedure VerifyDirect(LanguageId: Integer)
    var
        Response: JsonObject;
        Entry: JsonObject;
    begin
        // [GIVEN] A demo user holds SUPER for all companies and never signed in.
        AssignRole(TargetUser."User Security ID", 'SUPER', false);
        // [WHEN] The audit is read.
        Response := Call(NewRequest(), LanguageId);
        // [THEN] The user is listed as Direct, SUPER, all companies, dormant.
        AssertSuccess(Response);
        Assert.IsTrue(FindUser(Response, Entry), LastResponse);
        Assert.IsTrue(LastResponse.Contains('"roles":["SUPER"]'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('"grantedVia":["Direct"]'), LastResponse);
        Assert.IsTrue(BoolValue(Entry, 'allCompanies'), LastResponse);
        Assert.IsTrue(BoolValue(Entry, 'dormant'), LastResponse);
    end;

    local procedure VerifyCompanyFilter(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        Request: JsonObject;
        Response: JsonObject;
        Entry: JsonObject;
    begin
        // [GIVEN] The demo user holds SECURITY only for the current company.
        AccessControl.Init();
        AccessControl."User Security ID" := TargetUser."User Security ID";
        AccessControl."Role ID" := 'SECURITY';
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(AccessControl."Company Name"));
        AccessControl.Insert();
        // [WHEN] The audit is read for that company.
        Request.Add('companyName', CompanyName());
        Response := Call(Request, LanguageId);
        // [THEN] The user is listed with the company, not as all companies.
        AssertSuccess(Response);
        Assert.IsTrue(FindUser(Response, Entry), LastResponse);
        Assert.IsFalse(BoolValue(Entry, 'allCompanies'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('"roles":["SECURITY"]'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('"companies":["' + CompanyName() + '"]'), LastResponse);
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        Request.Add('dormantDays', 0);
        AssertFailure(Call(Request, LanguageId), 'InvalidParameterFormat');
        Clear(Request);
        Request.Add('companyName', 'NO SUCH COMPANY');
        AssertFailure(Call(Request, LanguageId), 'RecordNotFound');
    end;

    local procedure VerifyContract(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.Add('messageType', 'CSP.SuperUsers.Get');
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, 'CSP.SuperUsers.Get', LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(LastResponse.Contains('dormantDays'), 'Help must publish dormantDays.');
        Assert.IsTrue(LastResponse.Contains('grantedVia'), 'Help must publish grantedVia.');
        Assert.IsTrue(LastResponse.Contains('BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)'), 'Help must name every accepted gate assignment.');
    end;

    local procedure VerifyGate(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        SecurityAccessControl: Record "Access Control";
        TempSuperAccessControl: Record "Access Control" temporary;
        SecurityCreated: Boolean;
        Request: JsonObject;
        MessageType: Interface "Msg Interface ori";
        Response: JsonObject;
        ErrorText: Text;
    begin
        // SECURITY allows restoring the caller's assignments without passing the CSP gate.
        SecurityAccessControl.SetRange("User Security ID", UserSecurityId());
        SecurityAccessControl.SetRange("Role ID", 'SECURITY');
        SecurityAccessControl.SetRange("Company Name", '');
        SecurityAccessControl.SetRange(Scope, SecurityAccessControl.Scope::System);
        SecurityCreated := SecurityAccessControl.IsEmpty();
        if SecurityCreated then begin
            SecurityAccessControl.Init();
            SecurityAccessControl."User Security ID" := UserSecurityId();
            SecurityAccessControl."Role ID" := 'SECURITY';
            SecurityAccessControl.Scope := SecurityAccessControl.Scope::System;
            SecurityAccessControl.Insert();
        end;
        // A non-CSP caller must have neither CSP membership nor all-companies SUPER.
        // The test runner rolls back these assignment changes with the test codeunit.
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'BIFROST CSP ori', 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        AccessControl.SetRange(Scope, AccessControl.Scope::System);
        if AccessControl.FindSet() then
            repeat
                TempSuperAccessControl := AccessControl;
                TempSuperAccessControl.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        MessageType := "Message Type ori"::"CSP.SuperUsers.Get";
        Assert.IsFalse(MessageType.IsEnabled(), 'Non-CSP user must not see the type.');
        Response := Dispatch("Message Type ori"::"CSP.SuperUsers.Get", Request, '', LanguageId, true);
        AssertFailure(Response, 'PermissionDenied');
        ErrorText := TextValue(Response, 'error');
        if LanguageId = 1039 then
            Assert.IsTrue(ErrorText.Contains('CSP-notendur'), LastResponse)
        else
            Assert.IsTrue(ErrorText.Contains('Support/CSP users'), LastResponse);
        Assert.IsTrue(TextValue(Response, 'nextStep').Contains('BIFROST CSP ori'), LastResponse);
        // Restore before the test runner ends this test and validates tenant administrators.
        if TempSuperAccessControl.FindSet() then
            repeat
                AccessControl := TempSuperAccessControl;
                AccessControl.Insert();
            until TempSuperAccessControl.Next() = 0;
        if SecurityCreated then
            SecurityAccessControl.Delete();
    end;

    local procedure Initialize()
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        AssignRole(UserSecurityId(), 'BIFROST CSP ori', false);
        Clear(TargetUser);
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('CSP-SUP-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(TargetUser."User Name"));
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert(true);
    end;

    local procedure Cleanup()
    var
        AccessControl: Record "Access Control";
    begin
        // Dispatcher commits, so remove the demo user and its assignments explicitly.
        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        AccessControl.DeleteAll();
        if TargetUser.Get(TargetUser."User Security ID") then
            TargetUser.Delete();
    end;

    local procedure NewRequest() Request: JsonObject
    begin
        Request.Add('dormantDays', 90);
    end;

    local procedure Call(Request: JsonObject; LanguageId: Integer): JsonObject
    begin
        exit(Dispatch("Message Type ori"::"CSP.SuperUsers.Get", Request, '', LanguageId));
    end;

    local procedure FindUser(Response: JsonObject; var Entry: JsonObject): Boolean
    var
        Token: JsonToken;
        Users: JsonArray;
        Index: Integer;
    begin
        Response.Get('users', Token);
        Users := Token.AsArray();
        for Index := 0 to Users.Count() - 1 do begin
            Users.Get(Index, Token);
            Entry := Token.AsObject();
            if TextValue(Entry, 'userSecurityId') = Format(TargetUser."User Security ID", 0, 4) then
                exit(true);
        end;
        exit(false);
    end;

    local procedure AssignRole(SecurityId: Guid; NewRoleId: Code[20]; IsTenant: Boolean)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", SecurityId);
        AccessControl.SetRange("Role ID", NewRoleId);
        if not AccessControl.IsEmpty() then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := SecurityId;
        AccessControl."Role ID" := NewRoleId;
        if IsTenant then
            AccessControl.Scope := AccessControl.Scope::Tenant
        else begin
            AccessControl.Scope := AccessControl.Scope::System;
            Evaluate(AccessControl."App ID", '8f42bceb-ae75-4611-b786-3775d870a86c');
        end;
        AccessControl.Insert();
    end;

    local procedure BoolValue(Value: JsonObject; Property: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), 'Missing ' + Property + '. ' + LastResponse);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure Dispatch(MessageType: Enum "Message Type ori"; Request: JsonObject; Subject: Text; LanguageId: Integer): JsonObject
    begin
        exit(Dispatch(MessageType, Request, Subject, LanguageId, false));
    end;

    local procedure Dispatch(MessageType: Enum "Message Type ori"; Request: JsonObject; Subject: Text; LanguageId: Integer; GateRefusal: Boolean) Response: JsonObject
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
        RequestText: Text;
    begin
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        if GateRefusal then begin
            // Test the real assignment gate through Dispatcher without committing the
            // temporary removal of the tenant's only administrator or recalculating it.
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", CopyStr(Subject, 1, 250), '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
            ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
            ResponseContent.Read(ResponseInStream);
        end else begin
            // Native effective rights must use committed fixture users and real permissions.
            PermissionsMock.Stop();
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", CopyStr(Subject, 1, 250), '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        end;
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Clear(LastResponse);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'Dispatcher must return JSON. ' + CopyStr(LastResponse, 1, 500));
    end;

    local procedure AssertSuccess(Response: JsonObject)
    begin
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
    end;

    local procedure AssertFailure(Response: JsonObject; ExpectedCode: Text)
    begin
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual(ExpectedCode, TextValue(Response, 'code'), LastResponse);
    end;

    local procedure TextValue(Value: JsonObject; Property: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), 'Missing ' + Property + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;
}

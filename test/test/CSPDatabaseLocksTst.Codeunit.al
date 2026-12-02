namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Diagnostics;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Story #9: gated database-lock reads through Dispatcher in English and Icelandic.</summary>
codeunit 98439 "CSP Database Locks Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";

    /// <summary>Default and boundary sizes succeed in English without changing CSP data.</summary>
    [Test]
    procedure Scenario_AC01_Snapshot1033()
    begin
        VerifySnapshot(1033);
    end;

    /// <summary>Default and boundary sizes succeed in Icelandic without changing CSP data.</summary>
    [Test]
    procedure Scenario_AC01_Snapshot1039()
    begin
        VerifySnapshot(1039);
    end;

    /// <summary>A non-CSP user is hidden and refused in English, before input is parsed.</summary>
    [Test]
    procedure Scenario_AC02_Gate1033()
    begin
        VerifyGate(1033, 'Support/CSP users');
    end;

    /// <summary>A non-CSP user is hidden and refused in Icelandic, before input is parsed.</summary>
    [Test]
    procedure Scenario_AC02_Gate1039()
    begin
        VerifyGate(1039, 'CSP-notendur');
    end;

    /// <summary>Wrong types, null, fractions and out-of-range values are refused in English.</summary>
    [Test]
    procedure Scenario_AC03_Invalid1033()
    begin
        VerifyInvalid(1033);
    end;

    /// <summary>Wrong types, null, fractions and out-of-range values are refused in Icelandic.</summary>
    [Test]
    procedure Scenario_AC03_Invalid1039()
    begin
        VerifyInvalid(1039);
    end;

    /// <summary>Every lock-mode/status ordinal remains language-neutral in English.</summary>
    [Test]
    procedure Scenario_AC04_Row1033()
    begin
        VerifyRow(1033);
    end;

    /// <summary>Every lock-mode/status ordinal remains language-neutral in Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_Row1039()
    begin
        VerifyRow(1039);
    end;

    /// <summary>The real help route publishes the contract and English help.</summary>
    [Test]
    procedure Scenario_AC05_Help1033()
    begin
        VerifyHelp(1033, 'Read current database locks');
    end;

    /// <summary>The real help route publishes the contract and Icelandic help.</summary>
    [Test]
    procedure Scenario_AC05_Help1039()
    begin
        VerifyHelp(1039, 'Les núverandi gagnagrunnslæsingar');
    end;

    local procedure VerifySnapshot(LanguageId: Integer)
    var
        ChangeRequest: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        PermissionsMock: Codeunit "Permissions Mock";
        Response: JsonObject;
        Token: JsonToken;
        Locks: JsonArray;
        BeforeRequests: Integer;
        BeforeAudit: Integer;
        Limit: Integer;
        Limits: List of [Integer];
    begin
        // Assumption: platform exposes Database Locks on the isolated test tenant; no stable live row count is assumed.
        PermissionsMock.Set('SUPER');
        Initialize();
        ChangeRequest.Id := CreateGuid();
        ChangeRequest."Target Summary" := 'XLOCK-DIAGNOSTICS';
        ChangeRequest.Insert();
        BeforeRequests := ChangeRequest.Count();
        BeforeAudit := Audit.Count();
        Limits.Add(1);
        Limits.Add(100);
        Limits.Add(1000);
        foreach Limit in Limits do begin
            Response := Call("Message Type ori"::"CSP.DatabaseLocks.Get", '{"maxCount":' + Format(Limit, 0, 9) + '}', LanguageId);
            AssertText(Response, 'status', 'Success');
            Response.Get('locks', Token);
            Locks := Token.AsArray();
            Response.Get('count', Token);
            Assert.AreEqual(Locks.Count(), Token.AsValue().AsInteger(), 'count describes returned rows.');
            Assert.IsTrue(Locks.Count() <= Limit, 'Snapshot must respect the maximum.');
            Response.Get('truncated', Token);
            if Token.AsValue().AsBoolean() then
                Assert.AreEqual(Limit, Locks.Count(), 'A truncated snapshot fills the requested limit.');
            Response.Get('waitDurationAvailable', Token);
            Assert.IsFalse(Token.AsValue().AsBoolean(), 'Do not invent a per-lock wait duration.');
        end;
        Response := Call("Message Type ori"::"CSP.DatabaseLocks.Get", '{}', LanguageId);
        AssertText(Response, 'status', 'Success');
        Assert.AreEqual(BeforeRequests, ChangeRequest.Count(), 'A diagnostic read creates no change request.');
        Assert.AreEqual(BeforeAudit, Audit.Count(), 'A diagnostic read writes no CSP audit.');
        ChangeRequest.Get(ChangeRequest.Id);
        Assert.AreEqual('XLOCK-DIAGNOSTICS', ChangeRequest."Target Summary", 'The locked fixture is unchanged.');
    end;

    local procedure VerifyGate(LanguageId: Integer; ExpectedText: Text)
    var
        User: Record User;
        PermissionsMock: Codeunit "Permissions Mock";
        TestUser: Codeunit "CSP Test Gate User ori";
        Implementation: Interface "Msg Interface ori";
        Response: JsonObject;
        Token: JsonToken;
    begin
        // Story #9, AC02 | Time: independent | Risk: #14 lets the runner's SUPER pass; probe a disabled user instead.
        PermissionsMock.Set('SUPER');
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPLOCK' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        TestUser.Set(User."User Security ID");
        Implementation := "Message Type ori"::"Test.CSP.Probe";
        Assert.IsFalse(Implementation.IsEnabled(), 'Hide the CSP probe from a user without any gate role.');
        Response := Call("Message Type ori"::"Test.CSP.Probe", '{"maxCount":{}}', LanguageId);
        TestUser.Set(UserSecurityId());
        AssertText(Response, 'status', 'Error');
        AssertText(Response, 'code', 'PermissionDenied');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The gate refusal is localized.');
        Response.Get('nextStep', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('BIFROST CSP ori'), 'Recovery names the CSP role.');
        Assert.IsTrue(Token.AsValue().AsText().Contains('BIFROST CSPFull ori'), 'Recovery names the full CSP role.');
        Assert.IsTrue(Token.AsValue().AsText().Contains('SUPER'), 'Recovery names SUPER for all companies.');
        Assert.IsFalse(Response.Contains('ran'), 'A refused probe must not execute.');
        Assert.IsFalse(Response.Contains('locks'), 'Refusal exposes no diagnostic activity.');
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        Response: JsonObject;
        ValueText: Text;
        Values: List of [Text];
    begin
        Initialize();
        Values.Add('0');
        Values.Add('-1');
        Values.Add('1001');
        Values.Add('1.5');
        Values.Add('true');
        Values.Add('null');
        Values.Add('"1"');
        Values.Add('"bad"');
        Values.Add('{}');
        Values.Add('[]');
        foreach ValueText in Values do begin
            Response := Call("Message Type ori"::"CSP.DatabaseLocks.Get", '{"maxCount":' + ValueText + '}', LanguageId);
            AssertText(Response, 'status', 'Error');
            AssertText(Response, 'code', 'InvalidParameter');
            AssertText(Response, 'parameter', 'maxCount');
            Assert.IsTrue(Response.Contains('nextStep'), 'Invalid input has recovery guidance.');
            Assert.IsFalse(Response.Contains('locks'), 'Invalid input never returns locks.');
        end;
    end;

    local procedure VerifyRow(LanguageId: Integer)
    var
        DatabaseLocks: Record "Database Locks";
        Implementation: Codeunit "CSP Database Locks Impl ori";
        Response: JsonObject;
        Token: JsonToken;
        PriorLanguage: Integer;
        ModeNo: Integer;
        StatusNo: Integer;
    begin
        // Assumption: an uninserted virtual-table record is sufficient to exercise the public row serialization.
        PriorLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        DatabaseLocks."Transaction ID" := 9007199254740993L;
        DatabaseLocks."Object Name" := 'XLOCKTABLE';
        DatabaseLocks."Resource Type" := 'KEY';
        DatabaseLocks."User Name" := 'XLOCKUSER';
        DatabaseLocks."SQL Session ID" := 42;
        DatabaseLocks."Session ID" := 17;
        for ModeNo := 0 to 4 do
            for StatusNo := 0 to 3 do begin
                DatabaseLocks."Request Mode" := ModeNo;
                DatabaseLocks."Request Status" := StatusNo;
                Response := Implementation.LockJson(DatabaseLocks);
                AssertText(Response, 'requestMode', SelectStr(ModeNo + 1, 'Shared,Update,Exclusive,Bulk Update,Unknown'));
                AssertText(Response, 'requestStatus', SelectStr(StatusNo + 1, 'Granted,Converting,Waiting,Unknown'));
                AssertText(Response, 'transactionId', '9007199254740993');
                AssertText(Response, 'objectName', 'XLOCKTABLE');
                Response.Get('waitDurationMs', Token);
                Assert.IsTrue(Token.AsValue().IsNull(), 'Unavailable wait time is null, never zero.');
                Assert.AreEqual(11, Response.Keys().Count(), 'Return only the documented allowlist.');
            end;
        Clear(DatabaseLocks);
        Response := Implementation.LockJson(DatabaseLocks);
        AssertText(Response, 'userName', '');
        Response.Get('sessionId', Token);
        Assert.AreEqual(0, Token.AsValue().AsInteger(), 'Unavailable session information remains zero.');
        GlobalLanguage(PriorLanguage);
    end;

    local procedure VerifyHelp(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        ResponseText: Text;
    begin
        Initialize();
        Response := Call("Message Type ori"::"Help.Implementation.Get", '{"messageTypes":["CSP.DatabaseLocks.Get"]}', LanguageId);
        Response.WriteTo(ResponseText);
        Assert.IsTrue(ResponseText.Contains('maxCount'), 'Runtime help publishes the limit.');
        Assert.IsTrue(ResponseText.Contains('waitDurationMs'), 'Runtime help names the unavailable field.');
        Assert.IsTrue(ResponseText.Contains(ExpectedText), 'Runtime help is localized.');
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; Payload: Text; LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        ResponseText: Text;
    begin
        RequestContent.AddText(Payload);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', 'csp-lock-test', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON: ' + CopyStr(ResponseText, 1, 250));
    end;

    local procedure AssertText(Response: JsonObject; KeyName: Text; Expected: Text)
    var
        Token: JsonToken;
        ResponseText: Text;
    begin
        Response.WriteTo(ResponseText);
        Assert.IsTrue(Response.Get(KeyName, Token), KeyName + ' is missing: ' + CopyStr(ResponseText, 1, 500));
        Assert.AreEqual(Expected, Token.AsValue().AsText(), KeyName + ': ' + CopyStr(ResponseText, 1, 500));
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        // Test runner isolation rolls back the role and fixture writes after each test.
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'BIFROST CSP ori', 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := 'BIFROST CSP ori';
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;
}

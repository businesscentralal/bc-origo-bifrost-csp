namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// CSP#8 CSP.Sessions.Get through the dispatcher: a gated read of active sessions, in 1033 and 1039.
/// Time assumption: the snapshot is not based on WorkDate or Today.
/// Cross-story risk: uses CSP Gate ori from #1. It does not write a change request.
/// </summary>
codeunit 98408 "CSP Sessions Get Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        LastResponse: Text;

    [Test]
    procedure Scenario_AC01_CspUser_ListsCurrentSession1033()
    begin
        // Story CSP#8 AC01. Time: session snapshot, not WorkDate. Cross-story risk: gate #1, no change-request write.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyCurrentSession(1033);
    end;

    [Test]
    procedure Scenario_AC01_CspUser_ListsCurrentSession1039()
    begin
        // Story CSP#8 AC01. Time: session snapshot, not WorkDate. Cross-story risk: gate #1, no change-request write.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyCurrentSession(1039);
    end;

    [Test]
    procedure Scenario_AC02_NonCspUser_Refused1033()
    begin
        // Story CSP#8 AC02. Time: not used. Cross-story risk: none beyond the shared gate.
        Initialize();
        VerifyRefused(1033, 'Support/CSP users');
    end;

    [Test]
    procedure Scenario_AC02_NonCspUser_Refused1039()
    begin
        // Story CSP#8 AC02. Time: not used. Cross-story risk: none beyond the shared gate.
        Initialize();
        VerifyRefused(1039, 'CSP-notendur');
    end;

    [Test]
    procedure Scenario_AC03_UnknownClientType_InvalidParameter1033()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyInvalidClientType(1033, 'Client type');
    end;

    [Test]
    procedure Scenario_AC03_UnknownClientType_InvalidParameter1039()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyInvalidClientType(1039, 'biðlara');
    end;

    [Test]
    procedure Scenario_AC03_SessionIdText_InvalidParameterFormat()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyCode(1033, '{"sessionId":"abc"}', 'InvalidParameterFormat');
    end;

    [Test]
    procedure Scenario_AC03_UnknownKey_Refused1033()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none. An unknown key reads nothing.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyUnknownKey(1033, 'not declared');
    end;

    [Test]
    procedure Scenario_AC03_UnknownKey_Refused1039()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none. An unknown key reads nothing.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyUnknownKey(1039, 'ekki skilgreind');
    end;

    [Test]
    procedure Scenario_AC04_UnknownSessionId_ReturnsEmptyAndKeepsCaller()
    begin
        // Story CSP#8 AC04. Time: not used. Cross-story risk: none. A missing session is an empty read, not a stop.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyEmptyThenCallerRemains();
    end;

    [Test]
    procedure Scenario_AC05_Contract_DeclaresRead()
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Contract: JsonObject;
        Effect: JsonToken;
        EffectValue: JsonToken;
    begin
        // Story CSP#8 AC05. Time: not used. Cross-story risk: contract shape only.
        Initialize();
        Assert.IsTrue(ContractMgt.GetContract("Message Type ori"::"CSP.Sessions.Get", Contract), 'The type declares a contract.');
        Assert.IsTrue(Contract.Get('effect', Effect), 'The contract has an effect chapter.');
        Assert.IsTrue(Effect.AsObject().Get('effect', EffectValue), 'The effect chapter names an effect.');
        Assert.AreEqual('read', EffectValue.AsValue().AsText(), 'CSP.Sessions.Get changes nothing.');
        Assert.IsTrue(Contract.Contains('overview'), 'The contract has an overview.');
        Assert.IsTrue(Contract.Contains('parameters'), 'The contract declares the filters.');
        Assert.IsTrue(Contract.Contains('errors'), 'The contract declares the errors.');
    end;

    local procedure VerifyCurrentSession(LanguageId: Integer)
    var
        ChangeRequest: Record "CSP Change Request ori";
        ChangeAudit: Record "CSP Change Audit ori";
        Response: JsonObject;
        Session: JsonObject;
        Token: JsonToken;
        RequestsBefore: Integer;
        AuditsBefore: Integer;
    begin
        RequestsBefore := ChangeRequest.Count();
        AuditsBefore := ChangeAudit.Count();
        Response := Call(LanguageId, '{}');
        AssertStatus(Response, 'Success');
        Assert.AreEqual(RequestsBefore, ChangeRequest.Count(), 'The read does not write a change request.');
        Assert.AreEqual(AuditsBefore, ChangeAudit.Count(), 'The read does not write an audit row.');
        Assert.IsTrue(FindCurrentSession(Response, Session), 'The caller session is in the list. ' + LastResponse);
        Assert.IsTrue(Session.Get('userId', Token), 'userId');
        Assert.AreEqual(UserId(), Token.AsValue().AsText(), 'userId is the caller.');
        Assert.IsTrue(Session.Get('clientType', Token), 'clientType');
        Assert.AreNotEqual('', Token.AsValue().AsText(), 'clientType is set.');
        Assert.IsTrue(Session.Get('loginDatetime', Token), 'loginDatetime');
        Assert.AreNotEqual('', Token.AsValue().AsText(), 'loginDatetime is set.');
        Assert.IsTrue(Session.Get('serverInstanceId', Token), 'serverInstanceId');
        Assert.AreEqual(ServiceInstanceId(), Token.AsValue().AsInteger(), 'serverInstanceId is this service.');
        Assert.IsTrue(Session.Get('companyName', Token), 'companyName');
        Assert.AreEqual(CompanyName(), Token.AsValue().AsText(), 'The caller session names this company.');
        Assert.IsTrue(Session.Get('activity', Token), 'activity');
        Assert.IsTrue(Token.AsObject().Get('sqlStatement', Token), 'sqlStatement');
        Assert.IsTrue(Token.AsValue().IsNull(), 'The platform does not return a SQL statement.');
        Assert.IsFalse(Session.Contains('recordValues'), 'The answer has no locked-record values.');
    end;

    local procedure VerifyEmptyThenCallerRemains()
    var
        Response: JsonObject;
        Token: JsonToken;
        Session: JsonObject;
    begin
        Response := Call(1033, '{"sessionId":2147483646}');
        AssertStatus(Response, 'Success');
        Assert.IsTrue(Response.Get('count', Token), 'count');
        Assert.AreEqual(0, Token.AsValue().AsInteger(), 'An unknown session id returns no rows.');
        Response := Call(1033, '{}');
        Assert.IsTrue(FindCurrentSession(Response, Session), 'The caller session is still active after the empty read.');
        Response := Call(1033, '{"clientType":"Background","includeBackground":false}');
        AssertStatus(Response, 'Success');
        Assert.IsTrue(Response.Get('count', Token), 'count');
        Assert.AreEqual(0, Token.AsValue().AsInteger(), 'Background together with includeBackground false matches nothing.');
        Response := Call(1033, '{}');
        Assert.IsTrue(FindCurrentSession(Response, Session), 'The empty background filter does not stop the caller session.');
    end;

    local procedure VerifyInvalidClientType(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId, '{"clientType":"NotAClient"}');
        AssertStatus(Response, 'Error');
        Assert.IsTrue(Response.Get('code', Token), 'code');
        Assert.AreEqual('InvalidParameter', Token.AsValue().AsText(), 'Unknown client type is InvalidParameter. ' + LastResponse);
        Assert.IsTrue(Response.Get('error', Token), 'error');
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error is in the call language. ' + LastResponse);
    end;

    local procedure VerifyRefused(LanguageId: Integer; ExpectedText: Text)
    var
        CspGate: Codeunit "CSP Gate ori";
        MessageType: Interface "Msg Interface ori";
        Response: JsonObject;
        Token: JsonToken;
    begin
        MessageType := "Message Type ori"::"CSP.Sessions.Get";
        Assert.IsFalse(CspGate.IsEnabled(), 'The user is not a CSP user.');
        Assert.IsFalse(MessageType.IsEnabled(), 'The type is hidden from a non-CSP user.');
        Response := Call(LanguageId, '{}');
        AssertStatus(Response, 'Error');
        Assert.IsTrue(Response.Get('code', Token), 'code');
        Assert.AreEqual('PermissionDenied', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('error', Token), 'error');
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal is in the call language.');
    end;

    local procedure VerifyUnknownKey(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId, '{"table":"Customer"}');
        AssertStatus(Response, 'Error');
        Assert.IsTrue(Response.Get('code', Token), 'code');
        Assert.AreEqual('UnknownParameter', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('error', Token), 'error');
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The unknown-key error is in the call language. ' + LastResponse);
    end;

    local procedure VerifyCode(LanguageId: Integer; RequestText: Text; ExpectedCode: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId, RequestText);
        AssertStatus(Response, 'Error');
        Assert.IsTrue(Response.Get('code', Token), LastResponse);
        Assert.AreEqual(ExpectedCode, Token.AsValue().AsText(), LastResponse);
    end;

    local procedure AssertStatus(Response: JsonObject; Expected: Text)
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get('status', Token), 'status is present. ' + LastResponse);
        Assert.AreEqual(Expected, Token.AsValue().AsText(), LastResponse);
    end;

    local procedure FindCurrentSession(Response: JsonObject; var Session: JsonObject): Boolean
    var
        Sessions: JsonToken;
        Entry: JsonToken;
        SessionIdToken: JsonToken;
        ServerToken: JsonToken;
    begin
        if not Response.Get('sessions', Sessions) then
            exit(false);
        foreach Entry in Sessions.AsArray() do begin
            Session := Entry.AsObject();
            if Session.Get('sessionId', SessionIdToken) and Session.Get('serverInstanceId', ServerToken) then
                if (SessionIdToken.AsValue().AsInteger() = SessionId()) and (ServerToken.AsValue().AsInteger() = ServiceInstanceId()) then
                    exit(true);
        end;
        exit(false);
    end;

    local procedure Call(LanguageId: Integer; RequestText: Text) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        ResponseText: Text;
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.Sessions.Get", "Message Version ori"::"1.0", '', '', 'application/json',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'The answer is JSON.');
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        // Restrictive tests start with no rights. SUPER is the permission context only.
        // CSP Gate ori still reads Access Control, so a non-CSP user stays refused.
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
    end;

    local procedure AssignRole(RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := RoleId;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;
}

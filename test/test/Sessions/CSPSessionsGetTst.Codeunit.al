namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// CSP#8 CSP.Sessions.Get through the dispatcher: a gated read of active sessions, in 1033 and 1039.
/// Time assumption: the snapshot is not based on WorkDate or Today.
/// Cross-story risk: uses CSP Gate ori from #1. It does not write a change request.
/// </summary>
codeunit 98411 "CSP Sessions Get Tst ori"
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
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC01_CspUser_ListsCurrentSession1039()
    begin
        // Story CSP#8 AC01. Time: session snapshot, not WorkDate. Cross-story risk: gate #1, no change-request write.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyCurrentSession(1039);
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC03_UnknownClientType_InvalidParameter1033()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyInvalidClientType(1033, 'Client type');
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC03_UnknownClientType_InvalidParameter1039()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyInvalidClientType(1039, 'biðlara');
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC03_SessionIdText_InvalidParameterFormat()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyCode(1033, '{"sessionId":"abc"}', 'InvalidParameterFormat');
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC03_UnknownKey_Refused1033()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none. An unknown key reads nothing.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyUnknownKey(1033, 'not declared');
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC03_UnknownKey_Refused1039()
    begin
        // Story CSP#8 AC03. Time: not used. Cross-story risk: none. An unknown key reads nothing.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyUnknownKey(1039, 'ekki skilgreind');
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC04_UnknownSessionId_ReturnsEmptyAndKeepsCaller()
    begin
        // Story CSP#8 AC04. Time: not used. Cross-story risk: none. A missing session is an empty read, not a stop.
        Initialize();
        AssignRole(CspRoleTok);
        VerifyEmptyThenCallerRemains();
        EndSessionTest();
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
        EndSessionTest();
    end;

    /// <summary>CSP#184 AC2. Active Session gives web service sessions a negative ID; that ID is accepted as a filter. Language 1033.</summary>
    [Test]
    procedure Scenario_184_NegativeSessionId_Accepted1033()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyNegativeSessionId(1033);
        EndSessionTest();
    end;

    /// <summary>CSP#184 AC2. Active Session gives web service sessions a negative ID; that ID is accepted as a filter. Language 1039.</summary>
    [Test]
    procedure Scenario_184_NegativeSessionId_Accepted1039()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyNegativeSessionId(1039);
        EndSessionTest();
    end;

    /// <summary>CSP#184 AC2. Session ID zero is refused with the text and next step. Language 1033.</summary>
    [Test]
    procedure Scenario_184_ZeroSessionId_Refused1033()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyZeroSessionId(1033, 'Session ID must not be zero.', 'Send a sessionId from the answer of CSP.Sessions.Get, or leave it out.');
        EndSessionTest();
    end;

    /// <summary>CSP#184 AC2. Session ID zero is refused with the text and next step. Language 1039.</summary>
    [Test]
    procedure Scenario_184_ZeroSessionId_Refused1039()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyZeroSessionId(1039, 'Lotukenni má ekki vera núll.', 'Sendu sessionId úr svari CSP.Sessions.Get, eða slepptu því.');
        EndSessionTest();
    end;

    /// <summary>CSP#184 AC2. The notes say that Business Central does not list the session of a web service call on its own.</summary>
    [Test]
    procedure Scenario_184_Notes_WebServiceSession()
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Contract: JsonObject;
        Notes: JsonToken;
    begin
        Initialize();
        Assert.IsTrue(ContractMgt.GetContract("Message Type ori"::"CSP.Sessions.Get", Contract), 'The type declares a contract.');
        Assert.IsTrue(Contract.Get('notes', Notes), 'The contract has notes.');
        Assert.IsTrue(Notes.AsValue().AsText().Contains('Business Central does not list the session of a web service call'), 'The notes explain the shared web service row.');
        EndSessionTest();
    end;

    /// <summary>CSP#104 AC07. The published example is an empty data object and replaying it returns Success. Language 1033.</summary>
    [Test]
    procedure Scenario_AC07_Sessions1033()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyEmptyExample(1033);
        EndSessionTest();
    end;

    /// <summary>CSP#104 AC07. The published example is an empty data object and replaying it returns Success. Language 1039.</summary>
    [Test]
    procedure Scenario_AC07_Sessions1039()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyEmptyExample(1039);
        EndSessionTest();
    end;

    /// <summary>CSP#104 AC12. A data key inside data is still UnknownParameter for data. Language 1033.</summary>
    [Test]
    procedure Scenario_AC12_SessionsInvalid1033()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyWrappedDataRefused(1033);
        EndSessionTest();
    end;

    /// <summary>CSP#104 AC12. A data key inside data is still UnknownParameter for data. Language 1039.</summary>
    [Test]
    procedure Scenario_AC12_SessionsInvalid1039()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyWrappedDataRefused(1039);
        EndSessionTest();
    end;

    [Test]
    procedure Scenario_AC02_NonCspUser_Refused()
    begin
        // Story CSP#8 AC02, both languages. Runs last. The caller is often the only NavUserPassword SUPER
        // user. The refusal goes through Dispatcher with commit omitted, so that removal is not stored.
        // EndSessionTest puts the row back before the test runner checks that a SUPER user still exists.
        // Time: not used.
        Initialize();
        ClearAllCompaniesSuper();
        VerifyRefused(1033, 'Support/CSP users');
        VerifyRefused(1039, 'CSP-notendur');
        EndSessionTest();
    end;

    local procedure VerifyCurrentSession(LanguageId: Integer)
    var
        ChangeRequest: Record "CSP Change Request ori";
        ChangeAudit: Record "CSP Change Audit ori";
        Response: JsonObject;
        RequestsBefore: Integer;
        AuditsBefore: Integer;
    begin
        RequestsBefore := ChangeRequest.Count();
        AuditsBefore := ChangeAudit.Count();
        Response := Call(LanguageId, '{}');
        AssertStatus(Response, 'Success');
        Assert.AreEqual(RequestsBefore, ChangeRequest.Count(), 'The read does not write a change request.');
        Assert.AreEqual(AuditsBefore, ChangeAudit.Count(), 'The read does not write an audit row.');
        AssertSessionsMatchPlatform(Response);
    end;

    local procedure VerifyEmptyThenCallerRemains()
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(1033, '{"sessionId":2147483646}');
        AssertStatus(Response, 'Success');
        Assert.IsTrue(Response.Get('count', Token), 'count');
        Assert.AreEqual(0, Token.AsValue().AsInteger(), 'An unknown session id returns no rows.');
        Response := Call(1033, '{}');
        AssertSessionsMatchPlatform(Response);
        Response := Call(1033, '{"clientType":"Background","includeBackground":false}');
        AssertStatus(Response, 'Success');
        Assert.IsTrue(Response.Get('count', Token), 'count');
        Assert.AreEqual(0, Token.AsValue().AsInteger(), 'Background together with includeBackground false matches nothing.');
        Response := Call(1033, '{}');
        AssertSessionsMatchPlatform(Response);
    end;

    local procedure VerifyNegativeSessionId(LanguageId: Integer)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId, '{"sessionId":-2147483646}');
        AssertStatus(Response, 'Success');
        Assert.IsTrue(Response.Get('count', Token), 'count');
        Assert.AreEqual(0, Token.AsValue().AsInteger(), 'An unknown negative session ID returns no rows. ' + LastResponse);
    end;

    local procedure VerifyZeroSessionId(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId, '{"sessionId":0}');
        AssertStatus(Response, 'Error');
        Assert.IsTrue(Response.Get('code', Token), 'code');
        Assert.AreEqual('InvalidParameter', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('parameter', Token), 'parameter');
        Assert.AreEqual('sessionId', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('error', Token), 'error');
        Assert.AreEqual(ExpectedError, Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('nextStep', Token), 'nextStep');
        Assert.AreEqual(ExpectedNextStep, Token.AsValue().AsText(), LastResponse);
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
        // Omit the dispatcher commit. Committing the removal of the only NavUserPassword SUPER user
        // is refused by the platform, and the test runner checks that user again when the test ends.
        Response := Call(LanguageId, '{}', true);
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

    local procedure AssertSessionsMatchPlatform(Response: JsonObject)
    var
        ActiveSession: Record "Active Session";
        Session: JsonObject;
        Token: JsonToken;
        Listed: Integer;
    begin
        ActiveSession.ReadIsolation := IsolationLevel::ReadUncommitted;
        if ActiveSession.FindSet() then
            repeat
                Listed += 1;
                Assert.IsTrue(ResponseHasSession(Response, ActiveSession."Session ID", ActiveSession."Server Instance ID"),
                  StrSubstNo('The answer lists active session %1 on instance %2. %3', ActiveSession."Session ID", ActiveSession."Server Instance ID", LastResponse));
            until ActiveSession.Next() = 0;
        Assert.IsTrue(Response.Get('count', Token), 'count');
        Assert.AreEqual(Listed, Token.AsValue().AsInteger(), 'count matches Active Session. ' + LastResponse);
        if not FindCurrentSession(Response, Session) then
            exit;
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

    local procedure ResponseHasSession(Response: JsonObject; SessionIdValue: Integer; ServerInstanceIdValue: Integer): Boolean
    var
        Sessions: JsonToken;
        Entry: JsonToken;
        Session: JsonObject;
        SessionIdToken: JsonToken;
        ServerToken: JsonToken;
    begin
        if not Response.Get('sessions', Sessions) then
            exit(false);
        foreach Entry in Sessions.AsArray() do begin
            Session := Entry.AsObject();
            if Session.Get('sessionId', SessionIdToken) and Session.Get('serverInstanceId', ServerToken) then
                if (SessionIdToken.AsValue().AsInteger() = SessionIdValue) and (ServerToken.AsValue().AsInteger() = ServerInstanceIdValue) then
                    exit(true);
        end;
        exit(false);
    end;

    local procedure ClearAllCompaniesSuper()
    var
        GateUser: Codeunit "CSP Test Gate User ori";
    begin
        GateUser.ClearAllCompaniesSuper();
    end;

    local procedure EndSessionTest()
    var
        GateUser: Codeunit "CSP Test Gate User ori";
    begin
        GateUser.EndSessionTest();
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
    begin
        Response := Call(LanguageId, RequestText, false);
    end;

    local procedure Call(LanguageId: Integer; RequestText: Text; OmitCommit: Boolean) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseInStream: InStream;
        ResponseContentType: Text[100];
        ResponseText: Text;
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
    begin
        RequestContent.AddText(RequestText);
        if OmitCommit then begin
            Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.Sessions.Get", "Message Version ori"::"1.0", '', '', 'application/json',
                RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
            ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
            ResponseContent.Read(ResponseInStream);
        end else
            Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.Sessions.Get", "Message Version ori"::"1.0", '', '', 'application/json',
                RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'The answer is JSON.');
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    local procedure Initialize()
    var
        GateUser: Codeunit "CSP Test Gate User ori";
    begin
        // Restrictive tests start with no rights. SUPER here is the permission context only.
        // CSP Gate ori reads Access Control. Story #14 also accepts all-companies SUPER, so the
        // refusal scenarios clear that row and EndSessionTest puts it back. Codeunit isolation
        // rolls the same rows back when a test fails before EndSessionTest.
        PermissionsMock.Set('SUPER');
        GateUser.BeginSessionTest();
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

    local procedure VerifyEmptyExample(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        RequestText: Text;
    begin
        Request := PublishedExampleRequest(LanguageId);
        Assert.AreEqual(0, Request.Keys().Count(), 'CSP.Sessions.Get example data is an empty object.');
        Request.WriteTo(RequestText);
        Response := Call(LanguageId, RequestText);
        AssertStatus(Response, 'Success');
    end;

    local procedure VerifyWrappedDataRefused(LanguageId: Integer)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId, '{"data":{}}');
        AssertStatus(Response, 'Error');
        Assert.IsTrue(Response.Get('code', Token), LastResponse);
        Assert.AreEqual('UnknownParameter', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('parameter', Token), LastResponse);
        Assert.AreEqual('data', Token.AsValue().AsText(), LastResponse);
    end;

    local procedure PublishedExampleRequest(LanguageId: Integer) Request: JsonObject
    var
        HelpRequest: JsonObject;
        Types: JsonArray;
        Chapters: JsonArray;
        Response: JsonObject;
        ResultToken: JsonToken;
        RowToken: JsonToken;
        ExamplesToken: JsonToken;
        ExampleToken: JsonToken;
        RequestToken: JsonToken;
        HelpText: Text;
    begin
        Types.Add('CSP.Sessions.Get');
        Chapters.Add('examples');
        HelpRequest.Add('messageTypes', Types);
        HelpRequest.Add('chapters', Chapters);
        HelpRequest.WriteTo(HelpText);
        Response := CallType("Message Type ori"::"Help.Implementation.Get", LanguageId, HelpText);
        Assert.IsTrue(Response.Get('result', ResultToken), LastResponse);
        Assert.IsTrue(ResultToken.AsArray().Get(0, RowToken), LastResponse);
        Assert.IsTrue(RowToken.AsObject().Get('examples', ExamplesToken), LastResponse);
        Assert.IsTrue(ExamplesToken.AsArray().Get(0, ExampleToken), LastResponse);
        Assert.IsTrue(ExampleToken.AsObject().Get('request', RequestToken), LastResponse);
        Assert.IsTrue(RequestToken.IsObject(), 'The published request must be a JSON object. ' + LastResponse);
        Request := RequestToken.AsObject();
    end;

    local procedure CallType(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', 'application/json',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'The answer is JSON.');
        LastResponse := CopyStr(ResponseText, 1, 800);
    end;
}

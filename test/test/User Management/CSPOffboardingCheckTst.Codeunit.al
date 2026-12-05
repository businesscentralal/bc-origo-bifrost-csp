namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.Automation;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Security.User;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Threading;
using System.Utilities;

/// <summary>Exercises CSP.Offboarding.Check (CSP#18) through Dispatcher in 1033 and 1039 with self-seeded, rolled-back data.</summary>
codeunit 98418 "CSP Offboarding Check Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        TargetUser: Record User;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        LastResponse: Text;

    /// <summary>Seeded job queue entry, approver setup, open approval and notification setup are found in 1033.</summary>
    [Test]
    procedure Scenario_AC1_SeededFindings1033()
    begin
        // [SCENARIO] The check finds every seeded finding and reports blockers.
        Initialize();
        VerifySeededFindings(1033);
    end;

    /// <summary>Seeded job queue entry, approver setup, open approval and notification setup are found in 1039.</summary>
    [Test]
    procedure Scenario_AC1_SeededFindings1039()
    begin
        // [SCENARIO] The check finds every seeded finding and reports blockers.
        Initialize();
        VerifySeededFindings(1039);
    end;

    /// <summary>The caller's own active session is found in 1033.</summary>
    [Test]
    procedure Scenario_AC1_ActiveSession1033()
    begin
        // [SCENARIO] The test session of the caller is an active session.
        Initialize();
        VerifySession(1033);
    end;

    /// <summary>The caller's own active session is found in 1039.</summary>
    [Test]
    procedure Scenario_AC1_ActiveSession1039()
    begin
        // [SCENARIO] The test session of the caller is an active session.
        Initialize();
        VerifySession(1039);
    end;

    /// <summary>A user with no findings is ready to offboard (edge case), 1033.</summary>
    [Test]
    procedure Scenario_AC1_NoFindings_Ready1033()
    begin
        // [SCENARIO] An enabled user with nothing attached has no findings.
        Initialize();
        VerifyNoFindings(1033);
    end;

    /// <summary>A user with no findings is ready to offboard (edge case), 1039.</summary>
    [Test]
    procedure Scenario_AC1_NoFindings_Ready1039()
    begin
        // [SCENARIO] An enabled user with nothing attached has no findings.
        Initialize();
        VerifyNoFindings(1039);
    end;

    /// <summary>Invalid, missing, unknown and undeclared inputs are refused in 1033.</summary>
    [Test]
    procedure Scenario_AC4_InvalidInput_Refused1033()
    begin
        // [SCENARIO] Invalid input is refused with stable error codes.
        Initialize();
        VerifyInvalid(1033);
    end;

    /// <summary>Invalid, missing, unknown and undeclared inputs are refused in 1039.</summary>
    [Test]
    procedure Scenario_AC4_InvalidInput_Refused1039()
    begin
        // [SCENARIO] Invalid input is refused with stable error codes.
        Initialize();
        VerifyInvalid(1039);
    end;

    /// <summary>The contract is readable through Help.Implementation.Get in 1033.</summary>
    [Test]
    procedure Scenario_AC4_ContractIsRead1033()
    begin
        // [SCENARIO] Foundation validates and returns every contract chapter, including related.
        Initialize();
        VerifyContract(1033);
    end;

    /// <summary>The contract is readable through Help.Implementation.Get in 1039.</summary>
    [Test]
    procedure Scenario_AC4_ContractIsRead1039()
    begin
        // [SCENARIO] Foundation validates and returns every contract chapter, including related.
        Initialize();
        VerifyContract(1039);
    end;

    /// <summary>The only enabled SUPER user is a blocker in 1033. Runs after the other scenarios: it removes other SUPER rows until the codeunit rolls back.</summary>
    [Test]
    procedure Scenario_AC1_LastSuper1033()
    begin
        // [SCENARIO] The last enabled SUPER user cannot be offboarded without a blocker.
        Initialize();
        VerifyLastSuper(1033);
    end;

    /// <summary>The only enabled SUPER user is a blocker in 1039.</summary>
    [Test]
    procedure Scenario_AC1_LastSuper1039()
    begin
        // [SCENARIO] The last enabled SUPER user cannot be offboarded without a blocker.
        Initialize();
        VerifyLastSuper(1039);
    end;

    local procedure VerifySeededFindings(LanguageId: Integer)
    var
        JobQueueEntry: Record "Job Queue Entry";
        UserSetup: Record "User Setup";
        ApprovalEntry: Record "Approval Entry";
        NotificationSetup: Record "Notification Setup";
        Response: JsonObject;
        ApproverUserId: Code[50];
    begin
        // [GIVEN] A job queue entry running as the user, a user with this user as approver, an open approval and a notification setup
        JobQueueEntry.Init();
        JobQueueEntry.ID := CreateGuid();
        JobQueueEntry.Description := 'X-CSP18-JOB';
        JobQueueEntry."User ID" := TargetUser."User Name";
        JobQueueEntry."Object Type to Run" := JobQueueEntry."Object Type to Run"::Codeunit;
        JobQueueEntry."Object ID to Run" := Codeunit::"CSP Offboarding Check Tst ori";
        JobQueueEntry.Status := JobQueueEntry.Status::Ready;
        JobQueueEntry.Insert();
        ApproverUserId := CopyStr('X-CSP18-REQ-' + Format(LanguageId), 1, MaxStrLen(ApproverUserId));
        UserSetup.Init();
        UserSetup."User ID" := ApproverUserId;
        UserSetup."Approver ID" := CopyStr(TargetUser."User Name", 1, MaxStrLen(UserSetup."Approver ID"));
        UserSetup.Insert();
        ApprovalEntry.Init();
        ApprovalEntry."Entry No." := 0;
        ApprovalEntry."Approver ID" := CopyStr(TargetUser."User Name", 1, MaxStrLen(ApprovalEntry."Approver ID"));
        ApprovalEntry.Status := ApprovalEntry.Status::Open;
        ApprovalEntry.Insert(false);
        NotificationSetup.Init();
        NotificationSetup."User ID" := CopyStr(TargetUser."User Name", 1, MaxStrLen(NotificationSetup."User ID"));
        NotificationSetup."Notification Type" := NotificationSetup."Notification Type"::Approval;
        NotificationSetup.Insert();

        // [WHEN] The check runs
        Response := Call(UserRequest(), '', LanguageId);

        // [THEN] Each seeded case is a finding and the user is not ready
        AssertSuccess(Response);
        Assert.IsTrue(HasFinding('jobQueueEntry', 'blocker', Format(JobQueueEntry.ID, 0, 4)), 'Job queue entry must be a blocker. ' + LastResponse);
        Assert.IsTrue(HasFinding('approverOf', 'blocker', ApproverUserId), 'Approver setup must be a blocker. ' + LastResponse);
        Assert.IsTrue(HasFinding('openApproval', 'blocker', ''), 'Open approval must be a blocker. ' + LastResponse);
        Assert.IsTrue(HasFinding('notificationSetup', 'info', ''), 'Notification setup must be info. ' + LastResponse);
        Assert.IsFalse(HasFinding('lastSuper', '', ''), 'A non-SUPER user is never the last SUPER. ' + LastResponse);
        Assert.AreEqual('false', TextValue(Response, 'readyToOffboard'), LastResponse);
        Assert.AreEqual(TargetUser."User Name", TextValue(Response, 'userName'), LastResponse);
    end;

    local procedure VerifySession(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        // [GIVEN] The caller, who has the running test session
        Request.Add('userSecurityId', Format(UserSecurityId(), 0, 4));
        // [WHEN] The check runs for the caller
        Response := Call(Request, '', LanguageId);
        // [THEN] The session is a warning
        AssertSuccess(Response);
        Assert.IsTrue(HasFinding('activeSession', 'warning', Format(SessionId(), 0, 9)), 'The running session must be found. ' + LastResponse);
    end;

    local procedure VerifyNoFindings(LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        // [GIVEN] An enabled user with nothing attached
        TargetUser.State := TargetUser.State::Enabled;
        TargetUser.Modify();
        // [WHEN] The check runs, identified by subject only
        Response := Call(EmptyRequest(), TargetUser."User Name", LanguageId);
        // [THEN] No finding and ready to offboard
        AssertSuccess(Response);
        Assert.AreEqual('0', TextValue(Response, 'count'), LastResponse);
        Assert.AreEqual('true', TextValue(Response, 'readyToOffboard'), LastResponse);
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        // [WHEN] No identifier, unknown user, wrong type and an undeclared key are sent [THEN] each is refused
        AssertFailure(Call(EmptyRequest(), '', LanguageId), 'MissingParameter');
        Request.Add('userName', 'X-CSP18-NOBODY');
        AssertFailure(Call(Request, '', LanguageId), 'RecordNotFound');
        Clear(Request);
        Request.Add('userName', 42);
        AssertFailure(Call(Request, '', LanguageId), 'InvalidParameterFormat');
        Clear(Request);
        Request.Add('userSecurityId', 'not-a-guid');
        AssertFailure(Call(Request, '', LanguageId), 'InvalidParameterFormat');
        Request := UserRequest();
        Request.Add('force', true);
        AssertFailure(Call(Request, '', LanguageId), 'UnknownParameter');
    end;

    local procedure VerifyContract(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        // [WHEN] The contract is read [THEN] Foundation validates every chapter, including related names
        Request.Add('messageType', 'CSP.Offboarding.Check');
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, 'CSP.Offboarding.Check', LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(LastResponse.Contains('CSP.Sessions.Get'), 'Related must name CSP.Sessions.Get. ' + CopyStr(LastResponse, 1, 300));
        Assert.IsTrue(LastResponse.Contains('useInsteadWhen'), 'Related entries must use the Foundation shape.');
        Assert.IsTrue(LastResponse.Contains('readyToOffboard'), 'Help must document readyToOffboard.');
        Assert.IsTrue(LastResponse.Contains('BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)'), 'Help must name every accepted gate assignment.');
    end;

    local procedure VerifyLastSuper(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        Request: JsonObject;
        Response: JsonObject;
    begin
        // [GIVEN] The caller is the only user with SUPER for all companies (rolled back with the codeunit; never committed)
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetFilter("User Security ID", '<>%1', UserSecurityId());
        AccessControl.DeleteAll();
        AssignSuper(UserSecurityId());
        // [WHEN] The check runs for the caller
        Request.Add('userSecurityId', Format(UserSecurityId(), 0, 4));
        Response := Call(Request, '', LanguageId);
        // [THEN] lastSuper is a blocker
        AssertSuccess(Response);
        Assert.IsTrue(HasFinding('lastSuper', 'blocker', ''), 'The last SUPER user must be a blocker. ' + LastResponse);
        Assert.AreEqual('false', TextValue(Response, 'readyToOffboard'), LastResponse);
    end;

    local procedure Initialize()
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        AssignRole(UserSecurityId(), 'BIFROST CSP ori');
        Clear(TargetUser);
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('CSP18-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, 40);
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert(true);
    end;

    local procedure AssignRole(SecurityId: Guid; NewRoleId: Code[20])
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
        AccessControl.Scope := AccessControl.Scope::System;
        Evaluate(AccessControl."App ID", '8f42bceb-ae75-4611-b786-3775d870a86c');
        AccessControl.Insert();
    end;

    local procedure AssignSuper(SecurityId: Guid)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", SecurityId);
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        if not AccessControl.IsEmpty() then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := SecurityId;
        AccessControl."Role ID" := 'SUPER';
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure UserRequest() Request: JsonObject
    begin
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
    end;

    local procedure EmptyRequest(): JsonObject
    var
        Request: JsonObject;
    begin
        exit(Request);
    end;

    local procedure HasFinding(Code: Text; Severity: Text; SourceKey: Text): Boolean
    var
        Response: JsonObject;
        Finding: JsonToken;
        FindingsToken: JsonToken;
        Value: JsonToken;
    begin
        Response.ReadFrom(LastResponse);
        if not Response.Get('findings', FindingsToken) then
            exit(false);
        foreach Finding in FindingsToken.AsArray() do begin
            Finding.AsObject().Get('code', Value);
            if Value.AsValue().AsText() = Code then begin
                Finding.AsObject().Get('severity', Value);
                if (Severity = '') or (Value.AsValue().AsText() = Severity) then begin
                    Finding.AsObject().Get('sourceKey', Value);
                    if (SourceKey = '') or (Value.AsValue().AsText() = SourceKey) then
                        exit(true);
                end;
            end;
        end;
        exit(false);
    end;

    local procedure Call(Request: JsonObject; Subject: Text; LanguageId: Integer): JsonObject
    begin
        exit(Dispatch("Message Type ori"::"CSP.Offboarding.Check", Request, Subject, LanguageId));
    end;

    local procedure Dispatch(MessageType: Enum "Message Type ori"; Request: JsonObject; Subject: Text; LanguageId: Integer) Response: JsonObject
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
        // The no-commit overload keeps every seeded row inside the codeunit's rollback.
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", CopyStr(Subject, 1, 250), '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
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

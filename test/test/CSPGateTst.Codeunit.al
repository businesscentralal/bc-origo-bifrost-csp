namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests the Support/CSP user gate through Foundation's Dispatcher, for a non-CSP and a CSP user.</summary>
codeunit 98402 "CSP Gate Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        TestUser: Codeunit "CSP Test Gate User ori";
        CspFullRoleTok: Label 'BIFROST CSPFull ori', Locked = true;
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        LastResponse: Text;
        SuperDataRoleTok: Label 'SUPER (DATA)', Locked = true;
        SuperRoleTok: Label 'SUPER', Locked = true;

    /// <summary>A user without any gate role: type hidden, gate false.</summary>
    [Test]
    procedure Scenario_AC01_PlainUser_TypeIsHidden()
    var
        CspGate: Codeunit "CSP Gate ori";
        MessageType: Interface "Msg Interface ori";
    begin
        UseNewUser();
        MessageType := "Message Type ori"::"Test.CSP.Probe";
        Assert.IsFalse(CspGate.IsEnabled(TestUser.Get()), 'A user without the CSP permission set or SUPER is not a CSP user.');
        Assert.IsFalse(MessageType.IsEnabled(), 'The CSP type must be hidden from a plain user.');
    end;

    /// <summary>A direct call from a plain user is refused, English.</summary>
    [Test]
    procedure Scenario_AC01_PlainUser_DirectCallRefused1033()
    begin
        UseNewUser();
        VerifyRefused(1033, 'Support/CSP users');
    end;

    /// <summary>A direct call from a plain user is refused, Icelandic.</summary>
    [Test]
    procedure Scenario_AC01_PlainUser_DirectCallRefused1039()
    begin
        UseNewUser();
        VerifyRefused(1039, 'CSP-notendur');
    end;

    /// <summary>A user with BIFROST CSP ori sees and runs the type.</summary>
    [Test]
    procedure Scenario_AC01_CspUser_RunsType()
    begin
        UseNewUser();
        AssignRole(CspRoleTok, '');
        VerifyRuns('CSP set');
    end;

    /// <summary>A user with BIFROST CSPFull ori sees and runs the type.</summary>
    [Test]
    procedure Scenario_AC01_CspFullUser_RunsType()
    begin
        UseNewUser();
        AssignRole(CspFullRoleTok, '');
        VerifyRuns('CSP set');
    end;

    /// <summary>A user with SUPER for all companies passes the gate and runs the type; the route is SUPER.</summary>
    [Test]
    procedure Scenario_AC01_SuperUser_RunsType()
    begin
        UseNewUser();
        AssignRole(SuperRoleTok, '');
        VerifyRuns('SUPER');
    end;

    /// <summary>The CSP set is the route when the user holds both.</summary>
    [Test]
    procedure Scenario_AC03_CspAndSuper_RouteIsCspSet()
    var
        CspGate: Codeunit "CSP Gate ori";
    begin
        UseNewUser();
        AssignRole(CspRoleTok, '');
        AssignRole(SuperRoleTok, '');
        Assert.AreEqual('CSP set', CspGate.GetRoute(TestUser.Get()), 'The route must be CSP set.');
    end;

    /// <summary>SUPER limited to one company does not pass the gate (D1).</summary>
    [Test]
    procedure Scenario_AC01_CompanyLimitedSuper_Refused()
    var
        CurrentCompanyName: Text[30];
    begin
        UseNewUser();
        CurrentCompanyName := CopyStr(CompanyName(), 1, MaxStrLen(CurrentCompanyName));
        AssignRole(SuperRoleTok, CurrentCompanyName);
        VerifyRefused(1033, 'Support/CSP users');
    end;

    /// <summary>SUPER (DATA) alone does not pass the gate, Icelandic refusal.</summary>
    [Test]
    procedure Scenario_AC01_SuperDataUser_Refused1039()
    begin
        UseNewUser();
        AssignRole(SuperDataRoleTok, '');
        VerifyRefused(1039, 'CSP-notendur');
    end;

    /// <summary>A Helpdesk-type user (another set, no SUPER, no CSP) is refused.</summary>
    [Test]
    procedure Scenario_AC04_HelpdeskTypeUser_Refused()
    begin
        UseNewUser();
        AssignRole('D365 BUS FULL ACCESS', '');
        VerifyRefused(1033, 'Support/CSP users');
    end;

    /// <summary>SUPER removed: the next call is refused.</summary>
    [Test]
    procedure Scenario_AC02_SuperRemoved_NextCallRefused()
    var
        AccessControl: Record "Access Control";
    begin
        UseNewUser();
        AssignRole(SuperRoleTok, '');
        VerifyRuns('SUPER');
        AccessControl.SetRange("User Security ID", TestUser.Get());
        AccessControl.DeleteAll();
        VerifyRefused(1033, 'Support/CSP users');
    end;

    /// <summary>The audit row of a prepared change records the user and the gate route.</summary>
    [Test]
    procedure Scenario_AC03_AuditRow_RecordsRoute()
    var
        Audit: Record "CSP Change Audit ori";
        CspGate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Payload: JsonObject;
        ConfirmUrl: Text;
        RequestId: Guid;
    begin
        PermissionsMock.Set('SUPER');
        Payload.Add('value', 1);
        RequestId := Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'Target', false, ConfirmUrl);
        Audit.SetRange("Request Id", RequestId);
        Audit.FindFirst();
        Assert.AreEqual(UserId(), Audit."User Id", 'The audit row must name the staging user.');
        Assert.AreNotEqual('', CspGate.GetRoute(), 'The test runner holds SUPER or a CSP set.');
        Assert.AreEqual(CspGate.GetRoute(), Audit."Gate Route", 'The audit row must record the gate route.');
    end;

    local procedure VerifyRefused(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'A refused call must be an error. ' + LastResponse);
        Response.Get('code', Token);
        Assert.AreEqual('PermissionDenied', Token.AsValue().AsText(), 'The refusal must be PermissionDenied. ' + LastResponse);
        Assert.IsTrue(Response.Contains('nextStep'), 'The refusal must name the permission sets in nextStep.');
        Response.Get('nextStep', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('BIFROST CSP ori'), 'nextStep must name the permission set.');
        Assert.IsTrue(Token.AsValue().AsText().Contains('SUPER'), 'nextStep must name SUPER.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal text must be in the call language.');
    end;

    local procedure VerifyRuns(ExpectedRoute: Text)
    var
        CspGate: Codeunit "CSP Gate ori";
        MessageType: Interface "Msg Interface ori";
        Response: JsonObject;
        Token: JsonToken;
    begin
        MessageType := "Message Type ori"::"Test.CSP.Probe";
        Assert.IsTrue(CspGate.IsEnabled(TestUser.Get()), 'The user passes the gate.');
        Assert.AreEqual(ExpectedRoute, CspGate.GetRoute(TestUser.Get()), 'The route must be ' + ExpectedRoute + '.');
        Assert.IsTrue(MessageType.IsEnabled(), 'The CSP type must be visible to the user.');
        Response := Call(1033);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The user must be able to run the type. ' + LastResponse);
    end;

    local procedure Call(LanguageId: Integer) Response: JsonObject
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
        RequestContent.AddText('{}');
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Test.CSP.Probe", "Message Version ori"::"1.0", 'csp-gate-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    /// <summary>A disabled user (no licence seat) that the test probe asks the gate about.</summary>
    local procedure UseNewUser()
    var
        User: Record User;
    begin
        PermissionsMock.Set('SUPER');
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPGATE' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        TestUser.Set(User."User Security ID");
    end;

    local procedure AssignRole(RoleId: Code[20]; CompanyNameValue: Text[30])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := TestUser.Get();
        AccessControl."Role ID" := RoleId;
        AccessControl."Company Name" := CompanyNameValue;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;
}

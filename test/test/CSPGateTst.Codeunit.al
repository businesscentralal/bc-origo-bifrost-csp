namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests the Support/CSP user gate through Foundation's Dispatcher, for a non-CSP and a CSP user.</summary>
codeunit 98402 "CSP Gate Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        CspFullRoleTok: Label 'BIFROST CSPFull ori', Locked = true;
        LastResponse: Text;

    /// <summary>A user without the CSP set: type hidden, gate false.</summary>
    [Test]
    procedure Scenario_AC02_NonCspUser_TypeIsHidden()
    var
        CspGate: Codeunit "CSP Gate ori";
        MessageType: Interface "Msg Interface ori";
    begin
        Initialize();
        MessageType := "Message Type ori"::"Test.CSP.Probe";
        Assert.IsFalse(CspGate.IsEnabled(), 'A user without the CSP permission set is not a CSP user.');
        Assert.IsFalse(MessageType.IsEnabled(), 'The CSP type must be hidden from a non-CSP user.');
    end;

    /// <summary>A direct call from a non-CSP user is refused, English.</summary>
    [Test]
    procedure Scenario_AC02_NonCspUser_DirectCallRefused1033()
    begin
        Initialize();
        VerifyRefused(1033, 'Support/CSP users');
    end;

    /// <summary>A direct call from a non-CSP user is refused, Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_NonCspUser_DirectCallRefused1039()
    begin
        Initialize();
        VerifyRefused(1039, 'CSP-notendur');
    end;

    /// <summary>A user with BIFROST CSP ori sees and runs the type.</summary>
    [Test]
    procedure Scenario_AC03_CspUser_RunsType()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyRuns();
    end;

    /// <summary>A user with BIFROST CSPFull ori sees and runs the type.</summary>
    [Test]
    procedure Scenario_AC03_CspFullUser_RunsType()
    begin
        Initialize();
        AssignRole(CspFullRoleTok);
        VerifyRuns();
    end;

    local procedure VerifyRefused(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call(LanguageId);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'A non-CSP call must be an error.');
        Response.Get('code', Token);
        Assert.AreEqual('PermissionDenied', Token.AsValue().AsText(), 'The refusal must be PermissionDenied. ' + LastResponse);
        Assert.IsTrue(Response.Contains('nextStep'), 'The refusal must name the permission set in nextStep.');
        Response.Get('nextStep', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('BIFROST CSP ori'), 'nextStep must name the permission set.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal text must be in the call language.');
    end;

    local procedure VerifyRuns()
    var
        CspGate: Codeunit "CSP Gate ori";
        MessageType: Interface "Msg Interface ori";
        Response: JsonObject;
        Token: JsonToken;
    begin
        MessageType := "Message Type ori"::"Test.CSP.Probe";
        Assert.IsTrue(CspGate.IsEnabled(), 'A CSP user passes the gate.');
        Assert.IsTrue(MessageType.IsEnabled(), 'The CSP type must be visible to a CSP user.');
        Response := Call(1033);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'A CSP user must be able to run the type.');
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

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, CspFullRoleTok);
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

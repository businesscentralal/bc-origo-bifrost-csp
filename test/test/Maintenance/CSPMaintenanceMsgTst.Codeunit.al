namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Tests of the CSP.Maintenance.Prepare message type through the Dispatcher in 1033 and 1039. The Dispatcher commits, so
/// these tests live apart from the retention and feature tests and change no maintenance setup.
/// </summary>
codeunit 98441 "CSP Maintenance Msg Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        LastResponse: Text;

    /// <summary>Through the Dispatcher in English: a CSP user prepares a feature toggle and gets the preview.</summary>
    [Test]
    procedure Scenario_AC04_Prepare_Dispatcher_1033()
    begin
        Initialize();
        VerifyPrepare(1033, 'must be RetentionPolicy');
    end;

    /// <summary>Through the Dispatcher in Icelandic: the refusal text is in Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_Prepare_Dispatcher_1039()
    begin
        Initialize();
        VerifyPrepare(1039, 'verður að vera RetentionPolicy');
    end;

    /// <summary>The help of the type documents both change types and the reversibility.</summary>
    [Test]
    procedure Scenario_AC04_Help_DocumentsChangeTypes()
    var
        Payload: JsonObject;
        Types: JsonArray;
        ResponseText: Text;
    begin
        Initialize();
        Types.Add('CSP.Maintenance.Prepare');
        Payload.Add('messageTypes', Types);
        CallType("Message Type ori"::"Help.Implementation.Get", 1033, Payload).WriteTo(ResponseText);
        Assert.IsTrue(ResponseText.Contains('RetentionPolicy') and ResponseText.Contains('FeatureToggle'), 'Help must describe the change types. ' + CopyStr(ResponseText, 1, 300));
        Assert.IsTrue(ResponseText.Contains('validFrom'), 'Help must describe the apply window.');
    end;

    local procedure VerifyPrepare(LanguageId: Integer; ExpectedText: Text)
    var
        FeatureKey: Record "Feature Key";
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        WasOn: Boolean;
    begin
        AssignCspRole();
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        FeatureKey.FindFirst();
        WasOn := FeatureKey.Enabled = FeatureKey.Enabled::"All Users";
        Payload.Add('changeType', 'FeatureToggle');
        Payload.Add('payload', FeaturePayload(FeatureKey.ID, not WasOn));
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'A CSP user must be able to prepare. ' + LastResponse);
        Response.Get('confirmUrl', Token);
        Assert.AreNotEqual('', Token.AsValue().AsText(), 'The response must carry the confirmation link.');
        Response.Get('highRisk', Token);
        Assert.IsFalse(Token.AsValue().AsBoolean(), 'A feature toggle is not high risk.');
        Response.Get('reversible', Token);
        Assert.IsTrue(Token.AsValue().AsBoolean(), 'A feature that is not one way can be switched back.');
        Response.Get('preview', Token);
        Assert.IsTrue(Token.AsArray().Count() >= 3, 'The preview lines are expected. ' + LastResponse);
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request must be pending.');
        FeatureKey.Get(FeatureKey.ID);
        Assert.AreEqual(WasOn, FeatureKey.Enabled = FeatureKey.Enabled::"All Users", 'Nothing may be applied by the call.');
        Payload.Replace('changeType', 'UserState');
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'Another change type must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error must be in the call language. ' + LastResponse);
    end;

    local procedure Call(LanguageId: Integer; Payload: JsonObject): JsonObject
    begin
        exit(CallType("Message Type ori"::"CSP.Maintenance.Prepare", LanguageId, Payload));
    end;

    local procedure CallType(MessageType: Enum "Message Type ori"; LanguageId: Integer; Payload: JsonObject) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        RequestText: Text;
        ResponseText: Text;
    begin
        Payload.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 1000);
    end;

    local procedure AssignCspRole()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := CspRoleTok;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
    end;

    local procedure FeaturePayload(FeatureId: Text; Enabled: Boolean) Result: JsonObject
    begin
        Result.Add('featureId', FeatureId);
        Result.Add('enabled', Enabled);
    end;
}

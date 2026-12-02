namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests CSP.AccessControl.Prepare through Foundation's Dispatcher in 1033 and 1039.</summary>
codeunit 98421 "CSP AccessCtrl Prepare Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        CspFullRoleTok: Label 'BIFROST CSPFull ori', Locked = true;
        TargetRoleTok: Label 'BIFROST CSPRead ori', Locked = true;
        CspAppIdTok: Label '8f42bceb-ae75-4611-b786-3775d870a86c', Locked = true;
        LastResponse: Text;

    /// <summary>A user without the CSP set is refused before anything is written.</summary>
    [Test]
    procedure Scenario_AC01_NonCspUser_Refused()
    var
        UserSid: Guid;
        RequestCount: Integer;
    begin
        Initialize(false);
        UserSid := NewUser();
        RequestCount := CountRequests();
        VerifyError(Call(AddRequest(UserSid, TargetRoleTok), 1033), 'PermissionDenied', 'Support/CSP users');
        Assert.AreEqual(RequestCount, CountRequests(), 'A refused call must not create a change request.');
    end;

    /// <summary>Add prepares a pending request with a link and leaves Access Control unchanged, English.</summary>
    [Test]
    procedure Scenario_AC02_Add_PreparesPendingRequest1033()
    var
        Request: Record "CSP Change Request ori";
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        Data := VerifySuccess(Call(AddRequest(UserSid, TargetRoleTok), 1033));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(Request.Get(RequestId), 'The change request must exist. ' + LastResponse);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request must be pending.');
        Assert.AreEqual('Pending', GetText(Data, 'status'), 'The response status must be Pending.');
        Assert.AreNotEqual('', GetText(Data, 'confirmUrl'), 'The response must carry the confirmation link.');
        Assert.AreNotEqual('', GetText(Data, 'expiresAt'), 'The response must carry the expiry time.');
        Assert.AreEqual('System', GetText(Data, 'scope'), 'The scope is resolved from the permission set.');
        Assert.AreEqual(CspAppIdTok, GetText(Data, 'appId'), 'The app is resolved from the permission set.');
        Assert.IsFalse(GetBool(Data, 'privileged'), 'BIFROST CSPRead ori is not privileged.');
        Assert.IsTrue(GetText(Data, 'summary').Contains('Add permission set'), 'The summary must be English.');
        Assert.IsFalse(HasRole(UserSid, TargetRoleTok), 'Prepare must not change Access Control.');
    end;

    /// <summary>Add prepares a pending request, Icelandic texts.</summary>
    [Test]
    procedure Scenario_AC02_Add_PreparesPendingRequest1039()
    var
        Data: JsonObject;
        UserSid: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        Data := VerifySuccess(Call(AddRequest(UserSid, TargetRoleTok), 1039));
        Assert.IsTrue(GetText(Data, 'summary').Contains('Bæta heimildasettinu'), 'The summary must be Icelandic. ' + LastResponse);
        Assert.IsTrue(GetText(Data, 'nextStep').Contains('Framkvæma'), 'nextStep must be Icelandic. ' + LastResponse);
        Assert.IsFalse(HasRole(UserSid, TargetRoleTok), 'Prepare must not change Access Control.');
    end;

    /// <summary>A prepared add is applied only by Confirm, and then assigns the permission set.</summary>
    [Test]
    procedure Scenario_AC03_PreparedAdd_ConfirmApplies()
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize(true);
        UserSid := NewUser();
        Data := VerifySuccess(Call(AddRequest(UserSid, TargetRoleTok), 1033));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm must apply the prepared change: ' + ResultText);
        Assert.IsTrue(HasRole(UserSid, TargetRoleTok), 'After Confirm the user has the permission set.');
    end;

    /// <summary>Remove of an assigned set is prepared by user name and keeps the four-eyes option.</summary>
    [Test]
    procedure Scenario_AC02_RemoveByUserName_FourEyes()
    var
        Request: Record "CSP Change Request ori";
        User: Record User;
        RequestJson: JsonObject;
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        AssignRole(UserSid, TargetRoleTok);
        User.Get(UserSid);
        RequestJson.Add('action', 'remove');
        RequestJson.Add('userName', User."User Name");
        RequestJson.Add('roleId', TargetRoleTok);
        RequestJson.Add('requireDifferentConfirmer', true);
        Data := VerifySuccess(Call(RequestJson, 1033));
        Assert.AreEqual('Remove', GetText(Data, 'action'), 'The action is normalised.');
        Assert.AreEqual(LowerCase(Format(UserSid, 0, 4)), GetText(Data, 'userSecurityId'), 'The user is resolved from the user name.');
        Assert.IsTrue(GetBool(Data, 'requireDifferentConfirmer'), 'The four-eyes option is echoed.');
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Request.Get(RequestId);
        Assert.IsTrue(Request."Require Different Confirmer", 'The four-eyes option is stored on the request.');
        Assert.IsTrue(HasRole(UserSid, TargetRoleTok), 'Prepare must not remove the permission set.');
    end;

    /// <summary>Remove of a set the user does not have is refused before any write.</summary>
    [Test]
    procedure Scenario_AC04_RemoveNotAssigned_PreconditionFailed()
    var
        RequestJson: JsonObject;
        UserSid: Guid;
        RequestCount: Integer;
    begin
        Initialize(true);
        UserSid := NewUser();
        RequestJson := AddRequest(UserSid, TargetRoleTok);
        RequestJson.Replace('action', 'Remove');
        RequestCount := CountRequests();
        VerifyError(Call(RequestJson, 1033), 'PreconditionFailed', 'does not have this permission set');
        Assert.AreEqual(RequestCount, CountRequests(), 'A refused call must not create a change request.');
    end;

    /// <summary>Add of a set the user already has is refused, Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_AddAssigned_PreconditionFailed1039()
    var
        UserSid: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        AssignRole(UserSid, TargetRoleTok);
        VerifyError(Call(AddRequest(UserSid, TargetRoleTok), 1039), 'PreconditionFailed', 'Ekki er hægt að undirbúa');
    end;

    /// <summary>An unknown user is RecordNotFound, English and Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_UnknownUser_RecordNotFound()
    begin
        Initialize(true);
        VerifyError(Call(AddRequest(CreateGuid(), TargetRoleTok), 1033), 'RecordNotFound', 'does not exist');
        VerifyError(Call(AddRequest(CreateGuid(), TargetRoleTok), 1039), 'RecordNotFound', 'er ekki til');
    end;

    /// <summary>An unknown permission set is RecordNotFound.</summary>
    [Test]
    procedure Scenario_AC04_UnknownRole_RecordNotFound()
    begin
        Initialize(true);
        VerifyError(Call(AddRequest(NewUser(), 'NO SUCH SET XYZ'), 1033), 'RecordNotFound', 'NO SUCH SET XYZ');
    end;

    /// <summary>A missing action is MissingParameter in Icelandic; a wrong one is InvalidParameterFormat.</summary>
    [Test]
    procedure Scenario_AC04_BadAction_Refused()
    var
        RequestJson: JsonObject;
        UserSid: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        RequestJson := AddRequest(UserSid, TargetRoleTok);
        RequestJson.Remove('action');
        VerifyError(Call(RequestJson, 1039), 'MissingParameter', 'vantar');
        RequestJson.Add('action', 'Grant');
        VerifyError(Call(RequestJson, 1033), 'InvalidParameterFormat', 'Add or Remove');
    end;

    /// <summary>Neither userSecurityId nor userName is MissingParameter; a bad GUID is InvalidParameterFormat.</summary>
    [Test]
    procedure Scenario_AC04_BadUser_Refused()
    var
        RequestJson: JsonObject;
    begin
        Initialize(true);
        RequestJson.Add('action', 'Add');
        RequestJson.Add('roleId', TargetRoleTok);
        VerifyError(Call(RequestJson, 1033), 'MissingParameter', 'userSecurityId or userName');
        RequestJson.Add('userSecurityId', 'not-a-guid');
        VerifyError(Call(RequestJson, 1033), 'InvalidParameterFormat', 'GUID');
    end;

    /// <summary>Adding SUPER is prepared but flagged privileged.</summary>
    [Test]
    procedure Scenario_AC02_AddSuper_FlaggedPrivileged()
    var
        RequestJson: JsonObject;
        Data: JsonObject;
    begin
        Initialize(true);
        RequestJson := AddRequest(NewUser(), 'SUPER');
        RequestJson.Add('scope', 'System');
        Data := VerifySuccess(Call(RequestJson, 1033));
        Assert.IsTrue(GetBool(Data, 'privileged'), 'Adding SUPER must be flagged privileged.');
    end;

    /// <summary>The type is visible only to CSP users and its effect chapter is a valid write.</summary>
    [Test]
    procedure Scenario_AC05_Contract_VisibilityAndEffect()
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        MessageType: Interface "Msg Interface ori";
        Contract: JsonObject;
    begin
        Initialize(false);
        MessageType := "Message Type ori"::"CSP.AccessControl.Prepare";
        Assert.IsFalse(MessageType.IsEnabled(), 'The type must be hidden from a non-CSP user.');
        Initialize(true);
        Assert.IsTrue(MessageType.IsEnabled(), 'The type must be visible to a CSP user.');
        ContractMgt.AssertEffectContract("Message Type ori"::"CSP.AccessControl.Prepare");
        Assert.IsTrue(ContractMgt.GetContract("Message Type ori"::"CSP.AccessControl.Prepare", Contract), 'The type must publish a contract.');
    end;

    local procedure Call(RequestJson: JsonObject; LanguageId: Integer) Response: JsonObject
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
        RequestJson.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.AccessControl.Prepare", "Message Version ori"::"1.0", 'csp-accessctrl-prepare-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 800);
    end;

    local procedure VerifySuccess(Response: JsonObject) Data: JsonObject
    var
        Token: JsonToken;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('data', Token);
        Data := Token.AsObject();
    end;

    local procedure VerifyError(Response: JsonObject; ExpectedCode: Text; ExpectedText: Text)
    var
        Token: JsonToken;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'The call must be refused. ' + LastResponse);
        Response.Get('code', Token);
        Assert.AreEqual(ExpectedCode, Token.AsValue().AsText(), 'Wrong error code. ' + LastResponse);
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error text must contain ' + ExpectedText + '. ' + LastResponse);
    end;

    local procedure AddRequest(UserSid: Guid; RoleId: Text) RequestJson: JsonObject
    begin
        RequestJson.Add('action', 'Add');
        RequestJson.Add('userSecurityId', Format(UserSid, 0, 4));
        RequestJson.Add('roleId', RoleId);
    end;

    local procedure GetText(Data: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Data.Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure GetBool(Data: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Data.Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure CountRequests(): Integer
    var
        Request: Record "CSP Change Request ori";
    begin
        exit(Request.Count());
    end;

    local procedure Initialize(AsCspUser: Boolean)
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, CspFullRoleTok);
        AccessControl.DeleteAll();
        if AsCspUser then
            AssignRole(UserSecurityId(), CspRoleTok);
    end;

    local procedure NewUser(): Guid
    var
        User: Record User;
    begin
        // Disabled so the insert does not take a full-user seat. The AL-Go test container allows 10 full users.
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPPRE' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
    end;

    local procedure AssignRole(UserSid: Guid; RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := RoleId;
        Evaluate(AccessControl."App ID", CspAppIdTok);
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure HasRole(UserSid: Guid; RoleId: Text): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", RoleId);
        exit(not AccessControl.IsEmpty());
    end;
}

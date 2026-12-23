namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.Security.User;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// CSP#135. Display names beside the stored user names on Get, List, Audit and the two request pages.
/// A missing name is an empty string, never an error. Cancel and four-eyes still compare the stored user name.
/// </summary>
codeunit 98473 "CSP Display Name Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        State: Codeunit "CSP Test State Tst ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        NamedFullNameTok: Label 'Alex Example', Locked = true;
        ConfirmerFullNameTok: Label 'Blair Example', Locked = true;
        LastResponse: Text;

    [Test]
    procedure Scenario_FullName_1033()
    begin
        VerifyNamedUsers(1033);
    end;

    [Test]
    procedure Scenario_FullName_1039()
    begin
        VerifyNamedUsers(1039);
    end;

    [Test]
    procedure Scenario_EmptyName_1033()
    begin
        VerifyEmptyName(1033);
    end;

    [Test]
    procedure Scenario_EmptyName_1039()
    begin
        VerifyEmptyName(1039);
    end;

    [Test]
    procedure Scenario_DeletedUser_1033()
    begin
        VerifyDeletedUser(1033);
    end;

    [Test]
    procedure Scenario_DeletedUser_1039()
    begin
        VerifyDeletedUser(1039);
    end;

    [Test]
    procedure Scenario_NoUserAccess_1033()
    begin
        VerifyNoUserAccess(1033);
    end;

    [Test]
    procedure Scenario_NoUserAccess_1039()
    begin
        VerifyNoUserAccess(1039);
    end;

    [Test]
    procedure Scenario_Pages_1033()
    begin
        VerifyPages(1033);
    end;

    [Test]
    procedure Scenario_Pages_1039()
    begin
        VerifyPages(1039);
    end;

    [Test]
    procedure Scenario_CancelAndFourEyes_StillUseStoredName()
    begin
        VerifyCancelAndFourEyes();
    end;

    [Test]
    procedure Scenario_HelpAndCatalogue_1033()
    begin
        VerifyHelp(1033, 'Beiðnir');
    end;

    [Test]
    procedure Scenario_HelpAndCatalogue_1039()
    begin
        VerifyHelp(1039, 'Beiðnir');
    end;

    [Test]
    procedure Scenario_UnknownRequest_1033()
    begin
        VerifyUnknownRequest(1033);
    end;

    [Test]
    procedure Scenario_UnknownRequest_1039()
    begin
        VerifyUnknownRequest(1039);
    end;

    local procedure VerifyNamedUsers(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Requester: Record User;
        Confirmer: Record User;
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize();
        Requester := CreateUser(NamedFullNameTok);
        Confirmer := CreateUser(ConfirmerFullNameTok);
        RequestId := SeedRequest(Requester."User Name", Confirmer."User Name", Requester."User Name");
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", LanguageId, RequestBody(RequestId));
        AssertSuccessNames(Response, Requester."User Name", NamedFullNameTok, Confirmer."User Name", ConfirmerFullNameTok);
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", LanguageId, '{"requestedBy":"' + Requester."User Name" + '","limit":50}');
        AssertListNames(Response, RequestId, Requester."User Name", NamedFullNameTok, Confirmer."User Name", ConfirmerFullNameTok);
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", LanguageId, '{"requestedBy":"' + NamedFullNameTok + '","limit":50}');
        Assert.AreEqual(0, CountRequests(Response), 'The requestedBy filter uses the stored user name, not the display name. ' + LastResponse);
        Response := Call("Message Type ori"::"CSP.ChangeAudit.Get", LanguageId, RequestBody(RequestId));
        AssertAuditName(Response, Requester."User Name", NamedFullNameTok);
        Request.Get(RequestId);
        Assert.AreEqual(Requester."User Name", Request."Requested By", 'The stored requester is unchanged.');
        Assert.AreEqual(Confirmer."User Name", Request."Confirmed By", 'The stored confirmer is unchanged.');
    end;

    local procedure VerifyEmptyName(LanguageId: Integer)
    var
        BlankUser: Record User;
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize();
        BlankUser := CreateUser('');
        RequestId := SeedRequest(BlankUser."User Name", '', BlankUser."User Name");
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", LanguageId, RequestBody(RequestId));
        AssertSuccessNames(Response, BlankUser."User Name", '', '', '');
        Response := Call("Message Type ori"::"CSP.ChangeAudit.Get", LanguageId, RequestBody(RequestId));
        AssertAuditName(Response, BlankUser."User Name", '');
        Assert.AreEqual('', Mgt.DisplayName(''), 'An empty identifier has no display name.');
    end;

    local procedure VerifyDeletedUser(LanguageId: Integer)
    var
        Gone: Record User;
        UserName: Code[50];
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize();
        Gone := CreateUser(NamedFullNameTok);
        UserName := Gone."User Name";
        RequestId := SeedRequest(UserName, UserName, UserName);
        Gone.Delete(true);
        Assert.AreEqual('', Mgt.DisplayName(UserName), 'A deleted user has no display name.');
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", LanguageId, RequestBody(RequestId));
        AssertSuccessNames(Response, UserName, '', UserName, '');
        Response := Call("Message Type ori"::"CSP.ChangeAudit.Get", LanguageId, RequestBody(RequestId));
        AssertAuditName(Response, UserName, '');
    end;

    local procedure VerifyNoUserAccess(LanguageId: Integer)
    var
        Named: Record User;
        UserRec: Record User;
        Response: JsonObject;
        RequestId: Guid;
        UserName: Code[50];
    begin
        Initialize();
        Named := CreateUser(NamedFullNameTok);
        UserName := Named."User Name";
        RequestId := SeedRequest(UserName, '', UserName);
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        Assert.IsFalse(UserRec.ReadPermission(), 'This reader has no access to user records.');
        Assert.AreEqual('', Mgt.DisplayName(UserName), 'No user access returns an empty name.');
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", LanguageId, RequestBody(RequestId));
        PermissionsMock.Set('SUPER');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        AssertSuccessNames(Response, UserName, '', '', '');
        Assert.AreEqual(NamedFullNameTok, Mgt.DisplayName(UserName), 'The name returns when the caller can read users again.');
    end;

    local procedure VerifyPages(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Named: Record User;
        ListPage: TestPage "CSP Change Requests ori";
        ConfirmPage: TestPage "CSP Change Confirm ori";
        PreviousLanguage: Integer;
        RequestId: Guid;
    begin
        Initialize();
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Named := CreateUser(NamedFullNameTok);
        RequestId := SeedRequest(Named."User Name", Named."User Name", Named."User Name");
        Request.Get(RequestId);
        ListPage.OpenView();
        ListPage.GoToRecord(Request);
        Assert.AreEqual(Named."User Name", ListPage."Requested By".Value(), 'The list keeps the stored requester.');
        Assert.AreEqual(NamedFullNameTok, ListPage.RequestedByDisplayName.Value(), 'The list shows the requester name.');
        Assert.AreEqual(NamedFullNameTok, ListPage.ConfirmedByDisplayName.Value(), 'The list shows the confirmer name.');
        ListPage.Close();
        ConfirmPage.OpenView();
        ConfirmPage.GoToRecord(Request);
        Assert.AreEqual(NamedFullNameTok, ConfirmPage.RequestedByDisplayName.Value(), 'The confirmation card shows the requester name.');
        Assert.AreEqual(NamedFullNameTok, ConfirmPage.ConfirmedByDisplayName.Value(), 'The confirmation card shows the confirmer name.');
        ConfirmPage.Close();
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifyCancelAndFourEyes()
    var
        Request: Record "CSP Change Request ori";
        Named: Record User;
        RequestId: Guid;
        ResultText: Text;
        ConfirmUrl: Text;
        Payload: JsonObject;
    begin
        Initialize();
        State.Reset();
        Named := CreateUser(NamedFullNameTok);
        Payload.Add('value', 1);
        RequestId := Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'Target', false, ConfirmUrl);
        Request.Get(RequestId);
        Request."Requested By" := Named."User Name";
        Request.Modify();
        Assert.IsFalse(Mgt.Cancel(RequestId, ResultText), 'Only the stored requester can cancel.');
        Assert.IsTrue(ResultText.Contains(Named."User Name"), ResultText);
        Assert.IsFalse(ResultText.Contains(NamedFullNameTok), 'Cancel names the stored user, not the display name. ' + ResultText);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'A refused cancel leaves the request pending.');

        State.Reset();
        RequestId := Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'Target', true, ConfirmUrl);
        Assert.AreEqual(NamedFullNameTok, Mgt.DisplayName(Named."User Name"), 'The display name is readable and is not what four-eyes compares.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'The person who prepared the request cannot confirm it when a second person is required.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Four-eyes applies nothing.');
    end;

    local procedure VerifyHelp(LanguageId: Integer; IcelandicListWord: Text)
    var
        RequestGet: Codeunit "CSP Request Get Impl ori";
        ListImpl: Codeunit "CSP Requests List Impl ori";
        AuditImpl: Codeunit "CSP Audit Get Impl ori";
        Response: JsonObject;
        Examples: JsonArray;
        ResponseText: Text;
        Notes: Text;
        Overview: Text;
        PreviousLanguage: Integer;
    begin
        Initialize();
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Assert.IsTrue(RequestGet.GetResponse(Response), 'Get response chapter must exist.');
        Assert.IsTrue(RequestGet.GetNotes(Notes), 'Get notes must exist.');
        Assert.IsTrue(RequestGet.GetOverview(Overview), 'Get overview must exist.');
        Assert.IsTrue(RequestGet.GetExamples(Examples), 'Get examples must exist.');
        GlobalLanguage(PreviousLanguage);
        Response.WriteTo(ResponseText);
        Assert.IsTrue(ResponseText.Contains('requestedByDisplayName'), ResponseText);
        Assert.IsTrue(ResponseText.Contains('confirmedByDisplayName'), ResponseText);
        Assert.IsTrue(ResponseText.Contains('Personal data'), ResponseText);
        Assert.IsTrue(Notes.Contains('personal data'), Notes);
        Assert.IsTrue(Overview.Contains('personal data'), Overview);
        Assert.IsTrue(ExamplesText(Examples).Contains('Alex Example'), 'The help example uses an invented name.');

        GlobalLanguage(LanguageId);
        Clear(Response);
        Assert.IsTrue(ListImpl.GetResponse(Response), 'List response chapter must exist.');
        Assert.IsTrue(ListImpl.GetNotes(Notes), 'List notes must exist.');
        Response.WriteTo(ResponseText);
        GlobalLanguage(PreviousLanguage);
        Assert.IsTrue(Notes.Contains('personal data'), Notes);
        if LanguageId = 1039 then
            Assert.IsTrue(ResponseText.Contains(IcelandicListWord), ResponseText)
        else
            Assert.IsTrue(ResponseText.Contains('Requests, newest'), ResponseText);
        Assert.IsTrue(ResponseText.Contains('requestedByDisplayName'), ResponseText);
        GlobalLanguage(LanguageId);
        Clear(Response);
        Assert.IsTrue(AuditImpl.GetResponse(Response), 'Audit response chapter must exist.');
        Assert.IsTrue(AuditImpl.GetNotes(Notes), 'Audit notes must exist.');
        Response.WriteTo(ResponseText);
        GlobalLanguage(PreviousLanguage);
        Assert.IsTrue(Notes.Contains('personal data'), Notes);
        Assert.IsTrue(ResponseText.Contains('userDisplayName'), ResponseText);
    end;

    local procedure VerifyUnknownRequest(LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", LanguageId, RequestBody(CreateGuid()));
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('RecordNotFound', TextValue(Response, 'code'), LastResponse);
        Assert.IsFalse(LastResponse.Contains('requestedByDisplayName'), 'A missing request does not return a display name. ' + LastResponse);
    end;

    local procedure AssertSuccessNames(Response: JsonObject; RequestedBy: Text; RequestedName: Text; ConfirmedBy: Text; ConfirmedName: Text)
    begin
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual(RequestedBy, TextValue(Response, 'requestedBy'), LastResponse);
        Assert.AreEqual(RequestedName, TextValue(Response, 'requestedByDisplayName'), LastResponse);
        Assert.AreEqual(ConfirmedBy, TextValue(Response, 'confirmedBy'), LastResponse);
        Assert.AreEqual(ConfirmedName, TextValue(Response, 'confirmedByDisplayName'), LastResponse);
    end;

    local procedure AssertListNames(Response: JsonObject; RequestId: Guid; RequestedBy: Text; RequestedName: Text; ConfirmedBy: Text; ConfirmedName: Text)
    var
        Requests: JsonArray;
        Entry: JsonObject;
        Token: JsonToken;
    begin
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(Response.Get('requests', Token), LastResponse);
        Requests := Token.AsArray();
        Assert.IsTrue(FindEntry(Requests, 'requestId', LowerCase(Format(RequestId, 0, 4)), Entry), LastResponse);
        Assert.AreEqual(RequestedBy, TextValue(Entry, 'requestedBy'), LastResponse);
        Assert.AreEqual(RequestedName, TextValue(Entry, 'requestedByDisplayName'), LastResponse);
        Assert.AreEqual(ConfirmedBy, TextValue(Entry, 'confirmedBy'), LastResponse);
        Assert.AreEqual(ConfirmedName, TextValue(Entry, 'confirmedByDisplayName'), LastResponse);
    end;

    local procedure AssertAuditName(Response: JsonObject; UserName: Text; DisplayName: Text)
    var
        Entries: JsonArray;
        Entry: JsonObject;
        Token: JsonToken;
        Found: Boolean;
    begin
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(Response.Get('entries', Token), LastResponse);
        Entries := Token.AsArray();
        foreach Token in Entries do begin
            Entry := Token.AsObject();
            if TextValue(Entry, 'userId') = UserName then begin
                Assert.AreEqual(DisplayName, TextValue(Entry, 'userDisplayName'), LastResponse);
                Found := true;
            end;
        end;
        Assert.IsTrue(Found, 'An audit row for the user was expected. ' + LastResponse);
    end;

    local procedure CountRequests(Response: JsonObject): Integer
    var
        Token: JsonToken;
    begin
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(Response.Get('count', Token), LastResponse);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure SeedRequest(RequestedBy: Code[50]; ConfirmedBy: Code[50]; AuditUser: Code[50]): Guid
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        ConfirmUrl: Text;
        Payload: JsonObject;
        RequestId: Guid;
    begin
        State.Reset();
        Payload.Add('value', 1);
        RequestId := Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'CSP135 display name', false, ConfirmUrl);
        Request.Get(RequestId);
        Request."Requested By" := RequestedBy;
        Request."Confirmed By" := ConfirmedBy;
        Request.Modify();
        Audit.SetRange("Request Id", RequestId);
        if Audit.FindSet() then
            repeat
                Audit."User Id" := AuditUser;
                Audit.Modify();
            until Audit.Next() = 0;
        exit(RequestId);
    end;

    local procedure CreateUser(FullName: Text) User: Record User
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSP135' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User."Full Name" := CopyStr(FullName, 1, MaxStrLen(User."Full Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text) Response: JsonObject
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
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'csp-display-name', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON. ' + ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    local procedure RequestBody(RequestId: Guid): Text
    begin
        exit('{"requestId":"' + Format(RequestId, 0, 4) + '"}');
    end;

    local procedure TextValue(Response: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(Name, Token), 'Missing ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure FindEntry(Entries: JsonArray; KeyName: Text; Expected: Text; var FoundEntry: JsonObject): Boolean
    var
        Token: JsonToken;
        Entry: JsonObject;
    begin
        foreach Token in Entries do begin
            Entry := Token.AsObject();
            if TextValue(Entry, KeyName) = Expected then begin
                FoundEntry := Entry;
                exit(true);
            end;
        end;
    end;

    local procedure ExamplesText(Examples: JsonArray): Text
    var
        Token: JsonToken;
        Example: JsonObject;
        Result: Text;
    begin
        foreach Token in Examples do begin
            Example := Token.AsObject();
            Example.WriteTo(Result);
        end;
        exit(Result);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        State.Reset();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := CspRoleTok;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;
}

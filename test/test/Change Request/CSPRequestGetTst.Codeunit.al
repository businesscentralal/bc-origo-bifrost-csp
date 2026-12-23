namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// CSP.ChangeRequest.Get through Foundation's Dispatcher: a pending read, invalid input,
/// a request past its expiry that is reported and not written, and the Support/CSP gate.
/// </summary>
codeunit 98409 "CSP Request Get Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        State: Codeunit "CSP Test State Tst ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        PermissionsMock: Codeunit "Permissions Mock";
        TestUser: Codeunit "CSP Test Gate User ori";
        RequestGetProbe: Codeunit "CSP Test Request Get Probe ori";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        FixedRequestIdTok: Label 'c5700004-0000-4000-8000-000000000004', Locked = true;
        EmptyGuid: Guid;
        LastResponse: Text;

    /// <summary>A CSP user reads a pending request, in English.</summary>
    [Test]
    procedure Scenario_Read_Pending_1033()
    begin
        VerifyPending(1033);
    end;

    /// <summary>A CSP user reads a pending request, in Icelandic. Status names stay the contract names.</summary>
    [Test]
    procedure Scenario_Read_Pending_1039()
    begin
        VerifyPending(1039);
    end;

    /// <summary>A missing request id is refused, in English.</summary>
    [Test]
    procedure Scenario_Read_MissingRequestId_1033()
    begin
        VerifyMissing(1033, 'Provide requestId.');
    end;

    /// <summary>A missing request id is refused, in Icelandic.</summary>
    [Test]
    procedure Scenario_Read_MissingRequestId_1039()
    begin
        VerifyMissing(1039, 'Tilgreindu requestId.');
    end;

    /// <summary>A request id that is not a GUID is refused.</summary>
    [Test]
    procedure Scenario_Read_NotAGuid()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call(1033, '{"requestId":"not-a-guid"}');
        CheckRefusal(Response, 'InvalidParameterFormat', 'requestId');
    end;

    /// <summary>An unknown request id is refused and no request is created.</summary>
    [Test]
    procedure Scenario_Read_UnknownRequest()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        Before: Integer;
    begin
        Initialize(true);
        Before := Request.Count();
        Response := Call(1033, '{"requestId":"11111111-1111-1111-1111-111111111111"}');
        CheckRefusal(Response, 'RecordNotFound', 'requestId');
        Assert.AreEqual(Before, Request.Count(), 'A read must not create a request.');
    end;

    /// <summary>A key this type does not accept is refused.</summary>
    [Test]
    procedure Scenario_Read_UnknownKey()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call(1033, '{"requestId":"11111111-1111-1111-1111-111111111111","payload":"x"}');
        CheckRefusal(Response, 'UnknownParameter', 'payload');
    end;

    /// <summary>A pending request past its expiry is reported as Expired and the stored row is unchanged.</summary>
    [Test]
    procedure Scenario_Read_PastExpiry_DoesNotWrite()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Request.Get(RequestId);
        Request."Expires At" := CurrentDateTime() - 60000;
        Request.Modify();
        Audit.SetRange("Request Id", RequestId);
        AuditBefore := Audit.Count();

        Response := Call(1033, RequestBody(RequestId, true));

        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('Expired', TextValue(Response, 'requestStatus'), 'A pending request past its expiry is reported as Expired.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The read must not store Expired.');
        Assert.AreEqual('', Request."Result Text", 'The read must not write a result.');
        Assert.AreEqual(AuditBefore, Audit.Count(), 'The read must not write an audit row.');
    end;

    /// <summary>An applied request is reported as Applied. Braces around the id are accepted.</summary>
    [Test]
    procedure Scenario_Read_Applied_BracedId()
    var
        Response: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply the test change. ' + ResultText);
        Response := Call(1033, RequestBody(RequestId, true));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('Applied', TextValue(Response, 'requestStatus'), LastResponse);
        Assert.AreEqual(LowerCase(Format(RequestId, 0, 4)), TextValue(Response, 'requestId'), 'The id is returned without braces.');
        Assert.AreEqual('TestChange', TextValue(Response, 'type'), 'The change type name is the contract name.');
    end;

    /// <summary>A stored Failed status is returned as Failed.</summary>
    [Test]
    procedure Scenario_Read_StoredFailed()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Request.Get(RequestId);
        Request.Status := Request.Status::Failed;
        Request."Result Text" := 'Fingerprint changed.';
        Request.Modify();
        Response := Call(1039, RequestBody(RequestId, false));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('Failed', TextValue(Response, 'requestStatus'), 'Stored Failed stays Failed in either language.');
        Assert.AreEqual('Fingerprint changed.', TextValue(Response, 'resultText'), 'The stored result is returned.');
    end;

    /// <summary>A prepared Access Control request with a fixed id is read as Pending.</summary>
    [Test]
    procedure Scenario_Read_FixedRequest()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := SeedRequest();
        Audit.SetRange("Request Id", RequestId);
        AuditBefore := Audit.Count();
        Response := Call(1033, RequestBody(RequestId, false));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('Pending', TextValue(Response, 'requestStatus'), LastResponse);
        Assert.AreEqual('TestChange', TextValue(Response, 'type'), LastResponse);
        Assert.AreEqual(AuditBefore, Audit.Count(), 'The read must not write an audit row.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The read must leave the seeded request pending.');
    end;

    /// <summary>Removes the fixed request and the CSP role row this codeunit may have committed.</summary>
    [Test]
    procedure Scenario_Read_RemoveFixedRequest()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        RequestId: Guid;
    begin
        Initialize(false);
        Evaluate(RequestId, FixedRequestIdTok);
        Audit.SetRange("Request Id", RequestId);
        Audit.DeleteAll();
        if Request.Get(RequestId) then
            Request.Delete();
    end;

    /// <summary>A user with no CSP set and no SUPER for all companies is refused by the type itself, in English.</summary>
    [Test]
    procedure Scenario_Read_NonCsp_1033()
    begin
        VerifyNonCsp(1033, 'Support/CSP users');
    end;

    /// <summary>A user with no CSP set and no SUPER for all companies is refused by the type itself, in Icelandic.</summary>
    [Test]
    procedure Scenario_Read_NonCsp_1039()
    begin
        VerifyNonCsp(1039, 'CSP-notendur');
    end;

    /// <summary>Get, List and Audit return the full name beside the unchanged identifiers, in English.</summary>
    [Test]
    procedure Scenario_AC135_DisplayNames_1033()
    begin
        VerifyDisplayNames(1033);
    end;

    /// <summary>Get, List and Audit return the full name beside the unchanged identifiers, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC135_DisplayNames_1039()
    begin
        VerifyDisplayNames(1039);
    end;

    /// <summary>A reader without access to users gets empty names and no error, in English.</summary>
    [Test]
    procedure Scenario_AC135_NoUserAccess_1033()
    begin
        VerifyNoUserAccess(1033);
    end;

    /// <summary>A reader without access to users gets empty names and no error, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC135_NoUserAccess_1039()
    begin
        VerifyNoUserAccess(1039);
    end;

    /// <summary>The list and the confirmation page show the same names, in English.</summary>
    [Test]
    procedure Scenario_AC135_Pages_1033()
    begin
        VerifyPages(1033);
    end;

    /// <summary>The list and the confirmation page show the same names, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC135_Pages_1039()
    begin
        VerifyPages(1039);
    end;

    /// <summary>An empty and an over-long identifier give an empty name without an error.</summary>
    [Test]
    procedure Scenario_AC135_LookupBoundaries()
    var
        RequestGet: Codeunit "CSP Request Get Impl ori";
    begin
        Initialize(true);
        Assert.AreEqual('', RequestGet.UserDisplayName(''), 'An empty identifier has no name.');
        Assert.AreEqual('', RequestGet.UserDisplayName(PadStr('', 60, 'X')), 'An identifier longer than a user name has no user.');
    end;

    local procedure VerifyDisplayNames(LanguageId: Integer)
    var
        NamedUser: Text[50];
        NamelessUser: Text[50];
        DeletedUser: Text[50];
    begin
        Initialize(true);
        NamedUser := NewUser('Alex Example');
        NamelessUser := NewUser('');
        DeletedUser := NewDeletedUser();

        VerifyActor(LanguageId, NamedUser, 'Alex Example');
        VerifyActor(LanguageId, NamelessUser, '');
        VerifyActor(LanguageId, DeletedUser, '');
    end;

    local procedure VerifyNoUserAccess(LanguageId: Integer)
    var
        User: Record User;
        NamedUser: Text[50];
        RequestId: Guid;
    begin
        Initialize(true);
        NamedUser := NewUser('Alex Example');
        RequestId := NewActorRequest(NamedUser);
        PermissionsMock.ClearAssignments();
        PermissionsMock.Set('CSP Setup Test ori');
        LowerPermissions.AddPermissionSet(CspRoleTok);
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        Assert.IsFalse(User.ReadPermission(), 'The scenario needs a reader without access to users.');

        VerifyResponses(LanguageId, RequestId, NamedUser, '');
        PermissionsMock.Set('SUPER');
    end;

    local procedure VerifyActor(LanguageId: Integer; UserName: Text[50]; ExpectedName: Text)
    begin
        VerifyResponses(LanguageId, NewActorRequest(UserName), UserName, ExpectedName);
    end;

    local procedure VerifyResponses(LanguageId: Integer; RequestId: Guid; UserName: Text[50]; ExpectedName: Text)
    var
        Response: JsonObject;
        Entry: JsonObject;
        Token: JsonToken;
        Found: Boolean;
    begin
        Response := Call(LanguageId, RequestBody(RequestId, false));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        VerifyRequestNames(Response, UserName, ExpectedName);

        Response := CallAs("Message Type ori"::"CSP.ChangeRequests.List", LanguageId, '{"requestedBy":"' + UserName + '"}');
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(Response.Get('requests', Token), LastResponse);
        foreach Token in Token.AsArray() do begin
            Entry := Token.AsObject();
            if TextValue(Entry, 'requestId') = LowerCase(Format(RequestId, 0, 4)) then begin
                VerifyRequestNames(Entry, UserName, ExpectedName);
                Found := true;
            end;
        end;
        Assert.IsTrue(Found, 'The list must contain the request. ' + LastResponse);

        Response := CallAs("Message Type ori"::"CSP.ChangeAudit.Get", LanguageId, RequestBody(RequestId, false));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(Response.Get('entries', Token), LastResponse);
        Found := false;
        foreach Token in Token.AsArray() do begin
            Entry := Token.AsObject();
            if TextValue(Entry, 'userId') = UserName then begin
                Assert.AreEqual(ExpectedName, TextValue(Entry, 'userDisplayName'), LastResponse);
                Found := true;
            end else
                Assert.IsTrue(Entry.Contains('userDisplayName'), 'Every entry has userDisplayName. ' + LastResponse);
        end;
        Assert.IsTrue(Found, 'The audit must contain the actor entry. ' + LastResponse);
    end;

    local procedure VerifyRequestNames(Values: JsonObject; UserName: Text[50]; ExpectedName: Text)
    begin
        Assert.AreEqual(UserName, TextValue(Values, 'requestedBy'), 'The stored identifier is unchanged.');
        Assert.AreEqual(ExpectedName, TextValue(Values, 'requestedByDisplayName'), LastResponse);
        Assert.AreEqual(UserName, TextValue(Values, 'confirmedBy'), 'The stored identifier is unchanged.');
        Assert.AreEqual(ExpectedName, TextValue(Values, 'confirmedByDisplayName'), LastResponse);
    end;

    local procedure VerifyPages(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        ConfirmPage: TestPage "CSP Change Confirm ori";
        ListPage: TestPage "CSP Change Requests ori";
        OriginalLanguage: Integer;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewActorRequest(NewUser('Alex Example'));
        Request.Get(RequestId);
        OriginalLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);

        ConfirmPage.OpenView();
        ConfirmPage.GoToRecord(Request);
        Assert.AreEqual('Alex Example', ConfirmPage."Requested By Display Name".Value(), 'Confirmation page requester.');
        Assert.AreEqual('Alex Example', ConfirmPage."Confirmed By Display Name".Value(), 'Confirmation page confirmer.');
        ConfirmPage.Close();

        ListPage.OpenView();
        ListPage.GoToRecord(Request);
        Assert.AreEqual('Alex Example', ListPage."Requested By Display Name".Value(), 'List requester.');
        Assert.AreEqual('Alex Example', ListPage."Confirmed By Display Name".Value(), 'List confirmer.');
        ListPage.Close();
        GlobalLanguage(OriginalLanguage);
    end;

    /// <summary>A request whose requester, confirmer and one audit row carry the given user name.</summary>
    local procedure NewActorRequest(UserName: Text[50]): Guid
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        RequestId: Guid;
    begin
        RequestId := NewRequest();
        Request.Get(RequestId);
        Request."Requested By" := CopyStr(UserName, 1, MaxStrLen(Request."Requested By"));
        Request."Confirmed By" := CopyStr(UserName, 1, MaxStrLen(Request."Confirmed By"));
        Request.Modify();
        Audit.Init();
        Audit."Entry No." := 0;
        Audit."Request Id" := RequestId;
        Audit."User Id" := CopyStr(UserName, 1, MaxStrLen(Audit."User Id"));
        Audit."Logged At" := CurrentDateTime();
        Audit.Insert();
        exit(RequestId);
    end;

    local procedure NewUser(FullName: Text[80]): Text[50]
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPNAME' + DelChr(Format(CreateGuid()), '=', '{}-'), 1, MaxStrLen(User."User Name"));
        User."Full Name" := FullName;
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Name");
    end;

    local procedure NewDeletedUser() UserName: Text[50]
    var
        User: Record User;
    begin
        UserName := NewUser('Alex Example');
        User.SetRange("User Name", UserName);
        User.FindFirst();
        User.Delete();
    end;

    /// <summary>The help names all seven statuses and who closed a request, in English.</summary>
    [Test]
    procedure Scenario_Help_ClosureAndStatuses_1033()
    begin
        VerifyHelp(1033, 'validated', 'cancelled');
    end;

    /// <summary>In Icelandic the help chapters stay English and the keywords are translated.</summary>
    [Test]
    procedure Scenario_Help_ClosureAndStatuses_1039()
    begin
        VerifyHelp(1039, 'sannreynd', 'afturkölluð');
    end;

    /// <summary>A cancelled request names the user who cancelled it, in English.</summary>
    [Test]
    procedure Scenario_Read_Cancelled_1033()
    begin
        VerifyCancelled(1033);
    end;

    /// <summary>A cancelled request names the user who cancelled it, in Icelandic.</summary>
    [Test]
    procedure Scenario_Read_Cancelled_1039()
    begin
        VerifyCancelled(1039);
    end;

    local procedure VerifyHelp(LanguageId: Integer; ValidatedKeyword: Text; CancelledKeyword: Text)
    var
        Impl: Codeunit "CSP Request Get Impl ori";
        Response: JsonObject;
        Workflow: JsonObject;
        ResponseText: Text;
        WorkflowText: Text;
        Notes: Text;
        Keywords: Text;
        PreviousLanguage: Integer;
    begin
        Initialize(true);
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Impl.GetResponse(Response);
        Impl.GetWorkflow(Workflow);
        Impl.GetNotes(Notes);
        Keywords := Impl.GetKeywords();
        GlobalLanguage(PreviousLanguage);
        Response.WriteTo(ResponseText);
        Workflow.WriteTo(WorkflowText);

        Assert.IsTrue(ResponseText.Contains('User whose action closed the request: applied, rejected or cancelled it'), ResponseText);
        Assert.IsTrue(ResponseText.Contains('Time of the action that closed the request'), ResponseText);
        Assert.IsTrue(ResponseText.Contains('Pending, Validated, Applied, Rejected, Expired, Failed or Cancelled'), ResponseText);
        Assert.IsTrue(WorkflowText.Contains('pending, validated, applied, rejected, expired, failed or cancelled'), WorkflowText);
        Assert.IsTrue(Notes.Contains('Pending, Validated, Applied, Rejected, Expired, Failed and Cancelled'), Notes);
        Assert.IsTrue(Keywords.Contains(ValidatedKeyword), Keywords);
        Assert.IsTrue(Keywords.Contains(CancelledKeyword), Keywords);
    end;

    local procedure VerifyCancelled(LanguageId: Integer)
    var
        Response: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Response := Call(LanguageId, RequestBody(RequestId, false));
        Assert.AreEqual('', TextValue(Response, 'confirmedBy'), LastResponse);
        Assert.AreEqual('', TextValue(Response, 'confirmedAt'), LastResponse);

        Assert.IsTrue(Mgt.Cancel(RequestId, ResultText), ResultText);

        Response := Call(LanguageId, RequestBody(RequestId, false));
        Assert.AreEqual('Cancelled', TextValue(Response, 'requestStatus'), LastResponse);
        Assert.AreEqual(UserId(), TextValue(Response, 'confirmedBy'), LastResponse);
        Assert.AreNotEqual('', TextValue(Response, 'confirmedAt'), LastResponse);
    end;

    local procedure VerifyPending(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Request.Get(RequestId);
        Audit.SetRange("Request Id", RequestId);
        AuditBefore := Audit.Count();

        Response := Call(LanguageId, RequestBody(RequestId, false));

        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('Pending', TextValue(Response, 'requestStatus'), LastResponse);
        Assert.AreEqual(LowerCase(Format(RequestId, 0, 4)), TextValue(Response, 'requestId'), LastResponse);
        Assert.AreEqual('TestChange', TextValue(Response, 'type'), LastResponse);
        Assert.AreEqual(Request."Target Summary", TextValue(Response, 'targetSummary'), LastResponse);
        Assert.AreEqual(Request."Requested By", TextValue(Response, 'requestedBy'), LastResponse);
        Assert.AreEqual('', TextValue(Response, 'confirmedBy'), 'A pending request has no confirmer.');
        Assert.AreNotEqual('', TextValue(Response, 'confirmUrl'), 'The confirmation link is returned.');
        Assert.IsFalse(Response.Contains('payload'), 'The payload is not part of the status read.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The read must leave the request pending.');
        Assert.AreEqual(AuditBefore, Audit.Count(), 'The read must not write an audit row.');
    end;

    local procedure VerifyMissing(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Initialize(true);
        Response := Call(LanguageId, '{}');
        CheckRefusal(Response, 'MissingParameter', 'requestId');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal must be in the call language. ' + LastResponse);
    end;

    local procedure VerifyNonCsp(LanguageId: Integer; ExpectedText: Text)
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Initialize(false);
        UseNonCspUser();
        Assert.IsFalse(RequestGetProbe.IsEnabled(), 'Hide CSP.ChangeRequest.Get from a user without a CSP set or SUPER for all companies.');
        Response := CallAs("Message Type ori"::"Test.CSP.ChangeRequest.Get", LanguageId, '{}');
        TestUser.Set(EmptyGuid);
        CheckRefusal(Response, 'PermissionDenied', '');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal must be in the call language. ' + LastResponse);
        Response.Get('nextStep', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('BIFROST CSP ori'), 'nextStep must name the permission set.');
    end;

    local procedure CheckRefusal(Response: JsonObject; ExpectedCode: Text; ExpectedParameter: Text)
    var
        Token: JsonToken;
    begin
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual(ExpectedCode, TextValue(Response, 'code'), LastResponse);
        if ExpectedParameter <> '' then begin
            Assert.IsTrue(Response.Get('parameter', Token), 'The error must name the parameter. ' + LastResponse);
            Assert.AreEqual(ExpectedParameter, Token.AsValue().AsText(), LastResponse);
        end;
    end;

    local procedure Call(LanguageId: Integer; RequestText: Text) Response: JsonObject
    begin
        Response := CallAs("Message Type ori"::"CSP.ChangeRequest.Get", LanguageId, RequestText);
    end;

    /// <summary>A disabled user (no licence seat) with no CSP set and no SUPER, for the type's own refusal.</summary>
    local procedure UseNonCspUser()
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPGET' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        TestUser.Set(User."User Security ID");
    end;

    local procedure CallAs(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'csp-change-request-get', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON. ' + ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    local procedure RequestBody(RequestId: Guid; Braces: Boolean): Text
    var
        IdText: Text;
    begin
        IdText := Format(RequestId, 0, 4);
        if Braces then
            IdText := '{' + IdText + '}';
        exit('{"requestId":"' + IdText + '"}');
    end;

    local procedure SeedRequest(): Guid
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
    begin
        Evaluate(RequestId, FixedRequestIdTok);
        if not Request.Get(RequestId) then begin
            Request.Init();
            Request.Id := RequestId;
            Request."Requested By" := CopyStr(UserId(), 1, MaxStrLen(Request."Requested By"));
            Request."Requested At" := CurrentDateTime();
            Request.Insert();
        end;
        Request.Type := Request.Type::TestChange;
        Request."Target Summary" := 'CSP Get seed';
        Request."Expires At" := CurrentDateTime() + 3600000;
        Request.Status := Request.Status::Pending;
        Request."Result Text" := '';
        Request.Modify();
        exit(RequestId);
    end;

    local procedure NewRequest(): Guid
    var
        ConfirmUrl: Text;
        Payload: JsonObject;
    begin
        State.Reset();
        Payload.Add('value', 1);
        exit(Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'Target', ConfirmUrl));
    end;

    local procedure TextValue(Response: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(Name, Token), 'Missing ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure Initialize(AsCsp: Boolean)
    var
        AccessControl: Record "Access Control";
    begin
        TestUser.Set(EmptyGuid);
        PermissionsMock.Set('SUPER');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        if not AsCsp then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := CspRoleTok;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;
}

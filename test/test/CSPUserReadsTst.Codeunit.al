namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.Environment.Configuration;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Issue 16: user reads through Dispatcher. Historical dormancy remains unverified pending a supported source.</summary>
codeunit 98416 "CSP User Reads Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";

    /// <summary>CspReads through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1033()
    begin
        VerifyReads(1033);
    end;

    /// <summary>CspReads through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1039()
    begin
        VerifyReads(1039);
    end;

    /// <summary>SuperReads through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_SuperReads1033()
    begin
        VerifySuper(1033);
    end;

    /// <summary>SuperReads through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_SuperReads1039()
    begin
        VerifySuper(1039);
    end;

    /// <summary>PlainRefused through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1033()
    begin
        VerifyRefused(1033);
    end;

    /// <summary>PlainRefused through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1039()
    begin
        VerifyRefused(1039);
    end;

    /// <summary>PartialSource through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_PartialSource1033()
    begin
        VerifyPartial(1033);
    end;

    /// <summary>PartialSource through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_PartialSource1039()
    begin
        VerifyPartial(1039);
    end;

    /// <summary>FiltersPaging through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC03_FiltersPaging1033()
    begin
        VerifyPaging(1033);
    end;

    /// <summary>FiltersPaging through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC03_FiltersPaging1039()
    begin
        VerifyPaging(1039);
    end;

    /// <summary>InvalidInputs through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC03_InvalidInputs1033()
    begin
        VerifyInvalid(1033);
    end;

    /// <summary>InvalidInputs through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC03_InvalidInputs1039()
    begin
        VerifyInvalid(1039);
    end;

    /// <summary>UnknownHistory through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC03_UnknownHistory1033()
    begin
        VerifyUnknownHistory(1033);
    end;

    /// <summary>UnknownHistory through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC03_UnknownHistory1039()
    begin
        VerifyUnknownHistory(1039);
    end;

    /// <summary>Every contract chapter and description is supplied in both application locales.</summary>
    [Test]
    procedure Scenario_AC01_BilingualContracts()
    var
        Contract: Interface "Msg Contract ori";
        Handler: Interface "Msg Interface ori";
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Chapter: JsonObject;
        Parameters: JsonArray;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
    begin
        SavedLanguage := GlobalLanguage();
        Types := UserTypes();
        foreach MessageType in Types do begin
            Contract := MessageType;
            Handler := MessageType;
            GlobalLanguage(1033);
            Contract.GetOverview(English);
            GlobalLanguage(1039);
            Contract.GetOverview(Icelandic);
            Assert.AreNotEqual(English, Icelandic, 'Overview must be translated.');
            Assert.AreNotEqual('', Handler.GetDescription(), 'Discovery description is present.');
            Clear(Parameters);
            Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters are documented.');
            Assert.AreEqual(13, Parameters.Count(), 'All accepted keys are declared.');
            Clear(Chapter);
            Contract.GetEffect(Chapter);
            Assert.AreEqual('read', TextAt(Chapter, 'effect'), 'The effect must be read.');
            Clear(Chapter);
            Assert.IsTrue(Contract.GetResponse(Chapter), 'Response schema is supplied.');
        end;
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyReads(LanguageId: Integer)
    var
        TargetUser: Record User;
        Gate: Codeunit "CSP Gate ori";
        Request: JsonObject;
        Response: JsonObject;
        Item: JsonObject;
    begin
        Initialize();
        Assert.AreEqual('CSP set', Gate.GetRoute(), 'The signed-in caller uses the CSP role route.');
        NewUser(TargetUser, 'A');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Item := FirstItem(Response);
        Assert.AreEqual(TargetUser."User Name", TextAt(Item, 'userName'), 'Get resolves the seeded user.');
        Assert.AreEqual('X-CSP16 Demo A', TextAt(Item, 'fullName'), 'The public profile is returned.');
        Assert.AreEqual('Disabled', TextAt(Item, 'state'), 'The disabled fixture remains disabled.');
        Assert.AreEqual('Full User', TextAt(Item, 'licenseType'), 'License names are stable across locales.');
        Assert.IsTrue(Item.Contains('settings'), 'Settings area is supplied.');
        Assert.IsTrue(Item.Contains('permissionSets'), 'Assignments are supplied.');
        Assert.IsTrue(Item.Contains('currentSessionsCount'), 'Current sessions are counted.');
        Assert.IsFalse(Item.Contains('password'), 'No credentials are included.');
        Assert.IsTrue(HasMissing(Response, 'lastLogin', 'NotExposedToCloudAL'), 'Missing login source must be explicit.');
        TargetUser.Delete(true);
    end;

    local procedure VerifySuper(LanguageId: Integer)
    var
        Gate: Codeunit "CSP Gate ori";
        GateUser: Codeunit "CSP Test Gate User ori";
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        PermissionsMock.Set('SUPER');
        GateUser.BeginSessionTest();
        Assert.AreEqual('SUPER', Gate.GetRoute(), 'The signed-in caller uses all-company SUPER.');
        Request.Add('userSecurityId', Format(UserSecurityId(), 0, 4));
        Types := UserTypes();
        foreach MessageType in Types do begin
            Response := Call(MessageType, Request, LanguageId);
            Assert.AreEqual('Success', TextAt(Response, 'status'), 'All three types accept SUPER.');
        end;
        GateUser.EndSessionTest();
    end;

    local procedure VerifyRefused(LanguageId: Integer)
    var
        Gate: Codeunit "CSP Gate ori";
        GateUser: Codeunit "CSP Test Gate User ori";
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        PermissionsMock.Set('SUPER');
        GateUser.BeginSessionTest();
        GateUser.ClearAllCompaniesSuper();
        Assert.AreEqual('', Gate.GetRoute(), 'No native CSP or SUPER assignment remains during this transaction.');
        Types := UserTypes();
        foreach MessageType in Types do begin
            Response := Call(MessageType, Request, LanguageId);
            Assert.AreEqual('PermissionDenied', TextAt(Response, 'code'), 'Plain caller is refused before reading.');
            Assert.IsFalse(Response.Contains('items'), 'No data leaks through refusal.');
        end;
        // Dispatcher omits commit; restore the runner before returning to preserve native SUPER invariant.
        GateUser.EndSessionTest();
    end;

    local procedure VerifyPartial(LanguageId: Integer)
    var
        TargetUser: Record User;
        Personalization: Record "User Personalization";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, 'PARTIAL');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        Assert.IsFalse(TargetUser.ReadPermission(), 'The permission fixture must deny User table data.');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'A missing read permission yields a successful partial response.');
        Assert.IsTrue(HasMissing(Response, 'users', 'PermissionDenied'), 'User source is explicitly unavailable to the restricted caller.');
        LowerPermissions.AddPermissionSet('CSP User Read ori');
        Assert.IsTrue(TargetUser.ReadPermission(), 'Base User data is now readable.');
        Assert.IsFalse(Personalization.ReadPermission(), 'Optional settings source remains restricted.');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'Readable base user survives an optional-source refusal.');
        Assert.IsTrue(HasMissing(Response, 'settings', 'PermissionDenied'), 'Unavailable settings are explicitly identified.');
        PermissionsMock.Set('SUPER');
        TargetUser.Delete(true);
    end;

    local procedure VerifyPaging(LanguageId: Integer)
    var
        FirstUser: Record User;
        SecondUser: Record User;
        AccessControl: Record "Access Control";
        Request: JsonObject;
        Response: JsonObject;
        First: JsonObject;
        Second: JsonObject;
        Tag: Text;
    begin
        Initialize();
        Tag := CopyStr(Format(CreateGuid(), 0, 4), 1, 8);
        NewUser(FirstUser, Tag + 'A');
        NewUser(SecondUser, Tag + 'B');
        Request.Add('search', 'X-CSP16 Demo ' + Tag);
        Request.Add('top', 1);
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        First := FirstItem(Response);
        Assert.IsTrue(Response.Contains('nextCursor'), 'A second page is available.');
        Request.Add('cursor', TextAt(Response, 'nextCursor'));
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Second := FirstItem(Response);
        Assert.AreNotEqual(TextAt(First, 'userSecurityId'), TextAt(Second, 'userSecurityId'), 'Cursor cannot repeat a user.');
        Assert.IsFalse(Response.Contains('nextCursor'), 'No further matching page exists.');
        Clear(Request);
        Request.Add('userName', FirstUser."User Name");
        Request.Add('fullName', LowerCase(FirstUser."Full Name"));
        Request.Add('authenticationEmail', FirstUser."Authentication Email");
        Request.Add('state', 'Disabled');
        Request.Add('licenseType', 'Full User');
        Request.Add('isSuper', false);
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'Combined filters retain the exact user.');
        Request.Replace('state', 'Enabled');
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'The enabled filter excludes the disabled fixture.');
        Clear(Request);
        Request.Add('userName', FirstUser."User Name");
        Request.Add('plan', Format(CreateGuid(), 0, 4));
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'Absent plan has no matches.');
        Clear(Request);
        Request.Add('userName', FirstUser."User Name");
        Request.Add('company', CompanyName());
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'No company assignment means no company match.');
        AccessControl.Init();
        AccessControl."User Security ID" := FirstUser."User Security ID";
        AccessControl."Role ID" := 'SUPER';
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
        Request.Add('isSuper', true);
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'All-company assignment matches company and SUPER.');
        AccessControl.Delete();
        FirstUser.Delete(true);
        SecondUser.Delete(true);
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        Inputs: List of [Text];
        Input: Text;
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        Inputs.Add('{"top":0}');
        Inputs.Add('{"top":201}');
        Inputs.Add('{"top":1.5}');
        Inputs.Add('{"top":"2"}');
        Inputs.Add('{"days":0}');
        Inputs.Add('{"days":36501}');
        Inputs.Add('{"isSuper":"true"}');
        Inputs.Add('{"search":null}');
        Inputs.Add('{"search":[]}');
        Inputs.Add('{"state":"missing"}');
        Inputs.Add('{"licenseType":"made-up"}');
        Inputs.Add('{"company":"X-CSP16-MISSING"}');
        Inputs.Add('{"cursor":"not-a-guid"}');
        Inputs.Add('{"unknown":true}');
        foreach Input in Inputs do begin
            Clear(Request);
            Request.ReadFrom(Input);
            Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
            Assert.AreEqual('Error', TextAt(Response, 'status'), 'Invalid input must fail: ' + Input);
        end;
        Clear(Request);
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'Get requires a selector.');
        Request.Add('userSecurityId', Format(CreateGuid(), 0, 4));
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('RecordNotFound', TextAt(Response, 'code'), 'An unknown user is not found.');
        Clear(Request);
        Request.Add('top', 200);
        Request.Add('days', 36500);
        Request.Add('search', 'X-CSP16-NO-SUCH-USER');
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Inclusive maximum bounds are valid.');
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'Empty filtered result succeeds.');
    end;

    local procedure VerifyUnknownHistory(LanguageId: Integer)
    var
        TargetUser: Record User;
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, 'HISTORY');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'Unknown history is never evidence of dormancy.');
        Assert.AreEqual(90, IntegerAt(Response, 'days'), 'Default day threshold is documented and returned.');
        Assert.IsTrue(HasMissing(Response, 'lastLogin', 'NotExposedToCloudAL'), 'No unsupported login history is fabricated.');
        TargetUser."License Type" := TargetUser."License Type"::Application;
        TargetUser.Modify();
        Response := Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'An application is excluded.');
        Assert.IsFalse(HasMissing(Response, 'lastLogin', 'NotExposedToCloudAL'), 'Application excluded before reading activity.');
        TargetUser.Delete(true);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'BIFROST CSP ori');
        if AccessControl.IsEmpty() then begin
            AccessControl.Init();
            AccessControl."User Security ID" := UserSecurityId();
            AccessControl."Role ID" := 'BIFROST CSP ori';
            Evaluate(AccessControl."App ID", '8f42bceb-ae75-4611-b786-3775d870a86c');
            AccessControl.Scope := AccessControl.Scope::System;
            AccessControl.Insert();
        end;
    end;

    local procedure NewUser(var TargetUser: Record User; Suffix: Text)
    begin
        // Assumption: disabled synthetic users need no credentials and cannot sign in; test isolation rolls them back.
        TargetUser.Init();
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('X-CSP16-' + Format(CreateGuid(), 0, 4), 1, 50);
        TargetUser."Full Name" := CopyStr('X-CSP16 Demo ' + Suffix, 1, 80);
        TargetUser."Authentication Email" := 'x-csp16@example.invalid';
        TargetUser."Contact Email" := 'x-csp16@example.invalid';
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert(true);
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer) Response: JsonObject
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
        ResponseText: Text;
    begin
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'X-CSP16-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON.');
    end;

    local procedure UserTypes() Types: List of [Enum "Message Type ori"]
    begin
        Types.Add("Message Type ori"::"CSP.Users.List");
        Types.Add("Message Type ori"::"CSP.Users.Get");
        Types.Add("Message Type ori"::"CSP.DormantUsers.Get");
    end;

    local procedure FirstItem(Response: JsonObject): JsonObject
    var
        Token: JsonToken;
        Item: JsonToken;
    begin
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'The read must succeed.');
        Response.Get('items', Token);
        Assert.IsTrue(Token.AsArray().Get(0, Item), 'The seeded user must be returned.');
        exit(Item.AsObject());
    end;

    local procedure TextAt(Value: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Response field: ' + Name);
        exit(Token.AsValue().AsText());
    end;

    local procedure IntegerAt(Value: JsonObject; Name: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Response field: ' + Name);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure HasMissing(Response: JsonObject; SourceArea: Text; Reason: Text): Boolean
    var
        Token: JsonToken;
        Entry: JsonToken;
    begin
        Response.Get('notAvailable', Token);
        foreach Entry in Token.AsArray() do
            if (TextAt(Entry.AsObject(), 'area') = SourceArea) and (TextAt(Entry.AsObject(), 'reason') = Reason) then
                exit(true);
        exit(false);
    end;
}

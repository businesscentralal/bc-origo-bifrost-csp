namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment;
using System.Security.AccessControl;
using System.Threading;
using System.TestLibraries.Utilities;
using System.TestLibraries.Security.AccessControl;
using System.Utilities;

/// <summary>Issue 22: environment reads, access control and paging through Dispatcher.</summary>
codeunit 98423 "CSP Environment Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";

    /// <summary>CSP users can call all nine types in English.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1033()
    begin
        VerifyAllReads(1033);
    end;

    /// <summary>CSP users can call all nine types in Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1039()
    begin
        VerifyAllReads(1039);
    end;

    /// <summary>Plain users are refused in English.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1033()
    begin
        VerifyAllRefused(1033);
    end;

    /// <summary>Plain users are refused in Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1039()
    begin
        VerifyAllRefused(1039);
    end;

    /// <summary>All-companies SUPER is accepted through the shared gate (issue 14).</summary>
    [Test]
    procedure Scenario_AC02_SuperOnly1033()
    begin
        InitializeSuper();
        VerifyReads(1033);
    end;

    /// <summary>All-companies SUPER is accepted in Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_SuperOnly1039()
    begin
        InitializeSuper();
        VerifyReads(1039);
    end;

    /// <summary>Contracts expose localized descriptions and complete read chapters.</summary>
    [Test]
    procedure Scenario_AC01_BilingualContracts()
    var
        Contract: Interface "Msg Contract ori";
        Discovery: Interface "Msg Discovery ori";
        Chapter: JsonObject;
        Parameters: JsonArray;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
    begin
        SavedLanguage := GlobalLanguage();
        MessageTypes := EnvironmentMessageTypes();
        foreach MessageType in MessageTypes do begin
            Contract := MessageType;
            Discovery := MessageType;
            GlobalLanguage(1033);
            Assert.IsTrue(Contract.GetOverview(English), 'English overview must exist.');
            GlobalLanguage(1039);
            Assert.IsTrue(Contract.GetOverview(Icelandic), 'Icelandic overview must exist.');
            Assert.AreNotEqual(English, Icelandic, 'Both locales need their own help text.');
            Assert.AreNotEqual('', Discovery.GetKeywords(), 'Keywords must exist.');
            Clear(Chapter);
            Assert.IsTrue(Contract.GetEffect(Chapter), 'Effect chapter must exist.');
            Assert.AreEqual('read', TextAt(Chapter, 'effect'), 'All messages must be read-only.');
            Clear(Chapter);
            Assert.IsTrue(Contract.GetResponse(Chapter), 'Response chapter must exist.');
            Clear(Parameters);
            Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters must exist.');
            Assert.IsTrue(Parameters.Count() >= 4, 'Paging and filters must be documented.');
        end;
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Invalid paging, numeric types, company and GUID fail with a structured error.</summary>
    [Test]
    procedure Scenario_AC01_InvalidInput1033()
    begin
        VerifyInvalidInputs(1033);
    end;

    /// <summary>Invalid input is handled in Icelandic too.</summary>
    [Test]
    procedure Scenario_AC01_InvalidInput1039()
    begin
        VerifyInvalidInputs(1039);
    end;

    /// <summary>The refusal texts follow the call language while the refused key and value do not change.</summary>
    [Test]
    procedure Scenario_AC05_RefusalFollowsCallLanguage()
    var
        Request: JsonObject;
        English: JsonObject;
        Icelandic: JsonObject;
    begin
        InitializeCsp();
        Request.Add('top', 101);
        English := Call("Message Type ori"::"CSP.Apps.List", Request, 1033);
        Icelandic := Call("Message Type ori"::"CSP.Apps.List", Request, 1039);
        Assert.AreNotEqual(TextAt(English, 'error'), TextAt(Icelandic, 'error'), 'The error text must follow the call language.');
        Assert.AreNotEqual(TextAt(English, 'expected'), TextAt(Icelandic, 'expected'), 'The expected text must follow the call language.');
        Assert.AreNotEqual(TextAt(English, 'nextStep'), TextAt(Icelandic, 'nextStep'), 'The next step must follow the call language.');
        Assert.AreEqual(TextAt(English, 'parameter'), TextAt(Icelandic, 'parameter'), 'The refused key must not be translated.');
        Assert.AreEqual(TextAt(English, 'received'), TextAt(Icelandic, 'received'), 'The received value must not be translated.');
    end;

    /// <summary>Empty results are complete; the maximum supported page bounds are accepted.</summary>
    [Test]
    procedure Scenario_AC01_EmptyAndBounds()
    var
        Request: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
    begin
        InitializeCsp();
        Request.Add('nameFilter', 'X-CSP22-NOT-FOUND');
        Request.Add('top', 100);
        Request.Add('offset', 100000);
        Response := Call("Message Type ori"::"CSP.Companies.List", Request, 1039);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Exact upper bounds must be accepted.');
        Assert.IsFalse(BooleanAt(Response, 'partial'), 'A readable empty source is not partial.');
        Response.Get('items', Token);
        Assert.AreEqual(0, Token.AsArray().Count(), 'An unmatched filter has no rows.');
    end;

    /// <summary>Issue 160: the four accepted keys do not change the environment answer, in English.</summary>
    [Test]
    procedure Scenario_Env160_KeysHaveNoEffect1033()
    begin
        VerifyKeysHaveNoEffect(1033);
    end;

    /// <summary>Issue 160: the four accepted keys do not change the environment answer, in Icelandic.</summary>
    [Test]
    procedure Scenario_Env160_KeysHaveNoEffect1039()
    begin
        VerifyKeysHaveNoEffect(1039);
    end;

    /// <summary>Issue 160: invalid values of the four keys are still refused.</summary>
    [Test]
    procedure Scenario_Env160_InvalidValuesRefused1033()
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.Environment.Get", 1033);
    end;

    /// <summary>Issue 160: invalid values of the four keys are still refused in Icelandic.</summary>
    [Test]
    procedure Scenario_Env160_InvalidValuesRefused1039()
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.Environment.Get", 1039);
    end;

    /// <summary>Issue 160: the help of CSP.Environment.Get says the keys have no effect; the other six reads are unchanged.</summary>
    [Test]
    procedure Scenario_Env160_HelpSaysNoEffect()
    var
        MessageType: Enum "Message Type ori";
        MessageTypes: List of [Enum "Message Type ori"];
        SavedLanguage: Integer;
        LanguageId: Integer;
        Languages: List of [Integer];
    begin
        SavedLanguage := GlobalLanguage();
        MessageTypes := EnvironmentMessageTypes();
        Languages.Add(1033);
        Languages.Add(1039);
        foreach LanguageId in Languages do begin
            GlobalLanguage(LanguageId);
            foreach MessageType in MessageTypes do
                VerifyParameterHelp(MessageType, MessageType = "Message Type ori"::"CSP.Environment.Get");
        end;
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyParameterHelp(MessageType: Enum "Message Type ori"; NoEffect: Boolean)
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Examples: JsonArray;
        Envelope: JsonObject;
        ResponseChapter: JsonObject;
        Parameter: JsonToken;
        Example: JsonToken;
        Token: JsonToken;
        ChapterText: Text;
        ExampleRequest: JsonObject;
    begin
        Contract := MessageType;
        Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters must exist.');
        Assert.AreEqual(4, Parameters.Count(), 'The released keys stay declared.');
        foreach Parameter in Parameters do
            Assert.AreEqual(NoEffect, TextAt(Parameter.AsObject(), 'description').Contains('has no effect on this type'), Format(MessageType) + ' ' + TextAt(Parameter.AsObject(), 'name'));

        Assert.IsTrue(Contract.GetExamples(Examples), 'Examples must exist.');
        Examples.Get(0, Example);
        Example.AsObject().Get('request', Token);
        ExampleRequest := Token.AsObject();
        Assert.AreEqual(not NoEffect, ExampleRequest.Contains('data'), 'Example data of ' + Format(MessageType));

        Assert.IsTrue(Contract.GetEnvelope(Envelope), 'Envelope must exist.');
        Envelope.WriteTo(ChapterText);
        Assert.AreEqual(NoEffect, ChapterText.Contains('takes no filters'), 'Subject text of ' + Format(MessageType));

        Assert.IsTrue(Contract.GetResponse(ResponseChapter), 'Response chapter must exist.');
        ResponseChapter.WriteTo(ChapterText);
        Assert.AreEqual(NoEffect, ChapterText.Contains('Does not apply to a single object'), 'Paging fields of ' + Format(MessageType));
    end;

    local procedure VerifyKeysHaveNoEffect(LanguageId: Integer)
    var
        Company: Record Company;
        Request: JsonObject;
        Requests: List of [Text];
        RequestText: Text;
        Expected: Text;
        OtherCompany: Text;
    begin
        InitializeCsp();
        Expected := EnvironmentText('{}', LanguageId);
        OtherCompany := CompanyName();
        Company.SetFilter(Name, '<>%1', CompanyName());
        if Company.FindFirst() then
            OtherCompany := Company.Name;

        Requests.Add('');
        Requests.Add('{"top":1}');
        Requests.Add('{"top":100}');
        Requests.Add('{"offset":0}');
        Requests.Add('{"offset":100000}');
        Requests.Add('{"nameFilter":""}');
        Requests.Add('{"nameFilter":"zzqq"}');
        Request.Add('company', OtherCompany);
        Request.WriteTo(RequestText);
        Requests.Add(RequestText);
        Request.Add('top', 1);
        Request.Add('offset', 5);
        Request.Add('nameFilter', 'zzqq');
        Request.WriteTo(RequestText);
        Requests.Add(RequestText);

        foreach RequestText in Requests do
            Assert.AreEqual(Expected, EnvironmentText(RequestText, LanguageId), 'Same environment as {} for: ' + RequestText);
    end;

    local procedure EnvironmentText(RequestText: Text; LanguageId: Integer) Result: Text
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        Response: JsonObject;
        Environment: JsonToken;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.Environment.Get", "Message Version ori"::"1.0", 'X-CSP160-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON.');
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Accepted request: ' + RequestText);
        Assert.IsFalse(BooleanAt(Response, 'hasMore'), 'A single object has no next page.');
        Assert.IsTrue(Response.Get('environment', Environment), 'The environment object must be returned.');
        Environment.WriteTo(Result);
    end;

    local procedure VerifyAllReads(LanguageId: Integer)
    begin
        InitializeCsp();
        VerifyReads(LanguageId);
    end;

    local procedure VerifyReads(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        ResponseText: Text;
    begin
        Request.Add('top', 1);
        MessageTypes := EnvironmentMessageTypes();
        foreach MessageType in MessageTypes do begin
            Response := Call(MessageType, Request, LanguageId);
            Assert.AreEqual('Success', TextAt(Response, 'status'), 'The gated read must succeed: ' + Format(MessageType));
            Assert.IsTrue(Response.Contains('partial'), 'Availability must be explicit.');
            Assert.IsTrue(Response.Contains('notAvailable'), 'Availability reasons must be explicit.');
            Assert.IsTrue(Response.Contains('observedAt'), 'Observation time must be explicit.');
            Response.WriteTo(ResponseText);
            Assert.IsFalse(ResponseText.Contains('SourceReadFailed'), 'Readable sources must not fail: ' + Format(MessageType));
        end;
    end;

    local procedure EnvironmentMessageTypes() MessageTypes: List of [Enum "Message Type ori"]
    begin
        MessageTypes.Add("Message Type ori"::"CSP.Environment.Get");
        MessageTypes.Add("Message Type ori"::"CSP.Apps.List");
        MessageTypes.Add("Message Type ori"::"CSP.Companies.List");
        MessageTypes.Add("Message Type ori"::"CSP.Features.List");
        MessageTypes.Add("Message Type ori"::"CSP.RetentionPolicies.List");
        MessageTypes.Add("Message Type ori"::"CSP.TableSizes.Get");
        MessageTypes.Add("Message Type ori"::"CSP.License.Get");
    end;

    local procedure VerifyAllRefused(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        SecurityAccessControl: Record "Access Control";
        TempAssignments: Record "Access Control" temporary;
        CspGate: Codeunit "CSP Gate ori";
        MessageHandler: Interface "Msg Interface ori";
        Request: JsonObject;
        Response: JsonObject;
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        SecurityCreated: Boolean;
    begin
        PermissionsMock.Set('SUPER');
        // SECURITY permits restoring assignments but does not pass the CSP gate.
        SecurityAccessControl.SetRange("User Security ID", UserSecurityId());
        SecurityAccessControl.SetRange("Role ID", 'SECURITY');
        SecurityAccessControl.SetRange("Company Name", '');
        SecurityAccessControl.SetRange(Scope, SecurityAccessControl.Scope::System);
        SecurityCreated := SecurityAccessControl.IsEmpty();
        if SecurityCreated then begin
            SecurityAccessControl.Init();
            SecurityAccessControl."User Security ID" := UserSecurityId();
            SecurityAccessControl."Role ID" := 'SECURITY';
            SecurityAccessControl.Scope := SecurityAccessControl.Scope::System;
            SecurityAccessControl.Insert();
        end;
        // Keep these changes inside the test transaction and restore before it ends.
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", 'BIFROST CSP ori|BIFROST CSPFull ori|SUPER');
        if AccessControl.FindSet() then
            repeat
                TempAssignments := AccessControl;
                TempAssignments.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        Assert.AreEqual('', CspGate.GetRoute(), 'The caller must have neither a CSP nor a SUPER gate route.');
        MessageTypes := EnvironmentMessageTypes();
        foreach MessageType in MessageTypes do begin
            MessageHandler := MessageType;
            Assert.IsFalse(MessageHandler.IsEnabled(), 'A refused caller must not discover ' + Format(MessageType));
            Response := Call(MessageType, Request, LanguageId, true);
            Assert.AreEqual('Error', TextAt(Response, 'status'), 'The gate must return a structured error.');
            Assert.AreEqual('PermissionDenied', TextAt(Response, 'code'), 'Plain users must be refused.');
            Assert.IsFalse(Response.Contains('items'), 'No source rows may leak on a refusal.');
            Assert.IsFalse(Response.Contains('environment'), 'No environment data may leak on a refusal.');
            if LanguageId = 1039 then
                Assert.IsTrue(TextAt(Response, 'error').Contains('CSP-notendur'), 'The refusal must be Icelandic.')
            else
                Assert.IsTrue(TextAt(Response, 'error').Contains('Support/CSP users'), 'The refusal must be English.');
        end;
        if TempAssignments.FindSet() then
            repeat
                AccessControl := TempAssignments;
                AccessControl.Insert();
            until TempAssignments.Next() = 0;
        if SecurityCreated then
            SecurityAccessControl.Delete();
    end;

    local procedure VerifyInvalidInputs(LanguageId: Integer)
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.Apps.List", LanguageId);
        VerifyInvalidInputs("Message Type ori"::"CSP.Companies.List", LanguageId);
    end;

    local procedure VerifyInvalidInputs(MessageType: Enum "Message Type ori"; LanguageId: Integer)
    begin
        VerifyRefused(MessageType, '{"top":0}', LanguageId, 'top', '0');
        VerifyRefused(MessageType, '{"top":101}', LanguageId, 'top', '101');
        VerifyRefused(MessageType, '{"top":1.5}', LanguageId, 'top', '1.5');
        VerifyRefused(MessageType, '{"top":"2"}', LanguageId, 'top', '2');
        VerifyRefused(MessageType, '{"top":null}', LanguageId, 'top', 'null');
        VerifyRefused(MessageType, '{"top":[1]}', LanguageId, 'top', '[1]');
        VerifyRefused(MessageType, '{"offset":-1}', LanguageId, 'offset', '-1');
        VerifyRefused(MessageType, '{"offset":100001}', LanguageId, 'offset', '100001');
        VerifyRefused(MessageType, '{"nameFilter":5}', LanguageId, 'nameFilter', '5');
        VerifyRefused(MessageType, '{"nameFilter":"' + PadStr('', 251, 'X') + '"}', LanguageId, 'nameFilter', PadStr('', 250, 'X'));
        VerifyRefused(MessageType, '{"nameFilter":"("}', LanguageId, 'nameFilter', '(');
        VerifyRefused(MessageType, '{"company":5}', LanguageId, 'company', '5');
        VerifyRefused(MessageType, '{"company":""}', LanguageId, 'company', '');
        VerifyRefused(MessageType, '{"company":"X-NONEXISTENT-CSP22"}', LanguageId, 'company', 'X-NONEXISTENT-CSP22');
        // Only the first refused key is reported, in the fixed validation order.
        VerifyRefused(MessageType, '{"offset":-1,"top":0}', LanguageId, 'top', '0');
        VerifyRefused(MessageType, '{"nameFilter":"(","company":"X-NONEXISTENT-CSP22"}', LanguageId, 'company', 'X-NONEXISTENT-CSP22');
    end;

    local procedure VerifyRefused(MessageType: Enum "Message Type ori"; Input: Text; LanguageId: Integer; ExpectedParameter: Text; ExpectedReceived: Text)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.ReadFrom(Input);
        Response := Call(MessageType, Request, LanguageId);
        Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'Invalid input: ' + Input);
        Assert.AreEqual(ExpectedParameter, TextAt(Response, 'parameter'), 'The refused key must be named: ' + Input);
        Assert.AreEqual(ExpectedReceived, OptionalTextAt(Response, 'received'), 'The sent value must be returned: ' + Input);
        Assert.AreNotEqual('', TextAt(Response, 'nextStep'), 'Errors must explain the next step.');
    end;

    local procedure InitializeCsp()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'BIFROST CSP ori');
        AccessControl.DeleteAll();
        AssignRole('BIFROST CSP ori');
    end;

    local procedure InitializeSuper()
    var
        AccessControl: Record "Access Control";
        CspGate: Codeunit "CSP Gate ori";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", 'BIFROST CSP ori|BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        AccessControl.SetRange(Scope, AccessControl.Scope::System);
        if AccessControl.IsEmpty() then
            AssignRole('SUPER');
        Assert.AreEqual('SUPER', CspGate.GetRoute(), 'The real caller must use only the SUPER gate route.');
    end;

    local procedure AssignRole(RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := RoleId;
        if RoleId <> 'SUPER' then
            Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer): JsonObject
    begin
        exit(Call(MessageType, Request, LanguageId, false));
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer; GateRefusal: Boolean) Response: JsonObject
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
        if GateRefusal then begin
            // Use the real Dispatcher without committing the temporary gate assignments.
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'X-CSP22-test', '', '',
                RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
            ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
            ResponseContent.Read(ResponseInStream);
        end else
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'X-CSP22-test', '', '',
                RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON.');
    end;

    local procedure TextAt(Value: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsText());
    end;

    local procedure OptionalTextAt(Value: JsonObject; Name: Text): Text
    begin
        if not Value.Contains(Name) then
            exit('');
        exit(TextAt(Value, Name));
    end;

    local procedure BooleanAt(Value: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsBoolean());
    end;
}

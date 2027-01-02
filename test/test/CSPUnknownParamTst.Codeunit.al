namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.TestLibraries.Security.AccessControl;

/// <summary>Issue 132: every CSP read type refuses a data key it does not declare, in 1033 and 1039. Issue 204: so do the Prepare and Sync types, and their help says it.</summary>
codeunit 98472 "CSP Unknown Param Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        UnknownKeyTok: Label 'nameFiltr', Locked = true;

    /// <summary>The seven environment reads.</summary>
    [Test]
    procedure Scenario_EnvironmentReadsRefuseUnknownKey()
    var
        Data: Text;
    begin
        Initialize();
        Data := '{"company":"NoSuchCompany132"}';
        VerifyRefused("Message Type ori"::"CSP.Environment.Get", Data);
        VerifyRefused("Message Type ori"::"CSP.Apps.List", Data);
        VerifyRefused("Message Type ori"::"CSP.Companies.List", Data);
        VerifyRefused("Message Type ori"::"CSP.Features.List", Data);
        VerifyRefused("Message Type ori"::"CSP.RetentionPolicies.List", Data);
        VerifyRefused("Message Type ori"::"CSP.TableSizes.Get", Data);
        VerifyRefused("Message Type ori"::"CSP.License.Get", Data);
    end;

    /// <summary>The three user reads and the usage limit read.</summary>
    [Test]
    procedure Scenario_UserAndUsageReadsRefuseUnknownKey()
    begin
        Initialize();
        VerifyRefused("Message Type ori"::"CSP.Users.List", '{"top":1}');
        VerifyRefused("Message Type ori"::"CSP.Users.Get", '{"userName":"NOSUCHUSER132"}');
        VerifyRefused("Message Type ori"::"CSP.DormantUsers.Get", '{"days":90}');
        VerifyRefused("Message Type ori"::"CSP.UsageLimit.Get", '{"userSecurityId":"' + NewId() + '"}');
    end;

    /// <summary>The nine permission, elevation and recording reads.</summary>
    [Test]
    procedure Scenario_PermissionReadsRefuseUnknownKey()
    begin
        Initialize();
        VerifyRefused("Message Type ori"::"CSP.PermissionSets.Find", '{"objectType":"TableData","objectId":18,"permission":"Read","user":"NOSUCHUSER132"}');
        VerifyRefused("Message Type ori"::"CSP.UserPermissions.Get", '{"userName":"NOSUCHUSER132"}');
        VerifyRefused("Message Type ori"::"CSP.EffectivePermissions.Check", '{"userName":"NOSUCHUSER132","objectType":0,"objectId":18}');
        VerifyRefused("Message Type ori"::"CSP.SuperUsers.Get", '{"companyName":"NoSuchCompany132"}');
        VerifyRefused("Message Type ori"::"CSP.PermissionSets.List", '{"limit":1}');
        VerifyRefused("Message Type ori"::"CSP.PermissionSetAssignments.List", '{"userName":"NOSUCHUSER132"}');
        VerifyRefused("Message Type ori"::"CSP.PermissionDiff.Get", '{"userNameA":"NOSUCHUSER132","userNameB":"NOSUCHUSER133"}');
        VerifyRefused("Message Type ori"::"CSP.ElevatedAccess.List", '{"userSecurityId":"' + NewId() + '"}');
        VerifyRefused("Message Type ori"::"CSP.PermissionRecording.Get", '{"recordingId":"' + NewId() + '"}');
        VerifyRefused("Message Type ori"::"CSP.PermissionRecording.Analyse", '{"recordingId":"' + NewId() + '"}');
    end;

    /// <summary>The change request, session and diagnostics reads.</summary>
    [Test]
    procedure Scenario_ChangeAndDiagnosticReadsRefuseUnknownKey()
    begin
        Initialize();
        VerifyRefused("Message Type ori"::"CSP.ChangeRequests.List", '{"limit":1}');
        VerifyRefused("Message Type ori"::"CSP.ChangeRequest.Get", '{"requestId":"' + NewId() + '"}');
        VerifyRefused("Message Type ori"::"CSP.ChangeRequest.Preview", '{"requestId":"' + NewId() + '"}');
        VerifyRefused("Message Type ori"::"CSP.ChangeAudit.Get", '{"requestId":"' + NewId() + '"}');
        VerifyRefused("Message Type ori"::"CSP.Sessions.Get", '{"sessionId":1}');
        VerifyRefused("Message Type ori"::"CSP.MissingIndexes.Get", '{"top":1}');
        VerifyRefused("Message Type ori"::"CSP.DatabaseLocks.Get", '{"maxCount":5}');
    end;

    /// <summary>The first unknown key is named, before any value check, and envelope names in data are unknown.</summary>
    [Test]
    procedure Scenario_FirstUnknownKeyBeforeValueValidation()
    var
        Response: JsonObject;
    begin
        Initialize();
        Response := Call("Message Type ori"::"CSP.Apps.List", '{"top":"bad","first":1,"second":2}', 1033);
        Assert.AreEqual('UnknownParameter', TextAt(Response, 'code'), 'The key check comes before the value check.');
        Assert.AreEqual('first', TextAt(Response, 'parameter'), 'The first unknown key is named.');
        Response := Call("Message Type ori"::"CSP.Apps.List", '{"lcid":1039}', 1033);
        Assert.AreEqual('lcid', TextAt(Response, 'parameter'), 'An envelope name inside data is unknown.');
        Response := Call("Message Type ori"::"CSP.Apps.List", '{"":1}', 1033);
        Assert.AreEqual('UnknownParameter', TextAt(Response, 'code'), 'An empty key is unknown.');
        Response := Call("Message Type ori"::"CSP.Apps.List", '{"Top":1}', 1033);
        Assert.AreEqual('Top', TextAt(Response, 'parameter'), 'Names are case-sensitive.');
    end;

    /// <summary>The refusal also holds for a caller restricted to the CSP permission set.</summary>
    [Test]
    procedure Scenario_RestrictedPermissionSetRefusesUnknownKey()
    var
        Response: JsonObject;
    begin
        Initialize();
        PermissionsMock.Set('BIFROST CSP ori');
        PermissionsMock.Assign('BIFROST Full ori');
        Response := Call("Message Type ori"::"CSP.Apps.List", '{"nameFiltr":"x"}', 1033);
        Assert.AreEqual('UnknownParameter', TextAt(Response, 'code'), 'The restricted caller gets the same refusal.');
    end;

    /// <summary>The errors chapter of every CSP read type names UnknownParameter.</summary>
    [Test]
    procedure Scenario_ErrorChaptersNameUnknownParameter()
    var
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Contract: Interface "Msg Contract ori";
        Errors: JsonArray;
        Entry: JsonToken;
        Code: JsonToken;
        Found: Boolean;
    begin
        Initialize();
        ReadTypes(Types);
        Assert.AreEqual(28, Types.Count(), 'There are 28 CSP read types.');
        foreach MessageType in Types do begin
            Contract := MessageType;
            Clear(Errors);
            Assert.IsTrue(Contract.GetErrors(Errors), 'Errors chapter: ' + Format(MessageType));
            Found := false;
            foreach Entry in Errors do
                if Entry.AsObject().Get('code', Code) then
                    if Code.AsValue().AsText() = 'UnknownParameter' then
                        Found := true;
            Assert.IsTrue(Found, 'UnknownParameter is missing: ' + Format(MessageType));
        end;
    end;

    /// <summary>The Prepare and Sync types refuse an unknown key and store no change request. Language 1033.</summary>
    [Test]
    procedure Scenario_204_PrepareTypesRefuseUnknownKey1033()
    begin
        Initialize();
        VerifyPrepareRefusals(1033);
    end;

    /// <summary>The Prepare and Sync types refuse an unknown key and store no change request. Language 1039.</summary>
    [Test]
    procedure Scenario_204_PrepareTypesRefuseUnknownKey1039()
    begin
        Initialize();
        VerifyPrepareRefusals(1039);
    end;

    /// <summary>A caller restricted to the CSP permission set gets the same refusal from the Prepare and Sync types.</summary>
    [Test]
    procedure Scenario_204_RestrictedCallerPrepareTypesRefuseUnknownKey()
    begin
        Initialize();
        PermissionsMock.Set('BIFROST CSP ori');
        PermissionsMock.Assign('BIFROST Full ori');
        VerifyPrepareRefusals(1033);
    end;

    /// <summary>The published errors chapter of the Prepare and Sync types has one UnknownParameter row. Language 1033.</summary>
    [Test]
    procedure Scenario_204_PrepareHelpListsUnknownParameter1033()
    begin
        Initialize();
        VerifyPrepareHelp(1033);
    end;

    /// <summary>The published errors chapter of the Prepare and Sync types has one UnknownParameter row. Language 1039.</summary>
    [Test]
    procedure Scenario_204_PrepareHelpListsUnknownParameter1039()
    begin
        Initialize();
        VerifyPrepareHelp(1039);
    end;

    local procedure VerifyPrepareRefusals(LanguageId: Integer)
    var
        ChangeRequest: Record "CSP Change Request ori";
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Response: JsonObject;
        Before: Integer;
    begin
        PrepareTypes(Types);
        Before := ChangeRequest.Count();
        foreach MessageType in Types do begin
            // [WHEN] the only key is one the type does not declare.
            Response := Call(MessageType, '{"nameFiltr":"x"}', LanguageId);
            // [THEN] the key is named and nothing is staged.
            Assert.AreEqual('Error', TextAt(Response, 'status'), Format(MessageType));
            Assert.AreEqual('UnknownParameter', TextAt(Response, 'code'), Format(MessageType));
            Assert.AreEqual(UnknownKeyTok, TextAt(Response, 'parameter'), Format(MessageType));
            Assert.IsFalse(Response.Contains('requestId'), 'No change request may be returned: ' + Format(MessageType));
            Assert.AreEqual(Before, ChangeRequest.Count(), 'No change request may be stored: ' + Format(MessageType));
        end;
    end;

    local procedure VerifyPrepareHelp(LanguageId: Integer)
    var
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Response: JsonObject;
        Row: JsonObject;
        Entry: JsonToken;
        Code: JsonToken;
        Errors: JsonToken;
        Found: Integer;
    begin
        PrepareTypes(Types);
        foreach MessageType in Types do begin
            Response := Call("Message Type ori"::"Help.Implementation.Get", '{"messageTypes":["' + MessageType.Names().Get(MessageType.Ordinals().IndexOf(MessageType.AsInteger())) + '"]}', '', LanguageId);
            Assert.IsTrue(Response.SelectToken('$..errors', Errors), StrSubstNo('The help of %1 has no errors chapter: %2', Format(MessageType), CopyStr(Format(Response), 1, 400)));
            Found := 0;
            foreach Entry in Errors.AsArray() do
                if Entry.AsObject().Get('code', Code) then
                    if Code.AsValue().AsText() = 'UnknownParameter' then begin
                        Found += 1;
                        Row := Entry.AsObject();
                    end;
            Assert.AreEqual(1, Found, 'One UnknownParameter row is expected: ' + Format(MessageType));
            Assert.AreEqual('The request contains a key this type does not accept.', TextAt(Row, 'when'), Format(MessageType));
            Assert.AreEqual('Remove the key.', TextAt(Row, 'fix'), Format(MessageType));
        end;
    end;

    local procedure PrepareTypes(var Types: List of [Enum "Message Type ori"])
    begin
        Types.Add("Message Type ori"::"CSP.AccessControl.Prepare");
        Types.Add("Message Type ori"::"CSP.Maintenance.Prepare");
        Types.Add("Message Type ori"::"CSP.PermissionSets.Prepare");
        Types.Add("Message Type ori"::"CSP.Users.Prepare");
        Types.Add("Message Type ori"::"CSP.Users.SyncFromM365");
    end;

    local procedure ReadTypes(var Types: List of [Enum "Message Type ori"])
    begin
        Types.Add("Message Type ori"::"CSP.Environment.Get");
        Types.Add("Message Type ori"::"CSP.Apps.List");
        Types.Add("Message Type ori"::"CSP.Companies.List");
        Types.Add("Message Type ori"::"CSP.Features.List");
        Types.Add("Message Type ori"::"CSP.RetentionPolicies.List");
        Types.Add("Message Type ori"::"CSP.TableSizes.Get");
        Types.Add("Message Type ori"::"CSP.License.Get");
        Types.Add("Message Type ori"::"CSP.Users.List");
        Types.Add("Message Type ori"::"CSP.Users.Get");
        Types.Add("Message Type ori"::"CSP.DormantUsers.Get");
        Types.Add("Message Type ori"::"CSP.UsageLimit.Get");
        Types.Add("Message Type ori"::"CSP.PermissionSets.Find");
        Types.Add("Message Type ori"::"CSP.UserPermissions.Get");
        Types.Add("Message Type ori"::"CSP.EffectivePermissions.Check");
        Types.Add("Message Type ori"::"CSP.SuperUsers.Get");
        Types.Add("Message Type ori"::"CSP.PermissionSets.List");
        Types.Add("Message Type ori"::"CSP.PermissionSetAssignments.List");
        Types.Add("Message Type ori"::"CSP.PermissionDiff.Get");
        Types.Add("Message Type ori"::"CSP.ElevatedAccess.List");
        Types.Add("Message Type ori"::"CSP.PermissionRecording.Get");
        Types.Add("Message Type ori"::"CSP.PermissionRecording.Analyse");
        Types.Add("Message Type ori"::"CSP.ChangeRequests.List");
        Types.Add("Message Type ori"::"CSP.ChangeRequest.Get");
        Types.Add("Message Type ori"::"CSP.ChangeRequest.Preview");
        Types.Add("Message Type ori"::"CSP.ChangeAudit.Get");
        Types.Add("Message Type ori"::"CSP.Sessions.Get");
        Types.Add("Message Type ori"::"CSP.MissingIndexes.Get");
        Types.Add("Message Type ori"::"CSP.DatabaseLocks.Get");
    end;

    /// <summary>Sends the valid request plus one unknown key in both languages.</summary>
    local procedure VerifyRefused(MessageType: Enum "Message Type ori"; ValidData: Text)
    var
        Request: JsonObject;
        English: JsonObject;
        Icelandic: JsonObject;
        RequestText: Text;
    begin
        Assert.IsTrue(Request.ReadFrom(ValidData), 'Valid JSON.');
        Request.Add(UnknownKeyTok, 'x');
        Request.WriteTo(RequestText);
        English := Call(MessageType, RequestText, 1033);
        Icelandic := Call(MessageType, RequestText, 1039);
        VerifyRefusal(MessageType, English);
        VerifyRefusal(MessageType, Icelandic);
    end;

    local procedure VerifyRefusal(MessageType: Enum "Message Type ori"; Response: JsonObject)
    var
        Contract: Interface "Msg Contract ori";
        Effect: JsonObject;
        Parameters: JsonArray;
        Parameter: JsonToken;
        Name: JsonToken;
        ResponseKey: Text;
        Expected: Text;
    begin
        Assert.AreEqual('UnknownParameter', TextAt(Response, 'code'), Format(MessageType));
        Assert.AreEqual(UnknownKeyTok, TextAt(Response, 'parameter'), Format(MessageType));
        Assert.AreNotEqual('', TextAt(Response, 'nextStep'), Format(MessageType));
        foreach ResponseKey in Response.Keys() do
            Assert.IsTrue(ResponseKey in ['status', 'error', 'code', 'message', 'parameter', 'received', 'expected', 'nextStep', 'hint', 'warnings'],
                StrSubstNo('%1 returned a result field after the refusal: %2', Format(MessageType), ResponseKey));
        Expected := TextAt(Response, 'expected');
        Contract := MessageType;
        // Preview stores the dry-run status, so Foundation treats it as a write and refuses before CSP runs,
        // with its own expected text that does not list the names.
        if MessageType = "Message Type ori"::"CSP.ChangeRequest.Preview" then begin
            Assert.IsTrue(Contract.GetEffect(Effect), 'Effect chapter: ' + Format(MessageType));
            Assert.AreEqual('write', TextAt(Effect, 'effect'), Format(MessageType));
            Assert.AreNotEqual('', Expected, Format(MessageType));
            exit;
        end;
        Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters chapter: ' + Format(MessageType));
        foreach Parameter in Parameters do begin
            Parameter.AsObject().Get('name', Name);
            Assert.IsTrue(Expected.Contains(Name.AsValue().AsText()), StrSubstNo('%1 must list %2 as allowed: %3', Format(MessageType), Name.AsValue().AsText(), Expected));
        end;
    end;

    local procedure NewId(): Text
    begin
        exit(Format(CreateGuid(), 0, 4));
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        GateSession.UseSignedInUser();
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'BIFROST CSP ori');
        AccessControl.DeleteAll();
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := 'BIFROST CSP ori';
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; RequestText: Text; LanguageId: Integer): JsonObject
    begin
        exit(Call(MessageType, RequestText, 'X-CSP132-test', LanguageId));
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; RequestText: Text; Subject: Text[250]; LanguageId: Integer) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", Subject, '', '',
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
}

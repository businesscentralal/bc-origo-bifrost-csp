namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.Threading;
using System.TestLibraries.Utilities;
using System.TestLibraries.Security.AccessControl;
using System.Utilities;

/// <summary>Issue 22: environment reads, access control, paging and stalled-job diagnostics through Dispatcher.</summary>
codeunit 98422 "CSP Environment Tst ori"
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

    /// <summary>Seeded in-process and ready jobs cross the warning thresholds in English.</summary>
    [Test]
    procedure Scenario_AC03_StalledMissed1033()
    begin
        VerifyJobWarnings(1033);
    end;

    /// <summary>Seeded in-process and ready jobs cross the warning thresholds in Icelandic.</summary>
    [Test]
    procedure Scenario_AC03_StalledMissed1039()
    begin
        VerifyJobWarnings(1039);
    end;

    /// <summary>New, held and unset-time jobs must not produce false warnings.</summary>
    [Test]
    procedure Scenario_AC03_JobWarningEdges()
    var
        Job: Record "Job Queue Entry";
        Item: JsonObject;
        Request: JsonObject;
    begin
        InitializeCsp();
        SeedJob(Job);
        Job.Status := Job.Status::"In Process";
        Job."User Session Started" := CurrentDateTime();
        Job.Modify();
        Request.Add('jobId', Format(Job.ID, 0, 4));
        Item := FirstItem(Call("Message Type ori"::"CSP.JobQueue.List", Request, 1033));
        Assert.IsFalse(BooleanAt(Item, 'possiblyStalled'), 'A new in-process job is not stalled.');
        Job.Status := Job.Status::"On Hold";
        Job."Earliest Start Date/Time" := CurrentDateTime() - 3600000;
        Job.Modify();
        Item := FirstItem(Call("Message Type ori"::"CSP.JobQueue.List", Request, 1033));
        Assert.IsFalse(BooleanAt(Item, 'possiblyMissed'), 'An intentionally held job is not missed.');
        Job.Status := Job.Status::Ready;
        Job."Earliest Start Date/Time" := 0DT;
        Job.Modify();
        Item := FirstItem(Call("Message Type ori"::"CSP.JobQueue.List", Request, 1033));
        Assert.IsFalse(BooleanAt(Item, 'possiblyMissed'), 'An unset earliest start is not overdue.');
    end;

    /// <summary>Paging returns one row, reports more rows, and applies offset.</summary>
    [Test]
    procedure Scenario_AC01_SeededPaging()
    var
        FirstJob: Record "Job Queue Entry";
        SecondJob: Record "Job Queue Entry";
        Request: JsonObject;
        First: JsonObject;
        Second: JsonObject;
        Response: JsonObject;
    begin
        InitializeCsp();
        SeedJob(FirstJob);
        SeedJob(SecondJob);
        FirstJob.Description := CopyStr('X-CSP22-PAGE-' + Format(CreateGuid(), 0, 4), 1, MaxStrLen(FirstJob.Description));
        FirstJob.Modify();
        SecondJob.Description := FirstJob.Description;
        SecondJob.Modify();
        Request.Add('nameFilter', FirstJob.Description);
        Request.Add('top', 1);
        Response := Call("Message Type ori"::"CSP.JobQueue.List", Request, 1033);
        Assert.IsTrue(BooleanAt(Response, 'hasMore'), 'One of two seeded rows remains.');
        First := FirstItem(Response);
        Request.Add('offset', 1);
        Response := Call("Message Type ori"::"CSP.JobQueue.List", Request, 1033);
        Second := FirstItem(Response);
        Assert.AreNotEqual(TextAt(First, 'id'), TextAt(Second, 'id'), 'Offset must advance to another row.');
        Assert.IsFalse(BooleanAt(Response, 'hasMore'), 'The second page ends the seeded list.');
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
        Request.Add('stalledAfterMinutes', 1);
        Request.Add('missedAfterMinutes', 1440);
        Response := Call("Message Type ori"::"CSP.JobQueue.List", Request, 1039);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Exact upper bounds must be accepted.');
        Assert.IsFalse(BooleanAt(Response, 'partial'), 'A readable empty source is not partial.');
        Response.Get('items', Token);
        Assert.AreEqual(0, Token.AsArray().Count(), 'An unmatched filter has no rows.');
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
        MessageTypes.Add("Message Type ori"::"CSP.JobQueue.List");
        MessageTypes.Add("Message Type ori"::"CSP.JobQueueLog.Get");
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
    var
        Inputs: List of [Text];
        Input: Text;
        Request: JsonObject;
        Response: JsonObject;
    begin
        InitializeCsp();
        Inputs.Add('{"top":0}');
        Inputs.Add('{"top":101}');
        Inputs.Add('{"top":1.5}');
        Inputs.Add('{"top":"2"}');
        Inputs.Add('{"offset":-1}');
        Inputs.Add('{"offset":100001}');
        Inputs.Add('{"company":"X-NONEXISTENT-CSP22"}');
        Inputs.Add('{"jobId":"not-a-guid"}');
        Inputs.Add('{"stalledAfterMinutes":0}');
        Inputs.Add('{"missedAfterMinutes":1441}');
        foreach Input in Inputs do begin
            Clear(Request);
            Request.ReadFrom(Input);
            Response := Call("Message Type ori"::"CSP.JobQueue.List", Request, LanguageId);
            Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'Invalid input: ' + Input);
            Assert.IsTrue(Response.Contains('nextStep'), 'Errors must explain the next step.');
        end;
    end;

    local procedure VerifyJobWarnings(LanguageId: Integer)
    var
        Job: Record "Job Queue Entry";
        LogEntry: Record "Job Queue Log Entry";
        Request: JsonObject;
        Item: JsonObject;
    begin
        InitializeCsp();
        SeedJob(Job);
        Job.Status := Job.Status::"In Process";
        Job."User Session Started" := CurrentDateTime() - 3600000;
        Job.Modify();
        Request.Add('jobId', Format(Job.ID, 0, 4));
        Item := FirstItem(Call("Message Type ori"::"CSP.JobQueue.List", Request, LanguageId));
        Assert.IsTrue(BooleanAt(Item, 'possiblyStalled'), 'A job running for an hour exceeds the default threshold.');
        Assert.IsFalse(BooleanAt(Item, 'possiblyMissed'), 'In-process jobs are not ready jobs.');
        Assert.AreEqual(Job."User ID", TextAt(Item, 'ownerUser'), 'The real owner must be returned.');
        Job.Status := Job.Status::Ready;
        Job."Earliest Start Date/Time" := CurrentDateTime() - 600000;
        Job.Modify();
        Item := FirstItem(Call("Message Type ori"::"CSP.JobQueue.List", Request, LanguageId));
        Assert.IsTrue(BooleanAt(Item, 'possiblyMissed'), 'A ready job overdue by ten minutes is flagged.');
        Assert.IsFalse(BooleanAt(Item, 'possiblyStalled'), 'Ready jobs are not in-process jobs.');
        LogEntry.Init();
        LogEntry.ID := Job.ID;
        LogEntry."Start Date/Time" := CurrentDateTime() - 7200000;
        LogEntry."End Date/Time" := LogEntry."Start Date/Time" + 1000;
        LogEntry.Status := LogEntry.Status::Error;
        LogEntry."Error Message" := 'X-CSP22-seeded-error';
        LogEntry.Insert(true);
        Item := FirstItem(Call("Message Type ori"::"CSP.JobQueueLog.Get", Request, LanguageId));
        Assert.AreEqual('X-CSP22-seeded-error', TextAt(Item, 'error'), 'The seeded log error is returned.');
        Item := FirstItem(Call("Message Type ori"::"CSP.JobQueue.List", Request, LanguageId));
        Assert.IsTrue(Item.Contains('lastRun'), 'The latest job start must be returned when a log exists.');
    end;

    local procedure SeedJob(var Job: Record "Job Queue Entry")
    begin
        Job.Init();
        Job.ID := CreateGuid();
        Job.Description := CopyStr('X-CSP22-' + Format(Job.ID, 0, 4), 1, MaxStrLen(Job.Description));
        Job."User ID" := 'X-CSP22-OWNER';
        Job."Object Type to Run" := Job."Object Type to Run"::Codeunit;
        Job."Object ID to Run" := Codeunit::"CSP Environment Tst ori";
        Job.Status := Job.Status::"On Hold";
        Job.Insert();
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

    local procedure FirstItem(Response: JsonObject): JsonObject
    var
        Token: JsonToken;
        Item: JsonToken;
    begin
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'The read must succeed.');
        Assert.IsTrue(Response.Get('items', Token), 'The response must contain items.');
        Assert.IsTrue(Token.AsArray().Get(0, Item), 'The seeded row must be returned.');
        exit(Item.AsObject());
    end;

    local procedure TextAt(Value: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsText());
    end;

    local procedure BooleanAt(Value: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsBoolean());
    end;
}

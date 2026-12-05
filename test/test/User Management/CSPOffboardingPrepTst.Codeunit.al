namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.Security.User;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Threading;
using System.Utilities;

/// <summary>Issue 18 local offboarding staging, preview, audited override and per-step results through Dispatcher in both locales.</summary>
codeunit 98451 "CSP Offboarding Prep Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;
    var
        Target: Record User;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Offboarding: Codeunit "CSP Offboarding Mgt ori";
        LastResponse: Text;
        CreatedUsers: List of [Guid];
        ExpectedRequestSummary: Text;
        PreviousLanguage: Integer;

    /// <summary>Stages all changes without applying, previews all steps and then applies. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_StagePreviewApply_1033()
    begin
        Initialize();
        VerifyAC2_StagePreviewApply(1033);
    end;

    /// <summary>Stages all changes without applying, previews all steps and then applies. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_StagePreviewApply_1039()
    begin
        Initialize();
        VerifyAC2_StagePreviewApply(1039);
    end;

    /// <summary>Blockers refuse Apply until this applier records a nonblank audit note. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_BlockerOverride_1033()
    begin
        Initialize();
        VerifyAC2_BlockerOverride(1033);
    end;

    /// <summary>Blockers refuse Apply until this applier records a nonblank audit note. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_BlockerOverride_1039()
    begin
        Initialize();
        VerifyAC2_BlockerOverride(1039);
    end;

    /// <summary>A job changed after preparation fails its step; other steps apply with results. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC3_ChangedJobPartial_1033()
    begin
        Initialize();
        VerifyAC3_ChangedJobPartial(1033);
    end;

    /// <summary>A job changed after preparation fails its step; other steps apply with results. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC3_ChangedJobPartial_1039()
    begin
        Initialize();
        VerifyAC3_ChangedJobPartial(1039);
    end;

    /// <summary>Unknown/missing parameters, invalid GUIDs and replacement users are refused. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC4_InvalidInputs_1033()
    begin
        Initialize();
        VerifyAC4_InvalidInputs(1033);
    end;

    /// <summary>Unknown/missing parameters, invalid GUIDs and replacement users are refused. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC4_InvalidInputs_1039()
    begin
        Initialize();
        VerifyAC4_InvalidInputs(1039);
    end;

    /// <summary>Exactly 50 steps are accepted; 51 steps are refused. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_Boundary50_1033()
    begin
        Initialize();
        VerifyAC2_Boundary50(1033);
    end;

    /// <summary>Exactly 50 steps are accepted; 51 steps are refused. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_Boundary50_1039()
    begin
        Initialize();
        VerifyAC2_Boundary50(1039);
    end;

    /// <summary>A new permission assignment invalidates the plan before any write. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_InventoryDrift_1033()
    begin
        Initialize();
        VerifyAC2_InventoryDrift(1033);
    end;

    /// <summary>A new permission assignment invalidates the plan before any write. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_InventoryDrift_1039()
    begin
        Initialize();
        VerifyAC2_InventoryDrift(1039);
    end;

    /// <summary>An approval substitute is staged and applied without delegating open approvals. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_Substitute_1033()
    begin
        Initialize();
        VerifyAC2_Substitute(1033);
    end;

    /// <summary>An approval substitute is staged and applied without delegating open approvals. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_Substitute_1039()
    begin
        Initialize();
        VerifyAC2_Substitute(1039);
    end;

    /// <summary>The Foundation contract validator accepts the complete staged-write contract. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC4_Contracts_1033()
    begin
        Initialize();
        VerifyAC4_Contracts(1033);
    end;

    /// <summary>The Foundation contract validator accepts the complete staged-write contract. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC4_Contracts_1039()
    begin
        Initialize();
        VerifyAC4_Contracts(1039);
    end;

    /// <summary>Last-SUPER safety cannot be overridden. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_LastSuper_1033()
    begin
        Initialize();
        VerifyAC2_LastSuper(1033);
    end;

    /// <summary>Last-SUPER safety cannot be overridden. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_LastSuper_1039()
    begin
        Initialize();
        VerifyAC2_LastSuper(1039);
    end;

    /// <summary>Another user cannot inherit an override note. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_OverrideActor_1033()
    begin
        Initialize();
        VerifyAC2_OverrideActor(1033);
    end;

    /// <summary>Another user cannot inherit an override note. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_OverrideActor_1039()
    begin
        Initialize();
        VerifyAC2_OverrideActor(1039);
    end;

    /// <summary>An override does not approve blockers added after the note. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_NewBlocker_1033()
    begin
        Initialize();
        VerifyAC2_NewBlocker(1033);
    end;

    /// <summary>An override does not approve blockers added after the note. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_NewBlocker_1039()
    begin
        Initialize();
        VerifyAC2_NewBlocker(1039);
    end;

    /// <summary>A staged support user cannot acquire target write permission by overriding. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_NoPermission_1033()
    begin
        Initialize();
        VerifyAC2_NoPermission(1033);
    end;

    /// <summary>A staged support user cannot acquire target write permission by overriding. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_NoPermission_1039()
    begin
        Initialize();
        VerifyAC2_NoPermission(1039);
    end;

    /// <summary>Blank audit reasons are refused without authorizing Apply. LCID 1039.</summary>
    [Test]
    procedure Scenario_AC2_BlankOverride_1039()
    var
        Id: Guid;
    begin
        Initialize();
        Id := Prepare(Input(), 1039);
        asserterror Offboarding.OverrideBlockers(Id, '   ');
        Assert.ExpectedError('audit');
    end;

    /// <summary>Blank audit reasons are refused without authorizing Apply. LCID 1033.</summary>
    [Test]
    procedure Scenario_AC2_BlankOverride_1033()
    var
        Id: Guid;
    begin
        Initialize();
        Id := Prepare(Input(), 1033);
        asserterror Offboarding.OverrideBlockers(Id, '   ');
        Assert.ExpectedError('audit');
    end;

    local procedure VerifyAC2_StagePreviewApply(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Assignment: Record "Access Control";
        TempLines: Record "CSP Change Line ori" temporary;
        Step: Record "CSP Change Step ori";
        ResultText: Text;
        Id: Guid;
    begin
        AssignRole(Target."User Security ID", 'D365 BASIC');
        Id := Prepare(Input(), LanguageId);
        Target.Get(Target."User Security ID");
        Assert.AreEqual(Target.State::Enabled, Target.State, 'Prepare must not disable the target.');
        Assignment.SetRange("User Security ID", Target."User Security ID");
        Assert.AreEqual(1, Assignment.Count(), 'Prepare must preserve permission assignments.');
        Request.Get(Id);
        Mgt.Describe(Request, TempLines);
        TempLines.SetFilter(Description, 'Step*');
        Assert.AreEqual(2, TempLines.Count(), 'Preview lists both child steps.');
        Assert.IsTrue(Mgt.Confirm(Id, ResultText), 'Apply should succeed: ' + ResultText);
        Target.Get(Target."User Security ID");
        Assert.AreEqual(Target.State::Disabled, Target.State, 'User disabled only at Apply.');
        Assert.IsTrue(Assignment.IsEmpty(), 'Direct permissions removed only at Apply.');
        Step.SetRange("Request Id", Id);
        Assert.AreEqual(2, Step.Count(), 'One outcome for each step.');
        Step.SetRange(Status, Step.Status::Failed);
        Assert.AreEqual(0, Step.Count(), 'No failed step.');
    end;

    local procedure VerifyAC2_BlockerOverride(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Job: Record "Job Queue Entry";
        Id: Guid;
        ResultText: Text;
    begin
        SeedJob(Job, Job.Status::Ready);
        Id := Prepare(Input(), LanguageId);
        Assert.IsFalse(Mgt.Confirm(Id, ResultText), 'Unresolved ready job must block Apply.');
        Request.Get(Id);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'Blocked request stays open.');
        Offboarding.OverrideBlockers(Id, 'XReviewed job ownership; remaining manual work accepted.');
        Audit.SetRange("Request Id", Id);
        Audit.SetRange("Audit Event", Audit."Audit Event"::BlockersOverridden);
        Assert.AreEqual(1, Audit.Count(), 'Override must be audited once.');
        Audit.FindFirst();
        Assert.AreEqual(UserId(), Audit."User Id", 'Audit identifies the applier.');
        Assert.IsTrue(Mgt.Confirm(Id, ResultText), 'This applier can accept reviewed blockers: ' + ResultText);
    end;

    local procedure VerifyAC3_ChangedJobPartial(LanguageId: Integer)
    var
        Replacement: Record User;
        Job: Record "Job Queue Entry";
        Step: Record "CSP Change Step ori";
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Data: JsonObject;
        Id: Guid;
        ResultText: Text;
    begin
        NewUser(Replacement);
        SeedJob(Job, Job.Status::"On Hold");
        Data := Input();
        Data.Add('reassignJobsToUserSecurityId', Format(Replacement."User Security ID", 0, 4));
        Id := Prepare(Data, LanguageId);
        Job."Earliest Start Date/Time" := CurrentDateTime() + 60000;
        Job.Modify();
        Assert.IsTrue(Mgt.Confirm(Id, ResultText), 'Unchanged disable step can apply: ' + ResultText);
        Step.SetRange("Request Id", Id);
        Assert.AreEqual(2, Step.Count(), 'Every step has a persisted result.');
        Step.SetRange(Status, Step.Status::Failed);
        Assert.AreEqual(1, Step.Count(), 'Changed job step is recorded as failed.');
        Step.FindFirst();
        Assert.IsTrue(Step."Result Text" <> '', 'Failure has an explanation.');
        Target.Get(Target."User Security ID");
        Assert.AreEqual(Target.State::Disabled, Target.State, 'Independent disable step applied.');
        Job.Get(Job.ID);
        Assert.AreEqual(Target."User Name", Job."User ID", 'Changed job must remain untouched.');
        Request.Get(Id);
        Assert.IsTrue(Request."Result Text" <> '', 'Request has the partial outcome summary.');
        Audit.SetRange("Request Id", Id);
        Audit.SetRange("Audit Event", Audit."Audit Event"::Changed);
        Assert.AreEqual(1, Audit.Count(), 'Partial result summary is audited.');
    end;

    local procedure VerifyAC4_InvalidInputs(LanguageId: Integer)
    var
        Data: JsonObject;
        Response: JsonObject;
    begin
        Data.Add('userSecurityId', 'not-a-guid');
        Response := Dispatch(Data, LanguageId);
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Clear(Data);
        Response := Dispatch(Data, LanguageId);
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Data := Input();
        Data.Add('overrideNote', 'must not be accepted from an agent');
        Response := Dispatch(Data, LanguageId);
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Data := Input();
        Data.Add('reassignJobsToUserSecurityId', Format(Target."User Security ID", 0, 4));
        Response := Dispatch(Data, LanguageId);
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Data := Input();
        Data.Add('acknowledgeSelf', 'true');
        Response := Dispatch(Data, LanguageId);
        Assert.AreEqual('Error', TextValue(Response, 'status'), 'String booleans must be refused. ' + LastResponse);
    end;

    local procedure VerifyAC2_Boundary50(LanguageId: Integer)
    var
        Response: JsonObject;
        Index: Integer;
    begin
        for Index := 1 to 49 do
            AssignRole(Target."User Security ID", CopyStr('XROLE' + Format(Index), 1, 20));
        Prepare(Input(), LanguageId);
        AssignRole(Target."User Security ID", 'XROLE50');
        Response := Dispatch(Input(), LanguageId);
        Assert.AreEqual('Error', TextValue(Response, 'status'), '51 steps must be refused. ' + LastResponse);
    end;

    local procedure VerifyAC2_InventoryDrift(LanguageId: Integer)
    var
        Id: Guid;
        ResultText: Text;
    begin
        AssignRole(Target."User Security ID", 'D365 BASIC');
        Id := Prepare(Input(), LanguageId);
        AssignRole(Target."User Security ID", 'D365 READ');
        Assert.IsFalse(Mgt.Confirm(Id, ResultText), 'New assignments must invalidate the whole plan.');
        Target.Get(Target."User Security ID");
        Assert.AreEqual(Target.State::Enabled, Target.State, 'No partial write on inventory drift.');
    end;

    local procedure VerifyAC2_Substitute(LanguageId: Integer)
    var
        Replacement: Record User;
        Setup: Record "User Setup";
        Data: JsonObject;
        Id: Guid;
        ResultText: Text;
    begin
        NewUser(Replacement);
        Setup."User ID" := Target."User Name";
        Setup.Insert();
        Clear(Setup);
        Setup."User ID" := Replacement."User Name";
        Setup.Insert();
        Data := Input();
        Data.Add('substituteUserSecurityId', Format(Replacement."User Security ID", 0, 4));
        Id := Prepare(Data, LanguageId);
        Setup.Get(Target."User Name");
        Assert.AreEqual('', Setup.Substitute, 'Prepare must not change setup.');
        Assert.IsTrue(Mgt.Confirm(Id, ResultText), ResultText);
        Setup.Get(Target."User Name");
        Assert.AreEqual(Replacement."User Name", Setup.Substitute, 'Apply sets only the requested substitute.');
    end;

    local procedure VerifyAC4_Contracts(LanguageId: Integer)
    var
        Data: JsonObject;
        Response: JsonObject;
    begin
        Data.Add('messageTypes', Names());
        Response := DispatchMessage("Message Type ori"::"Help.Implementation.Get", Data, LanguageId);
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('useInsteadWhen'), 'Canonical related entries are retained.');
        Assert.IsTrue(LastResponse.Contains('manualReviewRequired'), 'Help must expose the incomplete external boundary.');
    end;

    local procedure VerifyAC2_LastSuper(LanguageId: Integer)
    var
        Assignment: Record "Access Control";
        Response: JsonObject;
    begin
        // These permission fixtures are rolled back by codeunit isolation, never committed.
        Assignment.SetRange("Role ID", 'SUPER');
        Assignment.SetRange("Company Name", '');
        Assignment.SetFilter("User Security ID", '<>%1', UserSecurityId());
        Assignment.DeleteAll(false);
        Target.Get(UserSecurityId());
        AssignRole(Target."User Security ID", 'SUPER');
        Response := Dispatch(Input(), LanguageId);
        Assert.AreEqual('Error', TextValue(Response, 'status'), 'The last SUPER cannot be staged away. ' + LastResponse);
        Target.Get(Target."User Security ID");
        Assert.AreEqual(Target.State::Enabled, Target.State, 'Safeguard preserves last SUPER.');
    end;

    local procedure VerifyAC2_OverrideActor(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Job: Record "Job Queue Entry";
        Id: Guid;
        ResultText: Text;
    begin
        SeedJob(Job, Job.Status::Ready);
        Id := Prepare(Input(), LanguageId);
        Offboarding.OverrideBlockers(Id, 'XReviewed by the first applier');
        Request.Get(Id);
        Request."Override User Security ID" := CreateGuid();
        Request.Modify();
        Assert.IsFalse(Mgt.Confirm(Id, ResultText), 'An override must belong to the actual applier.');
    end;

    local procedure VerifyAC2_NewBlocker(LanguageId: Integer)
    var
        Job: Record "Job Queue Entry";
        NewJob: Record "Job Queue Entry";
        Id: Guid;
        ResultText: Text;
    begin
        SeedJob(Job, Job.Status::Ready);
        Id := Prepare(Input(), LanguageId);
        Offboarding.OverrideBlockers(Id, 'XOnly the first job was reviewed');
        SeedJob(NewJob, NewJob.Status::Ready);
        Assert.IsFalse(Mgt.Confirm(Id, ResultText), 'New blockers require a new explicit audit note.');
    end;

    local procedure VerifyAC2_NoPermission(LanguageId: Integer)
    var
        Job: Record "Job Queue Entry";
        Id: Guid;
        ResultText: Text;
    begin
        SeedJob(Job, Job.Status::Ready);
        Id := Prepare(Input(), LanguageId);
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(Id, ResultText), 'Staging permission cannot grant User write permission.');
        asserterror Offboarding.OverrideBlockers(Id, 'XNo authority to override');
        Assert.ExpectedError('permission');
        PermissionsMock.Set('SUPER');
    end;

    /// <summary>The confirmation page preserves SetRecord selection and supports a filtered deep link. LCID 1033.</summary>
    [Test]
    [HandlerFunctions('SelectedRequestHandler')]
    procedure Scenario_AC2_SelectedRequest_1033()
    begin
        Initialize();
        VerifySelectedRequest(1033);
    end;

    /// <summary>The confirmation page preserves SetRecord selection and supports a filtered deep link. LCID 1039.</summary>
    [Test]
    [HandlerFunctions('SelectedRequestHandler')]
    procedure Scenario_AC2_SelectedRequest_1039()
    begin
        Initialize();
        VerifySelectedRequest(1039);
    end;

    local procedure VerifySelectedRequest(LanguageId: Integer)
    var
        FirstRequest: Record "CSP Change Request ori";
        SelectedRequest: Record "CSP Change Request ori";
        SelectionConfirmation: Page "CSP Change Confirm ori";
        DeepLinkConfirmation: Page "CSP Change Confirm ori";
    begin
        // Cancelled fixtures exercise navigation without describing or applying target changes.
        FirstRequest.Id := CreateGuid();
        FirstRequest.Type := FirstRequest.Type::UserState;
        FirstRequest.Status := FirstRequest.Status::Cancelled;
        FirstRequest."Target Summary" := 'XOffboarding first request';
        SelectedRequest := FirstRequest;
        SelectedRequest.Id := CreateGuid();
        FirstRequest.SetFilter(Id, '%1|%2', FirstRequest.Id, SelectedRequest.Id);
        FirstRequest.Insert();
        SelectedRequest.Insert();
        FirstRequest.FindLast();
        SelectedRequest.Get(FirstRequest.Id);
        SelectedRequest.Type := SelectedRequest.Type::Offboarding;
        SelectedRequest."Target Summary" := 'XOffboarding selected request';
        SelectedRequest.Modify();
        ExpectedRequestSummary := SelectedRequest."Target Summary";
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);

        SelectionConfirmation.SetTableView(FirstRequest);
        SelectionConfirmation.SetRecord(SelectedRequest);
        SelectionConfirmation.RunModal();

        GlobalLanguage(LanguageId);
        SelectedRequest.SetRecFilter();
        DeepLinkConfirmation.SetTableView(SelectedRequest);
        DeepLinkConfirmation.RunModal();

        GlobalLanguage(PreviousLanguage);
    end;

    /// <summary>Checks the selected request and the offboarding controls before closing the card.</summary>
    [ModalPageHandler]
    procedure SelectedRequestHandler(var Confirmation: TestPage "CSP Change Confirm ori")
    begin
        // Restore before assertions so a failing localized check cannot leak the language.
        GlobalLanguage(PreviousLanguage);
        Confirmation."Target Summary".AssertEquals(ExpectedRequestSummary);
        Assert.IsTrue(Confirmation."Offboarding Override Note".Visible(), 'The selected offboarding request must show its override note.');
        Confirmation.OK().Invoke();
    end;

    local procedure Names() Values: JsonArray
    begin
        Values.Add('CSP.Offboarding.Prepare');
    end;

    local procedure Initialize()
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        CleanupCreatedUsers();
        AssignRole(UserSecurityId(), 'BIFROST CSP ori');
        NewUser(Target);
    end;

    local procedure NewUser(var NewTarget: Record User)
    begin
        Clear(NewTarget);
        NewTarget."User Security ID" := CreateGuid();
        NewTarget."User Name" := CopyStr('XOFF-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, 40);
        NewTarget.State := NewTarget.State::Enabled;
        NewTarget.Insert(true);
        CreatedUsers.Add(NewTarget."User Security ID");
    end;

    local procedure CleanupCreatedUsers()
    var
        CreatedUser: Record User;
        Assignment: Record "Access Control";
        Setup: Record "User Setup";
        Job: Record "Job Queue Entry";
        Sid: Guid;
    begin
        // Release only our own fixture users between scenarios; never consume additional native-user licences.
        foreach Sid in CreatedUsers do
            if CreatedUser.Get(Sid) then begin
                Assert.IsTrue(CopyStr(CreatedUser."User Name", 1, 5) = 'XOFF-', 'Cleanup is restricted to the users this codeunit created.');
                Assignment.SetRange("User Security ID", Sid);
                Assignment.DeleteAll(false);
                Setup.SetRange("User ID", CreatedUser."User Name");
                Setup.DeleteAll(false);
                Job.SetRange("User ID", CreatedUser."User Name");
                Job.DeleteAll(false);
                CreatedUser.Delete(true);
            end;
        Clear(CreatedUsers);
    end;

    local procedure AssignRole(Sid: Guid; RoleId: Code[20])
    var
        Assignment: Record "Access Control";
    begin
        Assignment."User Security ID" := Sid;
        Assignment."Role ID" := RoleId;
        Assignment.Scope := Assignment.Scope::System;
        if RoleId = 'BIFROST CSP ori' then
            Evaluate(Assignment."App ID", '8f42bceb-ae75-4611-b786-3775d870a86c');
        if not Assignment.Find() then
            Assignment.Insert();
    end;

    local procedure SeedJob(var Job: Record "Job Queue Entry"; Status: Option)
    begin
        Job.ID := CreateGuid();
        Job."User ID" := Target."User Name";
        Job.Status := Status;
        Job.Description := 'XOffboarding job';
        Job.Insert();
    end;

    local procedure Input() Data: JsonObject
    begin
        Data.Add('userSecurityId', Format(Target."User Security ID", 0, 4));
    end;

    local procedure Prepare(Data: JsonObject; LanguageId: Integer) Id: Guid
    var
        Response: JsonObject;
    begin
        Response := Dispatch(Data, LanguageId);
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Evaluate(Id, TextValue(Response, 'requestId'));
    end;
    local procedure Dispatch(Request: JsonObject; LanguageId: Integer): JsonObject
    begin
        exit(DispatchMessage("Message Type ori"::"CSP.Offboarding.Prepare", Request, LanguageId));
    end;

    local procedure DispatchMessage(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer) Response: JsonObject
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
    begin
        // The no-commit overload keeps every seeded row inside the codeunit's rollback.
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
        Clear(LastResponse);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'Dispatcher must return JSON. ' + CopyStr(LastResponse, 1, 500));
    end;

    local procedure TextValue(Value: JsonObject; Property: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), 'Missing ' + Property + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;
}

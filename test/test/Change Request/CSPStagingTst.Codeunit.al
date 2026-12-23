namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Change-request staging v2 (CSP#15): validate (dry-run), cancel, bundles and the CSP Change Requests list.</summary>
codeunit 98412 "CSP Staging Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        State: Codeunit "CSP Test State Tst ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        PermissionsMock: Codeunit "Permissions Mock";
        TargetBaseline: Integer;

    /// <summary>Validate is a dry-run in English: Validated, preview lines, audit row, nothing written to the target.</summary>
    [Test]
    procedure Scenario_AC01_AC03_ValidateDryRun_English()
    begin
        Initialize();
        VerifyValidateDryRun(1033, 'dry-run passed');
    end;

    /// <summary>Validate is a dry-run in Icelandic.</summary>
    [Test]
    procedure Scenario_AC01_AC03_ValidateDryRun_Icelandic()
    begin
        Initialize();
        VerifyValidateDryRun(1039, 'Prufukeyrslan tókst');
    end;

    /// <summary>A validated request is applied once.</summary>
    [Test]
    procedure Scenario_AC01_ValidatedToApplied()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewValidatedRequest();
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'A validated request can be applied.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'Status after apply.');
        Assert.AreEqual(1, CountTargetRows(), 'One target row written.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'Applied twice must be refused.');
        Assert.AreEqual(1, CountTargetRows(), 'Still one target row.');
    end;

    /// <summary>The requester cancels; a cancelled request cannot be applied, rejected or validated.</summary>
    [Test]
    procedure Scenario_AC01_CancelByRequester_ThenApplyRefused()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewValidatedRequest();
        Assert.IsTrue(Mgt.Cancel(RequestId, ResultText), 'The requester can cancel.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Cancelled, Request.Status, 'Status after cancel.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A cancelled request cannot be applied.');
        Assert.IsFalse(Mgt.Reject(RequestId, ResultText), 'A cancelled request cannot be rejected.');
        Assert.IsFalse(Mgt.Validate(RequestId, TempLines, ResultText), 'A cancelled request cannot be validated.');
        Assert.IsFalse(Mgt.Cancel(RequestId, ResultText), 'A cancelled request cannot be cancelled again.');
        Assert.AreEqual(0, CountTargetRows(), 'Nothing may be applied.');
        Assert.AreEqual(1, CountAudit(RequestId, "CSP Audit Event ori"::Cancelled), 'One Cancelled audit row.');
    end;

    /// <summary>Cancel after apply is refused and the request stays Applied.</summary>
    [Test]
    procedure Scenario_AC01_CancelAfterApply_Refused()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(CreateJson(1));
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Apply.');
        Assert.IsFalse(Mgt.Cancel(RequestId, ResultText), 'Cancel after apply must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'The request stays Applied.');
        Assert.AreEqual(1, CountAudit(RequestId, "CSP Audit Event ori"::Refused), 'The refusal is audited.');
    end;

    /// <summary>Only the person who prepared a request can cancel it.</summary>
    [Test]
    procedure Scenario_AC01_CancelByOtherUser_Refused()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(CreateJson(1));
        Request.Get(RequestId);
        Request."Requested By" := 'CSP OTHER USER';
        Request.Modify();
        Assert.IsFalse(Mgt.Cancel(RequestId, ResultText), 'Another user cannot cancel.');
        Assert.IsTrue(ResultText.Contains('CSP OTHER USER'), 'The reason names the requester.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request stays Pending.');
    end;

    /// <summary>Validate and apply of an expired request are refused and mark it Expired.</summary>
    [Test]
    procedure Scenario_AC01_ValidatedThenExpired_ApplyRefused()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewValidatedRequest();
        Request.Get(RequestId);
        Request."Expires At" := CurrentDateTime() - 1000;
        Request.Modify();
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'An expired request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Expired, Request.Status, 'Status after expiry.');
        Assert.IsFalse(Mgt.Validate(RequestId, TempLines, ResultText), 'An expired request cannot be validated.');
        Assert.AreEqual(0, CountTargetRows(), 'Nothing may be applied.');
    end;

    /// <summary>Validate of an expired pending request marks it Expired.</summary>
    [Test]
    procedure Scenario_AC01_ValidateExpired()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(CreateJson(1));
        Request.Get(RequestId);
        Request."Expires At" := CurrentDateTime() - 1000;
        Request.Modify();
        Assert.IsFalse(Mgt.Validate(RequestId, TempLines, ResultText), 'An expired request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Expired, Request.Status, 'Status after expiry.');
    end;

    /// <summary>When the state changed after the request was prepared, Validate marks it Failed and Apply is refused.</summary>
    [Test]
    procedure Scenario_AC01_ValidateFingerprintChanged_Failed()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(CreateJson(1));
        State.SetFingerprint('state-2');
        Assert.IsFalse(Mgt.Validate(RequestId, TempLines, ResultText), 'A changed state must fail the dry-run.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a changed fingerprint.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A failed request cannot be applied.');
        Assert.AreEqual(0, CountTargetRows(), 'Nothing may be applied.');
    end;

    /// <summary>A bundle of three steps is validated, previewed per step and applied together.</summary>
    [Test]
    procedure Scenario_AC02_BundleAllStepsApplied()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        RequestId := NewBundle(false);
        Assert.IsTrue(Mgt.Validate(RequestId, TempLines, ResultText), 'The bundle dry-run passes.');
        Assert.AreEqual(3, TempLines.Count(), 'One preview line per step.');
        TempLines.FindFirst();
        Assert.IsTrue(TempLines.Description.StartsWith('Step 1: '), 'Preview lines name the step.');
        Assert.AreEqual(0, CountTargetRows(), 'The dry-run writes no target row.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The bundle applies.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'Status after apply.');
        Assert.AreEqual(3, CountTargetRows(), 'Every step wrote its target row.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>
    /// A bundle whose second of three steps fails to apply: the error rolls back step 1 too (all-or-nothing), and the
    /// step tracker names step 2 so the failure can be recorded after the rollback.
    /// </summary>
    [Test]
    procedure Scenario_AC02_BundleStepFails_AllOrNothing()
    var
        StepTracker: Codeunit "CSP Bundle Step Tracker ori";
        RequestId: Guid;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        RequestId := NewBundle(true);
        asserterror Mgt.Confirm(RequestId, ResultText);
        Assert.ExpectedError('Test apply failed.');
        Assert.AreEqual(0, CountTargetRows(), 'Step 1 must be rolled back with step 2.');
        Assert.IsTrue(StepTracker.GetStepText().StartsWith('Step 2 of 3'), 'The tracker names the failed step: ' + StepTracker.GetStepText());
        StepTracker.Clear();
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A failed bundle step is recorded as Failed with the step named, and audited once.</summary>
    [Test]
    procedure Scenario_AC02_BundleStepFailure_Recorded()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        StepTracker: Codeunit "CSP Bundle Step Tracker ori";
        RequestId: Guid;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        RequestId := NewBundle(true);
        StepTracker.SetStep(2, 3, "CSP Change Type ori"::TestChange);
        Mgt.RecordApplyFailure(RequestId, 'Test apply failed.', ResultText);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after the failed step.');
        Assert.IsTrue(Request."Result Text".StartsWith('Step 2 of 3'), 'The result names the step: ' + Request."Result Text");
        Assert.AreEqual('', StepTracker.GetStepText(), 'The tracker is cleared after recording.');
        Audit.SetRange("Request Id", RequestId);
        Assert.AreEqual(2, Audit.Count(), 'Created and Failed audit rows.');
        Audit.SetRange("Audit Event", "CSP Audit Event ori"::Failed);
        Audit.FindFirst();
        Assert.IsTrue(Audit.Detail.Contains('Test apply failed.'), 'The audit row holds the error.');
        Assert.AreEqual(0, CountTargetRows(), 'Nothing was applied.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A bundle with an invalid step is refused when it is prepared.</summary>
    [Test]
    procedure Scenario_AC02_BundleInvalidStep_Refused()
    var
        Steps: JsonArray;
        Payload: JsonObject;
        ConfirmUrl: Text;
    begin
        Initialize();
        State.Reset();
        Steps.Add(CreateStep(CreateJson(1)));
        Payload := CreateJson(2);
        Payload.Add('invalid', true);
        Steps.Add(CreateStep(Payload));
        asserterror Mgt.CreateBundle(Steps, 'Bundle', false, ConfirmUrl);
        Assert.ExpectedError('Test payload invalid.');
    end;

    /// <summary>An empty bundle and a bundle inside a bundle are refused.</summary>
    [Test]
    procedure Scenario_AC02_BundleEmptyOrNested_Refused()
    var
        Steps: JsonArray;
        Nested: JsonObject;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        State.Reset();
        asserterror Mgt.CreateBundle(Steps, 'Bundle', false, ConfirmUrl);
        Assert.ExpectedError('A bundle needs at least one step');
        Nested.Add('type', "CSP Change Type ori"::Bundle.AsInteger());
        Nested.Add('payload', CreateJson(1));
        Steps.Add(Nested);
        asserterror Mgt.CreateBundle(Steps, 'Bundle', false, ConfirmUrl);
        Assert.ExpectedError('Step 1 needs a "type"');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>The read role can open the list but cannot write requests; the CSP role can decide. Audit rows are append-only in every CSP role.</summary>
    [Test]
    procedure Scenario_AC04_RolesAndAppendOnlyAudit()
    begin
        PermissionsMock.Set('SUPER');
        AssertPageExecute('BIFROST CSPRead ori', true);
        AssertPageExecute('BIFROST CSP ori', true);
        AssertPageExecute('BIFROST CSPFull ori', true);
        AssertTableData('BIFROST CSPRead ori', Database::"CSP Change Request ori", false, false);
        AssertTableData('BIFROST CSP ori', Database::"CSP Change Request ori", true, false);
        AssertTableData('BIFROST CSPRead ori', Database::"CSP Change Audit ori", false, false);
        AssertTableData('BIFROST CSP ori', Database::"CSP Change Audit ori", false, false);
        AssertTableData('BIFROST CSPFull ori', Database::"CSP Change Audit ori", false, false);
    end;

    /// <summary>On the list, Validate and Cancel work for the requester.</summary>
    [Test]
    [HandlerFunctions('MessageHandler')]
    procedure Scenario_AC04_ListValidateAndCancel()
    var
        Request: Record "CSP Change Request ori";
        RequestsPage: TestPage "CSP Change Requests ori";
        RequestId: Guid;
    begin
        Initialize();
        RequestId := NewRequest(CreateJson(1));
        Request.Get(RequestId);
        Request.SetRecFilter();
        RequestsPage.Trap();
        Page.Run(Page::"CSP Change Requests ori", Request);
        Assert.IsTrue(RequestsPage.Apply.Enabled(), 'Apply is enabled for an open request.');
        RequestsPage.Validate.Invoke();
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Validated, Request.Status, 'Validate from the list.');
        RequestsPage.Cancel.Invoke();
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Cancelled, Request.Status, 'Cancel from the list.');
        Clear(RequestsPage);
        Assert.AreEqual(0, CountTargetRows(), 'Nothing may be applied.');
    end;

    /// <summary>With only the read role, the list opens but Apply, Reject, Validate and Cancel are disabled.</summary>
    [Test]
    procedure Scenario_AC04_ReadRoleCannotDecide()
    var
        Request: Record "CSP Change Request ori";
        RequestsPage: TestPage "CSP Change Requests ori";
        RequestId: Guid;
    begin
        Initialize();
        RequestId := NewRequest(CreateJson(1));
        Request.Get(RequestId);
        LowerPermissions.SetExactPermissionSet('BIFROST CSPRead ori');
        LowerPermissions.AddPermissionSet('CSP Read Test ori');
        RequestsPage.OpenView();
        RequestsPage.GoToRecord(Request);
        Assert.IsFalse(RequestsPage.Apply.Enabled(), 'Apply is disabled for the read role.');
        Assert.IsFalse(RequestsPage.Reject.Enabled(), 'Reject is disabled for the read role.');
        Assert.IsFalse(RequestsPage.Validate.Enabled(), 'Validate is disabled for the read role.');
        Assert.IsFalse(RequestsPage.Cancel.Enabled(), 'Cancel is disabled for the read role.');
        RequestsPage.Close();
    end;

    [MessageHandler]
    procedure MessageHandler(Message: Text[1024])
    begin
    end;

    local procedure Initialize()
    var
        Target: Record "CSP Test Target Tst ori";
    begin
        PermissionsMock.Set('SUPER');
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        // Base Application event subscribers (the Change Log subscriber in codeunit 36951 on BC 28.5) run on every
        // request insert and need execute on Base Application objects; D365 READ adds that with read-only data.
        LowerPermissions.AddPermissionSet('D365 READ');
        // Tests in this codeunit share one transaction, and asserterror rolls back to the start of the test:
        // count target rows relative to the rows present when the test starts.
        TargetBaseline := Target.Count();
    end;

    local procedure VerifyValidateDryRun(LanguageId: Integer; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        PreviousLanguage: Integer;
        RequestId: Guid;
        ResultText: Text;
        Validated: Boolean;
    begin
        RequestId := NewRequest(CreateJson(1));
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Validated := Mgt.Validate(RequestId, TempLines, ResultText);
        GlobalLanguage(PreviousLanguage);
        Assert.IsTrue(Validated, 'The dry-run passes: ' + ResultText);
        Assert.IsTrue(ResultText.Contains(ExpectedText), 'Result text in the user language: ' + ResultText);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Validated, Request.Status, 'Status after validate.');
        Assert.AreEqual(1, TempLines.Count(), 'The preview lines are returned.');
        Assert.AreEqual(0, CountTargetRows(), 'The dry-run writes no target row.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'The dry-run never calls Apply.');
        Assert.AreEqual(1, CountAudit(RequestId, "CSP Audit Event ori"::Validated), 'One Validated audit row.');
    end;

    /// <summary>CSP#128 AC5: AccessControl steps in a bundle show the company scope with the CSP role only, in English.</summary>
    [Test]
    procedure Scenario_CSP128_Bundle_CompanyLine_1033()
    begin
        VerifyBundleCompanyLines(1033, 'Step 1: Company', 'Step 2: Company', 'All companies');
    end;

    /// <summary>CSP#128 AC5: AccessControl steps in a bundle show the company scope with the CSP role only, in Icelandic.</summary>
    [Test]
    procedure Scenario_CSP128_Bundle_CompanyLine_1039()
    begin
        VerifyBundleCompanyLines(1039, 'Skref 1: Fyrirtæki', 'Skref 2: Fyrirtæki', 'Öll fyrirtæki');
    end;

    local procedure VerifyBundleCompanyLines(LanguageId: Integer; FirstCaption: Text; SecondCaption: Text; AllCompanies: Text)
    var
        Request: Record "CSP Change Request ori";
        User: Record User;
        TempLines: Record "CSP Change Line ori" temporary;
        Steps: JsonArray;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // Story #128, AC5 | Time: None | Risk: None
        PermissionsMock.Set('SUPER');
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPTST' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        // The rest runs with the restricted CSP permission set.
        Initialize();
        Steps.Add(CreateAccessStep(User."User Security ID", CompanyName()));
        Steps.Add(CreateAccessStep(User."User Security ID", ''));
        Request.Get(Mgt.CreateBundle(Steps, 'Bundle', false, ConfirmUrl));
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Mgt.Describe(Request, TempLines);
        GlobalLanguage(SavedLanguage);
        TempLines.Reset();
        Assert.AreEqual(6, TempLines.Count(), 'Per step: the user, the permission set and the company.');
        TempLines.Get(3);
        Assert.AreEqual(FirstCaption, TempLines.Description, 'The company line of step 1.');
        Assert.AreEqual(CompanyName(), TempLines.Before, 'Step 1 before.');
        Assert.AreEqual(CompanyName(), TempLines.After, 'Step 1 covers one company.');
        TempLines.Get(6);
        Assert.AreEqual(SecondCaption, TempLines.Description, 'The company line of step 2.');
        Assert.AreEqual(AllCompanies, TempLines.Before, 'Step 2 before.');
        Assert.AreEqual(AllCompanies, TempLines.After, 'Step 2 covers all companies.');
    end;

    local procedure CreateAccessStep(UserSid: Guid; Company: Text) Result: JsonObject
    var
        Payload: JsonObject;
    begin
        Payload.Add('action', 'Add');
        Payload.Add('userSecurityId', Format(UserSid, 0, 4));
        Payload.Add('roleId', 'D365 BASIC');
        if Company <> '' then
            Payload.Add('companyName', Company);
        Result.Add('type', "CSP Change Type ori"::AccessControl.AsInteger());
        Result.Add('payload', Payload);
    end;

    local procedure NewValidatedRequest() RequestId: Guid
    var
        TempLines: Record "CSP Change Line ori" temporary;
        ResultText: Text;
    begin
        RequestId := NewRequest(CreateJson(1));
        Assert.IsTrue(Mgt.Validate(RequestId, TempLines, ResultText), 'Validate: ' + ResultText);
    end;

    local procedure NewRequest(Payload: JsonObject): Guid
    var
        ConfirmUrl: Text;
    begin
        State.Reset();
        exit(Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'Target', false, ConfirmUrl));
    end;

    local procedure NewBundle(FailStepTwo: Boolean): Guid
    var
        Steps: JsonArray;
        Payload: JsonObject;
        ConfirmUrl: Text;
    begin
        State.Reset();
        Steps.Add(CreateStep(CreateJson(1)));
        Payload := CreateJson(2);
        if FailStepTwo then
            Payload.Add('fail', true);
        Steps.Add(CreateStep(Payload));
        Steps.Add(CreateStep(CreateJson(3)));
        exit(Mgt.CreateBundle(Steps, 'Bundle', false, ConfirmUrl));
    end;

    local procedure CreateStep(Payload: JsonObject) Result: JsonObject
    begin
        Result.Add('type', "CSP Change Type ori"::TestChange.AsInteger());
        Result.Add('payload', Payload);
    end;

    local procedure CreateJson(Value: Integer) Result: JsonObject
    begin
        Result.Add('value', Value);
    end;

    local procedure CountTargetRows(): Integer
    var
        Target: Record "CSP Test Target Tst ori";
    begin
        exit(Target.Count() - TargetBaseline);
    end;

    local procedure CountAudit(RequestId: Guid; AuditEvent: Enum "CSP Audit Event ori"): Integer
    var
        Audit: Record "CSP Change Audit ori";
    begin
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", AuditEvent);
        exit(Audit.Count());
    end;

    local procedure AssertPageExecute(RoleId: Code[20]; Expected: Boolean)
    var
        ExpandedPermission: Record "Expanded Permission";
    begin
        ExpandedPermission.SetRange("Role ID", RoleId);
        ExpandedPermission.SetRange("Object Type", ExpandedPermission."Object Type"::Page);
        ExpandedPermission.SetRange("Object ID", Page::"CSP Change Requests ori");
        ExpandedPermission.SetRange("Execute Permission", ExpandedPermission."Execute Permission"::Yes);
        Assert.AreEqual(Expected, not ExpandedPermission.IsEmpty(), RoleId + ' execute CSP Change Requests');
    end;

    local procedure AssertTableData(RoleId: Code[20]; TableId: Integer; ExpectModify: Boolean; ExpectDelete: Boolean)
    var
        ExpandedPermission: Record "Expanded Permission";
    begin
        ExpandedPermission.SetRange("Role ID", RoleId);
        ExpandedPermission.SetRange("Object Type", ExpandedPermission."Object Type"::"Table Data");
        ExpandedPermission.SetRange("Object ID", TableId);
        ExpandedPermission.SetFilter("Modify Permission", '<>%1', ExpandedPermission."Modify Permission"::" ");
        Assert.AreEqual(ExpectModify, not ExpandedPermission.IsEmpty(), RoleId + ' modify ' + Format(TableId));
        ExpandedPermission.SetRange("Modify Permission");
        ExpandedPermission.SetFilter("Delete Permission", '<>%1', ExpandedPermission."Delete Permission"::" ");
        Assert.AreEqual(ExpectDelete, not ExpandedPermission.IsEmpty(), RoleId + ' delete ' + Format(TableId));
    end;
}

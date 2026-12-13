namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Issue 6: independent Dispatcher, count observation and real page action scenarios in both languages.</summary>
codeunit 98446 "CSP M365 Sync Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    var
        Assert: Codeunit "Library Assert";
        Mock: Codeunit "CSP M365 Sync Mock ori";
        Session: Codeunit "CSP M365 Sync Session ori";
        GateSession: Codeunit "CSP Gate Session ori";
        PermissionsMock: Codeunit "Permissions Mock";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Applier: Codeunit "CSP M365 Sync Applier ori";
        LastResponse: Text;

    /// <summary>AC01: GateRefusedError, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC01_GateRefusedError_EN()
    begin
        Verify(1, 1033);
    end;

    /// <summary>AC01: GateRefusedError, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC01_GateRefusedError_IS()
    begin
        Verify(1, 1039);
    end;

    /// <summary>AC02: GateRefusedNoRequest, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC02_GateRefusedNoRequest_EN()
    begin
        Verify(2, 1033);
    end;

    /// <summary>AC02: GateRefusedNoRequest, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC02_GateRefusedNoRequest_IS()
    begin
        Verify(2, 1039);
    end;

    /// <summary>AC03: OnPremRefusedError, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC03_OnPremRefusedError_EN()
    begin
        Verify(3, 1033);
    end;

    /// <summary>AC03: OnPremRefusedError, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC03_OnPremRefusedError_IS()
    begin
        Verify(3, 1039);
    end;

    /// <summary>AC04: OnPremNoRequest, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC04_OnPremNoRequest_EN()
    begin
        Verify(4, 1033);
    end;

    /// <summary>AC04: OnPremNoRequest, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC04_OnPremNoRequest_IS()
    begin
        Verify(4, 1039);
    end;

    /// <summary>AC06: StagesPendingRequest, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC06_StagesPendingRequest_EN()
    begin
        Verify(6, 1033);
    end;

    /// <summary>AC06: StagesPendingRequest, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC06_StagesPendingRequest_IS()
    begin
        Verify(6, 1039);
    end;

    /// <summary>AC07: Expiry24h, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC07_Expiry24h_EN()
    begin
        Verify(7, 1033);
    end;

    /// <summary>AC07: Expiry24h, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC07_Expiry24h_IS()
    begin
        Verify(7, 1039);
    end;

    /// <summary>AC08: ResponseFields, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC08_ResponseFields_EN()
    begin
        Verify(8, 1033);
    end;

    /// <summary>AC08: ResponseFields, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC08_ResponseFields_IS()
    begin
        Verify(8, 1039);
    end;

    /// <summary>AC09: NoPerUserLines, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC09_NoPerUserLines_EN()
    begin
        Verify(9, 1033);
    end;

    /// <summary>AC09: NoPerUserLines, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC09_NoPerUserLines_IS()
    begin
        Verify(9, 1039);
    end;

    /// <summary>AC10: StagingUserSnapshot, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC10_StagingUserSnapshot_EN()
    begin
        Verify(10, 1033);
    end;

    /// <summary>AC10: StagingUserSnapshot, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC10_StagingUserSnapshot_IS()
    begin
        Verify(10, 1039);
    end;

    /// <summary>AC11: StagingAccessControlSnapshot, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC11_StagingAccessControlSnapshot_EN()
    begin
        Verify(11, 1033);
    end;

    /// <summary>AC11: StagingAccessControlSnapshot, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC11_StagingAccessControlSnapshot_IS()
    begin
        Verify(11, 1039);
    end;

    /// <summary>AC12: StagingNoWizard, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC12_StagingNoWizard_EN()
    begin
        Verify(12, 1033);
    end;

    /// <summary>AC12: StagingNoWizard, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC12_StagingNoWizard_IS()
    begin
        Verify(12, 1039);
    end;

    /// <summary>AC14: CountsChangedApplied, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC14_CountsChangedApplied_EN()
    begin
        Verify(14, 1033);
    end;

    /// <summary>AC14: CountsChangedApplied, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC14_CountsChangedApplied_IS()
    begin
        Verify(14, 1039);
    end;

    /// <summary>AC15: AppliedCountsPersisted, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC15_AppliedCountsPersisted_EN()
    begin
        Verify(15, 1033);
    end;

    /// <summary>AC15: AppliedCountsPersisted, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC15_AppliedCountsPersisted_IS()
    begin
        Verify(15, 1039);
    end;

    /// <summary>AC16: AppliedActorPersisted, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC16_AppliedActorPersisted_EN()
    begin
        Verify(16, 1033);
    end;

    /// <summary>AC16: AppliedActorPersisted, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC16_AppliedActorPersisted_IS()
    begin
        Verify(16, 1039);
    end;

    /// <summary>AC17: AppliedAuditCounts, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC17_AppliedAuditCounts_EN()
    begin
        Verify(17, 1033);
    end;

    /// <summary>AC17: AppliedAuditCounts, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC17_AppliedAuditCounts_IS()
    begin
        Verify(17, 1039);
    end;

    /// <summary>AC18: NoChangeStaysPending, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC18_NoChangeStaysPending_EN()
    begin
        Verify(18, 1033);
    end;

    /// <summary>AC18: NoChangeStaysPending, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC18_NoChangeStaysPending_IS()
    begin
        Verify(18, 1039);
    end;

    /// <summary>AC19: NoChangeCountsPersisted, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC19_NoChangeCountsPersisted_EN()
    begin
        Verify(19, 1033);
    end;

    /// <summary>AC19: NoChangeCountsPersisted, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC19_NoChangeCountsPersisted_IS()
    begin
        Verify(19, 1039);
    end;

    /// <summary>AC20: NoChangeAuditCounts, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC20_NoChangeAuditCounts_EN()
    begin
        Verify(20, 1033);
    end;

    /// <summary>AC20: NoChangeAuditCounts, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC20_NoChangeAuditCounts_IS()
    begin
        Verify(20, 1039);
    end;

    /// <summary>AC21: WizardErrorStaysPending, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC21_WizardErrorStaysPending_EN()
    begin
        Verify(21, 1033);
    end;

    /// <summary>AC21: WizardErrorStaysPending, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC21_WizardErrorStaysPending_IS()
    begin
        Verify(21, 1039);
    end;

    /// <summary>AC22: WizardErrorAudit, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC22_WizardErrorAudit_EN()
    begin
        Verify(22, 1033);
    end;

    /// <summary>AC22: WizardErrorAudit, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC22_WizardErrorAudit_IS()
    begin
        Verify(22, 1039);
    end;

    /// <summary>AC23: BeforeCountsNoWizard, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC23_BeforeCountsNoWizard_EN()
    begin
        Verify(23, 1033);
    end;

    /// <summary>AC23: BeforeCountsNoWizard, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC23_BeforeCountsNoWizard_IS()
    begin
        Verify(23, 1039);
    end;

    /// <summary>AC24: BeforeCountsPersisted, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC24_BeforeCountsPersisted_EN()
    begin
        Verify(24, 1033);
    end;

    /// <summary>AC24: BeforeCountsPersisted, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC24_BeforeCountsPersisted_IS()
    begin
        Verify(24, 1039);
    end;

    /// <summary>AC25: AfterCountsStaysPending, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC25_AfterCountsStaysPending_EN()
    begin
        Verify(25, 1033);
    end;

    /// <summary>AC25: AfterCountsStaysPending, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC25_AfterCountsStaysPending_IS()
    begin
        Verify(25, 1039);
    end;

    /// <summary>AC26: AfterCountsResultText, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC26_AfterCountsResultText_EN()
    begin
        Verify(26, 1033);
    end;

    /// <summary>AC26: AfterCountsResultText, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC26_AfterCountsResultText_IS()
    begin
        Verify(26, 1039);
    end;

    /// <summary>AC27: AfterCountsPersisted, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC27_AfterCountsPersisted_EN()
    begin
        Verify(27, 1033);
    end;

    /// <summary>AC27: AfterCountsPersisted, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC27_AfterCountsPersisted_IS()
    begin
        Verify(27, 1039);
    end;

    /// <summary>AC28: StaleExpired, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC28_StaleExpired_EN()
    begin
        Verify(28, 1033);
    end;

    /// <summary>AC28: StaleExpired, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC28_StaleExpired_IS()
    begin
        Verify(28, 1039);
    end;

    /// <summary>AC29: StaleNoWizard, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC29_StaleNoWizard_EN()
    begin
        Verify(29, 1033);
    end;

    /// <summary>AC29: StaleNoWizard, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC29_StaleNoWizard_IS()
    begin
        Verify(29, 1039);
    end;

    /// <summary>AC30: CancelStatus, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC30_CancelStatus_EN()
    begin
        Verify(30, 1033);
    end;

    /// <summary>AC30: CancelStatus, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC30_CancelStatus_IS()
    begin
        Verify(30, 1039);
    end;

    /// <summary>AC31: CancelledNoWizard, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC31_CancelledNoWizard_EN()
    begin
        Verify(31, 1033);
    end;

    /// <summary>AC31: CancelledNoWizard, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC31_CancelledNoWizard_IS()
    begin
        Verify(31, 1039);
    end;

    /// <summary>AC32: GenericConfirmNoWizard, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC32_GenericConfirmNoWizard_EN()
    begin
        Verify(32, 1033);
    end;

    /// <summary>AC32: GenericConfirmNoWizard, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC32_GenericConfirmNoWizard_IS()
    begin
        Verify(32, 1039);
    end;

    /// <summary>AC33: GenericConfirmPending, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC33_GenericConfirmPending_EN()
    begin
        Verify(33, 1033);
    end;

    /// <summary>AC33: GenericConfirmPending, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC33_GenericConfirmPending_IS()
    begin
        Verify(33, 1039);
    end;

    /// <summary>AC34: ListApplyRunsWizard, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    [HandlerFunctions('AcceptMessage')]
    procedure Scenario_AC34_ListApplyRunsWizard_EN()
    begin
        Verify(34, 1033);
    end;

    /// <summary>AC34: ListApplyRunsWizard, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    [HandlerFunctions('AcceptMessage')]
    procedure Scenario_AC34_ListApplyRunsWizard_IS()
    begin
        Verify(34, 1039);
    end;

    /// <summary>AC35: ConfirmPageApplyRunsWizard, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    [HandlerFunctions('AcceptMessage')]
    procedure Scenario_AC35_ConfirmPageApplyRunsWizard_EN()
    begin
        Verify(35, 1033);
    end;

    /// <summary>AC35: ConfirmPageApplyRunsWizard, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    [HandlerFunctions('AcceptMessage')]
    procedure Scenario_AC35_ConfirmPageApplyRunsWizard_IS()
    begin
        Verify(35, 1039);
    end;

    /// <summary>AC38: NoChangeActorPersisted, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC38_NoChangeActorPersisted_EN()
    begin
        Verify(38, 1033);
    end;

    /// <summary>AC38: NoChangeActorPersisted, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC38_NoChangeActorPersisted_IS()
    begin
        Verify(38, 1039);
    end;

    /// <summary>AC39: BeforeCountsPending, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC39_BeforeCountsPending_EN()
    begin
        Verify(39, 1033);
    end;

    /// <summary>AC39: BeforeCountsPending, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC39_BeforeCountsPending_IS()
    begin
        Verify(39, 1039);
    end;

    /// <summary>AC40: WizardErrorRequestCounts, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC40_WizardErrorRequestCounts_EN()
    begin
        Verify(40, 1033);
    end;

    /// <summary>AC40: WizardErrorRequestCounts, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC40_WizardErrorRequestCounts_IS()
    begin
        Verify(40, 1039);
    end;

    /// <summary>AC41: WizardErrorRequestCountsUnavailable, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC41_WizardErrorRequestCountsUnavailable_EN()
    begin
        Verify(41, 1033);
    end;

    /// <summary>AC41: WizardErrorRequestCountsUnavailable, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC41_WizardErrorRequestCountsUnavailable_IS()
    begin
        Verify(41, 1039);
    end;

    /// <summary>AC42: WizardErrorAuditCounts, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC42_WizardErrorAuditCounts_EN()
    begin
        Verify(42, 1033);
    end;

    /// <summary>AC42: WizardErrorAuditCounts, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC42_WizardErrorAuditCounts_IS()
    begin
        Verify(42, 1039);
    end;

    /// <summary>AC43: WizardErrorAuditCountsUnavailable, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC43_WizardErrorAuditCountsUnavailable_EN()
    begin
        Verify(43, 1033);
    end;

    /// <summary>AC43: WizardErrorAuditCountsUnavailable, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC43_WizardErrorAuditCountsUnavailable_IS()
    begin
        Verify(43, 1039);
    end;

    /// <summary>AC44: AfterReadFailureAuditCounts, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC44_AfterReadFailureAuditCounts_EN()
    begin
        Verify(44, 1033);
    end;

    /// <summary>AC44: AfterReadFailureAuditCounts, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC44_AfterReadFailureAuditCounts_IS()
    begin
        Verify(44, 1039);
    end;

    /// <summary>AC45: BeforeReadFailureAuditCounts, LCID 1033; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC45_BeforeReadFailureAuditCounts_EN()
    begin
        Verify(45, 1033);
    end;

    /// <summary>AC45: BeforeReadFailureAuditCounts, LCID 1039; independent fixture and assertion.</summary>
    [Test]
    procedure Scenario_AC45_BeforeReadFailureAuditCounts_IS()
    begin
        Verify(45, 1039);
    end;

    /// <summary>CSP#104 AC09. Replaying the empty example in the mocked online context stages Pending and opens no wizard. Language 1033.</summary>
    [Test]
    procedure Scenario_AC09_M365Online1033()
    begin
        VerifyPublishedM365(1033, true);
    end;

    /// <summary>CSP#104 AC09. Replaying the empty example in the mocked online context stages Pending and opens no wizard. Language 1039.</summary>
    [Test]
    procedure Scenario_AC09_M365Online1039()
    begin
        VerifyPublishedM365(1039, true);
    end;

    /// <summary>CSP#104 AC10. Replaying the empty example on-premises returns PreconditionFailed. Language 1033.</summary>
    [Test]
    procedure Scenario_AC10_M365OnPrem1033()
    begin
        VerifyPublishedM365(1033, false);
    end;

    /// <summary>CSP#104 AC10. Replaying the empty example on-premises returns PreconditionFailed. Language 1039.</summary>
    [Test]
    procedure Scenario_AC10_M365OnPrem1039()
    begin
        VerifyPublishedM365(1039, false);
    end;

    /// <summary>CSP#104 AC11. The on-premises example does not create a change request. Language 1033.</summary>
    [Test]
    procedure Scenario_AC11_M365NoWrite1033()
    begin
        VerifyPublishedM365(1033, false);
    end;

    /// <summary>CSP#104 AC11. The on-premises example does not create a change request. Language 1039.</summary>
    [Test]
    procedure Scenario_AC11_M365NoWrite1039()
    begin
        VerifyPublishedM365(1039, false);
    end;

    local procedure Verify(Scenario: Integer; LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        UserRecord: Record User;
        AccessControl: Record "Access Control";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ListPage: TestPage "CSP Change Requests ori";
        ConfirmPage: TestPage "CSP Change Confirm ori";
        Response: JsonObject;
        Data: JsonObject;
        RequestId: Guid;
        Outcome: Text;
        BeforeSnapshot: Text;
        InitialCount: Integer;
        PreviousLanguage: Integer;
    begin
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        GateSession.UseSignedInUser();
        Session.Reset();
        Mock.Configure(true, false, false, false, false);
        Session.Set(Mock);
        Request.SetRange(Type, Request.Type::UserSyncM365);
        InitialCount := Request.Count();
        if Scenario in [1, 2] then begin
            GateSession.Set(CreateGuid());
            LowerPermissions.SetExactPermissionSet('CSP User Exec ori');
            LowerPermissions.AddPermissionSet('BIFROST Full ori');
            LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        end;
        if Scenario in [3, 4] then
            Mock.Configure(false, false, false, false, false);
        if Scenario = 10 then
            BeforeSnapshot := Snapshot(UserRecord.RecordId().TableNo());
        if Scenario = 11 then
            BeforeSnapshot := Snapshot(AccessControl.RecordId().TableNo());
        Response := Dispatch(LanguageId);
        if Scenario in [1, 2] then
            PermissionsMock.Set('SUPER');
        if Scenario in [1, 2, 3, 4] then
            case Scenario of
                1: Assert.AreEqual('PermissionDenied', Value(Response, 'code'), LastResponse);
                2: Assert.AreEqual(InitialCount, Request.Count(), 'Gate refusal stages nothing.');
                3: Assert.AreEqual('PreconditionFailed', Value(Response, 'code'), LastResponse);
                4: Assert.AreEqual(InitialCount, Request.Count(), 'On-prem refusal stages nothing.');
            end
        else begin
            Assert.AreEqual('Success', Value(Response, 'status'), LastResponse);
            Data := Response;
            Evaluate(RequestId, Value(Data, 'requestId'));
            Request.Get(RequestId);
            case Scenario of
                6: begin
                    Assert.AreEqual(InitialCount + 1, Request.Count(), 'Exactly one request.');
                    Assert.AreEqual(Request.Type::UserSyncM365, Request.Type, 'Correct kind.');
                    Assert.AreEqual(Request.Status::Pending, Request.Status, 'Staged.');
                end;
                7: Assert.AreEqual(Request."Requested At" + 86400000, Request."Expires At", '24 hour expiry.');
                8: Assert.IsTrue(Data.Contains('requestId') and Data.Contains('requestStatus') and Data.Contains('confirmUrl') and Data.Contains('expiresAt'), 'Response contract.');
                9: Assert.AreEqual(5, Data.Keys().Count(), 'Only response contract and standard status, no per-user details. ' + LastResponse);
                10: Assert.AreEqual(BeforeSnapshot, Snapshot(Database::User), 'Every user field unchanged.');
                11: Assert.AreEqual(BeforeSnapshot, Snapshot(Database::"Access Control"), 'Every assignment unchanged.');
                12: Assert.AreEqual(0, Mock.WizardRuns(), 'Staging cannot open wizard.');
                else begin
                    Mock.Configure(true, Scenario in [23, 24, 39, 45], Scenario in [25, 26, 27, 41, 43, 44], Scenario in [21, 22, 40, 41, 42, 43], Scenario in [18, 19, 20, 38]);
                    if Scenario in [28, 29] then begin
                        Request."Expires At" := CurrentDateTime() - 60000;
                        Request.Modify();
                    end;
                    if Scenario in [30, 31] then
                        Mgt.Cancel(RequestId, Outcome);
                    if Scenario in [32, 33] then
                        Mgt.Confirm(RequestId, Outcome)
                    else
                        if Scenario = 34 then begin
                            Request.SetRecFilter();
                            ListPage.Trap();
                            Page.Run(Page::"CSP Change Requests ori", Request);
                            ListPage.Apply.Invoke();
                            Clear(ListPage);
                        end else
                            if Scenario = 35 then begin
                                Request.SetRecFilter();
                                ConfirmPage.Trap();
                                Page.Run(Page::"CSP Change Confirm ori", Request);
                                ConfirmPage.Apply.Invoke();
                                Clear(ConfirmPage);
                            end else
                                if Scenario <> 30 then
                                    Applier.ApplyFromWizard(RequestId, Outcome);
                    Request.Get(RequestId);
                    case Scenario of
                        14: Assert.AreEqual(Request.Status::Applied, Request.Status, 'Changed readable counts prove application.');
                        15: AssertCounts(Request, 10, 8, 12, 10);
                        16, 38: Assert.AreEqual(UserId(), Request."Last Apply By", 'Actor persisted.');
                        17, 20, 42, 43, 44, 45: begin
                            Audit.SetRange("Request Id", RequestId);
                            Audit.SetRange("Audit Event", Audit."Audit Event"::Changed);
                            Assert.AreEqual(1, Audit.Count(), 'One count observation for this attempt.');
                            Audit.FindFirst();
                            if Scenario = 45 then
                                Assert.AreEqual('total unavailable, enabled unavailable', Audit."Before Value", 'Unavailable before snapshot.')
                            else
                                Assert.AreEqual('total 10, enabled 8', Audit."Before Value", 'Before snapshot.');
                            case Scenario of
                                17: Assert.AreEqual('total 12, enabled 10', Audit."After Value", 'Changed after snapshot.');
                                20: Assert.AreEqual('total 10, enabled 8', Audit."After Value", 'Equal after snapshot.');
                                42: Assert.AreEqual('total 11, enabled 9', Audit."After Value", 'Partial wizard change.');
                                else Assert.AreEqual('total unavailable, enabled unavailable', Audit."After Value", 'Unavailable after snapshot.');
                            end;
                        end;
                        18, 21, 25, 33, 39: Assert.AreEqual(Request.Status::Pending, Request.Status, 'Retryable Pending outcome.');
                        19: AssertCounts(Request, 10, 8, 10, 8);
                        22: begin
                            Audit.SetRange("Request Id", RequestId);
                            Audit.SetRange("Audit Event", Audit."Audit Event"::Refused);
                            Audit.FindLast();
                            Assert.IsTrue(StrPos(Audit.Detail, 'X wizard failed') > 0, 'Wizard error audited.');
                        end;
                        23, 29, 31, 32: Assert.AreEqual(0, Mock.WizardRuns(), 'No wizard permitted.');
                        24: AssertCounts(Request, -1, -1, -1, -1);
                        26: Assert.IsTrue((StrPos(Request."Result Text", 'not rolled back') > 0) or (StrPos(Request."Result Text", 'ekki snúið við') > 0), 'No rollback warning.');
                        27, 41: AssertCounts(Request, 10, 8, -1, -1);
                        28: Assert.AreEqual(Request.Status::Expired, Request.Status, 'Expired request refused.');
                        30: Assert.AreEqual(Request.Status::Cancelled, Request.Status, 'Requester cancelled.');
                        34, 35: begin
                            Assert.AreEqual(1, Mock.WizardRuns(), 'Actual page action invokes seam.');
                            Assert.AreEqual(Request.Status::Applied, Request.Status, 'The targeted fixture was applied.');
                        end;
                        40: AssertCounts(Request, 10, 8, 11, 9);
                    end;
                end;
            end;
        end;
        Session.Reset();
        GateSession.UseSignedInUser();
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure AssertCounts(Request: Record "CSP Change Request ori"; BeforeTotal: Integer; BeforeEnabled: Integer; AfterTotal: Integer; AfterEnabled: Integer)
    begin
        Assert.AreEqual(BeforeTotal, Request."Users Before Total", 'Before total.');
        Assert.AreEqual(BeforeEnabled, Request."Users Before Enabled", 'Before enabled.');
        Assert.AreEqual(AfterTotal, Request."Users After Total", 'After total.');
        Assert.AreEqual(AfterEnabled, Request."Users After Enabled", 'After enabled.');
    end;

    local procedure VerifyPublishedM365(LanguageId: Integer; Online: Boolean)
    var
        Request: Record "CSP Change Request ori";
        Example: JsonObject;
        Response: JsonObject;
        PreviousLanguage: Integer;
        Before: Integer;
        ExampleText: Text;
    begin
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        GateSession.UseSignedInUser();
        AssignCspRole();
        Session.Reset();
        Mock.Configure(Online, false, false, false, false);
        Session.Set(Mock);
        Request.SetRange(Type, Request.Type::UserSyncM365);
        Before := Request.Count();
        Example := PublishedExampleRequest(LanguageId);
        Assert.AreEqual(0, Example.Keys().Count(), 'The M365 example data is an empty object.');
        Example.WriteTo(ExampleText);
        Response := DispatchText("Message Type ori"::"CSP.Users.SyncFromM365", LanguageId, ExampleText);
        if Online then begin
            Assert.AreEqual('Success', Value(Response, 'status'), LastResponse);
            Assert.AreEqual('Pending', Value(Response, 'requestStatus'), LastResponse);
            Assert.AreEqual(0, Mock.WizardRuns(), 'Preparation must not open the wizard.');
            Assert.AreEqual(Before + 1, Request.Count(), 'Online preparation stages one request inside the test transaction.');
            RemoveStagedRequest(Value(Response, 'requestId'));
        end else begin
            Assert.AreEqual('PreconditionFailed', Value(Response, 'code'), LastResponse);
            Assert.AreEqual('', Value(Response, 'parameter'), LastResponse);
            Assert.AreEqual(Before, Request.Count(), 'On-premises preparation writes no change request.');
        end;
        Session.Reset();
        GateSession.UseSignedInUser();
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure PublishedExampleRequest(LanguageId: Integer) Request: JsonObject
    var
        HelpRequest: JsonObject;
        Types: JsonArray;
        Chapters: JsonArray;
        Response: JsonObject;
        ResultToken: JsonToken;
        RowToken: JsonToken;
        ExamplesToken: JsonToken;
        ExampleToken: JsonToken;
        RequestToken: JsonToken;
        HelpText: Text;
    begin
        Types.Add('CSP.Users.SyncFromM365');
        Chapters.Add('examples');
        HelpRequest.Add('messageTypes', Types);
        HelpRequest.Add('chapters', Chapters);
        HelpRequest.WriteTo(HelpText);
        Response := DispatchText("Message Type ori"::"Help.Implementation.Get", LanguageId, HelpText);
        Assert.AreEqual('Success', Value(Response, 'status'), LastResponse);
        Assert.IsTrue(Response.Get('result', ResultToken), LastResponse);
        Assert.IsTrue(ResultToken.AsArray().Get(0, RowToken), LastResponse);
        Assert.IsTrue(RowToken.AsObject().Get('examples', ExamplesToken), LastResponse);
        Assert.IsTrue(ExamplesToken.AsArray().Get(0, ExampleToken), LastResponse);
        Assert.IsTrue(ExampleToken.AsObject().Get('request', RequestToken), LastResponse);
        Assert.IsTrue(RequestToken.IsObject(), 'The published request must be a JSON object. ' + LastResponse);
        Request := RequestToken.AsObject();
    end;

    local procedure RemoveStagedRequest(RequestIdText: Text)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        RequestId: Guid;
        Outcome: Text;
    begin
        if not Evaluate(RequestId, RequestIdText) then
            exit;
        Mgt.Cancel(RequestId, Outcome);
        Audit.SetRange("Request Id", RequestId);
        Audit.DeleteAll();
        if Request.Get(RequestId) then
            Request.Delete();
    end;

    local procedure AssignCspRole()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'BIFROST CSP ori');
        if not AccessControl.IsEmpty() then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := 'BIFROST CSP ori';
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure DispatchText(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseStream: InStream;
        ContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseBlob, ContentType, ResponseTime, true);
        ResponseBlob.CreateInStream(ResponseStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseStream);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'JSON response.');
    end;

    local procedure Dispatch(LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseStream: InStream;
        ContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
    begin
        RequestContent.AddText('{}');
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.Users.SyncFromM365", "Message Version ori"::"1.0", '', '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseBlob, ContentType, ResponseTime, true);
        ResponseBlob.CreateInStream(ResponseStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseStream);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'JSON response.');
    end;

    local procedure Value(Data: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if Data.Get(Name, Token) then
            exit(Token.AsValue().AsText());
        exit('');
    end;

    local procedure Snapshot(TableNo: Integer): Text
    var
        Records: RecordRef;
        Field: FieldRef;
        Values: TextBuilder;
        Index: Integer;
    begin
        Records.Open(TableNo);
        Records.ReadIsolation := IsolationLevel::ReadCommitted;
        if Records.FindSet() then
            repeat
                for Index := 1 to Records.FieldCount() do begin
                    Field := Records.FieldIndex(Index);
                    if Field.Class = FieldClass::Normal then begin
                        Values.Append(Format(Field.Number(), 0, 9));
                        Values.Append('=');
                        Values.Append(Format(Field.Value(), 0, 9));
                        Values.Append('|');
                    end;
                end;
            until Records.Next() = 0;
        Records.Close();
        exit(Values.ToText());
    end;

    /// <summary>Handles the outcome notification from the real Apply action.</summary>
    [MessageHandler]
    procedure AcceptMessage(MessageText: Text[1024])
    begin
    end;
}

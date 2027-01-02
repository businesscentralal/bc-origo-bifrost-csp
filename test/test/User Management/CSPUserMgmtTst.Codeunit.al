namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests of the user management change types and the CSP.Users.Prepare message type.</summary>
codeunit 98431 "CSP User Mgmt Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        LastResponse: Text;
        BorrowedSeatUser: Guid;

    /// <summary>Disabling an enabled user applies after the confirmation, not before.</summary>
    [Test]
    procedure Scenario_AC01_State_Disable_Applies()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser(true);
        RequestId := PrepareState(UserSid, 'Disabled');
        Assert.IsTrue(IsEnabled(UserSid), 'Nothing applies before the confirmation.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(IsEnabled(UserSid), 'The user must be disabled.');
        RestoreBorrowedSeat();
    end;

    /// <summary>Enabling a disabled user applies.</summary>
    [Test]
    procedure Scenario_AC01_State_Enable_Applies()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser(false);
        FreeFullUserSeat(UserSid);
        RequestId := PrepareState(UserSid, 'Enabled');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsTrue(IsEnabled(UserSid), 'The user must be enabled.');
        ReleaseEnabledUser(UserSid);
    end;

    /// <summary>Enabling still applies after every remaining full-user seat has been taken.</summary>
    [Test]
    procedure Scenario_AC01_State_Enable_WhenSeatsAreFull()
    var
        DonorSid: Guid;
        UserSid: Guid;
        FreedSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        DisableOwnEnabledUsers();
        DonorSid := NewUser(true);
        UserSid := NewUser(false);
        FreedSid := FreeFullUserSeat(UserSid);
        Assert.AreEqual(DonorSid, FreedSid, 'The fixture user must give up the full-user seat.');
        Assert.IsFalse(IsEnabled(DonorSid), 'The donor must be disabled before the new user is enabled.');
        RequestId := PrepareState(UserSid, 'Enabled');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply when a seat is freed: ' + ResultText);
        Assert.IsTrue(IsEnabled(UserSid), 'The user must be enabled.');
        DisableUser(UserSid);
        RestoreBorrowedSeat();
    end;

    /// <summary>The preview shows the state before and after.</summary>
    [Test]
    procedure Scenario_AC01_State_Describe_ShowsBeforeAfter()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        UserSid: Guid;
        RequestId: Guid;
    begin
        Initialize();
        UserSid := NewUser(true);
        RequestId := PrepareState(UserSid, 'Disabled');
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Before, 'Enabled');
        TempLines.SetRange(After, 'Disabled');
        Assert.AreEqual(1, TempLines.Count(), 'The preview must show Enabled to Disabled once.');
        ReleaseEnabledUser(UserSid);
    end;

    /// <summary>A change of state after the request was prepared makes the confirmation fail.</summary>
    [Test]
    procedure Scenario_AC01_State_StaleFingerprint_Refused()
    var
        Request: Record "CSP Change Request ori";
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser(true);
        RequestId := PrepareState(UserSid, 'Disabled');
        SetState(UserSid, false);
        SetState(UserSid, true);
        AssignRole(UserSid, 'SUPER');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A stale request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a stale request.');
        ReleaseEnabledUser(UserSid);
    end;

    /// <summary>A confirmer without permission to change users is refused and nothing is applied.</summary>
    [Test]
    procedure Scenario_AC01_State_ConfirmerWithoutPermission_Refused()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser(true);
        RequestId := PrepareState(UserSid, 'Disabled');
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without permission must be refused.');
        PermissionsMock.Set('SUPER');
        Assert.IsTrue(IsEnabled(UserSid), 'Nothing may be applied.');
        ReleaseEnabledUser(UserSid);
    end;

    /// <summary>The last enabled SUPER user cannot be disabled.</summary>
    [Test]
    procedure Scenario_AC02_State_LastSuper_Refused()
    var
        UserSid: Guid;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        DeleteSupers();
        UserSid := NewUser(true);
        AssignRole(UserSid, 'SUPER');
        asserterror Mgt.Create("CSP Change Type ori"::UserState, StatePayload(UserSid, 'Disabled'), 'x', ConfirmUrl);
        Assert.ExpectedError('The last enabled SUPER user cannot be disabled.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Disabling the calling user's own account needs an explicit acknowledgement and shows a warning.</summary>
    [Test]
    procedure Scenario_AC02_State_SelfDisable_NeedsAcknowledgement()
    begin
        Initialize();
        AssertSelfDisableNeedsAcknowledgement();
    end;

    /// <summary>Own-account acknowledgement still applies when the caller starts as the only enabled SUPER user.</summary>
    [Test]
    procedure Scenario_AC02_State_SelfDisable_WhenCallerIsOnlySuper()
    var
        Helper: Codeunit "CSP User Helper ori";
        DisabledSupers: List of [Guid];
    begin
        Initialize();
        if not Helper.IsSuperUser(UserSecurityId()) then
            AssignRole(UserSecurityId(), 'SUPER');
        DisableOtherEnabledSupers(DisabledSupers);
        AssertSelfDisableNeedsAcknowledgement();
        ReenableUsers(DisabledSupers);
        RestoreBorrowedSeat();
    end;

    /// <summary>An invalid state is refused.</summary>
    [Test]
    procedure Scenario_AC01_State_InvalidState_Refused()
    var
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        asserterror Mgt.Create("CSP Change Type ori"::UserState, StatePayload(NewUser(false), 'Sleeping'), 'x', ConfirmUrl);
        Assert.ExpectedError('The state must be Enabled or Disabled.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A settings change applies after the confirmation and the preview shows before and after.</summary>
    [Test]
    procedure Scenario_AC01_Settings_Applies()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        User: Record User;
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser(false);
        RequestId := PrepareSettings(UserSid, 'Test Person ori');
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Description, 'fullName');
        TempLines.FindFirst();
        Assert.AreEqual('Test Person ori', TempLines.After, 'The preview must show the new full name.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        User.Get(UserSid);
        Assert.AreEqual('Test Person ori', User."Full Name", 'The full name must be changed.');
    end;

    /// <summary>A settings request that changes nothing, or names nothing, is refused.</summary>
    [Test]
    procedure Scenario_AC01_Settings_NothingToChange_Refused()
    var
        Payload: JsonObject;
        ConfirmUrl: Text;
        UserSid: Guid;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        UserSid := NewUser(false);
        Payload.Add('userSecurityId', Format(UserSid, 0, 4));
        asserterror Mgt.Create("CSP Change Type ori"::UserSettings, Payload, 'x', ConfirmUrl);
        Assert.ExpectedError('The payload must contain at least one setting to change.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A settings request is stale when the setting changed after the preparation.</summary>
    [Test]
    procedure Scenario_AC01_Settings_StaleFingerprint_Refused()
    var
        User: Record User;
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser(false);
        RequestId := PrepareSettings(UserSid, 'Test Person ori');
        User.Get(UserSid);
        User."Full Name" := 'Someone Else';
        User.Modify();
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A stale request must be refused.');
    end;

    /// <summary>A settings confirmer without permission is refused.</summary>
    [Test]
    procedure Scenario_AC01_Settings_ConfirmerWithoutPermission_Refused()
    var
        User: Record User;
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser(false);
        RequestId := PrepareSettings(UserSid, 'Test Person ori');
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without permission must be refused.');
        PermissionsMock.Set('SUPER');
        User.Get(UserSid);
        Assert.AreEqual('', User."Full Name", 'Nothing may be applied.');
    end;

    /// <summary>The copy preview lists exactly what will be copied and applying twice is refused.</summary>
    [Test]
    procedure Scenario_AC03_Copy_PreviewApplyAndTwice()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Target: Guid;
        Template: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'D365 BASIC');
        AssignRole(Template, 'D365 READ');
        AssignRole(Target, 'D365 BASIC');
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(Target, Template), 'x', ConfirmUrl);
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetFilter(Description, 'Permission set*');
        Assert.AreEqual(1, TempLines.Count(), 'Only the missing permission set may be listed.');
        TempLines.FindFirst();
        Assert.IsTrue(TempLines.Description.Contains('D365 READ'), 'The missing set must be D365 READ.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsTrue(HasRole(Target, 'D365 READ'), 'The permission set must be copied.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'Applying twice must be refused.');
        asserterror Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(Target, Template), 'x', ConfirmUrl);
        Assert.ExpectedError('Nothing would be copied.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>The same user as template and target is refused.</summary>
    [Test]
    procedure Scenario_AC03_Copy_SameUser_Refused()
    var
        UserSid: Guid;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        UserSid := NewUser(false);
        asserterror Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(UserSid, UserSid), 'x', ConfirmUrl);
        Assert.ExpectedError('must be different');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A copy request is stale when the target changed after the preparation.</summary>
    [Test]
    procedure Scenario_AC03_Copy_StaleFingerprint_Refused()
    var
        Target: Guid;
        Template: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Initialize();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'D365 BASIC');
        AssignRole(Template, 'D365 READ');
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(Target, Template), 'x', ConfirmUrl);
        AssignRole(Target, 'D365 BASIC');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A stale request must be refused.');
    end;

    /// <summary>Swapping a template permission set for SUPER changes the fingerprint, so the requester cannot confirm a privileged grant that four eyes did not cover.</summary>
    [Test]
    procedure Scenario_AC03_Copy_SwappedSuper_StaleFingerprint()
    var
        Request: Record "CSP Change Request ori";
        AccessControl: Record "Access Control";
        CopyApplier: Codeunit "CSP User Copy Applier ori";
        Target: Guid;
        Template: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Initialize();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'D365 BASIC');
        AssignRole(Template, 'D365 READ');
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(Target, Template), 'x', ConfirmUrl);
        Request.Get(RequestId);
        Assert.IsFalse(Request."Require Different Confirmer", 'A copy without SUPER does not require four eyes.');
        Assert.IsTrue(Request.Fingerprint.Contains('D365 READ'), 'The fingerprint must list the missing permission set.');
        Assert.IsTrue(Request.Fingerprint.Contains('D365 BASIC'), 'The fingerprint must list every missing permission set.');
        AccessControl.SetRange("User Security ID", Template);
        AccessControl.SetRange("Role ID", 'D365 READ');
        AccessControl.DeleteAll(false);
        AssignRole(Template, 'SUPER');
        Assert.AreNotEqual(Request.Fingerprint, CopyApplier.Fingerprint(Request), 'A swap that keeps the same count must change the fingerprint.');
        Assert.IsTrue(CopyApplier.Fingerprint(Request).Contains('SUPER'), 'The new fingerprint must list SUPER.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'The requester must not confirm the swapped SUPER grant.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'A stale copy is failed. ' + ResultText);
        Assert.IsFalse(HasRole(Target, 'SUPER'), 'SUPER must not be copied.');
        Assert.IsFalse(HasRole(Target, 'D365 BASIC'), 'Nothing may be copied from a stale request.');
    end;

    /// <summary>Changing a template setting value after prepare makes the copy request stale.</summary>
    [Test]
    procedure Scenario_AC03_Copy_ChangedSetting_StaleFingerprint()
    var
        Request: Record "CSP Change Request ori";
        UserPersonalization: Record "User Personalization";
        CopyApplier: Codeunit "CSP User Copy Applier ori";
        Target: Guid;
        Template: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Initialize();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'D365 BASIC');
        SetLanguage(Template, 1033);
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(Target, Template), 'x', ConfirmUrl);
        Request.Get(RequestId);
        Assert.IsTrue(Request.Fingerprint.Contains('languageId'), 'The fingerprint must name the setting that would be copied.');
        Assert.IsTrue(Request.Fingerprint.Contains('1033'), 'The fingerprint must contain the setting value.');
        SetLanguage(Template, 1039);
        Assert.AreNotEqual(Request.Fingerprint, CopyApplier.Fingerprint(Request), 'A changed setting value must change the fingerprint.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A copy with a changed setting must be refused.');
        Assert.IsFalse(UserPersonalization.Get(Target), 'The target settings must stay unchanged.');
    end;

    /// <summary>A copy confirmer without permission is refused.</summary>
    [Test]
    procedure Scenario_AC03_Copy_ConfirmerWithoutPermission_Refused()
    var
        Target: Guid;
        Template: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Initialize();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'D365 BASIC');
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(Target, Template), 'x', ConfirmUrl);
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without permission must be refused.');
        PermissionsMock.Set('SUPER');
        Assert.IsFalse(HasRole(Target, 'D365 BASIC'), 'Nothing may be applied.');
    end;

    /// <summary>A bulk request of three users records the failed step and applies the others.</summary>
    [Test]
    procedure Scenario_AC04_Bulk_PartialFailure_RecordedPerStep()
    var
        Request: Record "CSP Change Request ori";
        Step: Record "CSP Change Step ori";
        Payload: JsonObject;
        Steps: JsonArray;
        User1: Guid;
        User2: Guid;
        User3: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        User1 := NewUser(false);
        User2 := NewUser(false);
        User3 := NewUser(false);
        Steps.Add(BulkStep('UserSettings', SettingsPayload(User1, 'Bulk One')));
        Steps.Add(BulkStep('UserSettings', SettingsPayload(User2, 'Bulk Two')));
        Steps.Add(BulkStep('UserSettings', SettingsPayload(User3, 'Bulk Three')));
        Payload.Add('steps', Steps);
        RequestId := Mgt.Create("CSP Change Type ori"::UserBulk, Payload, 'x', ConfirmUrl);
        // Step 3 becomes a no-op after the preparation, so it must fail alone.
        SetFullName(User3, 'Bulk Three');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The request applies the valid steps: ' + ResultText);
        Step.SetRange("Request Id", RequestId);
        Assert.AreEqual(3, Step.Count(), 'One record per step.');
        Step.SetRange(Status, Step.Status::Applied);
        Assert.AreEqual(2, Step.Count(), 'Two steps applied.');
        Step.SetRange(Status, Step.Status::Failed);
        Assert.AreEqual(1, Step.Count(), 'One step failed.');
        Step.FindFirst();
        Assert.AreEqual(3, Step."Step No.", 'Step 3 is the failed one.');
        Request.Get(RequestId);
        Assert.IsTrue(Request."Result Text".StartsWith('2 of 3'), 'The request summarises the steps: ' + Request."Result Text");
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A bulk request where no step can be applied is refused when preparing.</summary>
    [Test]
    procedure Scenario_AC04_Bulk_NoValidStep_Refused()
    var
        Payload: JsonObject;
        Steps: JsonArray;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        Steps.Add(BulkStep('UserState', StatePayload(NewUser(false), 'Disabled')));
        Payload.Add('steps', Steps);
        asserterror Mgt.Create("CSP Change Type ori"::UserBulk, Payload, 'x', ConfirmUrl);
        Assert.ExpectedError('None of the steps can be applied.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A bulk request cannot contain a bulk request.</summary>
    [Test]
    procedure Scenario_AC04_Bulk_NestedBulk_Refused()
    var
        Payload: JsonObject;
        Steps: JsonArray;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        Steps.Add(BulkStep('UserBulk', SettingsPayload(NewUser(false), 'x')));
        Payload.Add('steps', Steps);
        asserterror Mgt.Create("CSP Change Type ori"::UserBulk, Payload, 'x', ConfirmUrl);
        Assert.ExpectedError('cannot be used in a bulk request');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A bulk of user settings is refused when the confirmer cannot change users, even if permission sets can be changed.</summary>
    [Test]
    procedure Scenario_AC09_BulkDenied_NoWrite()
    var
        Payload: JsonObject;
        Steps: JsonArray;
        UserSid: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        // CSP#102 AC09 | Time: no date dependency | Risk: retain restrictive permission denial.
        UserSid := NewUser(false);
        SetFullName(UserSid, 'Original Name');
        Steps.Add(BulkStep('UserSettings', SettingsPayload(UserSid, 'Blocked Name')));
        Payload.Add('steps', Steps);
        RequestId := Mgt.Create("CSP Change Type ori"::UserBulk, Payload, 'x', ConfirmUrl);
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A bulk confirmer without user permission must be refused.');
        Assert.IsTrue(ResultText.Contains('permission to change users'), 'The refusal must be the step permission check. ' + ResultText);
        PermissionsMock.Set('SUPER');
        Assert.AreEqual('Original Name', GetFullName(UserSid), 'Nothing may be applied.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Through the Dispatcher in English: a CSP user prepares a user change and gets a link.</summary>
    [Test]
    procedure Scenario_AC05_Prepare_Dispatcher_1033()
    begin
        Initialize();
        VerifyPrepare(1033, 'must be one of');
    end;

    /// <summary>Through the Dispatcher in Icelandic: the refusal text is in Icelandic.</summary>
    [Test]
    procedure Scenario_AC05_Prepare_Dispatcher_1039()
    begin
        Initialize();
        VerifyPrepare(1039, 'verður að vera');
    end;

    /// <summary>CSP#104 AC01. The published Users.Prepare example is a UserSettings data object. Language 1033.</summary>
    [Test]
    procedure Scenario_AC01_UsersHelp1033()
    begin
        Initialize();
        VerifyUsersHelp(1033);
    end;

    /// <summary>CSP#104 AC01. The published Users.Prepare example is a UserSettings data object. Language 1039.</summary>
    [Test]
    procedure Scenario_AC01_UsersHelp1039()
    begin
        Initialize();
        VerifyUsersHelp(1039);
    end;

    /// <summary>CSP#163: every refusal of a request is listed in the errors chapter. Language 1033.</summary>
    [Test]
    procedure Scenario_163_PrepareCodes1033()
    begin
        Initialize();
        VerifyPrepareCodes(1033);
    end;

    /// <summary>CSP#163: every refusal of a request is listed in the errors chapter. Language 1039.</summary>
    [Test]
    procedure Scenario_163_PrepareCodes1039()
    begin
        Initialize();
        VerifyPrepareCodes(1039);
    end;

    /// <summary>CSP#163: the response chapter names the fields a real Prepare answers, and the example shows no other. Language 1033.</summary>
    [Test]
    procedure Scenario_163_PrepareResponse1033()
    begin
        Initialize();
        VerifyPrepareResponse(1033);
    end;

    /// <summary>CSP#163: the response chapter names the fields a real Prepare answers, and the example shows no other. Language 1039.</summary>
    [Test]
    procedure Scenario_163_PrepareResponse1039()
    begin
        Initialize();
        VerifyPrepareResponse(1039);
    end;

    /// <summary>CSP#163: the keywords find the type by "disable user". Language 1033.</summary>
    [Test]
    procedure Scenario_163_PrepareKeywords1033()
    begin
        Initialize();
        VerifyPrepareKeywords(1033, 'disable user');
    end;

    /// <summary>CSP#163: the keywords follow the call language. Language 1039.</summary>
    [Test]
    procedure Scenario_163_PrepareKeywords1039()
    begin
        Initialize();
        VerifyPrepareKeywords(1039, 'óvirkja notanda');
    end;

    /// <summary>CSP#104 AC02. Replaying the example with a demo user and a different name stages Pending and changes nothing. Language 1033.</summary>
    [Test]
    procedure Scenario_AC02_UsersPending1033()
    begin
        Initialize();
        VerifyUsersPending(1033);
    end;

    /// <summary>CSP#104 AC02. Replaying the example with a demo user and a different name stages Pending and changes nothing. Language 1039.</summary>
    [Test]
    procedure Scenario_AC02_UsersPending1039()
    begin
        Initialize();
        VerifyUsersPending(1039);
    end;

    /// <summary>Granting SUPER by copy turns four eyes on in the response.</summary>
    [Test]
    procedure Scenario_AC05_Prepare_CopyWithSuper_RequiresFourEyes()
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Target: Guid;
        Template: Guid;
    begin
        Initialize();
        AssignCspRole();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'SECURITY');
        Payload.Add('changeType', 'UserCopy');
        Payload.Add('payload', ElevatedCopyPayload(Target, Template));
        Response := Call(1033, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('fourEyes', Token);
        Assert.IsTrue(Token.AsValue().AsBoolean(), 'SECURITY granted by copy requires four eyes.');
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.IsTrue(Request."Require Different Confirmer", 'The request must require a different confirmer.');
    end;

    /// <summary>CSP#76 AC01: a UserCopy that grants SUPER with the elevation fields, applied at T, gives an elevated record ending at T + 2 h.</summary>
    [Test]
    procedure Scenario_AC01_Copy_Super_TimeBound2h()
    var
        Elevated: Record "CSP Elevated Access ori";
        Target: Guid;
    begin
        Initialize();
        Target := CopySuperAndApply();
        Elevated.SetRange("User Security ID", Target);
        Assert.AreEqual(1, Elevated.Count(), 'One elevated record.');
        Elevated.FindFirst();
        Assert.AreEqual('SUPER', Elevated."Role ID", 'The record is for SUPER.');
        Assert.AreEqual(Clock() + 7200000, Elevated."Expires At", 'Two hours after Apply.');
        Assert.AreEqual(Clock(), Elevated."First Granted At", 'First grant is Apply.');
        ElevationMgt.SetClock(0DT);
    end;

    /// <summary>CSP#76 AC02: a UserCopy that would grant SUPER without reason is refused, 1033 and 1039, with no staged request.</summary>
    [Test]
    procedure Scenario_AC02_Copy_Super_NoConsent_Refused()
    begin
        VerifyCopyRefused(1033, '', 'reason is required');
        VerifyCopyRefused(1039, '', 'er áskilið');
    end;

    /// <summary>CSP#76 AC03: a UserCopy with validUntil over 8 h ahead is refused naming the limit, with no staged request.</summary>
    [Test]
    procedure Scenario_AC03_Copy_Super_Over8h_Refused()
    begin
        VerifyCopyRefused(1033, Format(Clock() + 9 * 3600000, 0, 9), '8 hours');
        VerifyCopyRefused(1039, Format(Clock() + 9 * 3600000, 0, 9), '');
    end;

    /// <summary>CSP#76 AC04: a UserCopy of ordinary sets creates no elevated record.</summary>
    [Test]
    procedure Scenario_AC04_Copy_Plain_Permanent()
    var
        Elevated: Record "CSP Elevated Access ori";
        RequestId: Guid;
        Target: Guid;
        Template: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Initialize();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'D365 BASIC');
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, CopyPayload(Target, Template), 'x', ConfirmUrl);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsTrue(HasRole(Target, 'D365 BASIC'), 'The set is copied.');
        Elevated.SetRange("User Security ID", Target);
        Assert.IsTrue(Elevated.IsEmpty(), 'An ordinary copy is permanent.');
    end;

    /// <summary>CSP#76 AC09: a bulk with a valid UserState step and a SUPER step without reason is refused as a whole.</summary>
    [Test]
    procedure Scenario_AC09_Bulk_Mixed_NoConsent_Refused()
    begin
        VerifyBulkMixedRefused(1033, 'reason is required');
        VerifyBulkMixedRefused(1039, 'er áskilið');
    end;

    /// <summary>CSP#76 AC10: a UserBulk AccessControl step adding SUPER is prepared with four eyes.</summary>
    [Test]
    procedure Scenario_AC10_Bulk_SuperAdd_FourEyes()
    var
        Steps: JsonArray;
        StepPayload: JsonObject;
    begin
        Initialize();
        AssignCspRole();
        StepPayload := AccessPayload('Add', NewUser(false), 'SUPER');
        StepPayload.Add('reason', 'CSP#76 test');
        StepPayload.Add('approveAutoRevoke', true);
        Steps.Add(BulkStep('AccessControl', StepPayload));
        Assert.IsTrue(PrepareBulkFourEyes(Steps), 'Adding SUPER in a bulk needs a second person.');
    end;

    /// <summary>CSP#76 AC11: a UserBulk AccessControl step removing SECURITY is prepared with four eyes.</summary>
    [Test]
    procedure Scenario_AC11_Bulk_SecurityRemove_FourEyes()
    var
        Steps: JsonArray;
        UserSid: Guid;
    begin
        Initialize();
        AssignCspRole();
        UserSid := NewUser(false);
        AssignRole(UserSid, 'SECURITY');
        Steps.Add(BulkStep('AccessControl', AccessPayload('Remove', UserSid, 'SECURITY')));
        Assert.IsTrue(PrepareBulkFourEyes(Steps), 'Removing SECURITY in a bulk needs a second person.');
    end;

    /// <summary>Alternate enum spellings cannot stage a privileged bulk step, even beside a valid ordinary step.</summary>
    [Test]
    procedure Scenario_Amend_Bulk_AlternateTypes_Refused()
    var
        TypeNames: List of [Text];
        TypeName: Text;
    begin
        TypeNames.AddRange('accesscontrol', '0', 'Access control', 'usercopy', '13', 'Copy from template user');
        foreach TypeName in TypeNames do begin
            VerifyAlternateBulkTypeRefused(TypeName, 1033);
            VerifyAlternateBulkTypeRefused(TypeName, 1039);
        end;
    end;

    /// <summary>Both amended message catalogue descriptions are translated labels.</summary>
    [Test]
    procedure Scenario_Amend_Catalogue_Translated()
    var
        Implementation: Interface "Msg Interface ori";
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
    begin
        Initialize();
        SavedLanguage := GlobalLanguage();
        MessageTypes.AddRange("Message Type ori"::"CSP.Users.Prepare", "Message Type ori"::"CSP.PermissionSets.Prepare");
        foreach MessageType in MessageTypes do begin
            Implementation := MessageType;
            GlobalLanguage(1033);
            English := Implementation.GetDescription();
            GlobalLanguage(1039);
            Icelandic := Implementation.GetDescription();
            Assert.AreNotEqual('', English, 'English catalogue description is required.');
            Assert.AreNotEqual('', Icelandic, 'Icelandic catalogue description is required.');
            Assert.AreNotEqual(English, Icelandic, 'The Icelandic catalogue must use a translated label.');
        end;
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyAlternateBulkTypeRefused(TypeName: Text; LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Steps: JsonArray;
        StepPayload: JsonObject;
        Inner: JsonObject;
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Target: Guid;
        Before: Integer;
    begin
        Initialize();
        AssignCspRole();
        Target := NewUser(false);
        Steps.Add(BulkStep('UserSettings', SettingsPayload(Target, 'X amended user')));
        StepPayload := AccessPayload('Add', Target, 'SUPER');
        StepPayload.Add('reason', 'CSP#76 amendment regression');
        StepPayload.Add('approveAutoRevoke', true);
        StepPayload.Add('validUntil', Format(CurrentDateTime() + 3600000, 0, 9));
        Steps.Add(BulkStep(TypeName, StepPayload));
        Inner.Add('steps', Steps);
        Payload.Add('changeType', 'UserBulk');
        Payload.Add('payload', Inner);
        Before := Request.Count();
        Response := Call(LanguageId, Payload);
        Response.Get('code', Token);
        Assert.AreEqual('InvalidParameter', Token.AsValue().AsText(), LastResponse);
        Assert.AreEqual(Before, Request.Count(), 'An alternate type must refuse the whole request before staging.');
        Assert.IsFalse(HasRole(Target, 'SUPER'), 'No privileged grant may be applied.');
    end;

    /// <summary>CSP#76 AC13: SUPER copied by UserCopy is removed by ExpireDue at its end time.</summary>
    [Test]
    procedure Scenario_AC13_Copy_Super_AutoRevoked()
    var
        Target: Guid;
    begin
        Initialize();
        Target := CopySuperAndApply();
        Assert.IsTrue(HasRole(Target, 'SUPER'), 'SUPER is granted at Apply.');
        ElevationMgt.SetClock(Clock() + 7200000 - 1000);
        ElevationMgt.ExpireDue();
        Assert.IsTrue(HasRole(Target, 'SUPER'), 'Not yet expired.');
        ElevationMgt.SetClock(Clock() + 7200000);
        ElevationMgt.ExpireDue();
        Assert.IsFalse(HasRole(Target, 'SUPER'), 'SUPER is revoked at the end time.');
        ElevationMgt.SetClock(0DT);
    end;

    /// <summary>CSP#76 AC14: SUPER assigned before the change has no elevated record and is not revoked.</summary>
    [Test]
    procedure Scenario_AC14_Existing_Super_NotMigrated()
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
    begin
        Initialize();
        UserSid := NewUser(false);
        AssignRole(UserSid, 'SUPER');
        ElevationMgt.SetClock(CreateDateTime(20270101D, 0T));
        ElevationMgt.ExpireDue();
        ElevationMgt.SetClock(0DT);
        Elevated.SetRange("User Security ID", UserSid);
        Assert.IsTrue(Elevated.IsEmpty(), 'No elevated record for an existing grant.');
        Assert.IsTrue(HasRole(UserSid, 'SUPER'), 'The existing grant stays.');
    end;

    /// <summary>CSP#76 AC15: a privileged UserCopy prepared by a caller without Access Control read answers PermissionDenied and stages nothing.</summary>
    [Test]
    procedure Scenario_AC15_Copy_Super_NoReadPermission_Refused()
    var
        AccessControlProbe: Record "Access Control";
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Target: Guid;
        Template: Guid;
        Before: Integer;
    begin
        Initialize();
        AssignCspRole();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'SUPER');
        Payload.Add('changeType', 'UserCopy');
        Payload.Add('payload', ElevatedCopyPayload(Target, Template));
        Before := Request.Count();
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP Setup NoAC ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        Assert.IsFalse(AccessControlProbe.ReadPermission(), 'The caller holds no Access Control read.');
        Response := Call(1033, Payload);
        PermissionsMock.Set('SUPER');
        Response.Get('code', Token);
        Assert.AreEqual('PermissionDenied', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(PrepareListedCodes().Contains('PermissionDenied'), 'The help lists the refusal.');
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    /// <summary>CSP#76 AC16: a privileged UserCopy confirmed by a confirmer with only BIFROST CSPFull ori leaves no SUPER row and no elevated record.</summary>
    [Test]
    procedure Scenario_AC16_Copy_Super_ConfirmerWithoutPermission_Refused()
    var
        Elevated: Record "CSP Elevated Access ori";
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        Target: Guid;
        Template: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Initialize();
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'SUPER');
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, ElevatedCopyPayload(Target, Template), 'x', ConfirmUrl);
        Request.Get(RequestId);
        Request."Requested By" := 'CSP OTHER USER';
        Request.Modify();
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without permission must be refused.');
        PermissionsMock.Set('SUPER');
        Assert.IsFalse(HasRole(Target, 'SUPER'), 'No SUPER row.');
        Elevated.SetRange("User Security ID", Target);
        Assert.IsTrue(Elevated.IsEmpty(), 'No elevated record.');
    end;

    /// <summary>CSP#102 AC03: unchanged ordered step identities survive client-language changes.</summary>
    [Test]
    procedure Scenario_AC03_BulkHash_LanguageStable()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        Applier: Codeunit "CSP User Bulk Applier ori";
        SavedLanguage: Integer;
        EnglishHash: Text;
    begin
        // CSP#102 AC03 | Time: no date dependency | Risk: caption-dependent fingerprints.
        Initialize();
        SetBulkHashPayload(TempRequest, 'UserSettings', CreateGuid());
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        EnglishHash := Applier.Fingerprint(TempRequest);
        GlobalLanguage(1039);
        Assert.AreEqual(EnglishHash, Applier.Fingerprint(TempRequest), 'Icelandic must preserve the fingerprint.');
        GlobalLanguage(1033);
        Assert.AreEqual(EnglishHash, Applier.Fingerprint(TempRequest), 'Returning to English must preserve the fingerprint.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>CSP#102 AC04: changing only the target changes the fingerprint.</summary>
    [Test]
    procedure Scenario_AC04_BulkHash_TargetChanges()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        Applier: Codeunit "CSP User Bulk Applier ori";
        BeforeHash: Text;
    begin
        // CSP#102 AC04 | Time: no date dependency | Risk: target identity omitted from hash.
        Initialize();
        SetBulkHashPayload(TempRequest, 'UserSettings', CreateGuid());
        BeforeHash := Applier.Fingerprint(TempRequest);
        SetBulkHashPayload(TempRequest, 'UserSettings', CreateGuid());
        Assert.AreNotEqual(BeforeHash, Applier.Fingerprint(TempRequest), 'A different user must change the hash.');
    end;

    /// <summary>CSP#102 AC05: changing only the canonical change type changes the fingerprint.</summary>
    [Test]
    procedure Scenario_AC05_BulkHash_TypeChanges()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        Applier: Codeunit "CSP User Bulk Applier ori";
        UserSid: Guid;
        BeforeHash: Text;
    begin
        // CSP#102 AC05 | Time: no date dependency | Risk: change type omitted from hash.
        Initialize();
        UserSid := CreateGuid();
        SetBulkHashPayload(TempRequest, 'UserSettings', UserSid);
        BeforeHash := Applier.Fingerprint(TempRequest);
        SetBulkHashPayload(TempRequest, 'UserState', UserSid);
        Assert.AreNotEqual(BeforeHash, Applier.Fingerprint(TempRequest), 'A different type must change the hash.');
    end;

    /// <summary>CSP#102 AC06: a Dispatcher request prepared in English confirms in Icelandic.</summary>
    [Test]
    procedure Scenario_AC06_BulkConfirm_1033To1039()
    begin
        // CSP#102 AC06 | Time: immediate confirmation within expiry | Risk: cross-language mismatch.
        Initialize();
        VerifyCrossLanguageBulk('CSP102 Confirm');
    end;

    /// <summary>CSP#102 AC07: cross-language confirmation persists the requested setting.</summary>
    [Test]
    procedure Scenario_AC07_BulkApply_1033To1039()
    begin
        // CSP#102 AC07 | Time: immediate confirmation within expiry | Risk: success without application.
        Initialize();
        VerifyCrossLanguageBulk('CSP102 Applied');
    end;

    // These fingerprint tests call the pure hash directly; Dispatcher/confirmation is covered above.
    /// <summary>CSP#128 AC5: AccessControl steps in a bulk request show the company scope, in English.</summary>
    [Test]
    procedure Scenario_CSP128_Bulk_CompanyLine_1033()
    begin
        VerifyBulkCompanyLines(1033, 'Company', 'All companies');
    end;

    /// <summary>CSP#128 AC5: AccessControl steps in a bulk request show the company scope, in Icelandic.</summary>
    [Test]
    procedure Scenario_CSP128_Bulk_CompanyLine_1039()
    begin
        VerifyBulkCompanyLines(1039, 'Fyrirtæki', 'Öll fyrirtæki');
    end;

    local procedure VerifyBulkCompanyLines(LanguageId: Integer; CompanyCaption: Text; AllCompanies: Text)
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        CompanyStep: JsonObject;
        Payload: JsonObject;
        Steps: JsonArray;
        UserSid: Guid;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // Story #128, AC5 | Time: None | Risk: None
        Initialize();
        UserSid := NewUser(false);
        CompanyStep := AccessPayload('Add', UserSid, 'D365 BASIC');
        CompanyStep.Add('companyName', CompanyName());
        Steps.Add(BulkStep('AccessControl', CompanyStep));
        Steps.Add(BulkStep('AccessControl', AccessPayload('Add', UserSid, 'D365 BASIC')));
        Payload.Add('steps', Steps);
        Request.Get(Mgt.Create("CSP Change Type ori"::UserBulk, Payload, 'x', ConfirmUrl));
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Mgt.Describe(Request, TempLines);
        GlobalLanguage(SavedLanguage);
        TempLines.Reset();
        Assert.AreEqual(8, TempLines.Count(), 'Per step: the step, the user, the permission set and the company.');
        TempLines.Get(4);
        Assert.AreEqual(CompanyCaption, TempLines.Description, 'The company line of step 1.');
        Assert.AreEqual(CompanyName(), TempLines.Before, 'Step 1 before.');
        Assert.AreEqual(CompanyName(), TempLines.After, 'Step 1 covers one company.');
        TempLines.Get(8);
        Assert.AreEqual(CompanyCaption, TempLines.Description, 'The company line of step 2.');
        Assert.AreEqual(AllCompanies, TempLines.Before, 'Step 2 before.');
        Assert.AreEqual(AllCompanies, TempLines.After, 'Step 2 covers all companies.');
        TempLines.SetRange(Warning, true);
        Assert.IsTrue(TempLines.IsEmpty(), 'The company lines are not warnings.');
    end;

    local procedure SetBulkHashPayload(var TempRequest: Record "CSP Change Request ori" temporary; TypeName: Text; UserSid: Guid)
    var
        Payload: JsonObject;
        Steps: JsonArray;
    begin
        Steps.Add(BulkStep(TypeName, SettingsPayload(UserSid, 'Hash fixture')));
        Payload.Add('steps', Steps);
        TempRequest.Reset();
        TempRequest.DeleteAll();
        TempRequest.Init();
        TempRequest.Id := CreateGuid();
        TempRequest.Type := TempRequest.Type::UserBulk;
        TempRequest.SetPayload(Payload);
        TempRequest.Insert();
    end;

    local procedure VerifyCrossLanguageBulk(NewFullName: Text)
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Steps: JsonArray;
        UserSid: Guid;
        SavedLanguage: Integer;
        ResultText: Text;
    begin
        UserSid := NewUser(false);
        SetFullName(UserSid, 'CSP102 Original');
        Steps.Add(BulkStep('UserSettings', SettingsPayload(UserSid, NewFullName)));
        Inner.Add('steps', Steps);
        Payload.Add('changeType', 'UserBulk');
        Payload.Add('payload', Inner);
        Response := Call(1033, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), LastResponse);
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'Preparation must stage a pending request.');
        Assert.AreEqual('CSP102 Original', GetFullName(UserSid), 'Preparation must not apply the setting.');
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1039);
        Assert.IsTrue(Mgt.Confirm(Request.Id, ResultText), 'English preparation must confirm in Icelandic: ' + ResultText);
        Request.Get(Request.Id);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'The request must be applied.');
        Assert.AreEqual(NewFullName, GetFullName(UserSid), 'The requested setting must persist.');
        GlobalLanguage(SavedLanguage);
        SetFullName(UserSid, 'CSP102 Original');
    end;

    /// <summary>CSP#212 AC3, AC4, AC7: a bulk step without a payload object is refused with a text that says what it takes, English.</summary>
    [Test]
    procedure Scenario_212_Bulk_StepPayload1033()
    begin
        VerifyStepPayload(1033);
    end;

    /// <summary>CSP#212 AC3, AC4, AC7: a bulk step without a payload object is refused with a text that says what it takes, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Bulk_StepPayload1039()
    begin
        VerifyStepPayload(1039);
    end;

    /// <summary>CSP#212 AC5: a bulk step that is not an object is refused with a text in the language of the call, English.</summary>
    [Test]
    procedure Scenario_212_Bulk_StepNotObject1033()
    begin
        VerifyStepNotObject(1033);
    end;

    /// <summary>CSP#212 AC5: a bulk step that is not an object is refused with a text in the language of the call, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Bulk_StepNotObject1039()
    begin
        VerifyStepNotObject(1039);
    end;

    /// <summary>CSP#212 AC1, AC2: a UserCopy that grants SUPER names an elevation value that cannot be read, alone and as a step, English.</summary>
    [Test]
    procedure Scenario_212_Copy_ElevationValues1033()
    begin
        VerifyCopyElevationValues(1033);
    end;

    /// <summary>CSP#212 AC1, AC2: a UserCopy that grants SUPER names an elevation value that cannot be read, alone and as a step, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Copy_ElevationValues1039()
    begin
        VerifyCopyElevationValues(1039);
    end;

    /// <summary>CSP#212 AC1, AC2: an AccessControl step that adds SUPER or SECURITY names an elevation value that cannot be read, English.</summary>
    [Test]
    procedure Scenario_212_Bulk_ElevationValues1033()
    begin
        VerifyStepElevationValues(1033);
    end;

    /// <summary>CSP#212 AC1, AC2: an AccessControl step that adds SUPER or SECURITY names an elevation value that cannot be read, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Bulk_ElevationValues1039()
    begin
        VerifyStepElevationValues(1039);
    end;

    /// <summary>CSP#212 AC7: a wrong elevation value in a step that adds no SUPER or SECURITY is handled as before, English.</summary>
    [Test]
    procedure Scenario_212_Bulk_OtherStepsUnchanged1033()
    begin
        VerifyOtherSteps(1033);
    end;

    /// <summary>CSP#212 AC7: a wrong elevation value in a step that adds no SUPER or SECURITY is handled as before, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Bulk_OtherStepsUnchanged1039()
    begin
        VerifyOtherSteps(1039);
    end;

    /// <summary>CSP#212 AC4: a caller with the restricted sets gets the same refusal for a step without payload.</summary>
    [Test]
    procedure Scenario_212_Bulk_StepPayload_RestrictedCaller()
    var
        AccessControlProbe: Record "Access Control";
    begin
        Initialize();
        AssignCspRole();
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        Assert.IsFalse(AccessControlProbe.WritePermission(), 'The caller cannot change permission sets.');
        VerifyExactRefusal(1033, StepRequest('AccessControl', ''), StepText(1033, StepPayloadText(1033)));
        VerifyExactRefusal(1039, StepRequest('AccessControl', ''), StepText(1039, StepPayloadText(1039)));
        PermissionsMock.Set('SUPER');
    end;

    local procedure Clock(): DateTime
    begin
        exit(CreateDateTime(20260601D, 120000T));
    end;

    local procedure VerifyStepPayload(LanguageId: Integer)
    var
        Value: Text;
        TypeName: Text;
    begin
        Initialize();
        AssignCspRole();
        foreach TypeName in 'UserState|UserSettings|UserCopy|AccessControl'.Split('|') do
            foreach Value in '|""|"x"|5|true|null|[]'.Split('|') do
                VerifyExactRefusal(LanguageId, StepRequest(TypeName, Value), StepText(LanguageId, StepPayloadText(LanguageId)));
        // The change type is still checked first, and an empty object is still a payload.
        VerifyExactRefusal(LanguageId, StepRequest('x', ''),
            StepText(LanguageId, LanguageText(LanguageId, 'The change type x cannot be used in a bulk request.', 'Ekki er hægt að nota breytingartegundina x í magnbeiðni.')));
        VerifyExactRefusal(LanguageId, StepRequest('UserState', '{}'),
            StepText(LanguageId, LanguageText(LanguageId, 'The payload must contain userSecurityId.', 'Gögnin verða að innihalda userSecurityId.')));
    end;

    local procedure VerifyStepNotObject(LanguageId: Integer)
    var
        Steps: JsonArray;
        Value: Text;
    begin
        Initialize();
        AssignCspRole();
        foreach Value in '["x"]|[""]|[5]|[null]|[[]]'.Split('|') do begin
            Clear(Steps);
            Steps.ReadFrom(Value);
            VerifyExactRefusal(LanguageId, BulkRequest(Steps),
                StepText(LanguageId, LanguageText(LanguageId, 'The step must be a JSON object with changeType and payload.', 'Skrefið verður að vera JSON-hlutur með changeType og payload.')));
        end;
    end;

    local procedure VerifyCopyElevationValues(LanguageId: Integer)
    var
        Inner: JsonObject;
        Request: JsonObject;
        Steps: JsonArray;
        Template: Guid;
    begin
        Initialize();
        AssignCspRole();
        Template := NewUser(false);
        AssignRole(Template, 'SUPER');
        Inner := ElevatedCopyPayload(NewUser(false), Template);
        SetValue(Inner, 'approveAutoRevoke', '""');
        Request.Add('changeType', 'UserCopy');
        Request.Add('payload', Inner);
        VerifyExactRefusal(LanguageId, Request, ConsentText(LanguageId));
        Steps.Add(BulkStep('UserCopy', Inner));
        VerifyExactRefusal(LanguageId, BulkRequest(Steps), StepText(LanguageId, ConsentText(LanguageId)));
        SetValue(Inner, 'approveAutoRevoke', 'true');
        SetValue(Inner, 'reminderMinutes', '""');
        Request.Replace('payload', Inner);
        VerifyExactRefusal(LanguageId, Request, ReminderText(LanguageId));
        Clear(Steps);
        Steps.Add(BulkStep('UserCopy', Inner));
        VerifyExactRefusal(LanguageId, BulkRequest(Steps), StepText(LanguageId, ReminderText(LanguageId)));
    end;

    local procedure VerifyStepElevationValues(LanguageId: Integer)
    var
        Inner: JsonObject;
        RoleId: Text;
    begin
        Initialize();
        AssignCspRole();
        foreach RoleId in 'SUPER|SECURITY'.Split('|') do begin
            Inner := AccessPayload('Add', NewUser(false), RoleId);
            Inner.Add('reason', 'CSP#212 test');
            SetValue(Inner, 'approveAutoRevoke', '"x"');
            SetValue(Inner, 'reminderMinutes', '"x"');
            // Both are wrong: the order of the checks is unchanged, the consent comes first.
            VerifyExactRefusal(LanguageId, StepRequest('AccessControl', Format(Inner)), StepText(LanguageId, ConsentText(LanguageId)));
            SetValue(Inner, 'approveAutoRevoke', 'true');
            VerifyExactRefusal(LanguageId, StepRequest('AccessControl', Format(Inner)), StepText(LanguageId, ReminderText(LanguageId)));
        end;
    end;

    local procedure VerifyOtherSteps(LanguageId: Integer)
    var
        Inner: JsonObject;
        Steps: JsonArray;
    begin
        Initialize();
        AssignCspRole();
        // Not time-bound: the two values are not read.
        Inner := AccessPayload('Add', NewUser(false), 'D365 BASIC');
        SetValue(Inner, 'approveAutoRevoke', '""');
        SetValue(Inner, 'reminderMinutes', '""');
        Steps.Add(BulkStep('AccessControl', Inner));
        VerifyStaged(LanguageId, BulkRequest(Steps));
        // Time-bound: the step cannot be applied, so alone it refuses the request and beside a valid step it is skipped.
        Inner.Add('validUntil', Format(CurrentDateTime() + 3600000, 0, 9));
        Inner.Add('reason', 'CSP#212 test');
        Clear(Steps);
        Steps.Add(BulkStep('AccessControl', Inner));
        VerifyExactRefusal(LanguageId, BulkRequest(Steps), NoneValidText(LanguageId));
        Steps.Add(BulkStep('AccessControl', AccessPayload('Add', NewUser(false), 'D365 BASIC')));
        VerifyStaged(LanguageId, BulkRequest(Steps));
    end;

    local procedure VerifyStaged(LanguageId: Integer; Payload: JsonObject)
    var
        Request: Record "CSP Change Request ori";
        Before: Integer;
    begin
        Before := Request.Count();
        Assert.AreEqual('Success', ReadMember(Call(LanguageId, Payload), 'status'), LastResponse);
        Assert.AreEqual(Before + 1, Request.Count(), 'The request is staged.');
    end;

    local procedure StepRequest(TypeName: Text; PayloadAsJson: Text): JsonObject
    var
        Step: JsonObject;
        Steps: JsonArray;
    begin
        Step.Add('changeType', TypeName);
        SetValue(Step, 'payload', PayloadAsJson);
        Steps.Add(Step);
        exit(BulkRequest(Steps));
    end;

    local procedure BulkRequest(Steps: JsonArray) Result: JsonObject
    var
        Inner: JsonObject;
    begin
        Inner.Add('steps', Steps);
        Result.Add('changeType', 'UserBulk');
        Result.Add('payload', Inner);
    end;

    local procedure StepPayloadText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'The step must contain payload, a JSON object.', 'Skrefið verður að innihalda payload, sem er JSON-hlutur.'));
    end;

    local procedure NoneValidText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'None of the steps can be applied.', 'Ekkert skrefanna er framkvæmanlegt.'));
    end;

    local procedure ConsentText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'approveAutoRevoke must be true: the approver also approves the scheduled revoke.', 'approveAutoRevoke verður að vera true: samþykkjandi samþykkir einnig fyrirhugaða afturköllun.'));
    end;

    local procedure ReminderText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'reminderMinutes must be a whole number from 0 to 10080.', 'reminderMinutes verður að vera heiltala frá 0 til 10080.'));
    end;

    local procedure StepText(LanguageId: Integer; Reason: Text): Text
    begin
        exit(LanguageText(LanguageId, 'Step 1 is not valid: ', 'Skref 1 er ekki gilt: ') + Reason);
    end;

    local procedure LanguageText(LanguageId: Integer; English: Text; Icelandic: Text): Text
    begin
        if LanguageId = 1039 then
            exit(Icelandic);
        exit(English);
    end;

    local procedure SetValue(var Target: JsonObject; Name: Text; ValueAsJson: Text)
    var
        Value: JsonToken;
    begin
        // ValueAsJson is JSON, so a test can send text, numbers, null, objects and arrays; empty leaves the key out.
        if Target.Contains(Name) then
            Target.Remove(Name);
        if ValueAsJson = '' then
            exit;
        Value.ReadFrom(ValueAsJson);
        Target.Add(Name, Value);
    end;

    local procedure VerifyExactRefusal(LanguageId: Integer; Payload: JsonObject; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        Before: Integer;
    begin
        Before := Request.Count();
        Response := Call(LanguageId, Payload);
        Assert.AreEqual('InvalidParameter', ReadMember(Response, 'code'), LastResponse);
        Assert.AreEqual(ExpectedText, ReadMember(Response, 'error'), LastResponse);
        Assert.AreEqual('', ReadMember(Response, 'parameter'), 'The text names the member, parameter stays empty. ' + LastResponse);
        Assert.AreEqual(
            LanguageText(LanguageId, 'Correct the request and repeat the call. Call this type with help for the payload of each change type.', 'Leiðréttu beiðnina og endurtaktu kallið. Kallaðu í þessa gerð með help til að sjá gögn hverrar breytingartegundar.'),
            ReadMember(Response, 'nextStep'), LastResponse);
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    local procedure ReadMember(Response: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if Response.Get(Name, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    exit(Token.AsValue().AsText());
        exit('');
    end;

    local procedure ElevatedCopyPayload(Target: Guid; Template: Guid) Result: JsonObject
    begin
        Result := CopyPayload(Target, Template);
        Result.Add('reason', 'CSP#76 test');
        Result.Add('approveAutoRevoke', true);
    end;

    local procedure AccessPayload(Action: Text; UserSid: Guid; RoleId: Text) Result: JsonObject
    begin
        Result.Add('action', Action);
        Result.Add('userSecurityId', Format(UserSid, 0, 4));
        Result.Add('roleId', RoleId);
    end;

    local procedure CopySuperAndApply() Target: Guid
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        Template: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'SUPER');
        ElevationMgt.SetClock(Clock());
        RequestId := Mgt.Create("CSP Change Type ori"::UserCopy, ElevatedCopyPayload(Target, Template), 'x', ConfirmUrl);
        Request.Get(RequestId);
        Request."Requested By" := 'CSP OTHER USER';
        Request.Modify();
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
    end;

    local procedure VerifyCopyRefused(LanguageId: Integer; ValidUntil: Text; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Target: Guid;
        Template: Guid;
        Before: Integer;
    begin
        Initialize();
        AssignCspRole();
        ElevationMgt.SetClock(Clock());
        Template := NewUser(false);
        Target := NewUser(false);
        AssignRole(Template, 'SUPER');
        Inner := CopyPayload(Target, Template);
        if ValidUntil <> '' then begin
            Inner.Add('validUntil', ValidUntil);
            Inner.Add('reason', 'CSP#76 test');
            Inner.Add('approveAutoRevoke', true);
        end;
        Payload.Add('changeType', 'UserCopy');
        Payload.Add('payload', Inner);
        Before := Request.Count();
        Response := Call(LanguageId, Payload);
        ElevationMgt.SetClock(0DT);
        Response.Get('code', Token);
        Assert.AreEqual('InvalidParameter', Token.AsValue().AsText(), LastResponse);
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal names the rule. ' + LastResponse);
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    local procedure VerifyBulkMixedRefused(LanguageId: Integer; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Inner: JsonObject;
        Steps: JsonArray;
        Response: JsonObject;
        Token: JsonToken;
        Before: Integer;
    begin
        Initialize();
        AssignCspRole();
        Steps.Add(BulkStep('UserState', StatePayload(NewUser(false), 'Enabled')));
        Steps.Add(BulkStep('AccessControl', AccessPayload('Add', NewUser(false), 'SUPER')));
        Inner.Add('steps', Steps);
        Payload.Add('changeType', 'UserBulk');
        Payload.Add('payload', Inner);
        Before := Request.Count();
        Response := Call(LanguageId, Payload);
        Response.Get('code', Token);
        Assert.AreEqual('InvalidParameter', Token.AsValue().AsText(), LastResponse);
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal names the rule. ' + LastResponse);
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    local procedure PrepareBulkFourEyes(Steps: JsonArray): Boolean
    var
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
    begin
        Inner.Add('steps', Steps);
        Payload.Add('changeType', 'UserBulk');
        Payload.Add('payload', Inner);
        Response := Call(1033, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), LastResponse);
        Response.Get('fourEyes', Token);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure VerifyPrepare(LanguageId: Integer; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        UserSid: Guid;
    begin
        AssignCspRole();
        UserSid := NewUser(false);
        Payload.Add('changeType', 'UserSettings');
        Payload.Add('payload', SettingsPayload(UserSid, 'Dispatcher Person'));
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'A CSP user must be able to prepare. ' + LastResponse);
        Response.Get('confirmUrl', Token);
        Assert.AreNotEqual('', Token.AsValue().AsText(), 'The response must carry the confirmation link.');
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request must be pending.');
        Assert.AreEqual('', GetFullName(UserSid), 'Nothing may be applied by the call.');
        Payload.Replace('changeType', 'Nonsense');
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'An unknown change type must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error must be in the call language. ' + LastResponse);
    end;

    local procedure VerifyPrepareCodes(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Inputs: List of [Text];
        Input: Text;
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Before: Integer;
    begin
        AssignCspRole();
        Before := Request.Count();
        Inputs.Add('{}');
        Inputs.Add('{"changeType":"UserState"}');
        Inputs.Add('{"changeType":"UserState","payload":"x"}');
        Inputs.Add('{"payload":{}}');
        Inputs.Add('{"changeType":"x","payload":{}}');
        Inputs.Add('{"changeType":{},"payload":{}}');
        Inputs.Add('{"changeType":"UserState","payload":{}}');
        Inputs.Add('{"changeType":"UserSettings","payload":{"userSecurityId":"11111111-2222-3333-4444-555555555555","fullName":"x"}}');
        Inputs.Add('{"changeType":"UserCopy","payload":{}}');
        Inputs.Add('{"changeType":"UserBulk","payload":{"steps":[]}}');
        Inputs.Add('{"changeType":"UserBulk","payload":{"steps":[{"changeType":{},"payload":{}}]}}');
        foreach Input in Inputs do begin
            Clear(Payload);
            Payload.ReadFrom(Input);
            Response := Call(LanguageId, Payload);
            Assert.IsTrue(Response.Get('code', Token), LastResponse);
            Assert.AreEqual('InvalidParameter', Token.AsValue().AsText(), Input + ' ' + LastResponse);
        end;
        Assert.IsTrue(PrepareListedCodes().Contains('InvalidParameter'), 'The help lists the refusal.');
        Assert.IsTrue(PrepareListedCodes().Contains('UnknownParameter'), 'The help lists the refusal of an unknown key.');
        Assert.AreEqual(3, PrepareListedCodes().Count(), 'PermissionDenied, InvalidParameter and UnknownParameter, once each.');
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    local procedure PrepareListedCodes() Codes: List of [Text]
    var
        Contract: Interface "Msg Contract ori";
        Errors: JsonArray;
        Entry: JsonToken;
        Token: JsonToken;
    begin
        Contract := "Message Type ori"::"CSP.Users.Prepare";
        Assert.IsTrue(Contract.GetErrors(Errors), 'The errors chapter is supplied.');
        foreach Entry in Errors do begin
            Entry.AsObject().Get('code', Token);
            Codes.Add(Token.AsValue().AsText());
        end;
    end;

    local procedure VerifyPrepareResponse(LanguageId: Integer)
    var
        User: Record User;
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Contract: Interface "Msg Contract ori";
        Chapter: JsonObject;
        Payload: JsonObject;
        Response: JsonObject;
        Examples: JsonArray;
        Declared: List of [Text];
        Fields: JsonToken;
        Entry: JsonToken;
        Token: JsonToken;
        Example: JsonObject;
        ExampleResponse: JsonObject;
        FieldName: Text;
        UserSid: Guid;
        Outcome: Text;
    begin
        AssignCspRole();
        UserSid := NewUser(false);
        Contract := "Message Type ori"::"CSP.Users.Prepare";
        Assert.IsTrue(Contract.GetResponse(Chapter), 'The response chapter is supplied.');
        Chapter.Get('fields', Fields);
        foreach Entry in Fields.AsArray() do begin
            Entry.AsObject().Get('name', Token);
            Declared.Add(Token.AsValue().AsText());
        end;

        Payload := PublishedExampleRequest('CSP.Users.Prepare', LanguageId, '<existing-demo-user-security-id>');
        Substitute(Payload, '<existing-demo-user-security-id>', Format(UserSid, 0, 4));
        Substitute(Payload, '<different-demo-name>', 'CSP Help Example');
        Response := CallSubject(LanguageId, Payload, '');
        Assert.IsTrue(Response.Get('requestId', Token), LastResponse);
        Request.Get(Token.AsValue().AsText());
        foreach FieldName in Response.Keys() do
            if FieldName <> 'status' then
                Assert.IsTrue(Declared.Contains(FieldName), 'Undocumented response field: ' + FieldName);
        foreach FieldName in Declared do
            Assert.IsTrue(Response.Contains(FieldName), 'Documented but not answered: ' + FieldName);

        Assert.IsTrue(Contract.GetExamples(Examples), 'An example is supplied.');
        Examples.Get(0, Entry);
        Example := Entry.AsObject();
        Assert.IsTrue(Example.Get('response', Token), 'The example shows a response.');
        if Token.IsObject() then
            ExampleResponse := Token.AsObject()
        else
            ExampleResponse.ReadFrom(Token.AsValue().AsText());
        foreach FieldName in ExampleResponse.Keys() do
            Assert.IsTrue(Response.Contains(FieldName), 'The example shows a field no answer carries: ' + FieldName);

        Mgt.Cancel(Request.Id, Outcome);
        Audit.SetRange("Request Id", Request.Id);
        Audit.DeleteAll();
        Request.Get(Request.Id);
        Request.Delete();
        User.Get(UserSid);
        User.Delete(true);
    end;

    local procedure VerifyPrepareKeywords(LanguageId: Integer; Expected: Text)
    var
        ToolServer: Codeunit "MCP Tool Server ori";
        Discovery: Interface "Msg Discovery ori";
        Implementation: Interface "Msg Interface ori";
        Arguments: JsonObject;
        ResultText: Text;
        IsError: Boolean;
        SavedLanguage: Integer;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Discovery := "Message Type ori"::"CSP.Users.Prepare";
        Assert.IsTrue(Discovery.GetKeywords().Split(', ').Contains(Expected), Discovery.GetKeywords());
        Implementation := "Message Type ori"::"CSP.Users.Prepare";
        Assert.AreEqual(Implementation.GetDescription(), Discovery.GetSelectionDescription(), 'The selection text is the description.');
        // The Foundation tool that ranks by keywords finds the type by the same words.
        Arguments.Add('search', Expected);
        Assert.IsTrue(ToolServer.CallTool('list_message_types', Arguments, ResultText, IsError), 'The search tool runs.');
        Assert.IsFalse(IsError, ResultText);
        Assert.IsTrue(ResultText.Contains('"CSP.Users.Prepare"'), 'The search must find the type: ' + CopyStr(ResultText, 1, 500));
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyUsersHelp(LanguageId: Integer)
    var
        Request: JsonObject;
        Payload: JsonToken;
        ChangeType: JsonToken;
    begin
        Request := PublishedExampleRequest('CSP.Users.Prepare', LanguageId, '<existing-demo-user-security-id>');
        Assert.IsTrue(Request.Get('changeType', ChangeType), LastResponse);
        Assert.AreEqual('UserSettings', ChangeType.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Request.Get('payload', Payload), LastResponse);
        Assert.IsTrue(Payload.AsObject().Contains('userSecurityId'), LastResponse);
        Assert.IsTrue(Payload.AsObject().Contains('fullName'), LastResponse);
        Assert.IsFalse(Request.Contains('subject'), 'The example data must not depend on subject.');
    end;

    local procedure VerifyUsersPending(LanguageId: Integer)
    var
        User: Record User;
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        UserSid: Guid;
        Before: Integer;
        Outcome: Text;
    begin
        AssignCspRole();
        UserSid := NewUser(false);
        Before := Request.Count();
        Payload := PublishedExampleRequest('CSP.Users.Prepare', LanguageId, '<existing-demo-user-security-id>');
        Substitute(Payload, '<existing-demo-user-security-id>', Format(UserSid, 0, 4));
        Substitute(Payload, '<different-demo-name>', 'CSP Help Example');
        Response := CallSubject(LanguageId, Payload, '');
        Assert.IsTrue(Response.Get('status', Token), LastResponse);
        Assert.AreEqual('Success', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('requestStatus', Token), LastResponse);
        Assert.AreEqual('Pending', Token.AsValue().AsText(), 'The status is the contract name in every language. ' + LastResponse);
        Assert.AreEqual('', GetFullName(UserSid), 'Preparing must not change the user.');
        Assert.AreEqual(Before + 1, Request.Count(), 'One Pending request is staged.');
        Assert.IsTrue(Response.Get('requestId', Token), LastResponse);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The staged request is Pending.');
        Mgt.Cancel(Request.Id, Outcome);
        Audit.SetRange("Request Id", Request.Id);
        Audit.DeleteAll();
        Request.Get(Request.Id);
        Request.Delete();
        User.Get(UserSid);
        User.Delete(true);
    end;

    local procedure PublishedExampleRequest(MessageTypeName: Text; LanguageId: Integer; Marker: Text) Request: JsonObject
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
        Example: JsonObject;
        ExampleText: Text;
    begin
        Types.Add(MessageTypeName);
        Chapters.Add('examples');
        HelpRequest.Add('messageTypes', Types);
        HelpRequest.Add('chapters', Chapters);
        Response := CallType("Message Type ori"::"Help.Implementation.Get", LanguageId, HelpRequest, '');
        Assert.IsTrue(Response.Get('result', ResultToken), LastResponse);
        Assert.IsTrue(ResultToken.AsArray().Get(0, RowToken), LastResponse);
        Assert.IsTrue(RowToken.AsObject().Get('examples', ExamplesToken), 'Examples chapter must be published. ' + LastResponse);
        Assert.IsTrue(ExamplesToken.AsArray().Count() > 0, 'Examples chapter must not be empty.');
        foreach ExampleToken in ExamplesToken.AsArray() do begin
            Example := ExampleToken.AsObject();
            Assert.IsTrue(Example.Get('request', RequestToken), LastResponse);
            Assert.IsTrue(RequestToken.IsObject(), 'The published request must be a JSON object. ' + LastResponse);
            RequestToken.WriteTo(ExampleText);
            if (Marker = '') or (StrPos(ExampleText, Marker) > 0) then begin
                Request := RequestToken.AsObject();
                exit;
            end;
        end;
        Error('No published example contained %1', Marker);
    end;

    local procedure Substitute(var Request: JsonObject; Placeholder: Text; Value: Text)
    var
        RequestText: Text;
        Position: Integer;
        Updated: Text;
    begin
        Request.WriteTo(RequestText);
        Position := StrPos(RequestText, Placeholder);
        Assert.AreNotEqual(0, Position, 'The example must document ' + Placeholder + '. ' + RequestText);
        Updated := CopyStr(RequestText, 1, Position - 1) + Value + CopyStr(RequestText, Position + StrLen(Placeholder));
        Assert.AreEqual(0, StrPos(Updated, Placeholder), 'Substitute ' + Placeholder + ' once.');
        Clear(Request);
        Assert.IsTrue(Request.ReadFrom(Updated), Updated);
    end;

    local procedure CallSubject(LanguageId: Integer; Payload: JsonObject; Subject: Text) Response: JsonObject
    begin
        Response := CallType("Message Type ori"::"CSP.Users.Prepare", LanguageId, Payload, Subject);
    end;

    local procedure CallType(MessageType: Enum "Message Type ori"; LanguageId: Integer; Payload: JsonObject; Subject: Text) Response: JsonObject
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
        Payload.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", CopyStr(Subject, 1, 250), '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'The answer is JSON.');
        LastResponse := CopyStr(ResponseText, 1, 1000);
    end;

    local procedure Call(LanguageId: Integer; Payload: JsonObject) Response: JsonObject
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
        Payload.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.Users.Prepare", "Message Version ori"::"1.0", 'csp-users-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    /// <summary>CSP#109: An enabled user's state fingerprint is independent of language.</summary>
    [Test]
    procedure Scenario_AC08_UserState_Fingerprint_LanguageStable()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        Applier: Codeunit "CSP User State Applier ori";
        UserSid: Guid;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
    begin
        // Story #109, AC08 | Time: None | Risk: Seat restored by existing helper
        // [GIVEN] An enabled synthetic user with an access-control assignment.
        Initialize();
        UserSid := NewUser(true);
        AssignRole(UserSid, 'D365 READ');
        Assert.IsTrue(IsEnabled(UserSid), 'Fixture user must be enabled.');
        Assert.IsTrue(HasRole(UserSid, 'D365 READ'), 'Fixture assignment must exist.');
        TempRequest.SetPayload(StatePayload(UserSid, 'Disabled'));
        TempRequest.Insert();
        // [WHEN] Fingerprinting the same state in both languages.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        English := Applier.Fingerprint(TempRequest);
        GlobalLanguage(1039);
        Icelandic := Applier.Fingerprint(TempRequest);
        GlobalLanguage(SavedLanguage);
        // [THEN] The populated enabled state is identical.
        Assert.IsTrue(English.Contains('State=1;'), 'The enabled state must contribute.');
        Assert.AreEqual(English, Icelandic, 'UserState fingerprints must be language invariant.');
        DeleteFingerprintUser(UserSid);
        RestoreBorrowedSeat();
    end;

    /// <summary>CSP#109: Populated personalization language and locale IDs produce invariant fingerprints.</summary>
    [Test]
    procedure Scenario_AC10_UserSettings_Fingerprint_LanguageStable()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        Personalization: Record "User Personalization";
        Applier: Codeunit "CSP User Settings Applier ori";
        Payload: JsonObject;
        UserSid: Guid;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
    begin
        // Story #109, AC10 | Time: None | Risk: None
        // [GIVEN] Both numeric personalization properties exist and are selected by the payload.
        Initialize();
        UserSid := NewUser(false);
        SeedFingerprintPersonalization(UserSid, 1033, 1033);
        Personalization.Get(UserSid);
        Assert.AreEqual(1033, Personalization."Language ID", 'Fixture language must be populated.');
        Assert.AreEqual(1033, Personalization."Locale ID", 'Fixture locale must be populated.');
        Payload := SettingsPayload(UserSid, 'X Fingerprint');
        Payload.Add('languageId', '1039');
        Payload.Add('localeId', '1039');
        TempRequest.SetPayload(Payload);
        TempRequest.Insert();
        // [WHEN] Fingerprinting the same state in both languages.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        English := Applier.Fingerprint(TempRequest);
        GlobalLanguage(1039);
        Icelandic := Applier.Fingerprint(TempRequest);
        GlobalLanguage(SavedLanguage);
        // [THEN] Both IDs remain plain invariant text.
        Assert.IsTrue(English.Contains('languageId=1033;'), 'Language ID must contribute.');
        Assert.IsTrue(English.Contains('localeId=1033;'), 'Locale ID must contribute.');
        Assert.AreEqual(English, Icelandic, 'UserSettings fingerprints must be language invariant.');
        DeleteFingerprintUser(UserSid);
    end;

    /// <summary>CSP#109: Missing template permissions and differing language/locale settings contribute invariant copy tokens.</summary>
    [Test]
    procedure Scenario_AC11_UserCopy_Fingerprint_LanguageStable()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        Applier: Codeunit "CSP User Copy Applier ori";
        SettingsApplier: Codeunit "CSP User Settings Applier ori";
        Target: Guid;
        Template: Guid;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
    begin
        // Story #109, AC11 | Time: None | Risk: None
        // [GIVEN] A template assignment absent on the target and differing personalization IDs.
        Initialize();
        Target := NewUser(false);
        Template := NewUser(false);
        AssignRole(Template, 'D365 READ');
        SeedFingerprintPersonalization(Target, 1033, 1033);
        SeedFingerprintPersonalization(Template, 1039, 1039);
        Assert.IsTrue(HasRole(Template, 'D365 READ'), 'Template assignment must exist.');
        Assert.IsFalse(HasRole(Target, 'D365 READ'), 'Target must lack the template assignment.');
        Assert.AreNotEqual(SettingsApplier.GetCurrent(Target, 'languageId'), SettingsApplier.GetCurrent(Template, 'languageId'), 'Template language must differ.');
        Assert.AreNotEqual(SettingsApplier.GetCurrent(Target, 'localeId'), SettingsApplier.GetCurrent(Template, 'localeId'), 'Template locale must differ.');
        TempRequest.SetPayload(CopyPayload(Target, Template));
        TempRequest.Insert();
        // [WHEN] Fingerprinting the same copy in both languages.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        English := Applier.Fingerprint(TempRequest);
        GlobalLanguage(1039);
        Icelandic := Applier.Fingerprint(TempRequest);
        GlobalLanguage(SavedLanguage);
        // [THEN] Both missing permission and setting tokens remain identical.
        Assert.IsTrue(English.Contains('D365 READ'), 'The missing permission must contribute.');
        Assert.IsTrue(English.Contains('languageId'), 'The differing language must contribute.');
        Assert.IsTrue(English.Contains('localeId'), 'The differing locale must contribute.');
        Assert.AreEqual(English, Icelandic, 'UserCopy fingerprints must be language invariant.');
        DeleteFingerprintUser(Target);
        DeleteFingerprintUser(Template);
    end;

    local procedure SeedFingerprintPersonalization(UserSid: Guid; LanguageId: Integer; LocaleId: Integer)
    var
        Personalization: Record "User Personalization";
    begin
        if not Personalization.Get(UserSid) then begin
            Personalization.Init();
            Personalization."User SID" := UserSid;
            Personalization.Insert();
        end;
        Personalization."Language ID" := LanguageId;
        Personalization."Locale ID" := LocaleId;
        Personalization.Modify();
    end;

    local procedure DeleteFingerprintUser(UserSid: Guid)
    var
        User: Record User;
        AccessControl: Record "Access Control";
        Personalization: Record "User Personalization";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.DeleteAll();
        if Personalization.Get(UserSid) then
            Personalization.Delete();
        User.Get(UserSid);
        User.Delete(true);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        RestoreBorrowedSeat();
        ElevationMgt.SetClock(0DT);
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
    end;

    local procedure AssignCspRole()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := CspRoleTok;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure PrepareState(UserSid: Guid; State: Text): Guid
    var
        ConfirmUrl: Text;
    begin
        exit(Mgt.Create("CSP Change Type ori"::UserState, StatePayload(UserSid, State), 'x', ConfirmUrl));
    end;

    local procedure PrepareSettings(UserSid: Guid; FullName: Text): Guid
    var
        ConfirmUrl: Text;
    begin
        exit(Mgt.Create("CSP Change Type ori"::UserSettings, SettingsPayload(UserSid, FullName), 'x', ConfirmUrl));
    end;

    local procedure StatePayload(UserSid: Guid; State: Text) Result: JsonObject
    begin
        Result.Add('userSecurityId', Format(UserSid, 0, 4));
        Result.Add('state', State);
    end;

    local procedure SettingsPayload(UserSid: Guid; FullName: Text) Result: JsonObject
    begin
        Result.Add('userSecurityId', Format(UserSid, 0, 4));
        Result.Add('fullName', FullName);
    end;

    local procedure CopyPayload(Target: Guid; Template: Guid) Result: JsonObject
    begin
        Result.Add('userSecurityId', Format(Target, 0, 4));
        Result.Add('templateUserSecurityId', Format(Template, 0, 4));
    end;

    local procedure BulkStep(TypeName: Text; Payload: JsonObject) Result: JsonObject
    begin
        Result.Add('changeType', TypeName);
        Result.Add('payload', Payload);
    end;

    local procedure NewUser(Enabled: Boolean): Guid
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPTST' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        if Enabled then
            SetState(User."User Security ID", true);
        exit(User."User Security ID");
    end;

    local procedure SetState(UserSid: Guid; Enabled: Boolean)
    var
        User: Record User;
    begin
        User.Get(UserSid);
        if Enabled then begin
            if User.State = User.State::Enabled then
                exit;
            FreeFullUserSeat(UserSid);
            EnableUser(UserSid);
        end else
            DisableUser(UserSid);
    end;

    local procedure EnableUser(UserSid: Guid)
    var
        User: Record User;
    begin
        User.Get(UserSid);
        if User.State = User.State::Enabled then
            exit;
        User.Validate(State, User.State::Enabled);
        User.Modify(true);
    end;

    local procedure DisableUser(UserSid: Guid)
    var
        User: Record User;
    begin
        User.Get(UserSid);
        if User.State = User.State::Disabled then
            exit;
        User.Validate(State, User.State::Disabled);
        User.Modify(true);
    end;

    local procedure AssertSelfDisableNeedsAcknowledgement()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Payload: JsonObject;
        ConfirmUrl: Text;
        RequestId: Guid;
        ExtraSid: Guid;
    begin
        ExtraSid := EnsureCallerIsNotTheLastSuper();
        asserterror Mgt.Create("CSP Change Type ori"::UserState, StatePayload(UserSecurityId(), 'Disabled'), 'x', ConfirmUrl);
        if GlobalLanguage() = 1039 then
            Assert.ExpectedError('þinn eigin aðgang')
        else
            Assert.ExpectedError('You are disabling your own account.');
        // asserterror rolls this test's writes back, so the SUPER seeded for the refusal is gone.
        if not CallerHasAnotherEnabledSuper() then begin
            Clear(BorrowedSeatUser);
            ExtraSid := EnsureCallerIsNotTheLastSuper();
        end;
        Payload := StatePayload(UserSecurityId(), 'Disabled');
        Payload.Add('acknowledgeSelf', true);
        RequestId := Mgt.Create("CSP Change Type ori"::UserState, Payload, 'x', ConfirmUrl);
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Warning, true);
        if GlobalLanguage() = 1039 then
            TempLines.SetFilter(Description, '*eigin aðgang*')
        else
            TempLines.SetFilter(Description, '*own account*');
        Assert.AreEqual(1, TempLines.Count(), 'The own-account warning must be shown.');
        if not IsNullGuid(ExtraSid) then
            ReleaseEnabledUser(ExtraSid)
        else
            RestoreBorrowedSeat();
    end;

    local procedure EnsureCallerIsNotTheLastSuper(): Guid
    var
        Helper: Codeunit "CSP User Helper ori";
        OtherSid: Guid;
    begin
        if not Helper.IsSuperUser(UserSecurityId()) then
            exit;
        if Helper.CountOtherEnabledSupers(UserSecurityId()) > 0 then
            exit;
        OtherSid := NewUser(false);
        SetState(OtherSid, true);
        AssignRole(OtherSid, 'SUPER');
        exit(OtherSid);
    end;

    local procedure CallerHasAnotherEnabledSuper(): Boolean
    var
        Helper: Codeunit "CSP User Helper ori";
    begin
        exit(Helper.CountOtherEnabledSupers(UserSecurityId()) > 0);
    end;

    local procedure DisableOtherEnabledSupers(var Disabled: List of [Guid])
    var
        AccessControl: Record "Access Control";
        Helper: Codeunit "CSP User Helper ori";
        Seen: List of [Guid];
        UserSid: Guid;
        Guard: Integer;
    begin
        Guard := 0;
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        if AccessControl.FindSet() then
            repeat
                UserSid := AccessControl."User Security ID";
                if (UserSid <> UserSecurityId()) and (not Seen.Contains(UserSid)) and Helper.IsEnabled(UserSid) then begin
                    Seen.Add(UserSid);
                    DisableUser(UserSid);
                    Disabled.Add(UserSid);
                    Guard += 1;
                end;
            until (AccessControl.Next() = 0) or (Guard >= 100);
    end;

    local procedure ReenableUsers(Disabled: List of [Guid])
    var
        UserSid: Guid;
    begin
        foreach UserSid in Disabled do
            EnableUser(UserSid);
    end;

    local procedure ReleaseEnabledUser(UserSid: Guid)
    var
        User: Record User;
    begin
        if not IsNullGuid(UserSid) then
            if User.Get(UserSid) then
                DisableUser(UserSid);
        RestoreBorrowedSeat();
    end;

    local procedure RestoreBorrowedSeat()
    var
        User: Record User;
        Donor: Guid;
    begin
        if IsNullGuid(BorrowedSeatUser) then
            exit;
        Donor := BorrowedSeatUser;
        Clear(BorrowedSeatUser);
        if not User.Get(Donor) then
            exit;
        if CopyStr(User."User Name", 1, 6) = 'CSPTST' then
            exit;
        EnableUser(Donor);
    end;

    local procedure FreeFullUserSeat(KeepUserSid: Guid): Guid
    var
        FreedSid: Guid;
    begin
        FreedSid := TryFreeSeat(KeepUserSid, true);
        if not IsNullGuid(FreedSid) then
            exit(FreedSid);
        exit(TryFreeSeat(KeepUserSid, false));
    end;

    local procedure TryFreeSeat(KeepUserSid: Guid; OwnUsersOnly: Boolean): Guid
    var
        User: Record User;
        Helper: Codeunit "CSP User Helper ori";
        UserSid: Guid;
    begin
        User.SetRange(State, User.State::Enabled);
        if OwnUsersOnly then
            User.SetFilter("User Name", 'CSPTST*');
        if User.FindSet() then
            repeat
                UserSid := User."User Security ID";
                if CanDonateSeat(Helper, UserSid, KeepUserSid) then begin
                    DisableUser(UserSid);
                    if CopyStr(User."User Name", 1, 6) <> 'CSPTST' then
                        BorrowedSeatUser := UserSid;
                    exit(UserSid);
                end;
            until User.Next() = 0;
    end;

    local procedure CanDonateSeat(var Helper: Codeunit "CSP User Helper ori"; UserSid: Guid; KeepUserSid: Guid): Boolean
    begin
        if (UserSid = UserSecurityId()) or (UserSid = KeepUserSid) or (UserSid = BorrowedSeatUser) then
            exit(false);
        // A SUPER donor would change the enabled-SUPER count that the state fingerprint contains.
        exit(not Helper.IsSuperUser(UserSid));
    end;

    local procedure DisableOwnEnabledUsers()
    var
        User: Record User;
        Ids: List of [Guid];
        UserSid: Guid;
    begin
        User.SetRange(State, User.State::Enabled);
        User.SetFilter("User Name", 'CSPTST*');
        if User.FindSet() then
            repeat
                Ids.Add(User."User Security ID");
            until User.Next() = 0;
        foreach UserSid in Ids do
            if UserSid <> UserSecurityId() then
                DisableUser(UserSid);
    end;

    local procedure IsEnabled(UserSid: Guid): Boolean
    var
        User: Record User;
    begin
        User.Get(UserSid);
        exit(User.State = User.State::Enabled);
    end;

    local procedure SetLanguage(UserSid: Guid; LanguageId: Integer)
    var
        TempUserSettings: Record "User Settings" temporary;
        UserSettings: Codeunit "User Settings";
    begin
        UserSettings.GetUserSettings(UserSid, TempUserSettings);
        TempUserSettings."Language ID" := LanguageId;
        UserSettings.UpdateUserSettings(TempUserSettings);
    end;

    local procedure SetFullName(UserSid: Guid; FullName: Text)
    var
        User: Record User;
    begin
        User.Get(UserSid);
        User."Full Name" := CopyStr(FullName, 1, MaxStrLen(User."Full Name"));
        User.Modify();
    end;

    local procedure GetFullName(UserSid: Guid): Text
    var
        User: Record User;
    begin
        User.Get(UserSid);
        exit(User."Full Name");
    end;

    local procedure AssignRole(UserSid: Guid; RoleId: Text)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := CopyStr(RoleId, 1, MaxStrLen(AccessControl."Role ID"));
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

    local procedure DeleteSupers()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.DeleteAll(false);
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests of the AccessControl change type: add, remove, the last-SUPER guard and the SUPER warning.</summary>
codeunit 98406 "CSP AccessControl Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        PermissionsMock: Codeunit "Permissions Mock";

    /// <summary>Confirming an add assigns the permission set.</summary>
    [Test]
    procedure Scenario_AC03_Add_AssignsRole()
    var
        AccessControl: Record "Access Control";
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        RequestId := Prepare('Add', UserSid, 'D365 BASIC');
        Assert.IsFalse(HasRole(UserSid, 'D365 BASIC'), 'Nothing applies before the confirmation.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", 'D365 BASIC');
        Assert.IsFalse(AccessControl.IsEmpty(), 'The role must be assigned.');
        AccessControl.FindFirst();
        Assert.AreEqual(AccessControl.Scope::System, AccessControl.Scope, 'A missing scope is the Access Control System option.');
    end;

    /// <summary>A tenant scope is stored as the Access Control Tenant option.</summary>
    [Test]
    procedure Scenario_AC03_TenantScope_StoredAsTenant()
    var
        AccessControl: Record "Access Control";
        RequestPayload: JsonObject;
        ConfirmUrl: Text;
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        RequestPayload := Payload('Add', UserSid, 'D365 BASIC');
        RequestPayload.Add('scope', 'Tenant');
        RequestId := Mgt.Create("CSP Change Type ori"::AccessControl, RequestPayload, 'Test', ConfirmUrl);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", 'D365 BASIC');
        AccessControl.FindFirst();
        Assert.AreEqual(AccessControl.Scope::Tenant, AccessControl.Scope, 'Tenant scope must be the Access Control Tenant option.');
    end;

    /// <summary>Confirming a remove deletes the assignment.</summary>
    [Test]
    procedure Scenario_AC03_Remove_DeletesRole()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        AssignRole(UserSid, 'D365 BASIC');
        RequestId := Prepare('Remove', UserSid, 'D365 BASIC');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasRole(UserSid, 'D365 BASIC'), 'The role must be removed.');
    end;

    /// <summary>Adding SUPER shows a warning line.</summary>
    [Test]
    procedure Scenario_AC03_SuperGrant_HasWarning()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ConfirmUrl: Text;
    begin
        Initialize();
        RequestId := Mgt.Create("CSP Change Type ori"::AccessControl, ElevatedPayload(NewUser(), 'SUPER'), 'Test', ConfirmUrl);
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Warning, true);
        Assert.AreEqual(1, TempLines.Count(), 'A SUPER grant must carry a warning.');
    end;

    /// <summary>CSP#76 AC12: a staged AccessControl Add of SUPER that is not time-bound is refused at confirmation and no Access Control row is written.</summary>
    [Test]
    procedure Scenario_AC12_Applier_NotTimeBound_Refused()
    var
        Request: Record "CSP Change Request ori";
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
        UserSid := NewUser();
        RequestId := Mgt.Create("CSP Change Type ori"::AccessControl, ElevatedPayload(UserSid, 'SUPER'), 'Test', ConfirmUrl);
        Request.Get(RequestId);
        Request.SetPayload(Payload('Add', UserSid, 'SUPER'));
        Request."Requested By" := 'CSP OTHER USER';
        Request.Modify();
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A permanent SUPER grant must be refused at confirmation.');
        Assert.IsTrue(ResultText.Contains('time-bound'), 'The refusal names the rule. ' + ResultText);
        Assert.IsFalse(HasRole(UserSid, 'SUPER'), 'No Access Control row may be written.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A plain role has no warning.</summary>
    [Test]
    procedure Scenario_AC03_PlainGrant_NoWarning()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
    begin
        Initialize();
        RequestId := Prepare('Add', NewUser(), 'D365 BASIC');
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Warning, true);
        Assert.IsTrue(TempLines.IsEmpty(), 'A plain grant must not carry a warning.');
    end;

    /// <summary>The last enabled SUPER user can never lose SUPER.</summary>
    [Test]
    procedure Scenario_AC03_LastSuper_CannotBeRemoved()
    var
        ConfirmUrl: Text;
        UserSid: Guid;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        DisableOtherSupers();
        UserSid := NewUser();
        AssignRole(UserSid, 'SUPER');
        asserterror Mgt.Create("CSP Change Type ori"::AccessControl, Payload('Remove', UserSid, 'SUPER'), 'x', ConfirmUrl);
        Assert.ExpectedError('The last enabled SUPER user cannot lose SUPER.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>When another SUPER exists, one SUPER can be removed.</summary>
    [Test]
    procedure Scenario_AC03_OtherSuperExists_CanRemove()
    var
        UserSid: Guid;
        OtherSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        OtherSid := NewUser();
        EnableUser(OtherSid);
        AssignRole(OtherSid, 'SUPER');
        UserSid := NewUser();
        AssignRole(UserSid, 'SUPER');
        RequestId := Prepare('Remove', UserSid, 'SUPER');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasRole(UserSid, 'SUPER'), 'SUPER must be removed.');
        DisableUser(OtherSid);
    end;

    /// <summary>A change of the user's permission sets after preparing refuses the confirmation.</summary>
    [Test]
    procedure Scenario_AC02_StateChangedAfterPrepare_Refused()
    var
        Request: Record "CSP Change Request ori";
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        RequestId := Prepare('Add', UserSid, 'D365 BASIC');
        AssignRole(UserSid, 'D365 BASIC');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'Confirm must be refused when the state changed.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a changed state.');
    end;

    /// <summary>An unknown action is refused when preparing.</summary>
    [Test]
    procedure Scenario_AC03_InvalidAction_Refused()
    var
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        asserterror Mgt.Create("CSP Change Type ori"::AccessControl, Payload('Delete', NewUser(), 'D365 BASIC'), 'x', ConfirmUrl);
        Assert.ExpectedError('The action must be Add, Remove or Extend.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Removing a permission set the user does not have is refused.</summary>
    [Test]
    procedure Scenario_AC03_RemoveNotAssigned_Refused()
    var
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        asserterror Mgt.Create("CSP Change Type ori"::AccessControl, Payload('Remove', NewUser(), 'D365 BASIC'), 'x', ConfirmUrl);
        Assert.ExpectedError('The user does not have this permission set.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Adding a permission set the user already has is refused.</summary>
    [Test]
    procedure Scenario_AC03_AddAlreadyAssigned_Refused()
    var
        ConfirmUrl: Text;
        UserSid: Guid;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        UserSid := NewUser();
        AssignRole(UserSid, 'D365 BASIC');
        asserterror Mgt.Create("CSP Change Type ori"::AccessControl, Payload('Add', UserSid, 'D365 BASIC'), 'x', ConfirmUrl);
        Assert.ExpectedError('The user already has this permission set.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A confirmer without permission to change user permission sets is refused.</summary>
    [Test]
    procedure Scenario_AC02_ConfirmerWithoutAccessControlWrite_Refused()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        RequestId := Prepare('Add', UserSid, 'D365 BASIC');
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without write permission must be refused.');
        Assert.IsFalse(HasRole(UserSid, 'D365 BASIC'), 'Nothing may be applied.');
    end;

    /// <summary>CSP#20 AC1: a per-company grant stores the company name and leaves other companies alone.</summary>
    [Test]
    procedure Scenario_CSP20_AC1_CompanyGrant_AssignsInCompanyOnly()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        RequestId := PrepareInCompany('Add', UserSid, 'D365 BASIC', CompanyName());
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsTrue(HasRoleIn(UserSid, 'D365 BASIC', CompanyName()), 'The role must be assigned in the company.');
        Assert.IsFalse(HasRoleIn(UserSid, 'D365 BASIC', ''), 'A per-company grant must not be global.');
    end;

    /// <summary>CSP#20 AC1: a per-company revoke removes only that company's assignment; the global one stays.</summary>
    [Test]
    procedure Scenario_CSP20_AC1_CompanyRevoke_KeepsGlobal()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        AssignRoleIn(UserSid, 'D365 BASIC', '');
        AssignRoleIn(UserSid, 'D365 BASIC', CompanyName());
        RequestId := PrepareInCompany('Remove', UserSid, 'D365 BASIC', CompanyName());
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasRoleIn(UserSid, 'D365 BASIC', CompanyName()), 'The company assignment must be removed.');
        Assert.IsTrue(HasRoleIn(UserSid, 'D365 BASIC', ''), 'The global assignment must stay.');
    end;

    /// <summary>CSP#20 AC1: a global revoke removes only the global assignment; the per-company one stays.</summary>
    [Test]
    procedure Scenario_CSP20_AC1_GlobalRevoke_KeepsCompany()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        AssignRoleIn(UserSid, 'D365 BASIC', '');
        AssignRoleIn(UserSid, 'D365 BASIC', CompanyName());
        RequestId := Prepare('Remove', UserSid, 'D365 BASIC');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasRoleIn(UserSid, 'D365 BASIC', ''), 'The global assignment must be removed.');
        Assert.IsTrue(HasRoleIn(UserSid, 'D365 BASIC', CompanyName()), 'The company assignment must stay.');
    end;

    /// <summary>CSP#20 AC1: a per-company grant whose assignment appeared after the prepare is refused as stale.</summary>
    [Test]
    procedure Scenario_CSP20_AC1_CompanyGrant_StaleFingerprint_Refused()
    var
        Request: Record "CSP Change Request ori";
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        RequestId := PrepareInCompany('Add', UserSid, 'D365 BASIC', CompanyName());
        AssignRoleIn(UserSid, 'D365 BASIC', CompanyName());
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A stale request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a stale request.');
    end;

    /// <summary>CSP#20 AC1: a per-company grant by a confirmer without write access to Access Control is refused.</summary>
    [Test]
    procedure Scenario_CSP20_AC1_CompanyGrant_ConfirmerWithoutPermission_Refused()
    var
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        RequestId := PrepareInCompany('Add', UserSid, 'D365 BASIC', CompanyName());
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without permission must be refused.');
        PermissionsMock.Set('SUPER');
        Assert.IsFalse(HasRoleIn(UserSid, 'D365 BASIC', CompanyName()), 'Nothing may be applied.');
    end;

    local procedure PrepareInCompany(Action: Text; UserSid: Guid; RoleId: Text; Company: Text): Guid
    var
        RequestPayload: JsonObject;
        ConfirmUrl: Text;
    begin
        RequestPayload := Payload(Action, UserSid, RoleId);
        RequestPayload.Add('companyName', Company);
        exit(Mgt.Create("CSP Change Type ori"::AccessControl, RequestPayload, 'Test', ConfirmUrl));
    end;

    local procedure AssignRoleIn(UserSid: Guid; RoleId: Text; Company: Text)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := CopyStr(RoleId, 1, MaxStrLen(AccessControl."Role ID"));
        AccessControl."Company Name" := CopyStr(Company, 1, MaxStrLen(AccessControl."Company Name"));
        AccessControl.Insert();
    end;

    local procedure HasRoleIn(UserSid: Guid; RoleId: Text; Company: Text): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", CopyStr(RoleId, 1, MaxStrLen(AccessControl."Role ID")));
        AccessControl.SetRange("Company Name", CopyStr(Company, 1, MaxStrLen(AccessControl."Company Name")));
        exit(not AccessControl.IsEmpty());
    end;

    /// <summary>CSP#109: An enabled user's populated assignment has the same fingerprint in English and Icelandic.</summary>
    [Test]
    procedure Scenario_AC07_AccessControl_Fingerprint_LanguageStable()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        User: Record User;
        AccessControl: Record "Access Control";
        Applier: Codeunit "CSP AccessControl Applier ori";
        UserSid: Guid;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
    begin
        // Story #109, AC07 | Time: None | Risk: None
        // [GIVEN] An enabled synthetic user with an assignment.
        Initialize();
        UserSid := NewUser();
        EnableUser(UserSid);
        AssignRole(UserSid, 'D365 READ');
        User.Get(UserSid);
        Assert.AreEqual(User.State::Enabled, User.State, 'Fixture user must be enabled.');
        Assert.IsTrue(HasRole(UserSid, 'D365 READ'), 'Fixture assignment must exist.');
        TempRequest.SetPayload(Payload('Remove', UserSid, 'D365 READ'));
        TempRequest.Insert();
        // [WHEN] The same populated state is fingerprinted in both languages.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        English := Applier.Fingerprint(TempRequest);
        GlobalLanguage(1039);
        Icelandic := Applier.Fingerprint(TempRequest);
        GlobalLanguage(SavedLanguage);
        // [THEN] Both populated values contribute to identical text.
        Assert.IsTrue(English.Contains('Assigned=1;'), 'The assigned value must contribute.');
        Assert.IsTrue(English.Contains('UserEnabled=1'), 'The enabled value must contribute.');
        Assert.AreEqual(English, Icelandic, 'AccessControl fingerprints must be language invariant.');
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.DeleteAll();
        User.Delete(true);
    end;

    local procedure Initialize()
    begin
        PermissionsMock.Set('SUPER');
    end;

    local procedure Prepare(Action: Text; UserSid: Guid; RoleId: Text): Guid
    var
        ConfirmUrl: Text;
    begin
        exit(Mgt.Create("CSP Change Type ori"::AccessControl, Payload(Action, UserSid, RoleId), 'Test', ConfirmUrl));
    end;

    local procedure ElevatedPayload(UserSid: Guid; RoleId: Text) Result: JsonObject
    begin
        Result := Payload('Add', UserSid, RoleId);
        Result.Add('useDefaultEnd', true);
        Result.Add('reason', 'CSP#76 test');
        Result.Add('approveAutoRevoke', true);
    end;

    local procedure Payload(Action: Text; UserSid: Guid; RoleId: Text) Result: JsonObject
    begin
        Result.Add('action', Action);
        Result.Add('userSecurityId', Format(UserSid, 0, 4));
        Result.Add('roleId', RoleId);
    end;

    local procedure NewUser(): Guid
    var
        User: Record User;
    begin
        // Disabled so the insert does not take a full-user seat. The AL-Go test container allows 10 full users.
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPTST' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
    end;

    local procedure EnableUser(UserSid: Guid)
    var
        User: Record User;
    begin
        User.Get(UserSid);
        User.Validate(State, User.State::Enabled);
        User.Modify(true);
    end;

    local procedure DisableUser(UserSid: Guid)
    var
        User: Record User;
    begin
        if not User.Get(UserSid) then
            exit;
        User.Validate(State, User.State::Disabled);
        User.Modify(true);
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

    local procedure DisableOtherSupers()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.DeleteAll(false);
    end;
}

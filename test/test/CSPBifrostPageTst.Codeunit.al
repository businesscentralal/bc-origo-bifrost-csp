namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Reflection;
using System.TestLibraries.Utilities;

/// <summary>#195: the CSP lists open from the Bifröst page for a user with the right, and are not offered to others.</summary>
codeunit 98427 "CSP Bifrost Page Tst ori"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        TestActionNotFoundTok: Label 'TestActionNotFound', Locked = true;

    /// <summary>AC2: BIFROST CSPRead shows the three actions, and each one opens its page.</summary>
    [Test]
    procedure CSPReadUser_OpensThreePages()
    begin
        // [SCENARIO] #195 AC2, clarifications 2 and 3
        VerifyActionsOpen('BIFROST CSPRead ori');
    end;

    /// <summary>AC2: BIFROST CSP shows the three actions, and each one opens its page.</summary>
    [Test]
    procedure CSPUser_OpensThreePages()
    begin
        // [SCENARIO] #195 AC2, clarifications 2 and 3
        VerifyActionsOpen('BIFROST CSP ori');
    end;

    /// <summary>AC2: a Bifröst reader without a CSP set sees none of the actions, although D365 BASIC grants every page.</summary>
    [Test]
    procedure BifrostReader_SeesNoCSPAction()
    var
        BifrostPage: TestPage "Bifrost ori";
        LanguageId: Integer;
        PreviousLanguage: Integer;
    begin
        // [SCENARIO] #195 AC2, clarification 3
        // [GIVEN] A user with D365 BASIC and BIFROST Read
        Initialize();
        PreviousLanguage := GlobalLanguage();
        LowerPermissions.SetExactPermissionSet('D365 BASIC');
        LowerPermissions.AddPermissionSet('BIFROST Read ori');
        foreach LanguageId in TestLanguages() do begin
            GlobalLanguage(LanguageId);
            // [WHEN] The user opens the Bifröst page
            BifrostPage.OpenView();
            // [THEN] The three actions do not exist for the user
            asserterror BifrostPage.CSPChangeRequests.Invoke();
            Assert.ExpectedErrorCode(TestActionNotFoundTok);
            asserterror BifrostPage.CSPElevatedAccess.Invoke();
            Assert.ExpectedErrorCode(TestActionNotFoundTok);
            asserterror BifrostPage.CSPRoleTemplates.Invoke();
            Assert.ExpectedErrorCode(TestActionNotFoundTok);
            BifrostPage.Close();
        end;
        GlobalLanguage(PreviousLanguage);
        LowerPermissions.SetOutsideO365Scope();
    end;

    /// <summary>AC2: without the page right the actions are not on the page at all (AccessByPermission).</summary>
    [Test]
    procedure BifrostReadOnly_HasNoCSPAction()
    var
        BifrostPage: TestPage "Bifrost ori";
    begin
        // [SCENARIO] #195 AC2, clarification 3
        // [GIVEN] A user with BIFROST Read, and BIFROST LicAdm for the platform reads the page needs. No D365 set, so no right to the three pages
        Initialize();
        LowerPermissions.SetExactPermissionSet('BIFROST LicAdm ori');
        LowerPermissions.AddPermissionSet('BIFROST Read ori');
        // [WHEN] The user opens the Bifröst page
        BifrostPage.OpenView();
        // [THEN] The three actions do not exist for the user
        asserterror BifrostPage.CSPChangeRequests.Invoke();
        Assert.ExpectedErrorCode(TestActionNotFoundTok);
        asserterror BifrostPage.CSPElevatedAccess.Invoke();
        Assert.ExpectedErrorCode(TestActionNotFoundTok);
        asserterror BifrostPage.CSPRoleTemplates.Invoke();
        Assert.ExpectedErrorCode(TestActionNotFoundTok);
        BifrostPage.Close();
        LowerPermissions.SetOutsideO365Scope();
    end;

    /// <summary>The three actions stand in the ruled order, run the right pages and are promoted.</summary>
    [Test]
    procedure Actions_InOrderAndPromoted()
    var
        FirstIndex: Integer;
        SecondIndex: Integer;
        ThirdIndex: Integer;
    begin
        // [SCENARIO] #195 clarification 2: Change Requests, Elevated Access, Role Templates; also in the menu bar
        FirstIndex := VerifyAction('CSPChangeRequests', Page::"CSP Change Requests ori");
        SecondIndex := VerifyAction('CSPElevatedAccess', Page::"CSP Elevated Access ori");
        ThirdIndex := VerifyAction('CSPRoleTemplates', Page::"CSP Role Templates ori");
        Assert.AreEqual(FirstIndex + 1, SecondIndex, 'CSP Elevated Access must stand directly after CSP Change Requests.');
        Assert.AreEqual(SecondIndex + 1, ThirdIndex, 'CSP Role Templates must stand directly after CSP Elevated Access.');
    end;

    local procedure VerifyAction(ActionName: Text; PageId: Integer): Integer
    var
        PageAction: Record "Page Action";
    begin
        PageAction.SetRange("Page ID", Page::"Bifrost ori");
        PageAction.SetRange(Name, ActionName);
        Assert.IsTrue(PageAction.FindFirst(), 'The action must be on the Bifröst page: ' + ActionName);
        Assert.AreEqual(PageId, PageAction.RunObjectID, 'The action must open its own page: ' + ActionName);
        Assert.IsTrue(PageAction.Promoted, 'The action must be promoted: ' + ActionName);
        exit(PageAction."Action Index");
    end;

    local procedure VerifyActionsOpen(CSPRoleId: Code[20])
    var
        BifrostPage: TestPage "Bifrost ori";
        ChangeRequestsPage: TestPage "CSP Change Requests ori";
        ElevatedAccessPage: TestPage "CSP Elevated Access ori";
        RoleTemplatesPage: TestPage "CSP Role Templates ori";
        LanguageId: Integer;
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A user with D365 BASIC, BIFROST Read and the CSP set
        Initialize();
        PreviousLanguage := GlobalLanguage();
        LowerPermissions.SetExactPermissionSet('D365 BASIC');
        LowerPermissions.AddPermissionSet('BIFROST Read ori');
        LowerPermissions.AddPermissionSet(CSPRoleId);
        foreach LanguageId in TestLanguages() do begin
            GlobalLanguage(LanguageId);
            // [WHEN] The user opens the Bifröst page
            BifrostPage.OpenView();
            // [THEN] Each action is offered and opens its page
            Assert.IsTrue(BifrostPage.CSPChangeRequests.Visible(), StrSubstNo('CSP Change Requests must be offered (%1).', LanguageId));
            ChangeRequestsPage.Trap();
            BifrostPage.CSPChangeRequests.Invoke();
            ChangeRequestsPage.Close();
            Assert.IsTrue(BifrostPage.CSPElevatedAccess.Visible(), StrSubstNo('CSP Elevated Access must be offered (%1).', LanguageId));
            ElevatedAccessPage.Trap();
            BifrostPage.CSPElevatedAccess.Invoke();
            ElevatedAccessPage.Close();
            Assert.IsTrue(BifrostPage.CSPRoleTemplates.Visible(), StrSubstNo('CSP Role Templates must be offered (%1).', LanguageId));
            RoleTemplatesPage.Trap();
            BifrostPage.CSPRoleTemplates.Invoke();
            RoleTemplatesPage.Close();
            BifrostPage.Close();
        end;
        GlobalLanguage(PreviousLanguage);
        LowerPermissions.SetOutsideO365Scope();
    end;

    local procedure Initialize()
    var
        BifrostSetup: Record "Setup ori";
    begin
        LowerPermissions.SetOutsideO365Scope();
        BifrostSetup.InsertIfNotExists();
        Commit();
        LowerPermissions.StartLoggingNAVPermissions();
    end;

    local procedure TestLanguages() Languages: List of [Integer]
    begin
        Languages.Add(1033);
        Languages.Add(1039);
    end;
}

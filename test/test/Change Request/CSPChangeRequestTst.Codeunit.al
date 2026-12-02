namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Life cycle tests of CSP change requests, proven with the test applier.</summary>
codeunit 98405 "CSP Change Request Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        State: Codeunit "CSP Test State Tst ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        PermissionsMock: Codeunit "Permissions Mock";

    /// <summary>A pending request is applied once by its confirmer, in English.</summary>
    [Test]
    procedure Scenario_AC02_PendingToApplied_English()
    begin
        Initialize();
        VerifyPendingToApplied(1033);
    end;

    /// <summary>A pending request is applied once by its confirmer, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_PendingToApplied_Icelandic()
    begin
        Initialize();
        VerifyPendingToApplied(1039);
    end;

    /// <summary>A rejected request is not applied and cannot be confirmed later.</summary>
    [Test]
    procedure Scenario_AC02_Rejected()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(false);
        Assert.IsTrue(Mgt.Reject(RequestId, ResultText), 'Reject should succeed.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Rejected, Request.Status, 'Status after reject.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A rejected request cannot be confirmed.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Nothing may be applied.');
    end;

    /// <summary>An expired request is refused and marked Expired.</summary>
    [Test]
    procedure Scenario_AC02_Expired()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(false);
        Request.Get(RequestId);
        Request."Expires At" := CurrentDateTime() - 1000;
        Request.Modify();
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'An expired request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Expired, Request.Status, 'Status after expiry.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Nothing may be applied.');
    end;

    /// <summary>A changed fingerprint refuses the apply.</summary>
    [Test]
    procedure Scenario_AC02_FingerprintChanged_Refused()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(false);
        State.SetFingerprint('state-2');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A changed state must refuse the apply.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a changed fingerprint.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Nothing may be applied.');
    end;

    /// <summary>The same request cannot be applied twice.</summary>
    [Test]
    procedure Scenario_AC02_AppliedTwice_Refused()
    var
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(false);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'First confirm.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'Second confirm must be refused.');
        Assert.AreEqual(1, State.GetAppliedCount(), 'Applied exactly once.');
    end;

    /// <summary>A confirmer who is not permitted is refused and the request stays pending.</summary>
    [Test]
    procedure Scenario_AC02_NonPermittedConfirmer_Refused()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(false);
        State.SetDenyConfirmer(true);
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A non-permitted confirmer must be refused.');
        Assert.ExpectedMessage('Test confirmer denied.', ResultText);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request stays pending.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Nothing may be applied.');
    end;

    /// <summary>The four-eyes option refuses the requester when on.</summary>
    [Test]
    procedure Scenario_AC02_FourEyes_RefusesRequester()
    var
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(true);
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'The requester may not confirm when four eyes is on.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Nothing may be applied.');
    end;

    /// <summary>A failing apply raises its error, so the whole confirmation rolls back and nothing is half applied.</summary>
    [Test]
    procedure Scenario_AC02_ApplyFails_RollsBack()
    var
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := NewRequest(false);
        State.SetFailApply(true);
        asserterror Mgt.Confirm(RequestId, ResultText);
        Assert.ExpectedError('Test apply failed.');
    end;

    /// <summary>
    /// The CSP set grants the confirm runner that ConfirmAndRecord runs, and the Full role includes that set.
    /// The Read role does not. A direct ConfirmAndRecord call is not used here: Codeunit.Run commits, and the test runner stops that transaction.
    /// </summary>
    [Test]
    procedure Scenario_Roles_ReadCannotPrepareOrConfirm()
    begin
        PermissionsMock.Set('SUPER');
        AssertExecute('BIFROST CSP ori', Codeunit::"CSP Change Confirm Runner ori", true);
        AssertExecute('BIFROST CSPFull ori', Codeunit::"CSP Change Confirm Runner ori", true);
        AssertExecute('BIFROST CSPRead ori', Codeunit::"CSP Change Confirm Runner ori", false);
        AssertExecute('BIFROST CSPRead ori', Codeunit::"CSP Change Request Mgt ori", false);
        AssertExecute('BIFROST CSPRead ori', Codeunit::"CSP AccessControl Applier ori", false);
        AssertInsert('BIFROST CSPRead ori', false);
        AssertInsert('BIFROST CSP ori', true);
    end;

    /// <summary>The confirmation URL points at the page, and the lines describe the change.</summary>
    [Test]
    procedure Scenario_AC03_UrlAndDescribe()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ConfirmUrl: Text;
    begin
        Initialize();
        State.Reset();
        RequestId := Mgt.Create("CSP Change Type ori"::TestChange, CreateJson(), 'Target', ConfirmUrl);
        Assert.IsTrue(ConfirmUrl.Contains('73741114'), 'The link must open the confirmation page.');
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        Assert.AreEqual(1, TempLines.Count(), 'One description line.');
        Assert.AreEqual(Request."Requested By", UserId(), 'Requester recorded.');
    end;

    local procedure Initialize()
    begin
        PermissionsMock.Set('SUPER');
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
    end;

    local procedure VerifyPendingToApplied(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        PreviousLanguage: Integer;
        RequestId: Guid;
        ResultText: Text;
    begin
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        RequestId := NewRequest(false);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'New requests are pending.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply.');
        GlobalLanguage(PreviousLanguage);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'Status after confirm.');
        Assert.AreEqual(1, State.GetAppliedCount(), 'Applied exactly once.');
        Assert.AreEqual(Request."Confirmed By", UserId(), 'Confirmer recorded.');
        Audit.SetRange("Request Id", RequestId);
        Assert.AreEqual(2, Audit.Count(), 'One audit row for the request and one for the decision.');
    end;

    local procedure NewRequest(FourEyes: Boolean): Guid
    var
        ConfirmUrl: Text;
    begin
        State.Reset();
        exit(Mgt.Create("CSP Change Type ori"::TestChange, CreateJson(), 'Target', FourEyes, ConfirmUrl));
    end;

    local procedure CreateJson() Result: JsonObject
    begin
        Result.Add('value', 1);
    end;

    local procedure AssertExecute(RoleId: Code[20]; ObjectId: Integer; Expected: Boolean)
    var
        ExpandedPermission: Record "Expanded Permission";
    begin
        ExpandedPermission.SetRange("Role ID", RoleId);
        ExpandedPermission.SetRange("Object Type", ExpandedPermission."Object Type"::Codeunit);
        ExpandedPermission.SetRange("Object ID", ObjectId);
        ExpandedPermission.SetRange("Execute Permission", ExpandedPermission."Execute Permission"::Yes);
        Assert.AreEqual(Expected, not ExpandedPermission.IsEmpty(), RoleId + ' execute ' + Format(ObjectId));
    end;

    local procedure AssertInsert(RoleId: Code[20]; Expected: Boolean)
    var
        ExpandedPermission: Record "Expanded Permission";
    begin
        ExpandedPermission.SetRange("Role ID", RoleId);
        ExpandedPermission.SetRange("Object Type", ExpandedPermission."Object Type"::"Table Data");
        ExpandedPermission.SetRange("Object ID", Database::"CSP Change Request ori");
        ExpandedPermission.SetRange("Insert Permission", ExpandedPermission."Insert Permission"::Yes);
        Assert.AreEqual(Expected, not ExpandedPermission.IsEmpty(), RoleId + ' insert change request');
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// Tests of time-bound elevated access (CSP#21): grant, early revoke, extend, auto-revoke at expiry, the last-SUPER
/// guard and CSP.ElevatedAccess.List, in 1033 and 1039. Every scenario pins the injected clock to a fixed time far from
/// the wall clock, and the two languages share one arrange procedure so they differ only in language.
/// </summary>
codeunit 98424 "CSP Elevation Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        ChangeRequestMgt: Codeunit "CSP Change Request Mgt ori";
        LastResponse: Text;
        PlainRoleTok: Label 'D365 BASIC', Locked = true;
        CspRoleTok: Label 'BIFROST CSP ORI', Locked = true;
        AutoRevokeTok: Label 'auto-revoke by pre-approval', Locked = true;

    /// <summary>A time-bound grant is staged, applied only on confirm and recorded as Active, English.</summary>
    [Test]
    procedure Scenario_AC01_Grant1033()
    begin
        VerifyGrant(1033);
    end;

    /// <summary>A time-bound grant is staged, applied only on confirm and recorded as Active, Icelandic.</summary>
    [Test]
    procedure Scenario_AC01_Grant1039()
    begin
        VerifyGrant(1039);
    end;

    /// <summary>Expiry revokes at exactly validUntil, not one second before and not twice, English.</summary>
    [Test]
    procedure Scenario_AC01_ExpiryBoundary1033()
    begin
        VerifyBoundary(1033);
    end;

    /// <summary>Expiry revokes at exactly validUntil, not one second before and not twice, Icelandic.</summary>
    [Test]
    procedure Scenario_AC01_ExpiryBoundary1039()
    begin
        VerifyBoundary(1039);
    end;

    /// <summary>An early revoke is a normal staged Remove; expiry then has nothing to do, English.</summary>
    [Test]
    procedure Scenario_AC01_EarlyRevoke1033()
    begin
        VerifyEarlyRevoke(1033);
    end;

    /// <summary>An early revoke is a normal staged Remove; expiry then has nothing to do, Icelandic.</summary>
    [Test]
    procedure Scenario_AC01_EarlyRevoke1039()
    begin
        VerifyEarlyRevoke(1039);
    end;

    /// <summary>Extend is a staged request: the old record is Extended and the new end time rules, English.</summary>
    [Test]
    procedure Scenario_AC01_Extend1033()
    begin
        VerifyExtend(1033);
    end;

    /// <summary>Extend is a staged request: the old record is Extended and the new end time rules, Icelandic.</summary>
    [Test]
    procedure Scenario_AC01_Extend1039()
    begin
        VerifyExtend(1039);
    end;

    /// <summary>The auto-revoke audit row names the pre-approval and the request that carried it, English.</summary>
    [Test]
    procedure Scenario_AC02_AuditNamesPreApproval1033()
    begin
        VerifyAudit(1033);
    end;

    /// <summary>The auto-revoke audit row names the pre-approval and the request that carried it, Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_AuditNamesPreApproval1039()
    begin
        VerifyAudit(1039);
    end;

    /// <summary>Expiry never removes the last enabled SUPER user: it raises one finding instead, English.</summary>
    [Test]
    procedure Scenario_AC02_LastSuper1033()
    var
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        VerifyLastSuper();
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Without a stored approval the access is not revoked and a finding is raised.</summary>
    [Test]
    procedure Scenario_AC02_NoStoredApproval_NotRevoked()
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        UserSid := Arrange(1033, Data);
        Elevated.SetRange("User Security ID", UserSid);
        Elevated.FindFirst();
        Elevated."Auto Revoke Approved" := false;
        Elevated.Modify();
        ElevationMgt.SetClock(Elevated."Expires At");
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'Without a stored approval nothing is revoked.');
        Assert.IsTrue(HasRole(UserSid, PlainRoleTok), 'The permission set must stay.');
        Elevated.Get(Elevated."Entry No.");
        Assert.AreNotEqual('', Elevated.Finding, 'A finding must be raised.');
        asserterror ElevationMgt.CheckApproval(Elevated);
        Assert.ExpectedError('no approval of the auto-revoke');
        Cleanup();
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Invalid input is refused before anything is written, English.</summary>
    [Test]
    procedure Scenario_AC04_InvalidInput1033()
    begin
        VerifyInvalid(1033);
    end;

    /// <summary>Invalid input is refused before anything is written, Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_InvalidInput1039()
    begin
        VerifyInvalid(1039);
    end;

    /// <summary>CSP.ElevatedAccess.List returns active and expiring records, English.</summary>
    [Test]
    procedure Scenario_AC03_List1033()
    begin
        VerifyList(1033);
    end;

    /// <summary>CSP.ElevatedAccess.List returns active and expiring records, Icelandic.</summary>
    [Test]
    procedure Scenario_AC03_List1039()
    begin
        VerifyList(1039);
    end;

    /// <summary>A plain user is refused by CSP.ElevatedAccess.List and no data leaks, English.</summary>
    [Test]
    procedure Scenario_AC03_PlainRefused1033()
    begin
        VerifyRefused(1033);
    end;

    /// <summary>A plain user is refused by CSP.ElevatedAccess.List and no data leaks, Icelandic.</summary>
    [Test]
    procedure Scenario_AC03_PlainRefused1039()
    begin
        VerifyRefused(1039);
    end;

    /// <summary>The contract of the new read type is published.</summary>
    [Test]
    procedure Scenario_AC04_Contract_Published()
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Contract: JsonObject;
    begin
        Initialize();
        Assert.IsTrue(ContractMgt.GetContract("Message Type ori"::"CSP.ElevatedAccess.List", Contract), 'The type must publish a contract.');
        Cleanup();
    end;

    /// <summary>CSP#70 AC1/AC6: Add SUPER without validUntil ends 2 hours after Apply, English.</summary>
    [Test]
    procedure Scenario_70_AC01_DefaultSuper1033()
    begin
        VerifyDefaultGrant(1033, 'SUPER');
    end;

    /// <summary>CSP#70 AC1/AC6: Add SECURITY without validUntil ends 2 hours after Apply, Icelandic.</summary>
    [Test]
    procedure Scenario_70_AC01_DefaultSecurity1039()
    begin
        VerifyDefaultGrant(1039, 'SECURITY');
    end;

    /// <summary>CSP#70 AC2/AC3: refusals for reason, consent and more than 8 hours, English.</summary>
    [Test]
    procedure Scenario_70_AC02_AC03_Refusals1033()
    begin
        VerifyPrivilegedRefusals(1033);
    end;

    /// <summary>CSP#70 AC2/AC3: refusals for reason, consent and more than 8 hours, Icelandic.</summary>
    [Test]
    procedure Scenario_70_AC02_AC03_Refusals1039()
    begin
        VerifyPrivilegedRefusals(1039);
    end;

    /// <summary>CSP#70 AC4/AC5/AC6: extensions are capped at 8 hours after the first grant, English.</summary>
    [Test]
    procedure Scenario_70_AC04_ExtendCap1033()
    begin
        VerifyExtendCap(1033);
    end;

    /// <summary>CSP#70 AC4/AC5/AC6: extensions are capped at 8 hours after the first grant, Icelandic.</summary>
    [Test]
    procedure Scenario_70_AC04_ExtendCap1039()
    begin
        VerifyExtendCap(1039);
    end;

    /// <summary>CSP#70 AC7: the confirmation page shows the default end and the latest end, English.</summary>
    [Test]
    procedure Scenario_70_AC07_Describe1033()
    begin
        VerifyDescribe(1033);
    end;

    /// <summary>CSP#70 AC7: the confirmation page shows the default end and the latest end, Icelandic.</summary>
    [Test]
    procedure Scenario_70_AC07_Describe1039()
    begin
        VerifyDescribe(1039);
    end;

    /// <summary>CSP#70 AC8: other permission sets stay permanent and have no 8-hour cap.</summary>
    [Test]
    procedure Scenario_70_AC08_OtherSetsUncapped()
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
        Request: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        Request := BaseRequest('Add', UserSid);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, 1033));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(ChangeRequestMgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsTrue(HasRole(UserSid, PlainRoleTok), 'The plain set is assigned.');
        Elevated.SetRange("User Security ID", UserSid);
        Assert.IsTrue(Elevated.IsEmpty(), 'A plain Add without validUntil is permanent.');
        Cleanup();
        Initialize();
        UserSid := NewUser();
        Request := ElevatedRequest(UserSid, Clock() + 10 * 3600000);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, 1033));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(ChangeRequestMgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Elevated.SetRange("User Security ID", UserSid);
        Elevated.FindFirst();
        Assert.AreEqual(Clock() + 10 * 3600000, Elevated."Expires At", 'No 8-hour cap on other sets.');
        Cleanup();
    end;

    /// <summary>CSP#70 AC10: an old record without First Granted At is capped from its own Granted At.</summary>
    [Test]
    procedure Scenario_70_AC10_OldRecordFallsBack()
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Request: JsonObject;
    begin
        Initialize();
        UserSid := NewUser();
        AssignRole(UserSid, 'SECURITY');
        Elevated.Init();
        Elevated."User Security ID" := UserSid;
        Elevated."Role ID" := 'SECURITY';
        Elevated."Granted At" := Clock() - 7 * 3600000;
        Elevated."Expires At" := Clock() + 1800000;
        Elevated."Auto Revoke Approved" := true;
        Elevated.Status := Elevated.Status::Active;
        Elevated.Insert();
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Clock() + 3600000 + 1000);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, 1033), 'PreconditionFailed', Format(Clock() + 3600000, 0, 9));
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Clock() + 3600000);
        VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, 1033));
        Cleanup();
    end;

    /// <summary>CSP#70 AC11: a default grant is auto-revoked at its end time.</summary>
    [Test]
    procedure Scenario_70_AC11_DefaultGrantExpires()
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
    begin
        Initialize();
        UserSid := NewUser();
        GrantPrivileged(1033, UserSid, 'SECURITY', 0DT, Clock());
        Assert.IsTrue(HasRole(UserSid, 'SECURITY'), 'SECURITY is granted.');
        ElevationMgt.SetClock(Clock() + 2 * 3600000 - 1000);
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'Not yet.');
        ElevationMgt.SetClock(Clock() + 2 * 3600000);
        Assert.AreEqual(1, ElevationMgt.ExpireDue(), 'The default end revokes.');
        Assert.IsFalse(HasRole(UserSid, 'SECURITY'), 'SECURITY is removed.');
        Elevated.SetRange("User Security ID", UserSid);
        Elevated.FindFirst();
        Assert.AreEqual(Elevated.Status::Expired, Elevated.Status, 'The record is Expired.');
        Assert.AreEqual(AutoRevokeTok, Elevated."Closed By", 'Auto-revoke by pre-approval.');
        Cleanup();
    end;

    /// <summary>A refused Add names the key to correct and creates no request, English.</summary>
    [Test]
    procedure Scenario_125_AC01_AC04_AddNamesKey1033()
    begin
        VerifyAddRefusedKeys(1033);
    end;

    /// <summary>A refused Add names the key to correct and creates no request, Icelandic.</summary>
    [Test]
    procedure Scenario_125_AC01_AC04_AddNamesKey1039()
    begin
        VerifyAddRefusedKeys(1039);
    end;

    /// <summary>A refused Extend names the key to correct and creates no request, English.</summary>
    [Test]
    procedure Scenario_125_AC04_AC05_ExtendNamesKey1033()
    begin
        VerifyExtendRefusedKeys(1033);
    end;

    /// <summary>A refused Extend names the key to correct and creates no request, Icelandic.</summary>
    [Test]
    procedure Scenario_125_AC04_AC05_ExtendNamesKey1039()
    begin
        VerifyExtendRefusedKeys(1039);
    end;

    /// <summary>A refusal about the assignment itself names action and creates no request, English.</summary>
    [Test]
    procedure Scenario_125_AC05_AssignmentNamesAction1033()
    begin
        VerifyAssignmentRefusedKeys(1033);
    end;

    /// <summary>A refusal about the assignment itself names action and creates no request, Icelandic.</summary>
    [Test]
    procedure Scenario_125_AC05_AssignmentNamesAction1039()
    begin
        VerifyAssignmentRefusedKeys(1039);
    end;

    /// <summary>CSP#159: limit defaults to 100, below 1 is used as 1 and above 500 as 500, English.</summary>
    [Test]
    procedure Scenario_159_LimitCaps1033()
    begin
        VerifyLimitCaps(1033);
    end;

    /// <summary>CSP#159: limit defaults to 100, below 1 is used as 1 and above 500 as 500, Icelandic.</summary>
    [Test]
    procedure Scenario_159_LimitCaps1039()
    begin
        VerifyLimitCaps(1039);
    end;

    /// <summary>CSP#159: truncated is true only when more matching records exist than were returned, English.</summary>
    [Test]
    procedure Scenario_159_LimitTruncated1033()
    begin
        VerifyLimitTruncated(1033);
    end;

    /// <summary>CSP#159: truncated is true only when more matching records exist than were returned, Icelandic.</summary>
    [Test]
    procedure Scenario_159_LimitTruncated1039()
    begin
        VerifyLimitTruncated(1039);
    end;

    /// <summary>CSP#159: a limit that is not a whole number is still refused, English.</summary>
    [Test]
    procedure Scenario_159_LimitRefused1033()
    begin
        VerifyLimitRefused(1033);
    end;

    /// <summary>CSP#159: a limit that is not a whole number is still refused, Icelandic.</summary>
    [Test]
    procedure Scenario_159_LimitRefused1039()
    begin
        VerifyLimitRefused(1039);
    end;

    /// <summary>CSP#159: the help states the default and both caps in both languages.</summary>
    [Test]
    procedure Scenario_159_LimitHelp()
    var
        SavedLanguage: Integer;
        EnglishHelp: Text;
        IcelandicHelp: Text;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        EnglishHelp := LimitHelp();
        GlobalLanguage(1039);
        IcelandicHelp := LimitHelp();
        GlobalLanguage(SavedLanguage);
        Assert.IsTrue(EnglishHelp.Contains('Default 100.'), 'The default: ' + EnglishHelp);
        Assert.IsTrue(EnglishHelp.Contains('below 1 is used as 1,'), 'The lower cap: ' + EnglishHelp);
        Assert.IsTrue(EnglishHelp.Contains('above 500 is used as 500.'), 'The upper cap: ' + EnglishHelp);
        Assert.AreEqual(EnglishHelp, IcelandicHelp, 'The help is English in both languages.');
    end;

    /// <summary>CSP#205: a decimal limit and expiringWithinMinutes are rounded; text and null are refused, English.</summary>
    [Test]
    procedure Scenario_205_DecimalFilters1033()
    begin
        VerifyDecimalFilters(1033);
    end;

    /// <summary>CSP#205: a decimal limit and expiringWithinMinutes are rounded; text and null are refused, Icelandic.</summary>
    [Test]
    procedure Scenario_205_DecimalFilters1039()
    begin
        VerifyDecimalFilters(1039);
    end;

    /// <summary>CSP#205: a decimal reminderMinutes is rounded before its range is checked, English.</summary>
    [Test]
    procedure Scenario_205_DecimalReminder1033()
    begin
        VerifyDecimalReminder(1033);
    end;

    /// <summary>CSP#205: a decimal reminderMinutes is rounded before its range is checked, Icelandic.</summary>
    [Test]
    procedure Scenario_205_DecimalReminder1039()
    begin
        VerifyDecimalReminder(1039);
    end;

    /// <summary>CSP#205: a number or boolean in reason and ticketReference is stored as text, and a missing reason is refused, English.</summary>
    [Test]
    procedure Scenario_205_TextFields1033()
    begin
        VerifyTextFields(1033);
    end;

    /// <summary>CSP#205: a number or boolean in reason and ticketReference is stored as text, and a missing reason is refused, Icelandic.</summary>
    [Test]
    procedure Scenario_205_TextFields1039()
    begin
        VerifyTextFields(1039);
    end;

    /// <summary>CSP#205: wrong reminder and consent values are ignored unless the request is time-bound, English.</summary>
    [Test]
    procedure Scenario_205_UnusedValues1033()
    begin
        VerifyUnusedValues(1033);
    end;

    /// <summary>CSP#205: wrong reminder and consent values are ignored unless the request is time-bound, Icelandic.</summary>
    [Test]
    procedure Scenario_205_UnusedValues1039()
    begin
        VerifyUnusedValues(1039);
    end;

    /// <summary>CSP#212 AC1, AC2, AC5: the elevation check names a value that cannot be read, for Add and Extend, English.</summary>
    [Test]
    procedure Scenario_212_UnreadableValues1033()
    begin
        VerifyUnreadableValues(1033);
    end;

    /// <summary>CSP#212 AC1, AC2, AC5: the elevation check names a value that cannot be read, for Add and Extend, Icelandic.</summary>
    [Test]
    procedure Scenario_212_UnreadableValues1039()
    begin
        VerifyUnreadableValues(1039);
    end;

    local procedure VerifyDefaultGrant(LanguageId: Integer; RoleId: Text)
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
        ApplyAt: DateTime;
    begin
        Initialize();
        UserSid := NewUser();
        ApplyAt := Clock() + 1800000;
        Data := GrantPrivileged(LanguageId, UserSid, RoleId, 0DT, ApplyAt);
        Assert.IsFalse(Data.Contains('validUntil'), 'A default grant has no validUntil before Apply.');
        Assert.AreEqual(LanguageText(LanguageId, '2 hours after Apply', '2 klukkustundir eftir að beiðnin er framkvæmd'), GetText(Data, 'defaultEnd'), 'The response names the default end.');
        Assert.IsTrue(HasRole(UserSid, RoleId), 'The permission set is assigned.');
        Elevated.SetRange("User Security ID", UserSid);
        Assert.AreEqual(1, Elevated.Count(), 'One record.');
        Elevated.FindFirst();
        Assert.AreEqual(Elevated.Status::Active, Elevated.Status, 'Active.');
        Assert.AreEqual(ApplyAt + 7200000, Elevated."Expires At", 'Two hours after Apply, not after Prepare.');
        Assert.AreEqual(ApplyAt, Elevated."Granted At", 'Granted at Apply.');
        Assert.AreEqual(ApplyAt, Elevated."First Granted At", 'First Granted At is the grant.');
        Cleanup();
    end;

    local procedure VerifyPrivilegedRefusals(LanguageId: Integer)
    var
        UserSid: Guid;
        Request: JsonObject;
        Role: Text;
        RequestCount: Integer;
        LimitText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        LimitText := LanguageText(LanguageId, '8 hours', '8 klukkustundir');
        foreach Role in 'SUPER,SECURITY'.Split(',') do begin
            RequestCount := CountRequests();
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Remove('reason');
            VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', '');
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Remove('approveAutoRevoke');
            VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', '');
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Replace('approveAutoRevoke', false);
            VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', '');
            Request := PrivilegedRequest('Add', UserSid, Role, Clock() + 8 * 3600000 + 1000);
            VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', LimitText);
            Assert.AreEqual(RequestCount, CountRequests(), 'No change request is created by a refusal.');
            Request := PrivilegedRequest('Add', UserSid, Role, Clock() + 8 * 3600000);
            VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId));
        end;
        Cleanup();
    end;

    local procedure VerifyExtendCap(LanguageId: Integer)
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
        Request: JsonObject;
        Item: JsonObject;
        Latest: DateTime;
    begin
        Initialize();
        UserSid := NewUser();
        GrantPrivileged(LanguageId, UserSid, 'SECURITY', Clock() + 7200000, Clock());
        Latest := Clock() + 8 * 3600000;
        ExtendPrivileged(LanguageId, UserSid, Clock() + 4 * 3600000, Clock() + 3600000);
        ExtendPrivileged(LanguageId, UserSid, Clock() + 6 * 3600000, Clock() + 2 * 3600000);
        ElevationMgt.SetClock(Clock() + 3 * 3600000);
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Latest + 1000);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', Format(Latest, 0, 9));
        ExtendPrivileged(LanguageId, UserSid, Latest, Clock() + 3 * 3600000);
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Latest + 1000);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', Format(Latest, 0, 9));
        Elevated.SetRange("User Security ID", UserSid);
        Assert.AreEqual(4, Elevated.Count(), 'The grant and three extensions.');
        Elevated.FindSet();
        repeat
            Assert.AreEqual(Clock(), Elevated."First Granted At", 'Every record of the chain keeps the first grant.');
        until Elevated.Next() = 0;
        Elevated.SetRange(Status, Elevated.Status::Active);
        Elevated.FindFirst();
        Assert.AreEqual(Latest, Elevated."Expires At", 'The last extension ends at the latest end.');
        Assert.AreEqual(Clock() + 3 * 3600000, Elevated."Granted At", 'Granted At is the own time of the record.');
        Request.ReadFrom('{}');
        Request.Add('userSecurityId', Format(UserSid, 0, 4));
        Data := VerifySuccess(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId));
        Item := FirstRecord(Data);
        Assert.AreEqual(Format(Clock(), 0, 9), GetText(Item, 'firstGrantedAt'), 'The list returns the first grant.');
        Assert.AreEqual(Format(Latest, 0, 9), GetText(Item, 'latestEnd'), 'The list returns the latest end.');
        Cleanup();
    end;

    local procedure VerifyDescribe(LanguageId: Integer)
    var
        TempLines: Record "CSP Change Line ori" temporary;
        ChangeRequest: Record "CSP Change Request ori";
        UserSid: Guid;
        Data: JsonObject;
        RequestId: Guid;
        OldLanguage: Integer;
    begin
        Initialize();
        UserSid := NewUser();
        OldLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", PrivilegedRequest('Add', UserSid, 'SECURITY', 0DT), LanguageId));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        ChangeRequest.Get(RequestId);
        ChangeRequestMgt.Describe(ChangeRequest, TempLines);
        TempLines.SetRange(After, LanguageText(LanguageId, '2 hours after Apply', '2 klukkustundir eftir að beiðnin er framkvæmd'));
        Assert.AreEqual(1, TempLines.Count(), 'The default end line.');
        TempLines.SetRange(After, LanguageText(LanguageId, '8 hours after Apply', '8 klukkustundir eftir að beiðnin er framkvæmd'));
        Assert.AreEqual(1, TempLines.Count(), 'The latest end line.');
        GlobalLanguage(OldLanguage);
        Cleanup();
    end;

    local procedure PrivilegedRequest(Action: Text; UserSid: Guid; RoleId: Text; ValidUntil: DateTime) Request: JsonObject
    begin
        Request := BaseRequest(Action, UserSid);
        Request.Replace('roleId', RoleId);
        if ValidUntil <> 0DT then
            Request.Add('validUntil', Format(ValidUntil, 0, 9));
        Request.Add('reason', 'Fix posting setup');
        Request.Add('approveAutoRevoke', true);
    end;

    local procedure GrantPrivileged(LanguageId: Integer; UserSid: Guid; RoleId: Text; ValidUntil: DateTime; ApplyAt: DateTime) Data: JsonObject
    begin
        Data := PrepareAndApply(LanguageId, PrivilegedRequest('Add', UserSid, RoleId, ValidUntil), ApplyAt);
    end;

    local procedure ExtendPrivileged(LanguageId: Integer; UserSid: Guid; NewEnd: DateTime; ApplyAt: DateTime)
    begin
        PrepareAndApply(LanguageId, PrivilegedRequest('Extend', UserSid, 'SECURITY', NewEnd), ApplyAt);
    end;

    local procedure PrepareAndApply(LanguageId: Integer; Request: JsonObject; ApplyAt: DateTime) Data: JsonObject
    var
        ChangeRequest: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Data := VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        // SUPER and SECURITY need a second person: another user applies the request.
        ChangeRequest.Get(RequestId);
        ChangeRequest."Requested By" := 'CSP OTHER USER';
        ChangeRequest.Modify();
        ElevationMgt.SetClock(ApplyAt);
        Assert.IsTrue(ChangeRequestMgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
    end;

    local procedure AssignRole(UserSid: Guid; RoleId: Text)
    var
        AccessControl: Record "Access Control";
        AggregatePermissionSet: Record "Aggregate Permission Set";
    begin
        AggregatePermissionSet.SetRange("Role ID", RoleId);
        AggregatePermissionSet.SetRange(Scope, AggregatePermissionSet.Scope::System);
        AggregatePermissionSet.FindFirst();
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := AggregatePermissionSet."Role ID";
        AccessControl."App ID" := AggregatePermissionSet."App ID";
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure VerifyGrant(LanguageId: Integer)
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
    begin
        Initialize();
        UserSid := Arrange(LanguageId, Data);
        Assert.AreEqual(Format(ElevationMgt.NormalizeValidUntil(Clock() + 3600000), 0, 9), GetText(Data, 'validUntil'), 'The response must carry the end time. ' + LastResponse);
        Assert.IsTrue(HasRole(UserSid, PlainRoleTok), 'The confirmation applies the grant.');
        Elevated.SetRange("User Security ID", UserSid);
        Assert.AreEqual(1, Elevated.Count(), 'One elevated access record.');
        Elevated.FindFirst();
        Assert.AreEqual(Elevated.Status::Active, Elevated.Status, 'The record is Active.');
        Assert.AreEqual(Clock() + 3600000, Elevated."Expires At", 'The end time is stored.');
        Assert.AreEqual('Fix posting setup', Elevated.Reason, 'The reason is stored.');
        Assert.AreEqual('INC-1042', Elevated."Ticket Reference", 'The ticket is stored.');
        Assert.AreEqual(30, Elevated."Reminder Minutes", 'The reminder is stored.');
        Assert.IsTrue(Elevated."Auto Revoke Approved", 'The pre-approval is stored.');
        Assert.AreEqual(Clock(), Elevated."Granted At", 'Granted at uses the clock.');
        Cleanup();
    end;

    local procedure VerifyBoundary(LanguageId: Integer)
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
        ValidUntil: DateTime;
    begin
        Initialize();
        UserSid := Arrange(LanguageId, Data);
        ValidUntil := Clock() + 3600000;
        ElevationMgt.SetClock(ValidUntil - 1000);
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'One second before the end nothing is revoked.');
        Assert.IsTrue(HasRole(UserSid, PlainRoleTok), 'The permission set stays before the end time.');
        ElevationMgt.SetClock(ValidUntil);
        Assert.AreEqual(1, ElevationMgt.ExpireDue(), 'At validUntil the access is revoked.');
        Assert.IsFalse(HasRole(UserSid, PlainRoleTok), 'The permission set is removed.');
        Elevated.SetRange("User Security ID", UserSid);
        Elevated.FindFirst();
        Assert.AreEqual(Elevated.Status::Expired, Elevated.Status, 'The record is Expired.');
        Assert.AreEqual(AutoRevokeTok, Elevated."Closed By", 'Closed by the pre-approved auto-revoke.');
        ElevationMgt.SetClock(ValidUntil + 1000);
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'One second after the end there is no second revoke.');
        Assert.AreEqual(1, CountAudit(Elevated."Grant Request Id", "CSP Audit Event ori"::Changed), 'One audit row for the revoke.');
        Cleanup();
    end;

    local procedure VerifyEarlyRevoke(LanguageId: Integer)
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
        Request: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        UserSid := Arrange(LanguageId, Data);
        Request := BaseRequest('Remove', UserSid);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(HasRole(UserSid, PlainRoleTok), 'Preparing the revoke changes nothing.');
        Assert.IsTrue(ChangeRequestMgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasRole(UserSid, PlainRoleTok), 'The permission set is removed early.');
        Elevated.SetRange("User Security ID", UserSid);
        Elevated.FindFirst();
        Assert.AreEqual(Elevated.Status::Revoked, Elevated.Status, 'The record is Revoked.');
        ElevationMgt.SetClock(Elevated."Expires At" + 1000);
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'Expiry has nothing left to revoke.');
        Cleanup();
    end;

    local procedure VerifyExtend(LanguageId: Integer)
    var
        Elevated: Record "CSP Elevated Access ori";
        UserSid: Guid;
        Data: JsonObject;
        Request: JsonObject;
        RequestId: Guid;
        OldEnd: DateTime;
        NewEnd: DateTime;
        ResultText: Text;
    begin
        Initialize();
        UserSid := Arrange(LanguageId, Data);
        OldEnd := Clock() + 3600000;
        NewEnd := Clock() + 7200000;
        Request := BaseRequest('Extend', UserSid);
        AddElevation(Request, NewEnd);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId));
        Assert.IsTrue(GetText(Data, 'summary').Contains(LanguageText(LanguageId, 'Extend permission set', 'Framlengja heimildasamstæðuna')), 'The summary names the extension. ' + LastResponse);
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(ChangeRequestMgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Elevated.SetRange("User Security ID", UserSid);
        Assert.AreEqual(2, Elevated.Count(), 'The old and the new record.');
        Elevated.SetRange(Status, Elevated.Status::Extended);
        Assert.AreEqual(1, Elevated.Count(), 'The old record is Extended.');
        Elevated.SetRange(Status, Elevated.Status::Active);
        Elevated.FindFirst();
        Assert.AreEqual(NewEnd, Elevated."Expires At", 'The new end time rules.');
        ElevationMgt.SetClock(OldEnd);
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'The old end time no longer revokes.');
        Assert.IsTrue(HasRole(UserSid, PlainRoleTok), 'The permission set stays after the old end time.');
        ElevationMgt.SetClock(NewEnd);
        Assert.AreEqual(1, ElevationMgt.ExpireDue(), 'The new end time revokes.');
        Assert.IsFalse(HasRole(UserSid, PlainRoleTok), 'The permission set is removed.');
        // An extension that is not later than the current end time is refused.
        Cleanup();
    end;

    local procedure VerifyAudit(LanguageId: Integer)
    var
        Elevated: Record "CSP Elevated Access ori";
        Audit: Record "CSP Change Audit ori";
        UserSid: Guid;
        Data: JsonObject;
    begin
        Initialize();
        UserSid := Arrange(LanguageId, Data);
        Elevated.SetRange("User Security ID", UserSid);
        Elevated.FindFirst();
        ElevationMgt.SetClock(Elevated."Expires At");
        Assert.AreEqual(1, ElevationMgt.ExpireDue(), 'The access is revoked.');
        Audit.SetRange("Request Id", Elevated."Grant Request Id");
        Audit.SetRange(Detail, AutoRevokeTok);
        Assert.AreEqual(1, Audit.Count(), 'The audit row names the pre-approval.');
        Audit.FindFirst();
        Assert.AreEqual('Assigned', Audit."Before Value", 'Before the revoke it was assigned.');
        Assert.AreEqual('Not assigned', Audit."After Value", 'After the revoke it is not.');
        Cleanup();
    end;

    local procedure VerifyLastSuper()
    var
        Elevated: Record "CSP Elevated Access ori";
        TempSaved: Record "Access Control" temporary;
        UserSid: Guid;
        RequestId: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
        Payload: JsonObject;
    begin
        Initialize();
        // The grant itself is staged directly: SUPER needs a second person on the message path, not on the guard under test.
        TakeSupers(TempSaved);
        UserSid := NewUser();
        Payload.Add('action', 'Add');
        Payload.Add('userSecurityId', Format(UserSid, 0, 4));
        Payload.Add('roleId', 'SUPER');
        AddElevation(Payload, Clock() + 3600000);
        RequestId := ChangeRequestMgt.Create("CSP Change Type ori"::AccessControl, Payload, 'Test', false, ConfirmUrl);
        Assert.IsTrue(ChangeRequestMgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        ElevationMgt.SetClock(Clock() + 3600000);
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'The last SUPER user is never revoked.');
        Assert.IsTrue(HasRole(UserSid, 'SUPER'), 'SUPER stays.');
        Elevated.SetRange("User Security ID", UserSid);
        Elevated.FindFirst();
        Assert.AreEqual(Elevated.Status::Active, Elevated.Status, 'The record stays Active.');
        Assert.IsTrue(Elevated.Finding.Contains('last enabled SUPER'), 'A finding is raised.');
        Assert.AreEqual(0, ElevationMgt.ExpireDue(), 'A second run revokes nothing.');
        Assert.AreEqual(1, CountAudit(RequestId, "CSP Audit Event ori"::Refused), 'One finding row, not one per run.');
        Cleanup();
        RestoreSupers(TempSaved);
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        Request: JsonObject;
        Before: Integer;
        UserSid: Guid;
    begin
        Initialize();
        UserSid := NewUser();
        Before := CountRequests();
        Request := ElevatedRequest(UserSid, Clock() - 1000);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', LanguageText(LanguageId, 'validUntil must be in the future.', 'validUntil verður að vera í framtíðinni.'));
        Request := ElevatedRequest(UserSid, Clock() + 3600000);
        Request.Replace('reason', '');
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', LanguageText(LanguageId, 'reason is required', 'reason er áskilið'));
        Request := ElevatedRequest(UserSid, Clock() + 3600000);
        Request.Replace('approveAutoRevoke', false);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', LanguageText(LanguageId, 'approveAutoRevoke must be true', 'approveAutoRevoke verður að vera true'));
        Request := ElevatedRequest(UserSid, Clock() + 3600000);
        Request.Replace('reminderMinutes', 20000);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', LanguageText(LanguageId, 'reminderMinutes must be between', 'reminderMinutes verður að vera á bilinu'));
        Request := ElevatedRequest(UserSid, Clock() + 3600000);
        Request.Replace('validUntil', 'tomorrow');
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'InvalidParameterFormat', 'validUntil');
        Request := BaseRequest('Extend', UserSid);
        AddElevation(Request, Clock() + 3600000);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'PreconditionFailed', LanguageText(LanguageId, 'does not have this permission set', 'er ekki með þessa heimildasamstæðu'));
        Request := BaseRequest('Extend', UserSid);
        VerifyError(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId), 'MissingParameter', 'validUntil');
        Assert.AreEqual(Before, CountRequests(), 'Nothing is written for refused input.');
        Cleanup();
    end;

    local procedure VerifyAddRefusedKeys(LanguageId: Integer)
    var
        Request: JsonObject;
        UserSid: Guid;
        Role: Text;
        Before: Integer;
    begin
        Initialize();
        UserSid := NewUser();
        Before := CountRequests();
        foreach Role in 'SUPER,SECURITY'.Split(',') do begin
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Remove('reason');
            VerifyRefusedKey(Request, LanguageId, 'reason', LanguageText(LanguageId, 'reason is required', 'reason er áskilið'));
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Replace('reason', '');
            VerifyRefusedKey(Request, LanguageId, 'reason', LanguageText(LanguageId, 'reason is required', 'reason er áskilið'));
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Remove('approveAutoRevoke');
            VerifyRefusedKey(Request, LanguageId, 'approveAutoRevoke', LanguageText(LanguageId, 'approveAutoRevoke must be true', 'approveAutoRevoke verður að vera true'));
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Replace('approveAutoRevoke', false);
            VerifyRefusedKey(Request, LanguageId, 'approveAutoRevoke', LanguageText(LanguageId, 'approveAutoRevoke must be true', 'approveAutoRevoke verður að vera true'));
            Request := PrivilegedRequest('Add', UserSid, Role, 0DT);
            Request.Add('reminderMinutes', -1);
            VerifyRefusedKey(Request, LanguageId, 'reminderMinutes', LanguageText(LanguageId, 'reminderMinutes must be between', 'reminderMinutes verður að vera á bilinu'));
            Request.Replace('reminderMinutes', 10081);
            VerifyRefusedKey(Request, LanguageId, 'reminderMinutes', LanguageText(LanguageId, 'reminderMinutes must be between', 'reminderMinutes verður að vera á bilinu'));
            Request := PrivilegedRequest('Add', UserSid, Role, Clock() - 1000);
            VerifyRefusedKey(Request, LanguageId, 'validUntil', LanguageText(LanguageId, 'validUntil must be in the future', 'validUntil verður að vera í framtíðinni'));
            Request := PrivilegedRequest('Add', UserSid, Role, Clock() + 8 * 3600000 + 1000);
            VerifyRefusedKey(Request, LanguageId, 'validUntil', LanguageText(LanguageId, '8 hours', '8 klukkustundir'));
            // Several wrong keys: the first check that fails decides.
            Request.Replace('reason', '');
            Request.Replace('approveAutoRevoke', false);
            VerifyRefusedKey(Request, LanguageId, 'validUntil', '');
        end;
        // A permission set that is not privileged follows the same rules once it is time-bound.
        Request := ElevatedRequest(UserSid, Clock() + 3600000);
        Request.Replace('reason', '');
        VerifyRefusedKey(Request, LanguageId, 'reason', '');
        Assert.AreEqual(Before, CountRequests(), 'No change request is created by a refusal.');
        Cleanup();
    end;

    local procedure VerifyExtendRefusedKeys(LanguageId: Integer)
    var
        Request: JsonObject;
        UserSid: Guid;
        OtherSid: Guid;
        Before: Integer;
    begin
        Initialize();
        UserSid := NewUser();
        OtherSid := NewUser();
        GrantPrivileged(LanguageId, UserSid, 'SECURITY', Clock() + 7200000, Clock());
        AssignRole(OtherSid, 'SECURITY');
        Before := CountRequests();
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Clock() + 7200000);
        VerifyRefusedKey(Request, LanguageId, 'validUntil', LanguageText(LanguageId, 'must be later than the current end time', 'verður að vera síðar en núverandi lokatími'));
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Clock() + 8 * 3600000 + 1000);
        VerifyRefusedKey(Request, LanguageId, 'validUntil', LanguageText(LanguageId, 'at most 8 hours after the first grant', 'í mesta lagi í 8 klukkustundir frá fyrstu veitingu'));
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Clock() - 1000);
        VerifyRefusedKey(Request, LanguageId, 'validUntil', LanguageText(LanguageId, 'validUntil must be in the future', 'validUntil verður að vera í framtíðinni'));
        Request := PrivilegedRequest('Extend', UserSid, 'SECURITY', Clock() + 3 * 3600000);
        Request.Remove('reason');
        VerifyRefusedKey(Request, LanguageId, 'reason', LanguageText(LanguageId, 'reason is required', 'reason er áskilið'));
        // Assigned, but not time-bound: the refusal concerns the assignment.
        Request := PrivilegedRequest('Extend', OtherSid, 'SECURITY', Clock() + 3 * 3600000);
        VerifyRefusedKey(Request, LanguageId, 'action', LanguageText(LanguageId, 'no active elevated access record', 'ekki með virka færslu hækkaðs aðgangs'));
        Assert.AreEqual(Before, CountRequests(), 'No change request is created by a refusal.');
        Cleanup();
    end;

    local procedure VerifyAssignmentRefusedKeys(LanguageId: Integer)
    var
        TempSaved: Record "Access Control" temporary;
        Request: JsonObject;
        UserSid: Guid;
        OtherSid: Guid;
        Before: Integer;
    begin
        Initialize();
        UserSid := NewUser();
        OtherSid := NewUser();
        AssignRole(UserSid, PlainRoleTok);
        Before := CountRequests();
        // A refused key of an earlier call must not leak into a refusal about the assignment.
        VerifyRefusedKey(ElevatedRequest(OtherSid, Clock() - 1000), LanguageId, 'validUntil', '');
        VerifyRefusedKey(BaseRequest('Add', UserSid), LanguageId, 'action', LanguageText(LanguageId, 'already has this permission set', 'er þegar með þessa heimildasamstæðu'));
        VerifyRefusedKey(BaseRequest('Remove', OtherSid), LanguageId, 'action', LanguageText(LanguageId, 'does not have this permission set', 'er ekki með þessa heimildasamstæðu'));
        Request := BaseRequest('Extend', OtherSid);
        AddElevation(Request, Clock() + 3600000);
        VerifyRefusedKey(Request, LanguageId, 'action', LanguageText(LanguageId, 'does not have this permission set', 'er ekki með þessa heimildasamstæðu'));
        // The caller keeps access through the CSP permission set while no other SUPER user exists.
        if not HasRole(UserSecurityId(), CspRoleTok) then
            AssignRole(UserSecurityId(), CspRoleTok);
        TakeSupers(TempSaved);
        AssignRole(UserSid, 'SUPER');
        Request := BaseRequest('Remove', UserSid);
        Request.Replace('roleId', 'SUPER');
        VerifyRefusedKey(Request, LanguageId, 'action', LanguageText(LanguageId, 'last enabled SUPER user', 'Síðasti virki SUPER notandinn'));
        RestoreSupers(TempSaved);
        Assert.AreEqual(Before, CountRequests(), 'No change request is created by a refusal.');
        Cleanup();
    end;

    local procedure VerifyRefusedKey(Request: JsonObject; LanguageId: Integer; ExpectedKey: Text; ExpectedText: Text)
    var
        Response: JsonObject;
    begin
        Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId);
        VerifyError(Response, 'PreconditionFailed', ExpectedText);
        Assert.AreEqual(ExpectedKey, GetText(Response, 'parameter'), 'The refusal must name the key to correct. ' + LastResponse);
        Assert.AreEqual(NextStepText(LanguageId, ExpectedKey), GetText(Response, 'nextStep'), 'The next step must say what to correct. ' + LastResponse);
    end;

    local procedure TakeSupers(var TempSaved: Record "Access Control" temporary)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("Role ID", 'SUPER');
        if AccessControl.FindSet() then
            repeat
                TempSaved := AccessControl;
                TempSaved.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll(false);
    end;

    local procedure RestoreSupers(var TempSaved: Record "Access Control" temporary)
    var
        AccessControl: Record "Access Control";
    begin
        // Restores the saved SUPER rows without triggers: the test runner validates that a SUPER user exists.
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.DeleteAll(false);
        if TempSaved.FindSet() then
            repeat
                AccessControl := TempSaved;
                AccessControl.Insert();
            until TempSaved.Next() = 0;
    end;

    local procedure VerifyList(LanguageId: Integer)
    var
        UserSid: Guid;
        OtherSid: Guid;
        Data: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
        Item: JsonObject;
        ValidUntil: DateTime;
    begin
        Initialize();
        UserSid := Arrange(LanguageId, Data);
        OtherSid := NewUser();
        ValidUntil := Clock() + 3600000;
        Request.Add('userSecurityId', Format(UserSid, 0, 4));
        Response := Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId);
        Data := VerifySuccess(Response);
        Assert.AreEqual(1, GetInt(Data, 'count'), 'One active record. ' + LastResponse);
        Item := FirstRecord(Data);
        Assert.AreEqual('Active', GetText(Item, 'status'), 'Active.');
        Assert.AreEqual(PlainRoleTok, GetText(Item, 'roleId'), 'The role.');
        Assert.AreEqual(3600, GetInt(Item, 'secondsRemaining'), 'One hour remains.');
        Assert.IsFalse(GetBool(Item, 'expiring'), 'Not expiring outside the reminder window.');
        Assert.AreEqual('INC-1042', GetText(Item, 'ticketReference'), 'The ticket.');
        Clear(Request);
        Request.Add('userSecurityId', Format(OtherSid, 0, 4));
        Assert.AreEqual(0, GetInt(VerifySuccess(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId)), 'count'), 'Another user has no record.');
        // Inside the 30 minute reminder window the record is flagged expiring.
        ElevationMgt.SetClock(ValidUntil - 20 * 60000);
        Clear(Request);
        Request.Add('userSecurityId', Format(UserSid, 0, 4));
        Request.Add('expiringWithinMinutes', 30);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId));
        Assert.AreEqual(1, GetInt(Data, 'count'), 'The expiring record is returned.');
        Assert.IsTrue(GetBool(FirstRecord(Data), 'expiring'), 'Expiring inside the reminder window.');
        Request.Replace('expiringWithinMinutes', 10);
        Assert.AreEqual(0, GetInt(VerifySuccess(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId)), 'count'), 'Not ending within ten minutes.');
        // After expiry only includeClosed returns the record.
        ElevationMgt.SetClock(ValidUntil);
        Assert.AreEqual(1, ElevationMgt.ExpireDue(), 'Expired.');
        Clear(Request);
        Request.Add('userSecurityId', Format(UserSid, 0, 4));
        Assert.AreEqual(0, GetInt(VerifySuccess(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId)), 'count'), 'Closed records are not listed by default.');
        Request.Add('includeClosed', true);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId));
        Assert.AreEqual('Expired', GetText(FirstRecord(Data), 'status'), 'The closed record is listed on request.');
        Clear(Request);
        Request.Add('limit', 'x');
        VerifyError(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId), 'InvalidParameterFormat', 'limit');
        Cleanup();
    end;

    local procedure VerifyLimitCaps(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        Request: JsonObject;
    begin
        Initialize();
        InsertActiveRecords(CreateGuid(), 501);
        // The read runs with the restricted CSP permission set, not with SUPER.
        PermissionsMock.Set(CspRoleTok);
        PermissionsMock.Assign('BIFROST Full ori');
        PermissionsMock.Assign('CSP Setup Test ori');
        Assert.IsFalse(AccessControl.WritePermission(), 'The caller must not have SUPER rights.');
        VerifyListed(Request, LanguageId, 100, true);
        Request.Add('limit', 1);
        VerifyListed(Request, LanguageId, 1, true);
        Request.Replace('limit', 500);
        VerifyListed(Request, LanguageId, 500, true);
        Request.Replace('limit', 0);
        VerifyListed(Request, LanguageId, 1, true);
        Request.Replace('limit', -1);
        VerifyListed(Request, LanguageId, 1, true);
        Request.Replace('limit', 501);
        VerifyListed(Request, LanguageId, 500, true);
        PermissionsMock.Set('SUPER');
        Cleanup();
    end;

    local procedure VerifyLimitTruncated(LanguageId: Integer)
    var
        Request: JsonObject;
        UserSid: Guid;
    begin
        Initialize();
        VerifyListed(Request, LanguageId, 0, false);
        UserSid := CreateGuid();
        InsertActiveRecords(UserSid, 100);
        VerifyListed(Request, LanguageId, 100, false);
        // A record of another user matches the open list but not the list of the first user.
        InsertActiveRecords(CreateGuid(), 1);
        VerifyListed(Request, LanguageId, 100, true);
        Request.Add('userSecurityId', Format(UserSid, 0, 4));
        VerifyListed(Request, LanguageId, 100, false);
        Request.Add('limit', 99);
        VerifyListed(Request, LanguageId, 99, true);
        InsertActiveRecords(UserSid, 400);
        Request.Replace('limit', 500);
        VerifyListed(Request, LanguageId, 500, false);
        Request.Replace('limit', 501);
        VerifyListed(Request, LanguageId, 500, false);
        Cleanup();
    end;

    local procedure VerifyLimitRefused(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        BadLimit: Text;
        BadLimits: List of [Text];
    begin
        Initialize();
        BadLimits.Add('x');
        BadLimits.Add('');
        BadLimits.Add('99999999999');
        Request.Add('limit', '');
        foreach BadLimit in BadLimits do begin
            Request.Replace('limit', BadLimit);
            Response := Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId);
            Assert.AreEqual('Error', GetText(Response, 'status'), 'The limit must be refused: ' + BadLimit + '. ' + LastResponse);
            Assert.AreEqual('InvalidParameterFormat', GetText(Response, 'code'), 'The error code. ' + LastResponse);
            Assert.AreEqual('limit', GetText(Response, 'parameter'), 'The parameter. ' + LastResponse);
        end;
        Cleanup();
    end;

    local procedure VerifyDecimalFilters(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        Request: JsonObject;
        WithinRequest: JsonObject;
        UserSid: Guid;
    begin
        Initialize();
        UserSid := CreateGuid();
        InsertActiveRecordsUntil(UserSid, 1, Clock() + 60000);
        InsertActiveRecordsUntil(UserSid, 1, Clock() + 120000);
        InsertActiveRecordsUntil(UserSid, 1, Clock() + 180000);
        // The read runs with the restricted CSP permission set, not with SUPER.
        PermissionsMock.Set(CspRoleTok);
        PermissionsMock.Assign('BIFROST Full ori');
        PermissionsMock.Assign('CSP Setup Test ori');
        Assert.IsFalse(AccessControl.WritePermission(), 'The caller must not have SUPER rights.');
        Request.Add('limit', 1.4);
        VerifyListed(Request, LanguageId, 1, true);
        Request.Replace('limit', 1.6);
        VerifyListed(Request, LanguageId, 2, true);
        // Rounded first, then capped.
        Request.Replace('limit', 0.4);
        VerifyListed(Request, LanguageId, 1, true);
        Request.Replace('limit', 500.6);
        VerifyListed(Request, LanguageId, 3, false);
        // The records end after exactly 1, 2 and 3 minutes, so 1.6 finds the second one only when it is rounded to 2.
        WithinRequest.Add('expiringWithinMinutes', 1.4);
        VerifyListed(WithinRequest, LanguageId, 1, false);
        WithinRequest.Replace('expiringWithinMinutes', 1.6);
        VerifyListed(WithinRequest, LanguageId, 2, false);
        WithinRequest.Add('limit', 1.4);
        VerifyListed(WithinRequest, LanguageId, 1, true);
        VerifyNotWholeNumber("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId, 'limit');
        VerifyNotWholeNumber("Message Type ori"::"CSP.ElevatedAccess.List", WithinRequest, LanguageId, 'expiringWithinMinutes');
        PermissionsMock.Set('SUPER');
        Cleanup();
    end;

    local procedure VerifyDecimalReminder(LanguageId: Integer)
    var
        Request: JsonObject;
        Before: Integer;
    begin
        Initialize();
        Request := ElevatedRequest(NewUser(), Clock() + 3600000);
        VerifyStoredReminder(Request, LanguageId, 1.4, '1');
        VerifyStoredReminder(Request, LanguageId, 1.6, '2');
        VerifyStoredReminder(Request, LanguageId, -0.4, '0');
        VerifyStoredReminder(Request, LanguageId, 10080.4, '10080');
        Before := CountRequests();
        Request.Replace('reminderMinutes', 10080.6);
        VerifyRefusedKey(Request, LanguageId, 'reminderMinutes', LanguageText(LanguageId, 'reminderMinutes must be between', 'reminderMinutes verður að vera á bilinu'));
        VerifyNotWholeNumber("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId, 'reminderMinutes');
        Assert.AreEqual(Before, CountRequests(), 'No change request is created by a refusal.');
        Cleanup();
    end;

    local procedure VerifyTextFields(LanguageId: Integer)
    var
        Request: JsonObject;
        Payload: JsonObject;
        EmptyObject: JsonObject;
        EmptyArray: JsonArray;
        NullValue: JsonValue;
        UserSid: Guid;
        Before: Integer;
    begin
        Initialize();
        UserSid := NewUser();
        Request := ElevatedRequest(UserSid, Clock() + 3600000);
        Request.Replace('reason', false);
        Request.Replace('ticketReference', 1042);
        Payload := PreparedPayload(Request, LanguageId);
        Assert.AreEqual('false', LowerCase(GetText(Payload, 'reason')), 'A boolean reason is stored as its text.');
        Assert.AreEqual('1042', GetText(Payload, 'ticketReference'), 'A number is stored as its text.');
        Request.Replace('reason', 17);
        Request.Replace('ticketReference', true);
        Payload := PreparedPayload(Request, LanguageId);
        Assert.AreEqual('17', GetText(Payload, 'reason'), 'A number reason is stored as its text.');
        Assert.AreEqual('true', LowerCase(GetText(Payload, 'ticketReference')), 'A boolean is stored as its text.');
        // Only spaces is a text and is accepted; an empty ticket reference is stored as empty.
        Request.Replace('reason', ' ');
        NullValue.SetValueToNull();
        Request.Replace('ticketReference', NullValue);
        Payload := PreparedPayload(Request, LanguageId);
        Assert.AreEqual(' ', GetText(Payload, 'reason'), 'A reason of spaces is stored as sent.');
        Assert.AreEqual('', GetText(Payload, 'ticketReference'), 'A null ticket reference is stored as empty.');
        Request.Replace('ticketReference', '');
        Assert.AreEqual('', GetText(PreparedPayload(Request, LanguageId), 'ticketReference'), 'An empty ticket reference is stored as empty.');
        Request.Replace('ticketReference', EmptyObject);
        Assert.AreEqual('', GetText(PreparedPayload(Request, LanguageId), 'ticketReference'), 'An object is stored as empty.');
        Request.Replace('ticketReference', EmptyArray);
        Assert.AreEqual('', GetText(PreparedPayload(Request, LanguageId), 'ticketReference'), 'An array is stored as empty.');
        Request.Remove('ticketReference');
        PreparedPayload(Request, LanguageId);

        Before := CountRequests();
        Request.Replace('reason', '');
        VerifyReasonMissing(Request, LanguageId);
        Request.Replace('reason', NullValue);
        VerifyReasonMissing(Request, LanguageId);
        Request.Replace('reason', EmptyObject);
        VerifyReasonMissing(Request, LanguageId);
        Request.Replace('reason', EmptyArray);
        VerifyReasonMissing(Request, LanguageId);
        Request.Remove('reason');
        VerifyReasonMissing(Request, LanguageId);
        Assert.AreEqual(Before, CountRequests(), 'No change request is created by a refusal.');
        Cleanup();
    end;

    local procedure VerifyUnusedValues(LanguageId: Integer)
    var
        Request: JsonObject;
        Payload: JsonObject;
        UserSid: Guid;
        AssignedSid: Guid;
        Before: Integer;
    begin
        Initialize();
        UserSid := NewUser();
        AssignedSid := NewUser();
        AssignRole(AssignedSid, PlainRoleTok);
        Request := BaseRequest('Add', UserSid);
        AddWrongValues(Request);
        Payload := PreparedPayload(Request, LanguageId);
        Assert.IsFalse(Payload.Contains('reminderMinutes'), 'An ordinary Add does not store reminderMinutes.');
        Assert.IsFalse(Payload.Contains('approveAutoRevoke'), 'An ordinary Add does not store approveAutoRevoke.');
        Request := BaseRequest('Remove', AssignedSid);
        AddWrongValues(Request);
        Request.Add('validUntil', 'x');
        Payload := PreparedPayload(Request, LanguageId);
        Assert.IsFalse(Payload.Contains('validUntil'), 'Remove does not store validUntil.');
        Assert.IsFalse(Payload.Contains('reminderMinutes'), 'Remove does not store reminderMinutes.');

        // Each time-bound form refuses the same values, reminderMinutes first.
        Before := CountRequests();
        Request := BaseRequest('Add', UserSid);
        VerifyWrongValuesRefused(Request, LanguageId, true);
        Request := BaseRequest('Extend', AssignedSid);
        VerifyWrongValuesRefused(Request, LanguageId, true);
        Request := BaseRequest('Add', UserSid);
        Request.Replace('roleId', 'SUPER');
        VerifyWrongValuesRefused(Request, LanguageId, false);
        Request.Replace('roleId', 'SECURITY');
        VerifyWrongValuesRefused(Request, LanguageId, false);
        Assert.AreEqual(Before, CountRequests(), 'No change request is created by a refusal.');
        Cleanup();
    end;

    local procedure AddWrongValues(var Request: JsonObject)
    begin
        Request.Add('reminderMinutes', 'x');
        Request.Add('approveAutoRevoke', 'x');
    end;

    local procedure VerifyWrongValuesRefused(Request: JsonObject; LanguageId: Integer; WithEnd: Boolean)
    var
        TimeBound: JsonObject;
    begin
        TimeBound := Request.Clone().AsObject();
        AddWrongValues(TimeBound);
        TimeBound.Add('reason', 'Fix posting setup');
        if WithEnd then begin
            TimeBound.Add('validUntil', 'x');
            VerifyFormatRefused("Message Type ori"::"CSP.AccessControl.Prepare", TimeBound, LanguageId, 'validUntil');
            TimeBound.Replace('validUntil', Format(Clock() + 3600000, 0, 9));
        end;
        VerifyFormatRefused("Message Type ori"::"CSP.AccessControl.Prepare", TimeBound, LanguageId, 'reminderMinutes');
        TimeBound.Replace('reminderMinutes', 30);
        VerifyFormatRefused("Message Type ori"::"CSP.AccessControl.Prepare", TimeBound, LanguageId, 'approveAutoRevoke');
    end;

    local procedure VerifyUnreadableValues(LanguageId: Integer)
    begin
        VerifyUnreadable(LanguageId, false, 'reminderMinutes', ReminderText(LanguageId));
        VerifyUnreadable(LanguageId, false, 'approveAutoRevoke', ConsentText(LanguageId));
        VerifyUnreadable(LanguageId, true, 'reminderMinutes', ReminderText(LanguageId));
        VerifyUnreadable(LanguageId, true, 'approveAutoRevoke', ConsentText(LanguageId));
    end;

    local procedure VerifyUnreadable(LanguageId: Integer; Extend: Boolean; MemberName: Text; ExpectedText: Text)
    var
        Data: JsonObject;
        Payload: JsonObject;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // Each case has its own user: asserterror rolls back what the case created.
        Initialize();
        if Extend then
            Payload := ExtendRequest(Arrange(LanguageId, Data))
        else
            Payload := ElevatedRequest(NewUser(), Clock() + 3600000);
        Payload.Replace(MemberName, '');
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        // Create runs the check without the message type, which refuses these values earlier with its own text.
        asserterror ChangeRequestMgt.Create("CSP Change Type ori"::AccessControl, Payload, 'x', ConfirmUrl);
        GlobalLanguage(SavedLanguage);
        Assert.AreEqual(ExpectedText, GetLastErrorText(), 'The text names ' + MemberName);
        Cleanup();
    end;

    local procedure ExtendRequest(UserSid: Guid) Request: JsonObject
    begin
        Request := BaseRequest('Extend', UserSid);
        AddElevation(Request, Clock() + 7200000);
    end;

    local procedure ConsentText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'approveAutoRevoke must be true: the approver also approves the scheduled revoke.', 'approveAutoRevoke verður að vera true: samþykkjandi samþykkir einnig fyrirhugaða afturköllun.'));
    end;

    local procedure ReminderText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'reminderMinutes must be a whole number from 0 to 10080.', 'reminderMinutes verður að vera heiltala frá 0 til 10080.'));
    end;

    local procedure VerifyStoredReminder(Request: JsonObject; LanguageId: Integer; Sent: Decimal; Expected: Text)
    begin
        Request.Replace('reminderMinutes', Sent);
        Assert.AreEqual(Expected, GetText(PreparedPayload(Request, LanguageId), 'reminderMinutes'), 'The stored value of ' + Format(Sent, 0, 9));
    end;

    local procedure VerifyReasonMissing(Request: JsonObject; LanguageId: Integer)
    begin
        VerifyRefusedKey(Request, LanguageId, 'reason', LanguageText(LanguageId, 'reason is required', 'reason er áskilið'));
    end;

    local procedure VerifyNotWholeNumber(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer; ParameterName: Text)
    var
        NullValue: JsonValue;
        BadValue: Text;
    begin
        foreach BadValue in 'x|1.5|'.Split('|') do begin
            Request.Replace(ParameterName, BadValue);
            VerifyFormatRefused(MessageType, Request, LanguageId, ParameterName);
        end;
        NullValue.SetValueToNull();
        Request.Replace(ParameterName, NullValue);
        VerifyFormatRefused(MessageType, Request, LanguageId, ParameterName);
    end;

    local procedure VerifyFormatRefused(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer; ParameterName: Text)
    var
        Response: JsonObject;
    begin
        Response := Call(MessageType, Request, LanguageId);
        VerifyError(Response, 'InvalidParameterFormat', ParameterName);
        Assert.AreEqual(ParameterName, GetText(Response, 'parameter'), 'The refusal must name the wrong parameter. ' + LastResponse);
    end;

    local procedure PreparedPayload(Request: JsonObject; LanguageId: Integer): JsonObject
    var
        ChangeRequest: Record "CSP Change Request ori";
        RequestId: Guid;
    begin
        Evaluate(RequestId, GetText(VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, LanguageId)), 'requestId'));
        ChangeRequest.Get(RequestId);
        exit(ChangeRequest.GetPayload());
    end;

    local procedure NextStepText(LanguageId: Integer; RefusedKey: Text): Text
    begin
        case RefusedKey of
            'validUntil':
                exit(LanguageText(LanguageId, 'Correct validUntil as the error says, then repeat the call.', 'Leiðréttu validUntil eins og villan segir til um og endurtaktu kallið.'));
            'reason':
                exit(LanguageText(LanguageId, 'Send reason with the purpose of the access, then repeat the call.', 'Sendu reason með tilgangi aðgangsins og endurtaktu kallið.'));
            'approveAutoRevoke':
                exit(LanguageText(LanguageId, 'Send approveAutoRevoke as true if the access may be removed automatically at the end time, then repeat the call.', 'Sendu approveAutoRevoke sem true ef fjarlægja má aðganginn sjálfkrafa á lokatíma og endurtaktu kallið.'));
            'reminderMinutes':
                exit(LanguageText(LanguageId, 'Send reminderMinutes from 0 to 10080, or leave it out, then repeat the call.', 'Sendu reminderMinutes frá 0 til 10080, eða slepptu því, og endurtaktu kallið.'));
            'action':
                exit(LanguageText(LanguageId, 'Check the current permission sets of the user, then prepare a change that is still needed.', 'Athugaðu núverandi heimildasamstæður notandans og undirbúðu breytingu sem enn er þörf á.'));
        end;
        Assert.Fail('No next step is expected for ' + RefusedKey);
    end;

    local procedure VerifyListed(Request: JsonObject; LanguageId: Integer; ExpectedCount: Integer; ExpectedTruncated: Boolean)
    var
        Data: JsonObject;
        Token: JsonToken;
        RequestText: Text;
    begin
        Request.WriteTo(RequestText);
        Data := VerifySuccess(Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId));
        Assert.AreEqual(ExpectedCount, GetInt(Data, 'count'), 'The count of ' + RequestText);
        Assert.IsTrue(Data.Get('records', Token), 'The response must contain records.');
        Assert.AreEqual(ExpectedCount, Token.AsArray().Count(), 'The returned records of ' + RequestText);
        Assert.AreEqual(ExpectedTruncated, GetBool(Data, 'truncated'), 'truncated of ' + RequestText);
    end;

    local procedure InsertActiveRecords(UserSid: Guid; NumberOfRecords: Integer)
    begin
        InsertActiveRecordsUntil(UserSid, NumberOfRecords, Clock() + 3600000);
    end;

    local procedure InsertActiveRecordsUntil(UserSid: Guid; NumberOfRecords: Integer; ExpiresAt: DateTime)
    var
        Elevated: Record "CSP Elevated Access ori";
        Index: Integer;
    begin
        Elevated.Init();
        Elevated."User Security ID" := UserSid;
        Elevated."Role ID" := PlainRoleTok;
        Elevated."Granted At" := Clock();
        Elevated."Expires At" := ExpiresAt;
        Elevated.Status := Elevated.Status::Active;
        for Index := 1 to NumberOfRecords do begin
            Elevated."Entry No." := 0;
            Elevated.Insert();
        end;
    end;

    local procedure LimitHelp(): Text
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Parameter: JsonToken;
    begin
        Contract := "Message Type ori"::"CSP.ElevatedAccess.List";
        Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters must exist.');
        foreach Parameter in Parameters do
            if GetText(Parameter.AsObject(), 'name') = 'limit' then
                exit(GetText(Parameter.AsObject(), 'description'));
        Assert.Fail('limit must be declared.');
    end;

    local procedure VerifyRefused(LanguageId: Integer)
    var
        Gate: Codeunit "CSP Gate ori";
        GateUser: Codeunit "CSP Test Gate User ori";
        Request: JsonObject;
        Response: JsonObject;
        UserSid: Guid;
        Data: JsonObject;
    begin
        Initialize();
        UserSid := Arrange(LanguageId, Data);
        GateUser.BeginSessionTest();
        GateUser.ClearAllCompaniesSuper();
        Assert.AreEqual('', Gate.GetRoute(), 'No CSP or SUPER assignment remains during this transaction.');
        Response := Call("Message Type ori"::"CSP.ElevatedAccess.List", Request, LanguageId);
        Assert.AreEqual('PermissionDenied', GetText(Response, 'code'), 'A plain caller is refused. ' + LastResponse);
        Assert.IsFalse(Response.Contains('data'), 'No data leaks through the refusal.');
        GateUser.EndSessionTest();
        Cleanup();
    end;

    local procedure Arrange(LanguageId: Integer; var Data: JsonObject) UserSid: Guid
    var
        RequestId: Guid;
        ResultText: Text;
    begin
        UserSid := NewUser();
        Data := VerifySuccess(Call("Message Type ori"::"CSP.AccessControl.Prepare", ElevatedRequest(UserSid, Clock() + 3600000), LanguageId));
        Assert.IsFalse(HasRole(UserSid, PlainRoleTok), 'Preparing the grant changes nothing.');
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(ChangeRequestMgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
    end;

    local procedure ElevatedRequest(UserSid: Guid; ValidUntil: DateTime) Request: JsonObject
    begin
        Request := BaseRequest('Add', UserSid);
        AddElevation(Request, ValidUntil);
    end;

    local procedure BaseRequest(Action: Text; UserSid: Guid) Request: JsonObject
    begin
        Request.Add('action', Action);
        Request.Add('userSecurityId', Format(UserSid, 0, 4));
        Request.Add('roleId', PlainRoleTok);
    end;

    local procedure AddElevation(var Request: JsonObject; ValidUntil: DateTime)
    begin
        Request.Add('validUntil', Format(ValidUntil, 0, 9));
        Request.Add('reason', 'Fix posting setup');
        Request.Add('ticketReference', 'INC-1042');
        Request.Add('reminderMinutes', 30);
        Request.Add('approveAutoRevoke', true);
    end;

    local procedure Clock(): DateTime
    begin
        exit(CreateDateTime(20260601D, 120000T));
    end;

    local procedure Initialize()
    var
        Elevated: Record "CSP Elevated Access ori";
    begin
        PermissionsMock.Set('SUPER');
        // Test isolation rolls back per codeunit, so earlier scenarios and leftovers must not count.
        Elevated.DeleteAll();
        ElevationMgt.SetClock(Clock());
    end;

    local procedure Cleanup()
    begin
        ElevationMgt.SetClock(0DT);
    end;

    local procedure LanguageText(LanguageId: Integer; English: Text; Icelandic: Text): Text
    begin
        if LanguageId = 1039 then
            exit(Icelandic);
        exit(English);
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; RequestJson: JsonObject; LanguageId: Integer) Response: JsonObject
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
        RequestJson.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        // The real Dispatcher without a commit keeps every write inside the test transaction.
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'csp21-elevation-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 800);
    end;

    local procedure VerifySuccess(Response: JsonObject) Data: JsonObject
    var
        Token: JsonToken;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('data', Token);
        Data := Token.AsObject();
    end;

    local procedure VerifyError(Response: JsonObject; ExpectedCode: Text; ExpectedText: Text)
    begin
        Assert.AreEqual('Error', GetText(Response, 'status'), 'The call must be refused. ' + LastResponse);
        Assert.AreEqual(ExpectedCode, GetText(Response, 'code'), 'Wrong error code. ' + LastResponse);
        Assert.IsTrue(GetText(Response, 'error').Contains(ExpectedText), 'The error text must contain ' + ExpectedText + '. ' + LastResponse);
    end;

    local procedure FirstRecord(Data: JsonObject): JsonObject
    var
        Token: JsonToken;
        Item: JsonToken;
    begin
        Assert.IsTrue(Data.Get('records', Token), 'The response must contain records.');
        Assert.IsTrue(Token.AsArray().Get(0, Item), 'A record must be returned.');
        exit(Item.AsObject());
    end;

    local procedure GetText(Data: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Data.Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure GetInt(Data: JsonObject; Name: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Data.Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure GetBool(Data: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Data.Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure CountRequests(): Integer
    var
        Request: Record "CSP Change Request ori";
    begin
        exit(Request.Count());
    end;

    local procedure CountAudit(RequestId: Guid; AuditEvent: Enum "CSP Audit Event ori"): Integer
    var
        Audit: Record "CSP Change Audit ori";
    begin
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", AuditEvent);
        exit(Audit.Count());
    end;

    local procedure NewUser(): Guid
    var
        User: Record User;
    begin
        // Disabled so the insert does not take a full-user seat. The AL-Go test container allows 10 full users.
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPELV' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
    end;

    local procedure HasRole(UserSid: Guid; RoleId: Text): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", RoleId);
        exit(not AccessControl.IsEmpty());
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.Environment.Configuration;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;
using System.Security.User;

/// <summary>Issue 16: user reads through Dispatcher. Issue 72: Users.Get and DormantUsers.Get share the SuperUsers.Get login source.</summary>
codeunit 98416 "CSP User Reads Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        B200: DateTime;
        UnassignedPlanTok: Label '00000000-0000-0000-0000-0000000000ff', Locked = true;

    /// <summary>CspReads through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1033()
    begin
        VerifyReads(1033);
    end;

    /// <summary>CspReads through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1039()
    begin
        VerifyReads(1039);
    end;

    /// <summary>SuperReads through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_SuperReads1033()
    begin
        VerifySuper(1033);
    end;

    /// <summary>SuperReads through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_SuperReads1039()
    begin
        VerifySuper(1039);
    end;

    /// <summary>PlainRefused through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1033()
    begin
        VerifyRefused(1033);
    end;

    /// <summary>PlainRefused through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1039()
    begin
        VerifyRefused(1039);
    end;

    /// <summary>PartialSource through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC02_PartialSource1033()
    begin
        VerifyPartial(1033);
    end;

    /// <summary>PartialSource through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC02_PartialSource1039()
    begin
        VerifyPartial(1039);
    end;

    /// <summary>FiltersPaging through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC03_FiltersPaging1033()
    begin
        VerifyPaging(1033);
    end;

    /// <summary>FiltersPaging through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC03_FiltersPaging1039()
    begin
        VerifyPaging(1039);
    end;

    /// <summary>InvalidInputs through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC03_InvalidInputs1033()
    begin
        VerifyInvalid(1033);
    end;

    /// <summary>InvalidInputs through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC03_InvalidInputs1039()
    begin
        VerifyInvalid(1039);
    end;

    /// <summary>Issue 123: the refusal texts follow the call language while the refused key and value do not change.</summary>
    [Test]
    procedure Scenario_123_AC05_RefusalFollowsCallLanguage()
    begin
        Initialize();
        VerifyTranslatedRefusal('{"top":201}');
        VerifyTranslatedRefusal('{"isSuper":"true"}');
        VerifyTranslatedRefusal('{"search":null}');
        VerifyTranslatedRefusal('{"state":"missing"}');
    end;

    /// <summary>Issue 158: a Users.Get request without a selector names both selectors. Language 1033.</summary>
    [Test]
    procedure Scenario_158_MissingSelector1033()
    begin
        VerifyMissingSelector(1033);
    end;

    /// <summary>Issue 158: a Users.Get request without a selector names both selectors. Language 1039.</summary>
    [Test]
    procedure Scenario_158_MissingSelector1039()
    begin
        VerifyMissingSelector(1039);
    end;

    /// <summary>Issue 158: each selector, and both together, still returns the user. Language 1033.</summary>
    [Test]
    procedure Scenario_158_SelectorsStillRead1033()
    begin
        VerifySelectorsStillRead(1033);
    end;

    /// <summary>Issue 158: each selector, and both together, still returns the user. Language 1039.</summary>
    [Test]
    procedure Scenario_158_SelectorsStillRead1039()
    begin
        VerifySelectorsStillRead(1039);
    end;

    /// <summary>Issue 158: a selector sent empty, an unknown key and an invalid value keep their answers. Language 1033.</summary>
    [Test]
    procedure Scenario_158_OtherRefusalsKept1033()
    begin
        VerifyOtherRefusalsKept(1033);
    end;

    /// <summary>Issue 158: a selector sent empty, an unknown key and an invalid value keep their answers. Language 1039.</summary>
    [Test]
    procedure Scenario_158_OtherRefusalsKept1039()
    begin
        VerifyOtherRefusalsKept(1039);
    end;

    /// <summary>Issue 158: a CSP caller without SUPER gets the same answer. Language 1033.</summary>
    [Test]
    procedure Scenario_158_RestrictedCaller1033()
    begin
        VerifyRestrictedCaller(1033);
    end;

    /// <summary>Issue 158: a CSP caller without SUPER gets the same answer. Language 1039.</summary>
    [Test]
    procedure Scenario_158_RestrictedCaller1039()
    begin
        VerifyRestrictedCaller(1039);
    end;

    /// <summary>CSP#163: the errors chapter of each read lists exactly the codes the read answers. Language 1033.</summary>
    [Test]
    procedure Scenario_163_ListedCodes1033()
    begin
        VerifyListedCodes(1033);
    end;

    /// <summary>CSP#163: the errors chapter of each read lists exactly the codes the read answers. Language 1039.</summary>
    [Test]
    procedure Scenario_163_ListedCodes1039()
    begin
        VerifyListedCodes(1039);
    end;

    /// <summary>Issues 158 and 163: each read lists MissingParameter once, with its own text. Language 1033.</summary>
    [Test]
    procedure Scenario_158_ErrorsChapter1033()
    begin
        VerifyErrorsChapter(1033);
    end;

    /// <summary>Issues 158 and 163: each read lists MissingParameter once, with its own text. Language 1039.</summary>
    [Test]
    procedure Scenario_158_ErrorsChapter1039()
    begin
        VerifyErrorsChapter(1039);
    end;

    /// <summary>Issue 158: the texts of the missing selector follow the call language; the parameter name does not.</summary>
    [Test]
    procedure Scenario_158_MissingSelectorFollowsCallLanguage()
    var
        Request: JsonObject;
        English: JsonObject;
        Icelandic: JsonObject;
    begin
        Initialize();
        English := Call("Message Type ori"::"CSP.Users.Get", Request, 1033);
        Icelandic := Call("Message Type ori"::"CSP.Users.Get", Request, 1039);
        Assert.AreNotEqual(TextAt(English, 'error'), TextAt(Icelandic, 'error'), 'The error text must follow the call language.');
        Assert.AreNotEqual(TextAt(English, 'expected'), TextAt(Icelandic, 'expected'), 'The rule must follow the call language.');
        Assert.AreNotEqual(TextAt(English, 'nextStep'), TextAt(Icelandic, 'nextStep'), 'The next step must follow the call language.');
        Assert.AreEqual(TextAt(English, 'parameter'), TextAt(Icelandic, 'parameter'), 'The parameter name must not be translated.');
    end;

    /// <summary>UnknownHistory through the real Dispatcher in LCID 1033.</summary>
    [Test]
    procedure Scenario_AC03_UnknownHistory1033()
    begin
        VerifyUnknownHistory(1033);
    end;

    /// <summary>UnknownHistory through the real Dispatcher in LCID 1039.</summary>
    [Test]
    procedure Scenario_AC03_UnknownHistory1039()
    begin
        VerifyUnknownHistory(1039);
    end;

    /// <summary>Every contract chapter and description is supplied in both application locales.</summary>
    [Test]
    procedure Scenario_AC01_BilingualContracts()
    var
        Contract: Interface "Msg Contract ori";
        Handler: Interface "Msg Interface ori";
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Chapter: JsonObject;
        Parameters: JsonArray;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
    begin
        SavedLanguage := GlobalLanguage();
        Types := UserTypes();
        foreach MessageType in Types do begin
            Contract := MessageType;
            Handler := MessageType;
            GlobalLanguage(1033);
            Contract.GetOverview(English);
            GlobalLanguage(1039);
            Contract.GetOverview(Icelandic);
            Assert.AreNotEqual(English, Icelandic, 'Overview must be translated.');
            Assert.AreNotEqual('', Handler.GetDescription(), 'Discovery description is present.');
            Clear(Parameters);
            Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters are documented.');
            Assert.AreEqual(13, Parameters.Count(), 'All accepted keys are declared.');
            Clear(Chapter);
            Contract.GetEffect(Chapter);
            Assert.AreEqual('read', TextAt(Chapter, 'effect'), 'The effect must be read.');
            Clear(Chapter);
            Assert.IsTrue(Contract.GetResponse(Chapter), 'Response schema is supplied.');
        end;
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Issue 72: A user whose previous sign-in is 200 days old is dormant at 180 days. Language 1033.</summary>
    [Test]
    procedure Scenario_AC01_OldLogin_Returned1033()
    begin
        VerifyOldLogin(1033);
    end;

    /// <summary>Issue 72: A user whose previous sign-in is 200 days old is dormant at 180 days. Language 1039.</summary>
    [Test]
    procedure Scenario_AC01_OldLogin_Returned1039()
    begin
        VerifyOldLogin(1039);
    end;

    /// <summary>Issue 72: A user whose previous sign-in is 10 days old is not dormant at 180 days. Language 1033.</summary>
    [Test]
    procedure Scenario_AC02_RecentLogin_Omitted1033()
    begin
        VerifyRecentLogin(1033);
    end;

    /// <summary>Issue 72: A user whose previous sign-in is 10 days old is not dormant at 180 days. Language 1039.</summary>
    [Test]
    procedure Scenario_AC02_RecentLogin_Omitted1039()
    begin
        VerifyRecentLogin(1039);
    end;

    /// <summary>Issue 72: A user who never signed in is dormant. Language 1033.</summary>
    [Test]
    procedure Scenario_AC03_NeverSignedIn_Returned1033()
    begin
        VerifyNeverSignedIn(1033);
    end;

    /// <summary>Issue 72: A user who never signed in is dormant. Language 1039.</summary>
    [Test]
    procedure Scenario_AC03_NeverSignedIn_Returned1039()
    begin
        VerifyNeverSignedIn(1039);
    end;

    /// <summary>Issue 72: A user with one sign-in and no previous recorded sign-in is dormant in both types. Language 1033.</summary>
    [Test]
    procedure Scenario_AC03b_OneSignInOnly_Returned1033()
    begin
        VerifyOneSignInOnly(1033);
    end;

    /// <summary>Issue 72: A user with one sign-in and no previous recorded sign-in is dormant in both types. Language 1039.</summary>
    [Test]
    procedure Scenario_AC03b_OneSignInOnly_Returned1039()
    begin
        VerifyOneSignInOnly(1039);
    end;

    /// <summary>Issue 72: DormantUsers.Get returns exactly the fixture users SuperUsers.Get flags dormant. Language 1033.</summary>
    [Test]
    procedure Scenario_AC04_TypesAgree1033()
    begin
        VerifyTypesAgree(1033);
    end;

    /// <summary>Issue 72: DormantUsers.Get returns exactly the fixture users SuperUsers.Get flags dormant. Language 1039.</summary>
    [Test]
    procedure Scenario_AC04_TypesAgree1039()
    begin
        VerifyTypesAgree(1039);
    end;

    /// <summary>Issue 72: SuperUsers.Get lists the recent user with a date and dormant false. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_RecentPresentInSuper1033()
    begin
        VerifyRecentInSuper(1033);
    end;

    /// <summary>Issue 72: SuperUsers.Get lists the recent user with a date and dormant false. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_RecentPresentInSuper1039()
    begin
        VerifyRecentInSuper(1039);
    end;

    /// <summary>Issue 72: Users.Get returns the readable login date. Language 1033.</summary>
    [Test]
    procedure Scenario_AC06_UsersGetDate1033()
    begin
        VerifyUsersGetDate(1033);
    end;

    /// <summary>Issue 72: Users.Get returns the readable login date. Language 1039.</summary>
    [Test]
    procedure Scenario_AC06_UsersGetDate1039()
    begin
        VerifyUsersGetDate(1039);
    end;

    /// <summary>Issue 72: Users.Get returns loginHistoryKnown true when the read succeeds. Language 1033.</summary>
    [Test]
    procedure Scenario_AC07_UsersGetKnown1033()
    begin
        VerifyUsersGetKnown(1033);
    end;

    /// <summary>Issue 72: Users.Get returns loginHistoryKnown true when the read succeeds. Language 1039.</summary>
    [Test]
    procedure Scenario_AC07_UsersGetKnown1039()
    begin
        VerifyUsersGetKnown(1039);
    end;

    /// <summary>Issue 72: DormantUsers.Get lists no lastLogin marker when the read succeeds. Language 1033.</summary>
    [Test]
    procedure Scenario_AC08_NoLastLoginMarker1033()
    begin
        VerifyNoLastLoginMarker(1033);
    end;

    /// <summary>Issue 72: DormantUsers.Get lists no lastLogin marker when the read succeeds. Language 1039.</summary>
    [Test]
    procedure Scenario_AC08_NoLastLoginMarker1039()
    begin
        VerifyNoLastLoginMarker(1039);
    end;

    /// <summary>Issue 72: A caller without User Personalization or User Login grants still gets the dated login. Language 1033.</summary>
    [Test]
    procedure Scenario_AC09_RestrictedReadsLogin1033()
    begin
        VerifyRestrictedLogin(1033);
    end;

    /// <summary>Issue 72: A caller without User Personalization or User Login grants still gets the dated login. Language 1039.</summary>
    [Test]
    procedure Scenario_AC09_RestrictedReadsLogin1039()
    begin
        VerifyRestrictedLogin(1039);
    end;

    /// <summary>Issue 72: Reading login dates inserts no User Personalization row. Language 1033.</summary>
    [Test]
    procedure Scenario_AC10_NoSettingsInsert1033()
    begin
        VerifyNoSettingsInsert(1033);
    end;

    /// <summary>Issue 72: Reading login dates inserts no User Personalization row. Language 1039.</summary>
    [Test]
    procedure Scenario_AC10_NoSettingsInsert1039()
    begin
        VerifyNoSettingsInsert(1039);
    end;

    /// <summary>Issue 72: A failed login read is listed as lastLogin SourceReadFailed. Language 1033.</summary>
    [Test]
    procedure Scenario_AC11_ReadFails_Marker1033()
    begin
        VerifyReadFailsMarker(1033);
    end;

    /// <summary>Issue 72: A failed login read is listed as lastLogin SourceReadFailed. Language 1039.</summary>
    [Test]
    procedure Scenario_AC11_ReadFails_Marker1039()
    begin
        VerifyReadFailsMarker(1039);
    end;

    /// <summary>Issue 72: A failed login read excludes the user from DormantUsers.Get. Language 1033.</summary>
    [Test]
    procedure Scenario_AC12_ReadFails_NotDormant1033()
    begin
        VerifyReadFailsNotDormant(1033);
    end;

    /// <summary>Issue 72: A failed login read excludes the user from DormantUsers.Get. Language 1039.</summary>
    [Test]
    procedure Scenario_AC12_ReadFails_NotDormant1039()
    begin
        VerifyReadFailsNotDormant(1039);
    end;

    /// <summary>Issue 72: The days parameter text names the shared login source. Language 1033.</summary>
    [Test]
    procedure Scenario_AC15_DaysText1033()
    begin
        VerifyDaysText(1033);
    end;

    /// <summary>Issue 72: The days parameter text names the shared login source. Language 1039.</summary>
    [Test]
    procedure Scenario_AC15_DaysText1039()
    begin
        VerifyDaysText(1039);
    end;

    /// <summary>Issue 72: The contract notes name the shared login source. Language 1033.</summary>
    [Test]
    procedure Scenario_AC16_NotesText1033()
    begin
        VerifyNotesText(1033);
    end;

    /// <summary>Issue 72: The contract notes name the shared login source. Language 1039.</summary>
    [Test]
    procedure Scenario_AC16_NotesText1039()
    begin
        VerifyNotesText(1039);
    end;

    /// <summary>Issue 72 amend: Users.List does not publish lastLoginDateTime. Language 1033.</summary>
    [Test]
    procedure Scenario_ListOmitsLoginField1033()
    begin
        VerifyListOmitsLoginField(1033);
    end;

    /// <summary>Issue 72 amend: Users.List does not publish lastLoginDateTime. Language 1039.</summary>
    [Test]
    procedure Scenario_ListOmitsLoginField1039()
    begin
        VerifyListOmitsLoginField(1039);
    end;

    /// <summary>Issue 153: the Users.List notes say where the app reports its status. Language 1033.</summary>
    [Test]
    procedure Scenario_ListNotesNameAppStatus1033()
    begin
        VerifyListNotesNameAppStatus(1033);
    end;

    /// <summary>Issue 153: the Users.List notes say where the app reports its status, in English. Language 1039.</summary>
    [Test]
    procedure Scenario_ListNotesNameAppStatus1039()
    begin
        VerifyListNotesNameAppStatus(1039);
    end;

    /// <summary>Issue 206: the help of CSP.Users.List names each answered field at its path, and no field the type never returns. Language 1033.</summary>
    [Test]
    procedure Scenario_206_ListHelpMatches1033()
    begin
        VerifyListHelp(1033);
    end;

    /// <summary>Issue 206: the help of CSP.Users.List names each answered field at its path, and no field the type never returns. Language 1039.</summary>
    [Test]
    procedure Scenario_206_ListHelpMatches1039()
    begin
        VerifyListHelp(1039);
    end;

    /// <summary>Issue 206: the help of CSP.Users.Get names each answered field, also when the user has settings, an approval setup and a recorded sign-in. Language 1033.</summary>
    [Test]
    procedure Scenario_206_GetHelpMatches1033()
    begin
        VerifyGetHelp(1033);
    end;

    /// <summary>Issue 206: the help of CSP.Users.Get names each answered field, also when the user has settings, an approval setup and a recorded sign-in. Language 1039.</summary>
    [Test]
    procedure Scenario_206_GetHelpMatches1039()
    begin
        VerifyGetHelp(1039);
    end;

    /// <summary>Issue 206: the help of CSP.DormantUsers.Get names each answered field and days. Language 1033.</summary>
    [Test]
    procedure Scenario_206_DormantHelpMatches1033()
    begin
        VerifyDormantHelp(1033);
    end;

    /// <summary>Issue 206: the help of CSP.DormantUsers.Get names each answered field and days. Language 1039.</summary>
    [Test]
    procedure Scenario_206_DormantHelpMatches1039()
    begin
        VerifyDormantHelp(1039);
    end;

    /// <summary>Issue 206: fields from a source the caller cannot read are absent and named in notAvailable, as the help says. Language 1033.</summary>
    [Test]
    procedure Scenario_206_UnavailableFieldsAbsent1033()
    begin
        VerifyUnavailableFields(1033);
    end;

    /// <summary>Issue 206: fields from a source the caller cannot read are absent and named in notAvailable, as the help says. Language 1039.</summary>
    [Test]
    procedure Scenario_206_UnavailableFieldsAbsent1039()
    begin
        VerifyUnavailableFields(1039);
    end;

    /// <summary>Issue 202: isSuper alone that does not match gives RecordNotFound. Language 1033.</summary>
    [Test]
    procedure Scenario_202_IsSuperMismatch1033()
    begin
        VerifySuperMismatch(1033);
    end;

    /// <summary>Issue 202: isSuper alone that does not match gives RecordNotFound. Language 1039.</summary>
    [Test]
    procedure Scenario_202_IsSuperMismatch1039()
    begin
        VerifySuperMismatch(1039);
    end;

    /// <summary>Issue 202: company alone that does not match gives RecordNotFound. Language 1033.</summary>
    [Test]
    procedure Scenario_202_CompanyMismatch1033()
    begin
        VerifyCompanyMismatch(1033);
    end;

    /// <summary>Issue 202: company alone that does not match gives RecordNotFound. Language 1039.</summary>
    [Test]
    procedure Scenario_202_CompanyMismatch1039()
    begin
        VerifyCompanyMismatch(1039);
    end;

    /// <summary>Issue 202: plan alone that does not match gives RecordNotFound. Language 1033.</summary>
    [Test]
    procedure Scenario_202_PlanMismatch1033()
    begin
        VerifyPlanMismatch(1033);
    end;

    /// <summary>Issue 202: plan alone that does not match gives RecordNotFound. Language 1039.</summary>
    [Test]
    procedure Scenario_202_PlanMismatch1039()
    begin
        VerifyPlanMismatch(1039);
    end;

    /// <summary>Issue 202: company and isSuper together give RecordNotFound. Language 1033.</summary>
    [Test]
    procedure Scenario_202_CompanyAndSuperMismatch1033()
    begin
        VerifyCompanyAndSuperMismatch(1033);
    end;

    /// <summary>Issue 202: company and isSuper together give RecordNotFound. Language 1039.</summary>
    [Test]
    procedure Scenario_202_CompanyAndSuperMismatch1039()
    begin
        VerifyCompanyAndSuperMismatch(1039);
    end;

    /// <summary>Issue 202: the answer is the same when no user has the selector and when only a filter does not match. Language 1033.</summary>
    [Test]
    procedure Scenario_202_SameAnswer1033()
    begin
        VerifySameAnswer(1033);
    end;

    /// <summary>Issue 202: the answer is the same when no user has the selector and when only a filter does not match. Language 1039.</summary>
    [Test]
    procedure Scenario_202_SameAnswer1039()
    begin
        VerifySameAnswer(1039);
    end;

    /// <summary>Issue 202: an unreadable plan leaves the answer open; a definite mismatch decides it. Language 1033.</summary>
    [Test]
    procedure Scenario_202_UnreadablePlanPartial1033()
    begin
        VerifyUnreadablePlan(1033);
    end;

    /// <summary>Issue 202: an unreadable plan leaves the answer open; a definite mismatch decides it. Language 1039.</summary>
    [Test]
    procedure Scenario_202_UnreadablePlanPartial1039()
    begin
        VerifyUnreadablePlan(1039);
    end;

    /// <summary>Issue 202: unreadable Access Control leaves the answer open; a plan that does not match decides it. Language 1033.</summary>
    [Test]
    procedure Scenario_202_UnreadableAccessControl1033()
    begin
        VerifyUnreadableAccessControl(1033);
    end;

    /// <summary>Issue 202: unreadable Access Control leaves the answer open; a plan that does not match decides it. Language 1039.</summary>
    [Test]
    procedure Scenario_202_UnreadableAccessControl1039()
    begin
        VerifyUnreadableAccessControl(1039);
    end;

    /// <summary>Issue 202: Users.List and DormantUsers.Get keep Success with an empty list. Language 1033.</summary>
    [Test]
    procedure Scenario_202_ListsUnchanged1033()
    begin
        VerifyListsUnchanged(1033);
    end;

    /// <summary>Issue 202: Users.List and DormantUsers.Get keep Success with an empty list. Language 1039.</summary>
    [Test]
    procedure Scenario_202_ListsUnchanged1039()
    begin
        VerifyListsUnchanged(1039);
    end;

    local procedure VerifyOldLogin(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Assert.IsTrue(InDormant(Dormant180(LanguageId), B), 'A 200-day-old login is dormant at 180 days.');
    end;

    local procedure VerifyRecentLogin(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Assert.IsFalse(InDormant(Dormant180(LanguageId), C), 'A 10-day-old login is not dormant at 180 days.');
    end;

    local procedure VerifyNeverSignedIn(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        Item: JsonObject;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Assert.IsTrue(FindBySid(Dormant180(LanguageId), A, Item), 'A user who never signed in is dormant.');
        Assert.IsFalse(Item.Contains('lastLoginDateTime'), 'No login date is fabricated.');
    end;

    local procedure VerifyOneSignInOnly(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        Item: JsonObject;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        // One recorded sign-in leaves Penultimate Login Date at 0DT.
        LoginMock.SetLogin(B."User Security ID", 0DT);
        Assert.IsTrue(FindBySid(Dormant180(LanguageId), B, Item), 'One sign-in only (no previous sign-in) is dormant.');
        Assert.IsFalse(Item.Contains('lastLoginDateTime'), 'No previous sign-in gives no date.');
        Assert.IsTrue(FindBySid(Super180(LanguageId), B, Item), 'SuperUsers.Get lists the SUPER holder.');
        Assert.IsTrue(BoolAt(Item, 'dormant'), 'SuperUsers.Get flags the same user dormant.');
    end;

    local procedure VerifyTypesAgree(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        DormantResponse: JsonObject;
        SuperResponse: JsonObject;
        Item: JsonObject;
        Fixture: List of [Guid];
        Sid: Guid;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        DormantResponse := Dormant180(LanguageId);
        SuperResponse := Super180(LanguageId);
        Fixture.Add(A."User Security ID");
        Fixture.Add(B."User Security ID");
        Fixture.Add(C."User Security ID");
        foreach Sid in Fixture do begin
            A.Get(Sid);
            Assert.IsTrue(FindBySid(SuperResponse, A, Item), 'SuperUsers.Get lists every fixture SUPER holder.');
            Assert.AreEqual(BoolAt(Item, 'dormant'), InDormant(DormantResponse, A), 'Both types agree for ' + A."Full Name");
        end;
        B.Get(Fixture.Get(2));
        C.Get(Fixture.Get(3));
        Assert.IsTrue(InDormant(DormantResponse, B), 'The agreement covers a dormant dated user.');
        Assert.IsFalse(InDormant(DormantResponse, C), 'The agreement covers a recent user.');
    end;

    local procedure VerifyRecentInSuper(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        Item: JsonObject;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Assert.IsTrue(FindBySid(Super180(LanguageId), C, Item), 'SuperUsers.Get lists the recent SUPER holder.');
        Assert.IsTrue(Item.Contains('lastLoginDateTime'), 'The recent user carries a login date.');
        Assert.IsFalse(BoolAt(Item, 'dormant'), 'The recent user is not dormant.');
    end;

    local procedure VerifyUsersGetDate(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        Item: JsonObject;
        Token: JsonToken;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Item := FirstItem(UsersGet(B, LanguageId));
        Assert.IsTrue(Item.Get('lastLoginDateTime', Token), 'Users.Get returns lastLoginDateTime.');
        Assert.AreEqual(Format(B200, 0, 9), Format(Token.AsValue().AsDateTime(), 0, 9), 'Users.Get returns the readable login date.');
    end;

    local procedure VerifyUsersGetKnown(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Assert.IsTrue(BoolAt(FirstItem(UsersGet(C, LanguageId)), 'loginHistoryKnown'), 'loginHistoryKnown is true after a successful read.');
    end;

    local procedure VerifyNoLastLoginMarker(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Request.Add('days', 180);
        Request.Add('userSecurityId', Format(B."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'The dated dormant user is returned.');
        Assert.IsFalse(HasArea(Response, 'lastLogin'), 'No lastLogin entry is listed when the read succeeds.');
    end;

    local procedure VerifyRestrictedLogin(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        Personalization: Record "User Personalization";
        LoginMock: Codeunit "CSP Login Mock ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Item: JsonObject;
        Response: JsonObject;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        LowerPermissions.AddPermissionSet('CSP User Read ori');
        Assert.IsFalse(Personalization.ReadPermission(), 'The caller holds no User Personalization grant.');
        Response := UsersGet(B, LanguageId);
        Item := FirstItem(Response);
        Assert.IsTrue(Item.Contains('lastLoginDateTime'), 'The restricted caller still gets the dated login.');
        Assert.IsTrue(BoolAt(Item, 'loginHistoryKnown'), 'The restricted read is known.');
        Assert.IsFalse(HasArea(Response, 'lastLogin'), 'The restricted read lists no lastLogin marker.');
        PermissionsMock.Set('SUPER');
    end;

    local procedure VerifyNoSettingsInsert(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        Personalization: Record "User Personalization";
        LoginMock: Codeunit "CSP Login Mock ori";
        Before: Integer;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Personalization.SetRange("User SID", A."User Security ID");
        Before := Personalization.Count();
        Dormant180(LanguageId);
        Super180(LanguageId);
        UsersGet(A, LanguageId);
        Assert.AreEqual(Before, Personalization.Count(), 'Reading login dates inserts no User Personalization row.');
    end;

    local procedure VerifyReadFailsMarker(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        Response: JsonObject;
        Item: JsonObject;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Response := UsersGet(D, LanguageId);
        Item := FirstItem(Response);
        Assert.IsTrue(HasMissing(Response, 'lastLogin', 'SourceReadFailed'), 'A failed read is listed as lastLogin SourceReadFailed.');
        Assert.IsTrue(BoolAt(Response, 'partial'), 'A failed read makes the response partial.');
        Assert.IsFalse(BoolAt(Item, 'loginHistoryKnown'), 'A failed read is not known.');
        Assert.IsFalse(Item.Contains('lastLoginDateTime'), 'A failed read gives no date.');
    end;

    local procedure VerifyReadFailsNotDormant(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        Response: JsonObject;
    begin
        LoginFixture(A, B, C, D, LoginMock);
        Response := Dormant180(LanguageId);
        Assert.IsFalse(InDormant(Response, D), 'An unreadable login is never dormant.');
        Assert.IsTrue(InDormant(Response, A), 'Readable dormant users are still returned.');
        Assert.IsTrue(HasMissing(Response, 'lastLogin', 'SourceReadFailed'), 'The failure is explicit.');
    end;

    local procedure VerifyDaysText(LanguageId: Integer)
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Parameter: JsonToken;
        Description: Text;
        SavedLanguage: Integer;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Contract := "Message Type ori"::"CSP.DormantUsers.Get";
        Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters are documented.');
        foreach Parameter in Parameters do
            if TextAt(Parameter.AsObject(), 'name') = 'days' then
                Description := TextAt(Parameter.AsObject(), 'description');
        GlobalLanguage(SavedLanguage);
        Assert.IsTrue(Description.Contains('CSP.SuperUsers.Get'), 'The days text names the shared source: ' + Description);
        if LanguageId = 1033 then
            Assert.IsTrue(Description.Contains('previous sign-in'), 'The days text names the previous sign-in.')
        else
            Assert.IsTrue(Description.Contains('fyrri'), 'The Icelandic days text names the previous sign-in: ' + Description);
    end;

    local procedure VerifyNotesText(LanguageId: Integer)
    var
        Contract: Interface "Msg Contract ori";
        Notes: Text;
        SavedLanguage: Integer;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Contract := "Message Type ori"::"CSP.DormantUsers.Get";
        Contract.GetNotes(Notes);
        GlobalLanguage(SavedLanguage);
        Assert.IsTrue(Notes.Contains('CSP.SuperUsers.Get'), 'The notes name the shared login source.');
        Assert.IsTrue(Notes.Contains('lastLoginDateTime'), 'The notes name the returned field.');
        Assert.IsTrue(Notes.Contains('SourceReadFailed'), 'The notes name the failure marker.');
        Assert.IsFalse(Notes.Contains('NotExposedToCloudAL'), 'The old unavailable statement is gone.');
    end;

    local procedure VerifyListOmitsLoginField(LanguageId: Integer)
    var
        Contract: Interface "Msg Contract ori";
        Response: JsonObject;
        Notes: Text;
        Schema: Text;
        SavedLanguage: Integer;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Contract := "Message Type ori"::"CSP.Users.List";
        Assert.IsTrue(Contract.GetResponse(Response), 'List schema is supplied.');
        Response.WriteTo(Schema);
        Assert.IsFalse(Schema.Contains('lastLoginDateTime'), 'Users.List must not promise lastLoginDateTime.');
        Contract.GetNotes(Notes);
        Assert.IsFalse(Notes.Contains('lastLoginDateTime'), 'Users.List notes must not promise lastLoginDateTime.');
        if LanguageId = 1033 then
            Assert.IsTrue(Notes.Contains('Security-group membership'), 'List keeps the shared limits.')
        else
            Assert.IsTrue(Notes.Contains('Aðild að öryggishópum'), 'List keeps the Icelandic limits: ' + Notes);
        Clear(Response);
        Contract := "Message Type ori"::"CSP.Users.Get";
        Assert.IsTrue(Contract.GetResponse(Response), 'Get schema is supplied.');
        Response.WriteTo(Schema);
        Assert.IsTrue(Schema.Contains('lastLoginDateTime'), 'Users.Get publishes lastLoginDateTime.');
        Clear(Response);
        Contract := "Message Type ori"::"CSP.DormantUsers.Get";
        Assert.IsTrue(Contract.GetResponse(Response), 'Dormant schema is supplied.');
        Response.WriteTo(Schema);
        Assert.IsTrue(Schema.Contains('lastLoginDateTime'), 'DormantUsers.Get publishes lastLoginDateTime.');
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyListNotesNameAppStatus(LanguageId: Integer)
    var
        Contract: Interface "Msg Contract ori";
        ListNotes: Text;
        GetNotes: Text;
        DormantNotes: Text;
        SavedLanguage: Integer;
        StatusSentenceTok: Label 'Bifrost CSP reports its status through Help.Apps.Get, needs no setup and is ready once it is installed.', Locked = true;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Contract := "Message Type ori"::"CSP.Users.List";
        Contract.GetNotes(ListNotes);
        Contract := "Message Type ori"::"CSP.Users.Get";
        Contract.GetNotes(GetNotes);
        Contract := "Message Type ori"::"CSP.DormantUsers.Get";
        Contract.GetNotes(DormantNotes);
        GlobalLanguage(SavedLanguage);
        Assert.IsTrue(ListNotes.Contains(StatusSentenceTok), 'The Users.List notes state where the app reports its status: ' + ListNotes);
        Assert.IsFalse(GetNotes.Contains('Help.Apps.Get'), 'Only Users.List carries the status sentence, not Users.Get.');
        Assert.IsFalse(DormantNotes.Contains('Help.Apps.Get'), 'Only Users.List carries the status sentence, not DormantUsers.Get.');
    end;

    /// <summary>A never signed in, B previous sign-in 200 days ago, C 10 days ago, D unreadable; all hold SUPER.</summary>
    local procedure LoginFixture(var A: Record User; var B: Record User; var C: Record User; var D: Record User; var LoginMock: Codeunit "CSP Login Mock ori")
    begin
        Initialize();
        NewUser(A, '72 A');
        NewUser(B, '72 B');
        NewUser(C, '72 C');
        NewUser(D, '72 D');
        AssignSuper(A);
        AssignSuper(B);
        AssignSuper(C);
        AssignSuper(D);
        B200 := CurrentDateTime() - 200 * 86400000L;
        LoginMock.SetLogin(B."User Security ID", B200);
        LoginMock.SetLogin(C."User Security ID", CurrentDateTime() - 10 * 86400000L);
        LoginMock.SetFail(D."User Security ID");
        BindSubscription(LoginMock);
    end;

    local procedure AssignSuper(TargetUser: Record User)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := TargetUser."User Security ID";
        AccessControl."Role ID" := 'SUPER';
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure Dormant180(LanguageId: Integer): JsonObject
    var
        Request: JsonObject;
    begin
        Request.Add('days', 180);
        Request.Add('top', 200);
        Request.Add('search', 'X-CSP16 Demo 72');
        exit(Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId));
    end;

    local procedure Super180(LanguageId: Integer) Response: JsonObject
    var
        Request: JsonObject;
    begin
        Request.Add('dormantDays', 180);
        Response := Call("Message Type ori"::"CSP.SuperUsers.Get", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'SuperUsers.Get succeeds.');
    end;

    local procedure UsersGet(TargetUser: Record User; LanguageId: Integer): JsonObject
    var
        Request: JsonObject;
    begin
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        exit(Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId));
    end;

    local procedure InDormant(Response: JsonObject; TargetUser: Record User): Boolean
    var
        Item: JsonObject;
    begin
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'DormantUsers.Get succeeds.');
        Assert.IsFalse(BoolAt(Response, 'hasMore'), 'The fixture fits in one page.');
        exit(FindBySid(Response, TargetUser, Item));
    end;

    local procedure FindBySid(Response: JsonObject; TargetUser: Record User; var Item: JsonObject): Boolean
    var
        Token: JsonToken;
        Entry: JsonToken;
    begin
        if not Response.Get('items', Token) then
            Assert.IsTrue(Response.Get('users', Token), 'The response lists users.');
        foreach Entry in Token.AsArray() do
            if TextAt(Entry.AsObject(), 'userSecurityId') = Format(TargetUser."User Security ID", 0, 4) then begin
                Item := Entry.AsObject();
                exit(true);
            end;
        exit(false);
    end;

    local procedure BoolAt(Value: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Response field: ' + Name);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure HasArea(Response: JsonObject; SourceArea: Text): Boolean
    var
        Token: JsonToken;
        Entry: JsonToken;
    begin
        Response.Get('notAvailable', Token);
        foreach Entry in Token.AsArray() do
            if TextAt(Entry.AsObject(), 'area') = SourceArea then
                exit(true);
        exit(false);
    end;

    local procedure VerifyReads(LanguageId: Integer)
    var
        TargetUser: Record User;
        Gate: Codeunit "CSP Gate ori";
        Request: JsonObject;
        Response: JsonObject;
        Item: JsonObject;
    begin
        Initialize();
        Assert.AreEqual('CSP set', Gate.GetRoute(), 'The signed-in caller uses the CSP role route.');
        NewUser(TargetUser, 'A');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Item := FirstItem(Response);
        Assert.AreEqual(TargetUser."User Name", TextAt(Item, 'userName'), 'Get resolves the seeded user.');
        Assert.AreEqual('X-CSP16 Demo A', TextAt(Item, 'fullName'), 'The public profile is returned.');
        Assert.AreEqual('Disabled', TextAt(Item, 'state'), 'The disabled fixture remains disabled.');
        Assert.AreEqual('Full User', TextAt(Item, 'licenseType'), 'License names are stable across locales.');
        Assert.IsTrue(Item.Contains('settings'), 'Settings area is supplied.');
        Assert.IsTrue(Item.Contains('permissionSets'), 'Assignments are supplied.');
        Assert.IsTrue(Item.Contains('currentSessionsCount'), 'Current sessions are counted.');
        Assert.IsFalse(Item.Contains('password'), 'No credentials are included.');
        Assert.IsFalse(HasArea(Response, 'lastLogin'), 'The shared login source is read, so lastLogin is not marked unavailable.');
        Assert.IsTrue(BoolAt(Item, 'loginHistoryKnown'), 'Login history is known when the read succeeds.');
        Assert.IsFalse(Item.Contains('lastLoginDateTime'), 'A user who never signed in has no login date.');
        TargetUser.Delete(true);
    end;

    local procedure VerifySuper(LanguageId: Integer)
    var
        Gate: Codeunit "CSP Gate ori";
        GateUser: Codeunit "CSP Test Gate User ori";
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        PermissionsMock.Set('SUPER');
        GateUser.BeginSessionTest();
        Assert.AreEqual('SUPER', Gate.GetRoute(), 'The signed-in caller uses all-company SUPER.');
        Request.Add('userSecurityId', Format(UserSecurityId(), 0, 4));
        Types := UserTypes();
        foreach MessageType in Types do begin
            Response := Call(MessageType, Request, LanguageId);
            Assert.AreEqual('Success', TextAt(Response, 'status'), 'All three types accept SUPER.');
        end;
        GateUser.EndSessionTest();
    end;

    local procedure VerifyRefused(LanguageId: Integer)
    var
        Gate: Codeunit "CSP Gate ori";
        GateUser: Codeunit "CSP Test Gate User ori";
        Types: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        PermissionsMock.Set('SUPER');
        GateUser.BeginSessionTest();
        GateUser.ClearAllCompaniesSuper();
        Assert.AreEqual('', Gate.GetRoute(), 'No native CSP or SUPER assignment remains during this transaction.');
        Types := UserTypes();
        foreach MessageType in Types do begin
            Response := Call(MessageType, Request, LanguageId);
            Assert.AreEqual('PermissionDenied', TextAt(Response, 'code'), 'Plain caller is refused before reading.');
            Assert.IsFalse(Response.Contains('items'), 'No data leaks through refusal.');
            Assert.IsTrue(ListedCodes(MessageType).Contains('PermissionDenied'), 'The help lists the gate refusal.');
        end;
        // Dispatcher omits commit; restore the runner before returning to preserve native SUPER invariant.
        GateUser.EndSessionTest();
    end;

    local procedure VerifyPartial(LanguageId: Integer)
    var
        TargetUser: Record User;
        Personalization: Record "User Personalization";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, 'PARTIAL');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        Assert.IsFalse(TargetUser.ReadPermission(), 'The permission fixture must deny User table data.');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'A missing read permission yields a successful partial response.');
        Assert.IsTrue(HasMissing(Response, 'users', 'PermissionDenied'), 'User source is explicitly unavailable to the restricted caller.');
        LowerPermissions.AddPermissionSet('CSP User Read ori');
        Assert.IsTrue(TargetUser.ReadPermission(), 'Base User data is now readable.');
        Assert.IsFalse(Personalization.ReadPermission(), 'Optional settings source remains restricted.');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'Readable base user survives an optional-source refusal.');
        Assert.IsTrue(HasMissing(Response, 'settings', 'PermissionDenied'), 'Unavailable settings are explicitly identified.');
        PermissionsMock.Set('SUPER');
        TargetUser.Delete(true);
    end;

    local procedure VerifyPaging(LanguageId: Integer)
    var
        FirstUser: Record User;
        SecondUser: Record User;
        AccessControl: Record "Access Control";
        Request: JsonObject;
        Response: JsonObject;
        First: JsonObject;
        Second: JsonObject;
        Tag: Text;
    begin
        Initialize();
        Tag := CopyStr(Format(CreateGuid(), 0, 4), 1, 8);
        NewUser(FirstUser, Tag + 'A');
        NewUser(SecondUser, Tag + 'B');
        Request.Add('search', 'X-CSP16 Demo ' + Tag);
        Request.Add('top', 1);
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        First := FirstItem(Response);
        Assert.IsTrue(Response.Contains('nextCursor'), 'A second page is available.');
        Request.Add('cursor', TextAt(Response, 'nextCursor'));
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Second := FirstItem(Response);
        Assert.AreNotEqual(TextAt(First, 'userSecurityId'), TextAt(Second, 'userSecurityId'), 'Cursor cannot repeat a user.');
        Assert.IsFalse(Response.Contains('nextCursor'), 'No further matching page exists.');
        Clear(Request);
        Request.Add('userName', FirstUser."User Name");
        Request.Add('fullName', LowerCase(FirstUser."Full Name"));
        Request.Add('authenticationEmail', FirstUser."Authentication Email");
        Request.Add('state', 'Disabled');
        Request.Add('licenseType', 'Full User');
        Request.Add('isSuper', false);
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'Combined filters retain the exact user.');
        Request.Replace('state', 'Enabled');
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'The enabled filter excludes the disabled fixture.');
        Clear(Request);
        Request.Add('userName', FirstUser."User Name");
        Request.Add('plan', Format(CreateGuid(), 0, 4));
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'Absent plan has no matches.');
        Clear(Request);
        Request.Add('userName', FirstUser."User Name");
        Request.Add('company', CompanyName());
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'No company assignment means no company match.');
        AccessControl.Init();
        AccessControl."User Security ID" := FirstUser."User Security ID";
        AccessControl."Role ID" := 'SUPER';
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
        Request.Add('isSuper', true);
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'All-company assignment matches company and SUPER.');
        AccessControl.Delete();
        FirstUser.Delete(true);
        SecondUser.Delete(true);
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        EdgeUser: Record User;
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        VerifyInvalidKeys("Message Type ori"::"CSP.Users.List", LanguageId);
        VerifyInvalidKeys("Message Type ori"::"CSP.Users.Get", LanguageId);
        VerifyInvalidKeys("Message Type ori"::"CSP.DormantUsers.Get", LanguageId);
        // Unknown keys are only asserted to fail; their error code is not part of issue 123.
        Request.ReadFrom('{"unknown":true}');
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'An unknown key must fail.');
        Clear(Request);
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'Get requires a selector.');
        Assert.AreEqual('userName', TextAt(Response, 'parameter'), 'The missing selector is named.');
        Assert.IsFalse(Response.Contains('received'), 'Nothing was sent, so received is omitted.');
        Request.Add('userSecurityId', Format(CreateGuid(), 0, 4));
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('RecordNotFound', TextAt(Response, 'code'), 'An unknown user is not found.');
        Clear(Request);
        Request.Add('top', 200);
        Request.Add('days', 36500);
        Request.Add('search', 'X-CSP16-NO-SUCH-USER');
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Inclusive maximum bounds are valid.');
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'Empty filtered result succeeds.');
        // Edge (issue 72): the maximum threshold still returns a user with no previous recorded sign-in.
        NewUser(EdgeUser, '72 EDGE');
        Clear(Request);
        Request.Add('days', 36500);
        Request.Add('userSecurityId', Format(EdgeUser."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'days 36500 returns a never-signed-in user.');
        EdgeUser.Delete(true);
    end;

    local procedure VerifyMissingSelector(LanguageId: Integer)
    begin
        Initialize();
        VerifyMissingAnswer('{}', LanguageId);
        // Other valid keys do not replace the selector.
        VerifyMissingAnswer('{"top":5}', LanguageId);
        VerifyMissingAnswer('{"search":"demo","state":"Enabled","isSuper":false,"days":30}', LanguageId);
    end;

    local procedure VerifyMissingAnswer(Input: Text; LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.ReadFrom(Input);
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'A selector is required: ' + Input);
        Assert.AreEqual('MissingParameter', TextAt(Response, 'code'), 'An absent selector is missing, not invalid: ' + Input);
        Assert.AreEqual('userName', TextAt(Response, 'parameter'), 'The parameter is stable: ' + Input);
        Assert.IsFalse(Response.Contains('received'), 'Nothing was sent, so received is omitted: ' + Input);
        VerifyNamesSelectors(Response, 'error', Input);
        VerifyNamesSelectors(Response, 'expected', Input);
        VerifyNamesSelectors(Response, 'nextStep', Input);
    end;

    local procedure VerifyNamesSelectors(Response: JsonObject; FieldName: Text; Input: Text)
    begin
        Assert.IsTrue(HasWord(TextAt(Response, FieldName), 'userName'), FieldName + ' must name userName: ' + Input);
        Assert.IsTrue(HasWord(TextAt(Response, FieldName), 'userSecurityId'), FieldName + ' must name userSecurityId: ' + Input);
    end;

    local procedure VerifySelectorsStillRead(LanguageId: Integer)
    var
        TargetUser: Record User;
        OtherUser: Record User;
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, '158 A');
        NewUser(OtherUser, '158 B');
        Request.Add('userName', TargetUser."User Name");
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual(TargetUser."User Name", TextAt(FirstItem(Response), 'userName'), 'userName alone selects the user.');
        Clear(Request);
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual(TargetUser."User Name", TextAt(FirstItem(Response), 'userName'), 'userSecurityId alone selects the user.');
        Request.Add('userName', '');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual(TargetUser."User Name", TextAt(FirstItem(Response), 'userName'), 'An empty userName next to a userSecurityId is ignored.');
        Request.Replace('userName', TargetUser."User Name");
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual(TargetUser."User Name", TextAt(FirstItem(Response), 'userName'), 'Both selectors of one user select that user.');
        Request.Replace('userName', OtherUser."User Name");
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('RecordNotFound', TextAt(Response, 'code'), 'Selectors of two different users match nobody.');
        TargetUser.Delete(true);
        OtherUser.Delete(true);
    end;

    local procedure VerifyOtherRefusalsKept(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        Request.ReadFrom('{"userName":""}');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'An empty userName was sent, so it is invalid.');
        Assert.AreEqual('userName', TextAt(Response, 'parameter'), 'The empty userName is named.');
        Request.ReadFrom('{"userSecurityId":"00000000-0000-0000-0000-000000000000"}');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'An empty GUID was sent, so it is invalid.');
        // Foundation's shared ID check owns this refusal: it names the key that was sent empty.
        Request.ReadFrom('{"userSecurityId":""}');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('MissingParameter', TextAt(Response, 'code'), 'An empty userSecurityId keeps the shared answer.');
        Assert.AreEqual('userSecurityId', TextAt(Response, 'parameter'), 'The empty userSecurityId is named.');
        VerifyRefusedId("Message Type ori"::"CSP.Users.Get", 'userSecurityId', LanguageId);
        VerifyRefusedKey("Message Type ori"::"CSP.Users.Get", '{"userName":null}', LanguageId, 'userName', 'null', '50', '');
        // An unknown key and an invalid value are refused before the selector is checked.
        Request.ReadFrom('{"user":"DEMO"}');
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('UnknownParameter', TextAt(Response, 'code'), 'An unknown key is refused first.');
        Assert.AreEqual('user', TextAt(Response, 'parameter'), 'The unknown key is named.');
        VerifyRefusedKey("Message Type ori"::"CSP.Users.Get", '{"top":0}', LanguageId, 'top', '0', '1', '200');
        // The other two reads need no selector.
        Request.ReadFrom('{"search":"X-CSP16-NO-SUCH-USER"}');
        Response := Call("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Users.List needs no selector.');
        Response := Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'DormantUsers.Get needs no selector.');
    end;

    local procedure VerifyRestrictedCaller(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        LowerPermissions: Codeunit "Library - Lower Permissions";
    begin
        Initialize();
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        LowerPermissions.AddPermissionSet('CSP User Read ori');
        Assert.IsFalse(AccessControl.WritePermission(), 'The caller does not run as SUPER.');
        VerifyMissingAnswer('{}', LanguageId);
        PermissionsMock.Set('SUPER');
    end;

    local procedure VerifyErrorsChapter(LanguageId: Integer)
    var
        Contract: Interface "Msg Contract ori";
        MessageType: Enum "Message Type ori";
        Errors: JsonArray;
        Entry: JsonToken;
        Found: Integer;
        SavedLanguage: Integer;
        WhenTok: Label 'Neither userName nor userSecurityId is sent, or userSecurityId is sent empty or null.', Locked = true;
        FixTok: Label 'Send userName or userSecurityId.', Locked = true;
        SidWhenTok: Label 'userSecurityId is sent empty or null.', Locked = true;
        SidFixTok: Label 'Send a user security GUID, or leave userSecurityId out.', Locked = true;
    begin
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        foreach MessageType in UserTypes() do begin
            Contract := MessageType;
            Clear(Errors);
            Found := 0;
            Assert.IsTrue(Contract.GetErrors(Errors), 'The errors chapter is supplied.');
            foreach Entry in Errors do
                if TextAt(Entry.AsObject(), 'code') = 'MissingParameter' then begin
                    Found += 1;
                    if MessageType = "Message Type ori"::"CSP.Users.Get" then begin
                        Assert.AreEqual(WhenTok, TextAt(Entry.AsObject(), 'when'), 'The help says when it is returned.');
                        Assert.AreEqual(FixTok, TextAt(Entry.AsObject(), 'fix'), 'The help says how to correct it.');
                    end else begin
                        Assert.AreEqual(SidWhenTok, TextAt(Entry.AsObject(), 'when'), 'No selector is required here.');
                        Assert.AreEqual(SidFixTok, TextAt(Entry.AsObject(), 'fix'), 'The key may be left out.');
                    end;
                end;
            Assert.AreEqual(1, Found, 'Each read documents MissingParameter once.');
        end;
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyListedCodes(LanguageId: Integer)
    var
        MessageType: Enum "Message Type ori";
        Provoked: List of [Text];
        Listed: List of [Text];
        Code: Text;
    begin
        Initialize();
        foreach MessageType in UserTypes() do begin
            Clear(Provoked);
            // Proven by the plain caller in VerifyRefused.
            Provoked.Add('PermissionDenied');
            VerifyCode(MessageType, '{"userSecurityId":"x"}', 'InvalidParameterFormat', LanguageId, Provoked);
            VerifyCode(MessageType, '{"userSecurityId":{}}', 'InvalidParameterFormat', LanguageId, Provoked);
            VerifyCode(MessageType, '{"userSecurityId":[]}', 'InvalidParameterFormat', LanguageId, Provoked);
            VerifyCode(MessageType, '{"cursor":"x"}', 'InvalidParameterFormat', LanguageId, Provoked);
            VerifyCode(MessageType, '{"plan":"x"}', 'InvalidParameterFormat', LanguageId, Provoked);
            VerifyCode(MessageType, '{"cursor":1}', 'InvalidParameter', LanguageId, Provoked);
            VerifyCode(MessageType, '{"top":0}', 'InvalidParameter', LanguageId, Provoked);
            VerifyCode(MessageType, '{"noSuchKey":1}', 'UnknownParameter', LanguageId, Provoked);
            VerifyCode(MessageType, '{"userSecurityId":""}', 'MissingParameter', LanguageId, Provoked);
            VerifyCode(MessageType, '{"userSecurityId":null}', 'MissingParameter', LanguageId, Provoked);
            if MessageType = "Message Type ori"::"CSP.Users.Get" then begin
                VerifyCode(MessageType, '{}', 'MissingParameter', LanguageId, Provoked);
                VerifyCode(MessageType, '{"userName":"NOSUCHUSER"}', 'RecordNotFound', LanguageId, Provoked);
                VerifyCode(MessageType, '{"userSecurityId":"11111111-2222-3333-4444-555555555555"}', 'RecordNotFound', LanguageId, Provoked);
            end;
            Listed := ListedCodes(MessageType);
            foreach Code in Provoked do
                Assert.IsTrue(Listed.Contains(Code), Format(MessageType) + ' answers a code its help does not list: ' + Code);
            Assert.AreEqual(Provoked.Count(), Listed.Count(), Format(MessageType) + ' lists a code it was not seen to answer, or lists one twice.');
        end;
    end;

    local procedure VerifyCode(MessageType: Enum "Message Type ori"; Input: Text; ExpectedCode: Text; LanguageId: Integer; var Provoked: List of [Text])
    var
        Request: JsonObject;
    begin
        Request.ReadFrom(Input);
        Assert.AreEqual(ExpectedCode, TextAt(Call(MessageType, Request, LanguageId), 'code'), Format(MessageType) + ' ' + Input);
        if not Provoked.Contains(ExpectedCode) then
            Provoked.Add(ExpectedCode);
    end;

    local procedure ListedCodes(MessageType: Enum "Message Type ori") Codes: List of [Text]
    var
        Contract: Interface "Msg Contract ori";
        Errors: JsonArray;
        Entry: JsonToken;
    begin
        Contract := MessageType;
        Assert.IsTrue(Contract.GetErrors(Errors), 'The errors chapter is supplied.');
        foreach Entry in Errors do
            Codes.Add(TextAt(Entry.AsObject(), 'code'));
    end;

    local procedure VerifyInvalidKeys(MessageType: Enum "Message Type ori"; LanguageId: Integer)
    begin
        VerifyRefusedKey(MessageType, '{"top":0}', LanguageId, 'top', '0', '1', '200');
        VerifyRefusedKey(MessageType, '{"top":201}', LanguageId, 'top', '201', '1', '200');
        VerifyRefusedKey(MessageType, '{"top":1.5}', LanguageId, 'top', '1.5', '1', '200');
        VerifyRefusedKey(MessageType, '{"top":"2"}', LanguageId, 'top', '2', '1', '200');
        VerifyRefusedKey(MessageType, '{"top":null}', LanguageId, 'top', 'null', '1', '200');
        VerifyRefusedKey(MessageType, '{"days":0}', LanguageId, 'days', '0', '1', '36500');
        VerifyRefusedKey(MessageType, '{"days":36501}', LanguageId, 'days', '36501', '1', '36500');
        VerifyRefusedKey(MessageType, '{"isSuper":"true"}', LanguageId, 'isSuper', 'true', 'true', 'false');
        VerifyRefusedKey(MessageType, '{"isSuper":1}', LanguageId, 'isSuper', '1', 'true', 'false');
        VerifyRefusedKey(MessageType, '{"search":null}', LanguageId, 'search', 'null', '250', '');
        VerifyRefusedKey(MessageType, '{"search":[]}', LanguageId, 'search', '[]', '250', '');
        VerifyRefusedKey(MessageType, '{"search":{}}', LanguageId, 'search', '{}', '250', '');
        VerifyTooLong(MessageType, LanguageId, 'search', 250);
        VerifyTooLong(MessageType, LanguageId, 'userName', 50);
        VerifyTooLong(MessageType, LanguageId, 'fullName', 80);
        VerifyTooLong(MessageType, LanguageId, 'authenticationEmail', 250);
        VerifyTooLong(MessageType, LanguageId, 'state', 10);
        VerifyTooLong(MessageType, LanguageId, 'licenseType', 30);
        VerifyTooLong(MessageType, LanguageId, 'plan', 50);
        VerifyTooLong(MessageType, LanguageId, 'company', 30);
        VerifyTooLong(MessageType, LanguageId, 'cursor', 36);
        VerifyRefusedKey(MessageType, '{"state":"missing"}', LanguageId, 'state', 'missing', '', '');
        VerifyRefusedKey(MessageType, '{"licenseType":"made-up"}', LanguageId, 'licenseType', 'made-up', '', '');
        VerifyRefusedKey(MessageType, '{"company":"X-CSP16-MISSING"}', LanguageId, 'company', 'X-CSP16-MISSING', '', '');
        VerifyRefusedId(MessageType, 'plan', LanguageId);
        VerifyRefusedId(MessageType, 'cursor', LanguageId);
        VerifyRefusedId(MessageType, 'userSecurityId', LanguageId);
        // Only the first refused key is reported, in the fixed validation order.
        VerifyRefusedKey(MessageType, '{"isSuper":1,"days":0,"top":0}', LanguageId, 'top', '0', '1', '200');
        VerifyRefusedKey(MessageType, '{"top":0,"search":5}', LanguageId, 'search', '5', '250', '');
        VerifyRefusedKey(MessageType, '{"state":"missing","days":0}', LanguageId, 'days', '0', '1', '36500');
    end;

    local procedure VerifyRefusedId(MessageType: Enum "Message Type ori"; KeyName: Text; LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        // Foundation's shared ID check owns this refusal and its code.
        Request.Add(KeyName, 'not-a-guid');
        Response := Call(MessageType, Request, LanguageId);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'A malformed ID must fail: ' + KeyName);
        Assert.AreEqual('InvalidParameterFormat', TextAt(Response, 'code'), 'The code is unchanged: ' + KeyName);
        Assert.AreEqual(KeyName, TextAt(Response, 'parameter'), 'The refused key must be named: ' + KeyName);
        Assert.AreEqual('not-a-guid', TextAt(Response, 'received'), 'The sent value must be returned: ' + KeyName);
    end;

    local procedure VerifyTooLong(MessageType: Enum "Message Type ori"; LanguageId: Integer; KeyName: Text; MaxLength: Integer)
    var
        Request: JsonObject;
        Input: Text;
    begin
        Request.Add(KeyName, PadStr('', MaxLength + 1, 'X'));
        Request.WriteTo(Input);
        // Foundation keeps at most 250 characters of the received value.
        VerifyRefusedKey(MessageType, Input, LanguageId, KeyName, CopyStr(PadStr('', MaxLength + 1, 'X'), 1, 250), Format(MaxLength, 0, 9), '');
    end;

    local procedure VerifyRefusedKey(MessageType: Enum "Message Type ori"; Input: Text; LanguageId: Integer; KeyName: Text; Received: Text; RulePart1: Text; RulePart2: Text)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.ReadFrom(Input);
        Response := Call(MessageType, Request, LanguageId);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'Invalid input must fail: ' + Input);
        Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'The code is unchanged: ' + Input);
        Assert.AreEqual(KeyName, TextAt(Response, 'parameter'), 'The refused key must be named: ' + Input);
        Assert.AreEqual(Received, TextAt(Response, 'received'), 'The sent value must be returned: ' + Input);
        Assert.AreNotEqual('', TextAt(Response, 'expected'), 'The rule must be given: ' + Input);
        if RulePart1 <> '' then
            Assert.IsTrue(HasWord(TextAt(Response, 'expected'), RulePart1), 'The rule must contain ' + RulePart1 + ': ' + Input);
        if RulePart2 <> '' then
            Assert.IsTrue(HasWord(TextAt(Response, 'expected'), RulePart2), 'The rule must contain ' + RulePart2 + ': ' + Input);
    end;

    local procedure HasWord(Value: Text; Word: Text): Boolean
    begin
        // Whole words, so that 1 is not found inside 100.
        exit(Value.Split(' ', ',', '.').Contains(Word));
    end;

    local procedure VerifyTranslatedRefusal(Input: Text)
    var
        Request: JsonObject;
        English: JsonObject;
        Icelandic: JsonObject;
    begin
        Request.ReadFrom(Input);
        English := Call("Message Type ori"::"CSP.Users.List", Request, 1033);
        Icelandic := Call("Message Type ori"::"CSP.Users.List", Request, 1039);
        Assert.AreNotEqual(TextAt(English, 'error'), TextAt(Icelandic, 'error'), 'The error text must follow the call language: ' + Input);
        Assert.AreNotEqual(TextAt(English, 'expected'), TextAt(Icelandic, 'expected'), 'The rule must follow the call language: ' + Input);
        Assert.AreNotEqual(TextAt(English, 'nextStep'), TextAt(Icelandic, 'nextStep'), 'The next step must follow the call language: ' + Input);
        Assert.AreEqual(TextAt(English, 'parameter'), TextAt(Icelandic, 'parameter'), 'The refused key must not be translated: ' + Input);
        Assert.AreEqual(TextAt(English, 'received'), TextAt(Icelandic, 'received'), 'The sent value must not be translated: ' + Input);
    end;

    local procedure VerifySuperMismatch(LanguageId: Integer)
    var
        TargetUser: Record User;
        Request: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, '202 SUPER');
        Request.Add('userName', TargetUser."User Name");
        Request.Add('isSuper', false);
        VerifyFound(Request, TargetUser, LanguageId);
        Request.Replace('isSuper', true);
        VerifyNoMatch(Request, LanguageId);
        AssignSuper(TargetUser);
        VerifyFound(Request, TargetUser, LanguageId);
        Request.Replace('isSuper', false);
        VerifyNoMatch(Request, LanguageId);
        RemoveUser(TargetUser);
    end;

    local procedure VerifyCompanyMismatch(LanguageId: Integer)
    var
        TargetUser: Record User;
        Request: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, '202 COMPANY');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Request.Add('company', CompanyName());
        VerifyNoMatch(Request, LanguageId);
        // A direct assignment for all companies (blank company name) matches every company.
        AssignSuper(TargetUser);
        VerifyFound(Request, TargetUser, LanguageId);
        RemoveUser(TargetUser);
    end;

    local procedure VerifyPlanMismatch(LanguageId: Integer)
    var
        TargetUser: Record User;
        PlanMock: Codeunit "CSP Plan Mock ori";
        Request: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, '202 PLAN');
        Request.Add('userName', TargetUser."User Name");
        Request.Add('plan', UnassignedPlanTok);
        VerifyNoMatch(Request, LanguageId);
        BindSubscription(PlanMock);
        PlanMock.SetAssigned(TargetUser."User Security ID");
        VerifyFound(Request, TargetUser, LanguageId);
        UnbindSubscription(PlanMock);
        RemoveUser(TargetUser);
    end;

    local procedure VerifyCompanyAndSuperMismatch(LanguageId: Integer)
    var
        TargetUser: Record User;
        Request: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, '202 BOTH');
        Request.Add('userName', TargetUser."User Name");
        Request.Add('company', CompanyName());
        Request.Add('isSuper', true);
        VerifyNoMatch(Request, LanguageId);
        // isSuper matches here, so company alone decides.
        Request.Replace('isSuper', false);
        VerifyNoMatch(Request, LanguageId);
        RemoveUser(TargetUser);
    end;

    local procedure VerifySameAnswer(LanguageId: Integer)
    var
        TargetUser: Record User;
        Request: JsonObject;
        Unknown: Text;
        Mismatch: Text;
    begin
        Initialize();
        NewUser(TargetUser, '202 SAME');
        Request.Add('userName', 'X-CSP202-NO-SUCH-USER');
        Unknown := VerifyNoMatch(Request, LanguageId);
        Request.Replace('userName', TargetUser."User Name");
        Request.Add('state', 'Enabled');
        Mismatch := VerifyNoMatch(Request, LanguageId);
        Assert.AreEqual(Unknown, Mismatch, 'A filter on state must not show that the user exists.');
        Request.Remove('state');
        Request.Add('isSuper', true);
        Mismatch := VerifyNoMatch(Request, LanguageId);
        Assert.AreEqual(Unknown, Mismatch, 'A filter on isSuper must not show that the user exists.');
        RemoveUser(TargetUser);
    end;

    local procedure VerifyUnreadablePlan(LanguageId: Integer)
    var
        TargetUser: Record User;
        PlanMock: Codeunit "CSP Plan Mock ori";
        Request: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, '202 NOPLAN');
        BindSubscription(PlanMock);
        PlanMock.SetFail(TargetUser."User Security ID");
        Request.Add('userName', TargetUser."User Name");
        Request.Add('plan', UnassignedPlanTok);
        VerifyUndecided(Request, 'planFilter', 'SourceReadFailed', LanguageId);
        // A filter that matches does not decide the answer.
        Request.Add('isSuper', false);
        VerifyUndecided(Request, 'planFilter', 'SourceReadFailed', LanguageId);
        // One definite mismatch does.
        Request.Replace('isSuper', true);
        VerifyNoMatch(Request, LanguageId);
        UnbindSubscription(PlanMock);
        RemoveUser(TargetUser);
    end;

    local procedure VerifyUnreadableAccessControl(LanguageId: Integer)
    var
        TargetUser: Record User;
        AccessControl: Record "Access Control";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        PlanMock: Codeunit "CSP Plan Mock ori";
        SuperRequest: JsonObject;
        CompanyRequest: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, '202 NOACCESS');
        BindSubscription(PlanMock);
        SuperRequest.Add('userName', TargetUser."User Name");
        SuperRequest.Add('isSuper', true);
        CompanyRequest.Add('userName', TargetUser."User Name");
        CompanyRequest.Add('company', CompanyName());
        LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
        LowerPermissions.AddPermissionSet('BIFROST Full ori');
        LowerPermissions.AddPermissionSet('CSP No AC Read ori');
        LowerPermissions.AddPermissionSet('CSP User Exec ori');
        LowerPermissions.AddPermissionSet('CSP User Read ori');
        Assert.IsTrue(TargetUser.ReadPermission(), 'The permission fixture must allow User table data.');
        Assert.IsFalse(AccessControl.ReadPermission(), 'The permission fixture must deny Access Control table data.');
        VerifyUndecided(SuperRequest, 'permissionSets', 'PermissionDenied', LanguageId);
        VerifyUndecided(CompanyRequest, 'company', 'PermissionDenied', LanguageId);
        // The plan is read after the unreadable filter and decides the answer.
        SuperRequest.Add('plan', UnassignedPlanTok);
        CompanyRequest.Add('plan', UnassignedPlanTok);
        VerifyNoMatch(SuperRequest, LanguageId);
        VerifyNoMatch(CompanyRequest, LanguageId);
        // A plan that matches leaves it open.
        PlanMock.SetAssigned(TargetUser."User Security ID");
        VerifyUndecided(SuperRequest, 'permissionSets', 'PermissionDenied', LanguageId);
        // Users.List still stops at the first filter it cannot read, so it never reads the plan.
        PlanMock.SetFail(TargetUser."User Security ID");
        Response := Call("Message Type ori"::"CSP.Users.List", SuperRequest, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'Users.List leaves out a user it cannot check.');
        Assert.IsTrue(HasMissing(Response, 'permissionSets', 'PermissionDenied'), 'Users.List names the unreadable source.');
        Assert.IsFalse(HasArea(Response, 'planFilter'), 'Users.List lists the same sources as before.');
        PermissionsMock.Set('SUPER');
        UnbindSubscription(PlanMock);
        RemoveUser(TargetUser);
    end;

    local procedure VerifyListsUnchanged(LanguageId: Integer)
    var
        TargetUser: Record User;
        MessageType: Enum "Message Type ori";
        Request: JsonObject;
        Filters: List of [Text];
        FilterText: Text;
    begin
        Initialize();
        NewUser(TargetUser, '202 LIST');
        Filters.Add('{"isSuper":true}');
        Filters.Add('{"plan":"' + UnassignedPlanTok + '"}');
        foreach FilterText in Filters do
            foreach MessageType in UserTypes() do
                if MessageType <> "Message Type ori"::"CSP.Users.Get" then begin
                    Request.ReadFrom(FilterText);
                    Request.Add('userName', TargetUser."User Name");
                    VerifyEmptyList(MessageType, Request, LanguageId);
                end;
        Clear(Request);
        Request.Add('userName', TargetUser."User Name");
        Request.Add('company', CompanyName());
        VerifyEmptyList("Message Type ori"::"CSP.Users.List", Request, LanguageId);
        VerifyEmptyList("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        RemoveUser(TargetUser);
    end;

    local procedure VerifyEmptyList(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        Response := Call(MessageType, Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), Format(MessageType) + ' keeps Success when nothing matches.');
        Assert.AreEqual(0, IntegerAt(Response, 'count'), Format(MessageType) + ' answers an empty list.');
    end;

    local procedure VerifyFound(Request: JsonObject; TargetUser: Record User; LanguageId: Integer)
    begin
        Assert.AreEqual(TargetUser."User Name", TextAt(FirstItem(Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId)), 'userName'), 'A filter that matches returns the user.');
    end;

    local procedure VerifyNoMatch(Request: JsonObject; LanguageId: Integer) ResponseText: Text
    var
        Response: JsonObject;
        Input: Text;
        EnglishErrorTok: Label 'No user matches the selector and the other filters sent.', Locked = true;
        IcelandicErrorTok: Label 'Enginn notandi passar við notandavalið og hinar síurnar sem voru sendar.', Locked = true;
        EnglishNextTok: Label 'Check the selector and the filters, for example with CSP.Users.List, and repeat the read.', Locked = true;
        IcelandicNextTok: Label 'Athugaðu notandavalið og síurnar, til dæmis með CSP.Users.List, og endurtaktu lesturinn.', Locked = true;
    begin
        Request.WriteTo(Input);
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('Error', TextAt(Response, 'status'), 'Nobody matches: ' + Input);
        Assert.AreEqual('RecordNotFound', TextAt(Response, 'code'), 'The documented code: ' + Input);
        Assert.AreEqual('userName', TextAt(Response, 'parameter'), 'The parameter is stable: ' + Input);
        Assert.IsFalse(Response.Contains('items'), 'A refusal has no list: ' + Input);
        if LanguageId = 1039 then begin
            Assert.AreEqual(IcelandicErrorTok, TextAt(Response, 'error'), 'The Icelandic text: ' + Input);
            Assert.AreEqual(IcelandicNextTok, TextAt(Response, 'nextStep'), 'The Icelandic next step: ' + Input);
        end else begin
            Assert.AreEqual(EnglishErrorTok, TextAt(Response, 'error'), 'The English text: ' + Input);
            Assert.AreEqual(EnglishNextTok, TextAt(Response, 'nextStep'), 'The English next step: ' + Input);
        end;
        Response.WriteTo(ResponseText);
    end;

    local procedure VerifyUndecided(Request: JsonObject; SourceArea: Text; Reason: Text; LanguageId: Integer)
    var
        Response: JsonObject;
        Input: Text;
    begin
        Request.WriteTo(Input);
        Response := Call("Message Type ori"::"CSP.Users.Get", Request, LanguageId);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'An open answer is not a refusal: ' + Input);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'The user is not returned: ' + Input);
        Assert.IsTrue(BoolAt(Response, 'partial'), 'The answer is partial: ' + Input);
        Assert.IsTrue(HasMissing(Response, SourceArea, Reason), 'The unreadable source is named: ' + Input);
    end;

    local procedure RemoveUser(var TargetUser: Record User)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        AccessControl.DeleteAll();
        TargetUser.Delete(true);
    end;

    local procedure VerifyUnknownHistory(LanguageId: Integer)
    var
        TargetUser: Record User;
        Request: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        NewUser(TargetUser, 'HISTORY');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        Assert.AreEqual(1, IntegerAt(Response, 'count'), 'No previous recorded sign-in counts as dormant (issue 72).');
        Assert.AreEqual(90, IntegerAt(Response, 'days'), 'Default day threshold is documented and returned.');
        Assert.IsFalse(HasArea(Response, 'lastLogin'), 'The login date was read, so no lastLogin marker is listed.');
        TargetUser."License Type" := TargetUser."License Type"::Application;
        TargetUser.Modify();
        Response := Call("Message Type ori"::"CSP.DormantUsers.Get", Request, LanguageId);
        Assert.AreEqual(0, IntegerAt(Response, 'count'), 'An application is excluded.');
        Assert.IsFalse(HasMissing(Response, 'lastLogin', 'NotExposedToCloudAL'), 'Application excluded before reading activity.');
        TargetUser.Delete(true);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'BIFROST CSP ori');
        if AccessControl.IsEmpty() then begin
            AccessControl.Init();
            AccessControl."User Security ID" := UserSecurityId();
            AccessControl."Role ID" := 'BIFROST CSP ori';
            Evaluate(AccessControl."App ID", '8f42bceb-ae75-4611-b786-3775d870a86c');
            AccessControl.Scope := AccessControl.Scope::System;
            AccessControl.Insert();
        end;
    end;

    local procedure NewUser(var TargetUser: Record User; Suffix: Text)
    begin
        // Assumption: disabled synthetic users need no credentials and cannot sign in; test isolation rolls them back.
        TargetUser.Init();
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('X-CSP16-' + Format(CreateGuid(), 0, 4), 1, 50);
        TargetUser."Full Name" := CopyStr('X-CSP16 Demo ' + Suffix, 1, 80);
        TargetUser."Authentication Email" := 'x-csp16@example.invalid';
        TargetUser."Contact Email" := 'x-csp16@example.invalid';
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert(true);
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'X-CSP16-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON.');
    end;

    local procedure UserTypes() Types: List of [Enum "Message Type ori"]
    begin
        Types.Add("Message Type ori"::"CSP.Users.List");
        Types.Add("Message Type ori"::"CSP.Users.Get");
        Types.Add("Message Type ori"::"CSP.DormantUsers.Get");
    end;

    local procedure FirstItem(Response: JsonObject): JsonObject
    var
        Token: JsonToken;
        Item: JsonToken;
    begin
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'The read must succeed.');
        Response.Get('items', Token);
        Assert.IsTrue(Token.AsArray().Get(0, Item), 'The seeded user must be returned.');
        exit(Item.AsObject());
    end;

    local procedure TextAt(Value: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Response field: ' + Name);
        exit(Token.AsValue().AsText());
    end;

    local procedure IntegerAt(Value: JsonObject; Name: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Response field: ' + Name);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure HasMissing(Response: JsonObject; SourceArea: Text; Reason: Text): Boolean
    var
        Token: JsonToken;
        Entry: JsonToken;
    begin
        Response.Get('notAvailable', Token);
        foreach Entry in Token.AsArray() do
            if (TextAt(Entry.AsObject(), 'area') = SourceArea) and (TextAt(Entry.AsObject(), 'reason') = Reason) then
                exit(true);
        exit(false);
    end;

    local procedure VerifyListHelp(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        HelpCompare: Codeunit "CSP Help Compare ori";
        Response: JsonObject;
        Path: Text;
    begin
        // [GIVEN] Four users with a SUPER assignment.
        LoginFixture(A, B, C, D, LoginMock);
        HelpCompare.Load("Message Type ori"::"CSP.Users.List", LanguageId);
        // [THEN] Fields of the detail types are not in the help.
        foreach Path in 'days,items.settings,items.currentSessionsCount,items.approvalSetup,items.lastLoginDateTime,items.loginHistoryKnown,items.licenseCostHint'.Split(',') do
            Assert.IsFalse(HelpCompare.IsDocumented(Path), 'CSP.Users.List never returns ' + Path);
        // [WHEN] The first and the only page are read [THEN] nextCursor is there only when another page exists.
        Response := FixturePage("Message Type ori"::"CSP.Users.List", 1, LanguageId);
        Assert.IsTrue(BoolAt(Response, 'hasMore') and Response.Contains('nextCursor'), 'The first page names the next one.');
        HelpCompare.CompareAnswer(Response);
        Response := FixturePage("Message Type ori"::"CSP.Users.List", 200, LanguageId);
        Assert.IsFalse(BoolAt(Response, 'hasMore') or Response.Contains('nextCursor'), 'The last page names no next one.');
        HelpCompare.CompareAnswer(Response);
        HelpCompare.AssertEveryFieldSeen('');
    end;

    local procedure VerifyGetHelp(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        HelpCompare: Codeunit "CSP Help Compare ori";
        Response: JsonObject;
    begin
        // [GIVEN] User B has settings, an approval setup and a recorded sign-in; user A has none of them.
        LoginFixture(A, B, C, D, LoginMock);
        AddUserDetails(B);
        HelpCompare.Load("Message Type ori"::"CSP.Users.Get", LanguageId);
        // [THEN] The help leaves out the paging cursor and the day threshold, which this type never returns.
        Assert.IsFalse(HelpCompare.IsDocumented('days') or HelpCompare.IsDocumented('nextCursor'), 'CSP.Users.Get returns no days and no nextCursor.');
        // [WHEN] B is read [THEN] every documented field is returned.
        Response := UsersGet(B, LanguageId);
        Assert.IsFalse(BoolAt(Response, 'hasMore') or Response.Contains('nextCursor') or Response.Contains('days'), 'One user has no next page.');
        HelpCompare.CompareAnswer(Response);
        HelpCompare.AssertEveryFieldSeen('');
        // [WHEN] A is read [THEN] settings and approvalSetup are empty objects and the sign-in date is absent.
        Response := UsersGet(A, LanguageId);
        HelpCompare.CompareAnswer(Response);
        AssertNoUserDetails(FirstItem(Response));
        Assert.IsTrue(BoolAt(FirstItem(Response), 'loginHistoryKnown'), 'The missing sign-in was read.');
        // [WHEN] The sign-in of D cannot be read [THEN] the date is absent and the area is named.
        Response := UsersGet(D, LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsFalse(FirstItem(Response).Contains('lastLoginDateTime'), 'An unreadable sign-in has no date.');
        Assert.IsTrue(HasMissing(Response, 'lastLogin', 'SourceReadFailed'), 'The unreadable sign-in is named.');
    end;

    local procedure VerifyDormantHelp(LanguageId: Integer)
    var
        A: Record User;
        B: Record User;
        C: Record User;
        D: Record User;
        LoginMock: Codeunit "CSP Login Mock ori";
        HelpCompare: Codeunit "CSP Help Compare ori";
        Response: JsonObject;
        Item: JsonObject;
    begin
        // [GIVEN] Dormant users A (never signed in) and B (200 days, with settings and an approval setup).
        LoginFixture(A, B, C, D, LoginMock);
        AddUserDetails(B);
        HelpCompare.Load("Message Type ori"::"CSP.DormantUsers.Get", LanguageId);
        // [WHEN] Both pages are read [THEN] every documented field is returned and nextCursor only on the first.
        Response := FixturePage("Message Type ori"::"CSP.DormantUsers.Get", 1, LanguageId);
        Assert.IsTrue(BoolAt(Response, 'hasMore') and Response.Contains('nextCursor'), 'The first page names the next one.');
        HelpCompare.CompareAnswer(Response);
        Response := Dormant180(LanguageId);
        Assert.IsFalse(BoolAt(Response, 'hasMore') or Response.Contains('nextCursor'), 'The last page names no next one.');
        Assert.AreEqual(180, IntegerAt(Response, 'days'), 'The threshold is returned.');
        HelpCompare.CompareAnswer(Response);
        HelpCompare.AssertEveryFieldSeen('');
        Assert.IsTrue(FindBySid(Response, A, Item), 'A never signed in and is dormant.');
        AssertNoUserDetails(Item);
    end;

    local procedure VerifyUnavailableFields(LanguageId: Integer)
    var
        TargetUser: Record User;
        AccessControl: Record "Access Control";
        HelpCompare: Codeunit "CSP Help Compare ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        MessageType: Enum "Message Type ori";
        MessageTypes: List of [Enum "Message Type ori"];
        Request: JsonObject;
        Response: JsonObject;
        SourceArea: Text;
    begin
        Initialize();
        NewUser(TargetUser, '206 RESTRICTED');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        MessageTypes := UserTypes();
        foreach MessageType in MessageTypes do begin
            PermissionsMock.Set('SUPER');
            HelpCompare.Load(MessageType, LanguageId);
            // [GIVEN] A caller who reads users but not assignments, settings or the approval setup. The CSP role grants the sessions.
            LowerPermissions.SetExactPermissionSet('BIFROST CSP ori');
            LowerPermissions.AddPermissionSet('BIFROST Full ori');
            LowerPermissions.AddPermissionSet('CSP Help No AC ori');
            LowerPermissions.AddPermissionSet('CSP User Exec ori');
            LowerPermissions.AddPermissionSet('CSP User Read ori');
            Assert.IsFalse(AccessControl.ReadPermission(), 'The permission fixture must deny Access Control table data.');
            // [WHEN] The user is read.
            Response := Call(MessageType, Request, LanguageId);
            // [THEN] The answer still matches the help, the fields are absent and notAvailable names them.
            HelpCompare.CompareAnswer(Response);
            Assert.IsTrue(BoolAt(Response, 'partial'), 'The answer is partial.');
            Assert.IsTrue(HasMissing(Response, 'permissionSets', 'PermissionDenied'), 'permissionSets is named.');
            Assert.IsFalse(FirstItem(Response).Contains('permissionSets') or FirstItem(Response).Contains('isSuper'), 'permissionSets and isSuper are absent.');
            if MessageType <> "Message Type ori"::"CSP.Users.List" then
                foreach SourceArea in 'settings,approvalSetup'.Split(',') do begin
                    Assert.IsTrue(HasMissing(Response, SourceArea, 'PermissionDenied'), SourceArea + ' is named.');
                    Assert.IsFalse(FirstItem(Response).Contains(SourceArea), SourceArea + ' is absent.');
                end;
        end;
        PermissionsMock.Set('SUPER');
    end;

    local procedure FixturePage(MessageType: Enum "Message Type ori"; Top: Integer; LanguageId: Integer): JsonObject
    var
        Request: JsonObject;
    begin
        Request.Add('top', Top);
        Request.Add('search', 'X-CSP16 Demo 72');
        exit(Call(MessageType, Request, LanguageId));
    end;

    local procedure AddUserDetails(TargetUser: Record User)
    var
        Personalization: Record "User Personalization";
        UserSetup: Record "User Setup";
    begin
        Personalization."User SID" := TargetUser."User Security ID";
        Personalization."Language ID" := 1039;
        Personalization."Locale ID" := 1039;
        Personalization."Time Zone" := 'UTC';
        Personalization.Company := CopyStr(CompanyName(), 1, MaxStrLen(Personalization.Company));
        Personalization.Insert();
        UserSetup."User ID" := TargetUser."User Name";
        UserSetup."Approval Administrator" := true;
        UserSetup.Insert();
    end;

    local procedure AssertNoUserDetails(Item: JsonObject)
    begin
        Assert.AreEqual(0, Item.GetObject('settings').Keys().Count(), 'No settings record gives an empty object.');
        Assert.AreEqual(0, Item.GetObject('approvalSetup').Keys().Count(), 'No User Setup record gives an empty object.');
        Assert.IsFalse(Item.Contains('lastLoginDateTime'), 'No recorded sign-in gives no date.');
    end;
}

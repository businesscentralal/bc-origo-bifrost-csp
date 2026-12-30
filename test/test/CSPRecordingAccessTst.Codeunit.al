namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Issue #187: Prepare warns when the requested user cannot record, and the page names the missing permission set for that user only.</summary>
codeunit 98478 "CSP Recording Access Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        TargetUser: Record User;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        GateSession: Codeunit "CSP Gate Session ori";
        RecordingIds: List of [Guid];
        LastResponse: Text;
        TestRoleId: Code[20];
        CspAppIdTok: Label '8f42bceb-ae75-4611-b786-3775d870a86c', Locked = true;
        RecordingRoleTok: Label 'BIFROST CSPRec ori', Locked = true;
        OtherCompanyTok: Label 'X Other Company', Locked = true;

    /// <summary>AC1. A user without the set gets a recording and a warning. Language 1033.</summary>
    [Test]
    procedure Scenario_AC1_NoSet1033()
    begin
        Initialize();
        VerifyNoSet(1033);
        Cleanup();
    end;

    /// <summary>AC1. A user without the set gets a recording and a warning. Language 1039.</summary>
    [Test]
    procedure Scenario_AC1_NoSet1039()
    begin
        Initialize();
        VerifyNoSet(1039);
        Cleanup();
    end;

    /// <summary>AC2. The set assigned directly for the company gives no warning.</summary>
    [Test]
    procedure Scenario_AC2_DirectSetInCompany()
    begin
        Initialize();
        Assign(RecordingRoleTok, CspAppIdTok, CurrentCompany(), false);
        AssertNoWarning();
        Cleanup();
    end;

    /// <summary>AC2. The set assigned directly for all companies gives no warning.</summary>
    [Test]
    procedure Scenario_AC2_DirectSetAllCompanies()
    begin
        Initialize();
        Assign(RecordingRoleTok, CspAppIdTok, '', false);
        AssertNoWarning();
        Cleanup();
    end;

    /// <summary>AC2. SUPER gives no warning.</summary>
    [Test]
    procedure Scenario_AC2_Super()
    begin
        Initialize();
        Assign('SUPER', '', '', false);
        AssertNoWarning();
        Cleanup();
    end;

    /// <summary>AC2. Another permission set with the same rights gives no warning: the ID of the set is not looked up.</summary>
    [Test]
    procedure Scenario_AC2_OtherSetSameRights()
    var
        TempNeeded: Record "Tenant Permission" temporary;
        RecordingAccess: Codeunit "CSP Recording Access ori";
    begin
        Initialize();
        RecordingAccess.NeededRights(TempNeeded);
        CreateSet(TempNeeded);
        Assign(TestRoleId, '', CurrentCompany(), true);
        AssertNoWarning();
        Cleanup();
    end;

    /// <summary>One missing right is enough for the warning, whichever right it is.</summary>
    [Test]
    procedure Scenario_AC1_OneRightMissing()
    var
        TempNeeded: Record "Tenant Permission" temporary;
        RecordingAccess: Codeunit "CSP Recording Access ori";
    begin
        // [GIVEN] A set with all the rights except modify on the recordings.
        Initialize();
        RecordingAccess.NeededRights(TempNeeded);
        TempNeeded.SetRange("Object Type", TempNeeded."Object Type"::"Table Data");
        TempNeeded.SetRange("Object ID", Database::"CSP Recording ori");
        TempNeeded.FindFirst();
        TempNeeded."Modify Permission" := TempNeeded."Modify Permission"::" ";
        TempNeeded.Modify();
        TempNeeded.Reset();
        CreateSet(TempNeeded);
        Assign(TestRoleId, '', CurrentCompany(), true);

        // [WHEN] Prepare is called. [THEN] One warning.
        AssertWarning(Prepare(IdRequest(), 1033), 'RecordingPermissionMissing', 'userSecurityId');
        Cleanup();
    end;

    /// <summary>AC3. The set in another company only gives the warning. Language 1033.</summary>
    [Test]
    procedure Scenario_AC3_OtherCompanyOnly1033()
    begin
        Initialize();
        Assign(RecordingRoleTok, CspAppIdTok, OtherCompanyTok, false);
        AssertWarning(Prepare(IdRequest(), 1033), 'RecordingPermissionMissing', 'userSecurityId');
        Cleanup();
    end;

    /// <summary>AC3. The set in another company only gives the warning. Language 1039.</summary>
    [Test]
    procedure Scenario_AC3_OtherCompanyOnly1039()
    begin
        Initialize();
        Assign(RecordingRoleTok, CspAppIdTok, OtherCompanyTok, false);
        AssertWarning(Prepare(IdRequest(), 1039), 'RecordingPermissionMissing', 'userSecurityId');
        Cleanup();
    end;

    /// <summary>The checked list and BIFROST CSPRec ori hold the same objects and rights.</summary>
    [Test]
    procedure Scenario_ListMatchesPermissionSet()
    var
        TempNeeded: Record "Tenant Permission" temporary;
        Expanded: Record "Expanded Permission";
        RecordingAccess: Codeunit "CSP Recording Access ori";
        RowName: Text;
    begin
        Initialize();
        RecordingAccess.NeededRights(TempNeeded);
        Expanded.SetRange("App ID", CspAppIdTok);
        Expanded.SetRange("Role ID", RecordingRoleTok);
        Assert.AreEqual(Expanded.Count(), TempNeeded.Count(), 'The list and the permission set have the same number of objects.');
        TempNeeded.FindSet();
        repeat
            RowName := StrSubstNo('%1 %2', TempNeeded."Object Type", TempNeeded."Object ID");
            Expanded.SetRange("Object Type", TempNeeded."Object Type");
            Expanded.SetRange("Object ID", TempNeeded."Object ID");
            Assert.IsTrue(Expanded.FindFirst(), 'In the permission set: ' + RowName);
            Assert.AreEqual(Rights(Expanded."Read Permission", Expanded."Insert Permission", Expanded."Modify Permission", Expanded."Delete Permission", Expanded."Execute Permission"),
                Rights(TempNeeded."Read Permission", TempNeeded."Insert Permission", TempNeeded."Modify Permission", TempNeeded."Delete Permission", TempNeeded."Execute Permission"), RowName);
        until TempNeeded.Next() = 0;
        Cleanup();
    end;

    /// <summary>When the rights cannot be read, the warning claims no missing right. Language 1033.</summary>
    [Test]
    procedure Scenario_NotChecked1033()
    begin
        Initialize();
        VerifyNotChecked(1033);
        Cleanup();
    end;

    /// <summary>When the rights cannot be read, the warning claims no missing right. Language 1039.</summary>
    [Test]
    procedure Scenario_NotChecked1039()
    begin
        Initialize();
        VerifyNotChecked(1039);
        Cleanup();
    end;

    /// <summary>The choice between missing rights and a licence that limits assigned rights.</summary>
    [Test]
    procedure Scenario_LicenceOrMissing()
    begin
        // [SCENARIO] Rights: 0 None, 1 Yes, 2 Indirect. Arguments: needed, effective, assigned, missing, limited by the licence.
        AssertChoice(1, 1, 1, false, false);
        AssertChoice(2, 1, 1, false, false);
        AssertChoice(2, 2, 2, false, false);
        AssertChoice(0, 0, 0, false, false);
        AssertChoice(1, 0, 0, true, false);
        AssertChoice(1, 2, 2, true, false);
        AssertChoice(1, 0, 2, true, false);
        AssertChoice(1, 0, 1, false, true);
        AssertChoice(1, 2, 1, false, true);
        AssertChoice(2, 0, 2, false, true);
        AssertChoice(2, 0, 1, false, true);
    end;

    /// <summary>The licence warning in 1033 and 1039. It points to the licence and not to the permission set.</summary>
    [Test]
    procedure Scenario_LicenceWarningTexts()
    begin
        VerifyLicenceTexts(1033, 'The user cannot record in the company X Company because the licence of the user limits the rights that the permission sets give.', 'Check the licence of the user. It must allow the user to open the page CSP Permission Recording.');
        VerifyLicenceTexts(1039, 'Notandinn getur ekki tekið upp í fyrirtækinu X Company vegna þess að leyfi notandans takmarkar heimildirnar sem heimildasamstæðurnar veita.', 'Athugaðu leyfi notandans. Það þarf að heimila notandanum að opna síðuna CSP heimildaupptaka.');
    end;

    /// <summary>The page names the permission set and the company for the owner, and not for others. Language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_PageWithoutRights1033()
    begin
        Initialize();
        VerifyPageWithoutRights(1033);
        Cleanup();
    end;

    /// <summary>The page names the permission set and the company for the owner, and not for others. Language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_PageWithoutRights1039()
    begin
        Initialize();
        VerifyPageWithoutRights(1039);
        Cleanup();
    end;

    /// <summary>The owner check answers yes for an own recording only.</summary>
    [Test]
    procedure Scenario_OwnerCheck()
    var
        Own: Record "CSP Recording ori";
        Other: Record "CSP Recording ori";
        RecordingAccess: Codeunit "CSP Recording Access ori";
        EmptyId: Guid;
    begin
        Initialize();
        Seed(Own, UserSecurityId());
        Seed(Other, TargetUser."User Security ID");
        Assert.IsTrue(RecordingAccess.IsOwner(Own.Id), 'An own recording.');
        Assert.IsFalse(RecordingAccess.IsOwner(Other.Id), 'The recording of another user.');
        Assert.IsFalse(RecordingAccess.IsOwner(CreateGuid()), 'A recording that does not exist.');
        Assert.IsFalse(RecordingAccess.IsOwner(EmptyId), 'No recording.');
        Cleanup();
    end;

    /// <summary>Start recording names the permission set when a right is missing, and goes on when none is.</summary>
    [Test]
    procedure Scenario_StartNamesPermissionSet()
    var
        RecordingAccess: Codeunit "CSP Recording Access ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A user without the set. [THEN] The error names it in both languages.
        Initialize();
        Commit();
        // The mock would answer for the target user too.
        PermissionsMock.Stop();
        PreviousLanguage := GlobalLanguage(1033);
        asserterror RecordingAccess.AssertCanRecord(TargetUser."User Security ID");
        Assert.AreEqual(OwnerError(1033), GetLastErrorText(), 'The error in 1033.');
        GlobalLanguage(1039);
        asserterror RecordingAccess.AssertCanRecord(TargetUser."User Security ID");
        Assert.AreEqual(OwnerError(1039), GetLastErrorText(), 'The error in 1039.');
        GlobalLanguage(PreviousLanguage);

        // [GIVEN] The set is added. [THEN] No error.
        Assign(RecordingRoleTok, CspAppIdTok, CurrentCompany(), false);
        Commit();
        RecordingAccess.AssertCanRecord(TargetUser."User Security ID");
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Cleanup();
    end;

    /// <summary>AC4. Notes, preconditions and workflow say what the user needs. The help is in English in both languages.</summary>
    [Test]
    procedure Scenario_AC4_Help()
    var
        LanguageId: Integer;
        Notes: JsonToken;
        Effect: JsonToken;
        Workflow: JsonToken;
        Preconditions: JsonArray;
        Precondition: JsonToken;
    begin
        Initialize();
        foreach LanguageId in Languages() do begin
            Notes := HelpChapter('CSP.PermissionRecording.Prepare', 'notes', LanguageId);
            AssertNeeds(Notes, 'notes');
            Workflow := HelpChapter('CSP.PermissionRecording.Prepare', 'workflow', LanguageId);
            AssertNeeds(Workflow, 'workflow');
            Effect := HelpChapter('CSP.PermissionRecording.Prepare', 'effect', LanguageId);
            Preconditions := Effect.AsObject().GetArray('preconditions');
            Assert.AreEqual(1, Preconditions.Count(), 'One precondition.');
            Preconditions.Get(0, Precondition);
            AssertNeeds(Precondition, 'preconditions');
            // The parameters are unchanged.
            Assert.AreEqual(4, HelpChapter('CSP.PermissionRecording.Prepare', 'parameters', LanguageId).AsArray().Count(), 'No new parameter.');
        end;
        Cleanup();
    end;

    /// <summary>AC4. The response chapter documents "warnings" exactly as a real warning is returned, in English in both languages.</summary>
    [Test]
    procedure Scenario_AC4_ResponseHelpWarnings()
    var
        LanguageId: Integer;
    begin
        Initialize();
        foreach LanguageId in Languages() do
            VerifyWarningsHelp(LanguageId);
        Cleanup();
    end;

    local procedure VerifyWarningsHelp(LanguageId: Integer)
    var
        Response: JsonObject;
        Warning: JsonObject;
        Documented: JsonObject;
        Children: JsonArray;
        Field: JsonToken;
        Value: JsonToken;
        ValueText: Text;
    begin
        // [GIVEN] A user without the rights. [WHEN] Prepare answers.
        Response := Prepare(IdRequest(), LanguageId);
        AssertWarning(Response, 'RecordingPermissionMissing', 'userSecurityId');
        Warning := Response.GetArray('warnings').GetObject(0);

        // [THEN] The help says when the array is present and that the recording is still prepared.
        Documented := WarningsField(LanguageId);
        Assert.AreEqual('array', Documented.GetText('type'), 'type');
        Assert.AreEqual('Only when the user cannot record in the requested company or it could not be checked. The recording is prepared all the same.', Documented.GetText('description'), 'description');

        // [THEN] Each documented field is a returned text, and no other field is returned.
        Children := Documented.GetArray('children');
        Assert.AreEqual(Warning.Keys().Count(), Children.Count(), 'The same number of fields. ' + LastResponse);
        foreach Field in Children do begin
            Assert.AreEqual('string', Field.AsObject().GetText('type'), Field.AsObject().GetText('name'));
            Assert.AreNotEqual('', Field.AsObject().GetText('description'), Field.AsObject().GetText('name'));
            Assert.IsTrue(Warning.Get(Field.AsObject().GetText('name'), Value), 'Documented but not returned: ' + Field.AsObject().GetText('name'));
            Value.WriteTo(ValueText);
            Assert.IsTrue(ValueText.StartsWith('"'), 'A text value: ' + ValueText);
        end;
    end;

    local procedure WarningsField(LanguageId: Integer): JsonObject
    var
        Field: JsonToken;
    begin
        foreach Field in HelpChapter('CSP.PermissionRecording.Prepare', 'response', LanguageId).AsObject().GetArray('fields') do
            if Field.AsObject().GetText('name') = 'warnings' then
                exit(Field.AsObject());
        Assert.Fail('The response chapter does not document warnings.');
    end;

    local procedure VerifyNoSet(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Assignment: Record "Access Control";
        Response: JsonObject;
        Warning: JsonObject;
        ByName: JsonObject;
        RecordingId: Guid;
    begin
        // [WHEN] The user is sent by security ID. [THEN] The recording exists and the warning is complete.
        Response := Prepare(IdRequest(), LanguageId);
        AssertWarning(Response, 'RecordingPermissionMissing', 'userSecurityId');
        Evaluate(RecordingId, Response.GetText('recordingId'));
        Assert.IsTrue(Recording.Get(RecordingId), 'Prepare creates the recording.');
        Warning := Response.GetArray('warnings').GetObject(0);
        if LanguageId = 1039 then begin
            Assert.AreEqual(StrSubstNo('Notandinn getur ekki tekið upp í fyrirtækinu %1 vegna þess að eina eða fleiri af heimildunum í heimildasamstæðunni BIFROST CSPRec ori vantar.', CompanyName()), Warning.GetText('message'), 'message');
            Assert.AreEqual(StrSubstNo('Bættu heimildasamstæðunni við með CSP.AccessControl.Prepare: action Add, sami notandi, companyName „%1“, roleId BIFROST CSPRec ori og scope System.', CompanyName()), Warning.GetText('nextStep'), 'nextStep');
        end else begin
            Assert.AreEqual(StrSubstNo('The user cannot record in the company %1 because one or more of the rights in the permission set BIFROST CSPRec ori are missing.', CompanyName()), Warning.GetText('message'), 'message');
            Assert.AreEqual(StrSubstNo('Add the permission set with CSP.AccessControl.Prepare: action Add, the same user, companyName "%1", roleId BIFROST CSPRec ori and scope System.', CompanyName()), Warning.GetText('nextStep'), 'nextStep');
        end;

        // [WHEN] The user is sent by name. [THEN] The warning names that parameter.
        ByName.Add('userName', TargetUser."User Name");
        ByName.Add('task', 'X task');
        AssertWarning(Prepare(ByName, LanguageId), 'RecordingPermissionMissing', 'userName');

        // [THEN] Prepare assigns nothing.
        Assignment.SetRange("User Security ID", TargetUser."User Security ID");
        Assert.IsTrue(Assignment.IsEmpty(), 'Prepare does not add the permission set.');
    end;

    local procedure VerifyNotChecked(LanguageId: Integer)
    var
        RecordingAccess: Codeunit "CSP Recording Access ori";
        Warnings: JsonArray;
        Warning: JsonObject;
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A user whose effective rights cannot be read. Microsoft's refusal of a caller who is not an administrator takes the same way,
        // but a test cannot take SUPER from the only administrator who can sign in.
        Commit();
        PermissionsMock.Stop();
        PreviousLanguage := GlobalLanguage(LanguageId);

        // [WHEN] The rights are checked. [THEN] No error, and the warning claims no missing right.
        Warnings := RecordingAccess.CheckUser(CreateGuid(), CurrentCompany(), 'userSecurityId');
        GlobalLanguage(PreviousLanguage);
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Assert.AreEqual(1, Warnings.Count(), 'One warning.');
        Warning := Warnings.GetObject(0);
        Assert.AreEqual('RecordingPermissionNotChecked', Warning.GetText('code'), 'code');
        Assert.AreEqual('userSecurityId', Warning.GetText('parameter'), 'parameter');
        if LanguageId = 1039 then begin
            Assert.AreEqual(StrSubstNo('Ekki var hægt að athuga hvort notandinn hafi heimildir til að taka upp í fyrirtækinu „%1“.', CompanyName()), Warning.GetText('message'), 'message');
            Assert.AreEqual(StrSubstNo('Gakktu úr skugga um að notandinn hafi heimildasamstæðuna BIFROST CSPRec ori í fyrirtækinu. Ef hana vantar skaltu bæta henni við með CSP.AccessControl.Prepare: action Add, sami notandi, companyName „%1“, roleId BIFROST CSPRec ori og scope System.', CompanyName()), Warning.GetText('nextStep'), 'nextStep');
        end else begin
            Assert.AreEqual(StrSubstNo('It was not possible to check whether the user has the rights to record in the company "%1".', CompanyName()), Warning.GetText('message'), 'message');
            Assert.AreEqual(StrSubstNo('Make sure that the user has the permission set BIFROST CSPRec ori in the company. If it is missing, add it with CSP.AccessControl.Prepare: action Add, the same user, companyName "%1", roleId BIFROST CSPRec ori and scope System.', CompanyName()), Warning.GetText('nextStep'), 'nextStep');
        end;
    end;

    local procedure VerifyLicenceTexts(LanguageId: Integer; ExpectedMessage: Text; ExpectedNextStep: Text)
    var
        RecordingAccess: Codeunit "CSP Recording Access ori";
        Warnings: JsonArray;
        Warning: JsonObject;
        PreviousLanguage: Integer;
    begin
        PreviousLanguage := GlobalLanguage(LanguageId);
        Warnings := RecordingAccess.GapWarnings(false, true, 'X Company', 'userName');
        GlobalLanguage(PreviousLanguage);
        Assert.AreEqual(1, Warnings.Count(), 'One warning.');
        Warning := Warnings.GetObject(0);
        Assert.AreEqual('RecordingLicenceLimited', Warning.GetText('code'), 'code');
        Assert.AreEqual('userName', Warning.GetText('parameter'), 'parameter');
        Assert.AreEqual(ExpectedMessage, Warning.GetText('message'), 'message');
        Assert.AreEqual(ExpectedNextStep, Warning.GetText('nextStep'), 'nextStep');
        Assert.IsFalse(Warning.GetText('nextStep').Contains(RecordingRoleTok), 'The next step does not suggest the permission set.');
    end;

    local procedure VerifyPageWithoutRights(LanguageId: Integer)
    var
        Own: Record "CSP Recording ori";
        Other: Record "CSP Recording ori";
        Missing: Record "CSP Recording ori";
        OwnError: Text;
        OtherError: Text;
        MissingError: Text;
        PreviousLanguage: Integer;
    begin
        // [GIVEN] An own recording, one of another user and one that does not exist. The user can open the page but cannot record.
        Seed(Own, UserSecurityId());
        Seed(Other, TargetUser."User Security ID");
        Missing.Id := CreateGuid();
        Commit();
        PreviousLanguage := GlobalLanguage(LanguageId);
        GateSession.Set(TargetUser."User Security ID");
        PermissionsMock.SetExactPermissionSet('XREC Page Only ori');
        PermissionsMock.Assign('LOGIN');

        // [WHEN] The link to each recording is opened.
        OwnError := OpenError(Own);
        OtherError := OpenError(Other);
        MissingError := OpenError(Missing);
        PermissionsMock.Set('SUPER');
        GateSession.UseSignedInUser();
        GlobalLanguage(PreviousLanguage);

        // [THEN] Only the owner learns which permission set is missing. The others get the same error for both recordings.
        Assert.AreEqual(OwnerError(LanguageId), OwnError, 'The error for the owner.');
        Assert.AreNotEqual('', OtherError, 'Another user''s recording is refused.');
        Assert.IsFalse(OtherError.Contains(RecordingRoleTok), 'No details about another user''s recording: ' + OtherError);
        Assert.AreEqual(OtherError, MissingError, 'Another user''s recording and a missing one give the same error.');
    end;

    local procedure OpenError(Recording: Record "CSP Recording ori"): Text
    var
        RecordingPage: TestPage "CSP Recording ori";
    begin
        ClearLastError();
        Recording.SetRecFilter();
        RecordingPage.Trap();
        asserterror Page.Run(Page::"CSP Recording ori", Recording);
        exit(GetLastErrorText());
    end;

    local procedure OwnerError(LanguageId: Integer): Text
    begin
        if LanguageId = 1039 then
            exit(StrSubstNo('Þú getur ekki tekið upp þetta verkefni enn. Í fyrirtækinu %1 þarftu heimildasamstæðuna BIFROST CSPRec ori. Biddu kerfisstjóra um að bæta henni við.', CompanyName()));
        exit(StrSubstNo('You cannot record this task yet. In the company %1 you need the permission set BIFROST CSPRec ori. Ask your administrator to add it.', CompanyName()));
    end;

    local procedure AssertChoice(Needed: Integer; Effective: Integer; Assigned: Integer; ExpectedMissing: Boolean; ExpectedLimited: Boolean)
    var
        RecordingAccess: Codeunit "CSP Recording Access ori";
        RightsMissing: Boolean;
        LicenceLimited: Boolean;
        CaseName: Text;
    begin
        CaseName := StrSubstNo('needed %1, effective %2, assigned %3', Needed, Effective, Assigned);
        RecordingAccess.CompareRight(Needed, Effective, Assigned, RightsMissing, LicenceLimited);
        Assert.AreEqual(ExpectedMissing, RightsMissing, 'Missing: ' + CaseName);
        Assert.AreEqual(ExpectedLimited, LicenceLimited, 'Limited by the licence: ' + CaseName);
    end;

    local procedure AssertNoWarning()
    begin
        Assert.IsFalse(Prepare(IdRequest(), 1033).Contains('warnings'), 'No warning in 1033. ' + LastResponse);
        Assert.IsFalse(Prepare(IdRequest(), 1039).Contains('warnings'), 'No warning in 1039. ' + LastResponse);
    end;

    local procedure AssertWarning(Response: JsonObject; ExpectedCode: Text; ExpectedParameter: Text)
    var
        Warning: JsonObject;
    begin
        Assert.AreEqual('Success', Response.GetText('status'), LastResponse);
        Assert.AreEqual('requested', Response.GetText('state'), LastResponse);
        Assert.IsTrue(Response.Contains('warnings'), LastResponse);
        Assert.AreEqual(1, Response.GetArray('warnings').Count(), LastResponse);
        Warning := Response.GetArray('warnings').GetObject(0);
        Assert.AreEqual(ExpectedCode, Warning.GetText('code'), LastResponse);
        Assert.AreEqual(ExpectedParameter, Warning.GetText('parameter'), LastResponse);
    end;

    local procedure AssertNeeds(Chapter: JsonToken; ChapterName: Text)
    var
        ChapterText: Text;
    begin
        Chapter.WriteTo(ChapterText);
        Assert.IsTrue(ChapterText.Contains('The user who records needs the permission set BIFROST CSPRec ori in the requested company'), ChapterName + ' names the permission set. ' + ChapterText);
        Assert.IsTrue(ChapterText.Contains('a licence that allows the page CSP Permission Recording'), ChapterName + ' names the licence. ' + ChapterText);
    end;

    local procedure Languages() Result: List of [Integer]
    begin
        Result.Add(1033);
        Result.Add(1039);
    end;

    local procedure Rights(ReadRight: Integer; InsertRight: Integer; ModifyRight: Integer; DeleteRight: Integer; ExecuteRight: Integer): Text
    begin
        exit(StrSubstNo('%1 %2 %3 %4 %5', ReadRight, InsertRight, ModifyRight, DeleteRight, ExecuteRight));
    end;

    local procedure CurrentCompany(): Text[30]
    begin
        exit(CopyStr(CompanyName(), 1, 30));
    end;

    local procedure IdRequest() Request: JsonObject
    begin
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Request.Add('task', 'X task');
    end;

    local procedure Prepare(Request: JsonObject; LanguageId: Integer) Response: JsonObject
    var
        RecordingId: Guid;
    begin
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Assert.IsTrue(Response.Contains('recordingId'), LastResponse);
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
    end;

    local procedure HelpChapter(MessageTypeName: Text; ChapterName: Text; LanguageId: Integer) Chapter: JsonToken
    var
        Request: JsonObject;
        Response: JsonObject;
        MessageTypes: JsonArray;
        Chapters: JsonArray;
    begin
        MessageTypes.Add(MessageTypeName);
        Chapters.Add(ChapterName);
        Request.Add('messageTypes', MessageTypes);
        Request.Add('chapters', Chapters);
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, LanguageId);
        Assert.IsTrue(Response.GetArray('result').GetObject(0).Get(ChapterName, Chapter), LastResponse);
    end;

    local procedure Dispatch(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        RequestText: Text;
    begin
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        PermissionsMock.Stop();
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Clear(LastResponse);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'Dispatcher returns JSON.');
    end;

    local procedure Initialize()
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Cleanup();
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('XREC-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, 50);
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert();
    end;

    local procedure Seed(var Recording: Record "CSP Recording ori"; UserSid: Guid)
    begin
        Recording.Init();
        Recording.Id := CreateGuid();
        Recording."User Security ID" := UserSid;
        Recording."Company Name" := CurrentCompany();
        Recording."Task Description" := 'X task';
        Recording."Requested At" := CurrentDateTime();
        Recording.Insert();
        RecordingIds.Add(Recording.Id);
    end;

    local procedure Assign(RoleId: Code[20]; AppId: Text; AssignedCompany: Text[30]; Tenant: Boolean)
    var
        Assignment: Record "Access Control";
    begin
        Assignment."User Security ID" := TargetUser."User Security ID";
        Assignment."Role ID" := RoleId;
        Assignment."Company Name" := AssignedCompany;
        if AppId <> '' then
            Assignment."App ID" := AppId;
        if Tenant then
            Assignment.Scope := Assignment.Scope::Tenant;
        Assignment.Insert();
    end;

    local procedure CreateSet(var TempNeeded: Record "Tenant Permission" temporary)
    var
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
    begin
        // A new ID each time: Business Central can answer from the cached rights of an earlier set with the same ID.
        TestRoleId := CopyStr('XREC-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(TestRoleId));
        TenantSet."Role ID" := TestRoleId;
        TenantSet.Name := 'X same rights';
        TenantSet.Insert();
        TempNeeded.FindSet();
        repeat
            Permission := TempNeeded;
            Permission."Role ID" := TestRoleId;
            Permission.Insert();
        until TempNeeded.Next() = 0;
    end;

    local procedure Cleanup()
    var
        Recording: Record "CSP Recording ori";
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
        Assignment: Record "Access Control";
        RecordingId: Guid;
    begin
        GateSession.UseSignedInUser();
        foreach RecordingId in RecordingIds do
            if Recording.Get(RecordingId) then
                Recording.Delete();
        Clear(RecordingIds);
        if TestRoleId <> '' then begin
            Permission.SetRange("Role ID", TestRoleId);
            Permission.DeleteAll();
            TenantSet.SetRange("Role ID", TestRoleId);
            TenantSet.DeleteAll();
            Clear(TestRoleId);
        end;
        if IsNullGuid(TargetUser."User Security ID") then
            exit;
        Assignment.SetRange("User Security ID", TargetUser."User Security ID");
        Assignment.DeleteAll();
        if TargetUser.Find() then
            TargetUser.Delete();
        Clear(TargetUser);
    end;
}

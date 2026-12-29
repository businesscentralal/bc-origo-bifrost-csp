namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Text;
using System.Utilities;

/// <summary>
/// CSP#189: the Result text of a change request follows the reader's language. Every app text is produced by the real
/// decision in one language and read in the other, in both directions, in CSP.ChangeRequest.Get, CSP.ChangeRequests.List,
/// the request list and the confirmation page. Received error texts, rows from 28.0.1, the fingerprint and the audit rows
/// are covered as well. No provider is called: the Microsoft 365 wizard is the mock.
/// </summary>
codeunit 98426 "CSP Result Text Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        State: Codeunit "CSP Test State Tst ori";
        Mock: Codeunit "CSP M365 Sync Mock ori";
        M365Session: Codeunit "CSP M365 Sync Session ori";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        LastResponse: Text;

    /// <summary>AC1: Applied, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_Applied()
    begin
        VerifyDecided("CSP Result Kind ori"::Applied, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::Applied, 1039, 1033);
    end;

    /// <summary>AC1: Rejected, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_Rejected()
    begin
        VerifyDecided("CSP Result Kind ori"::Rejected, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::Rejected, 1039, 1033);
    end;

    /// <summary>AC1: Cancelled, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_Cancelled()
    begin
        VerifyDecided("CSP Result Kind ori"::Cancelled, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::Cancelled, 1039, 1033);
    end;

    /// <summary>AC1: Expired, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_Expired()
    begin
        VerifyDecided("CSP Result Kind ori"::Expired, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::Expired, 1039, 1033);
    end;

    /// <summary>AC1: Changed, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_Changed()
    begin
        VerifyDecided("CSP Result Kind ori"::Changed, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::Changed, 1039, 1033);
    end;

    /// <summary>AC1: Validated, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_Validated()
    begin
        VerifyDecided("CSP Result Kind ori"::Validated, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::Validated, 1039, 1033);
    end;

    /// <summary>AC1: BulkSummary, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_BulkSummary()
    begin
        VerifyDecided("CSP Result Kind ori"::BulkSummary, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::BulkSummary, 1039, 1033);
    end;

    /// <summary>AC1: M365Expired, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_M365Expired()
    begin
        VerifyDecided("CSP Result Kind ori"::M365Expired, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::M365Expired, 1039, 1033);
    end;

    /// <summary>AC1: M365BeforeError, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_M365BeforeError()
    begin
        VerifyDecided("CSP Result Kind ori"::M365BeforeError, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::M365BeforeError, 1039, 1033);
    end;

    /// <summary>AC1: M365WizardError, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_M365WizardError()
    begin
        VerifyDecided("CSP Result Kind ori"::M365WizardError, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::M365WizardError, 1039, 1033);
    end;

    /// <summary>AC1: M365AfterError, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_M365AfterError()
    begin
        VerifyDecided("CSP Result Kind ori"::M365AfterError, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::M365AfterError, 1039, 1033);
    end;

    /// <summary>AC1: M365NoChange, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_M365NoChange()
    begin
        VerifyDecided("CSP Result Kind ori"::M365NoChange, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::M365NoChange, 1039, 1033);
    end;

    /// <summary>AC1: M365Applied, decided in one language and read in the other, both ways.</summary>
    [Test]
    procedure Scenario_AC1_M365Applied()
    begin
        VerifyDecided("CSP Result Kind ori"::M365Applied, 1033, 1039);
        VerifyDecided("CSP Result Kind ori"::M365Applied, 1039, 1033);
    end;

    /// <summary>AC2: a real Business Central error, stored through the failure path, is the same text for every reader.</summary>
    [Test]
    procedure Scenario_AC2_BusinessCentralErrorUnchanged()
    var
        User: Record User;
        ErrorText: Text;
    begin
        asserterror User.Get(CreateGuid());
        ErrorText := CopyStr(GetLastErrorText(), 1, 250);
        Assert.AreNotEqual('', ErrorText, 'Business Central must raise an error.');
        VerifyReceived(ErrorText);
    end;

    /// <summary>AC2: an error from an applier is kept, with the step prefix. A received text that equals an app text is kept too.</summary>
    [Test]
    procedure Scenario_AC2_ReceivedLooksLikeAppText()
    begin
        VerifyReceived('None of the steps can be applied.');
        VerifyReceived('Step 2 of 3 (Access control): The state changed after the request was prepared. Prepare a new request.');
        VerifyReceived('The state changed after the request was prepared. Prepare a new request.');
        VerifyReceived('Breytingin var framkvæmd.');
    end;

    /// <summary>AC2: a check that fails at Validate and at Apply stores the applier's error, unchanged for every reader.</summary>
    [Test]
    procedure Scenario_AC2_FailedCheckUnchanged()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        ResultText: Text;
        Apply: Boolean;
    begin
        foreach Apply in GetBooleans() do begin
            Initialize();
            CreateTestRequest(Request);
            Request.SetPayload(FlagPayload('invalid'));
            Request.Modify();
            if Apply then
                Assert.IsFalse(Mgt.Confirm(Request.Id, ResultText), 'Apply must be refused.')
            else
                Assert.IsFalse(Mgt.Validate(Request.Id, TempLines, ResultText), 'Validate must be refused.');
            Assert.AreEqual('Test payload invalid.', ResultText, 'The returned text.');
            Request.Get(Request.Id);
            Assert.AreEqual(Request.Status::Failed, Request.Status, 'Failed.');
            VerifySurfaces(Request, 1033, 'Test payload invalid.');
            VerifySurfaces(Request, 1039, 'Test payload invalid.');
        end;
    end;

    /// <summary>AC2: a provider error longer than Result Text is shown in full inside the translated sentence.</summary>
    [Test]
    procedure Scenario_AC2_LongProviderErrorComplete()
    var
        Request: Record "CSP Change Request ori";
        Args: List of [Text];
    begin
        Initialize();
        Args.Add('a"b\c %1 þæö ' + PadStr('', 600, 'e') + ' END');
        InsertRow(Request, "CSP Change Type ori"::UserSyncM365, "CSP Request Status ori"::Pending, '');
        Request.SetResult("CSP Result Kind ori"::M365WizardError, Args);
        Request.Modify();
        Request.Get(Request.Id);
        Assert.AreEqual(250, StrLen(Request."Result Text"), 'The stored text is cut as before.');
        VerifySurfaces(Request, 1033, 'The update wizard stopped: ' + Args.Get(1) + '. Changes made before the error are not rolled back; apply again or cancel.');
        VerifySurfaces(Request, 1039, 'Uppfærsluleiðarvísirinn stöðvaðist: ' + Args.Get(1) + '. Breytingum fyrir villuna er ekki snúið við; reyndu aftur eða afturkallaðu.');
    end;

    /// <summary>AC3: a row from 28.0.1 (no kind) with each app text, stored in English or Icelandic, follows the reader.</summary>
    [Test]
    procedure Scenario_AC3_ReleasedRowsFollowReader()
    var
        Kind: Enum "CSP Result Kind ori";
        Ordinal: Integer;
    begin
        Initialize();
        foreach Ordinal in Enum::"CSP Result Kind ori".Ordinals() do begin
            Kind := Enum::"CSP Result Kind ori".FromInteger(Ordinal);
            if not (Kind in [Kind::" ", Kind::Received]) then begin
                VerifyReleasedRow(Kind, 1033);
                VerifyReleasedRow(Kind, 1039);
            end;
        end;
    end;

    /// <summary>AC3: counts with a thousands separator in the stored text are read and shown in the reader's format.</summary>
    [Test]
    procedure Scenario_AC3_ReleasedCountsWithSeparator()
    var
        Request: Record "CSP Change Request ori";
        Stored: Text;
    begin
        Initialize();
        foreach Stored in 'The dry-run passed with 1,234 lines and 0 warnings. Nothing was applied.|Prufukeyrslan tókst með 1.234 línum og 0 viðvörunum. Engu var beitt.|The dry-run passed with 1234 lines and 0 warnings. Nothing was applied.'.Split('|') do begin
            InsertRow(Request, "CSP Change Type ori"::TestChange, "CSP Request Status ori"::Validated, Stored);
            VerifySurfaces(Request, 1033, StrSubstNo('The dry-run passed with %1 lines and 0 warnings. Nothing was applied.', 1234));
            VerifySurfaces(Request, 1039, StrSubstNo('Prufukeyrslan tókst með %1 línum og 0 viðvörunum. Engu var beitt.', 1234));
        end;
    end;

    /// <summary>AC3: a text that does not match completely, or that its status or type cannot have, is shown as stored.</summary>
    [Test]
    procedure Scenario_AC3_UnknownReleasedTextUnchanged()
    var
        ChangeType: Enum "CSP Change Type ori";
        Status: Enum "CSP Request Status ori";
    begin
        Initialize();
        VerifyUnchanged(ChangeType::TestChange, Status::Applied, 'Something else.');
        VerifyUnchanged(ChangeType::TestChange, Status::Applied, 'the change was applied.');
        VerifyUnchanged(ChangeType::TestChange, Status::Applied, 'The change was applied. Twice.');
        VerifyUnchanged(ChangeType::TestChange, Status::Applied, '2 of 3 steps applied, 1 failed.');
        VerifyUnchanged(ChangeType::UserBulk, Status::Applied, '2 of x steps applied, 1 failed.');
        VerifyUnchanged(ChangeType::UserBulk, Status::Applied, '2 of 3 steps applied,  failed.');
        VerifyUnchanged(ChangeType::UserBulk, Status::Applied, '2 of 1,2 steps applied, 1 failed.');
        VerifyUnchanged(ChangeType::TestChange, Status::Failed, 'The change was applied.');
        VerifyUnchanged(ChangeType::TestChange, Status::Failed, 'The request expired at 01/02/26 03:04 PM.');
        VerifyUnchanged(ChangeType::TestChange, Status::Failed, 'You do not have the following permissions on TableData Customer: Modify.');
        VerifyUnchanged(ChangeType::TestChange, Status::Pending, 'No change in user counts was detected; apply again or cancel.');
        VerifyUnchanged(ChangeType::TestChange, Status::Expired, 'The request expired at some time.');
        VerifyUnchanged(ChangeType::TestChange, Status::Expired, 'The request expired at 01/02/26 03:04 PM. Users may have changed; stage a new request.');
        VerifyUnchanged(ChangeType::TestChange, Status::Validated, 'The dry-run passed with 1 lines and many warnings. Nothing was applied.');
        VerifyUnchanged(ChangeType::UserSyncM365, Status::Pending, 'The update wizard stopped: X. Changes made before the error are not rol');
        VerifyUnchanged(ChangeType::UserSyncM365, Status::Pending, 'X provider error.');
        VerifyUnchanged(ChangeType::TestChange, Status::Pending, '');
    end;

    /// <summary>A result whose stored arguments are missing or invalid, or whose kind is unknown, shows the stored text.</summary>
    [Test]
    procedure Scenario_InvalidMetadataShowsStored()
    var
        Kind: Enum "CSP Result Kind ori";
    begin
        Initialize();
        VerifyInvalid(Kind::Validated.AsInteger(), '');
        VerifyInvalid(Kind::Validated.AsInteger(), 'not json');
        VerifyInvalid(Kind::Validated.AsInteger(), '["1"]');
        VerifyInvalid(Kind::Validated.AsInteger(), '["1","x"]');
        VerifyInvalid(Kind::Validated.AsInteger(), '[1,2]');
        VerifyInvalid(Kind::BulkSummary.AsInteger(), '["1","2"]');
        VerifyInvalid(Kind::M365WizardError.AsInteger(), '[null]');
        VerifyInvalid(Kind::M365WizardError.AsInteger(), '[{"a":"b"}]');
        VerifyInvalid(99, '["x"]');
    end;

    /// <summary>AC4: Validate and Apply in different languages pass the fingerprint; the audit rows keep the language of the person who acted.</summary>
    [Test]
    procedure Scenario_AC4_FingerprintAndAudit()
    begin
        VerifyFingerprintAndAudit(1033, 1039);
        VerifyFingerprintAndAudit(1039, 1033);
    end;

    /// <summary>With only the CSP read role the request list shows the result in the reader's language, for a new and a released row.</summary>
    [Test]
    procedure Scenario_ReadRoleSeesReaderLanguage()
    var
        Request: Record "CSP Change Request ori";
        Released: Record "CSP Change Request ori";
        ChangeRequests: TestPage "CSP Change Requests ori";
        ResultText: Text;
    begin
        Initialize();
        CreateTestRequest(Request);
        Mgt.Reject(Request.Id, ResultText);
        InsertRow(Released, "CSP Change Type ori"::TestChange, "CSP Request Status ori"::Cancelled, 'The request was cancelled. Nothing was applied.');
        LowerPermissions.SetExactPermissionSet('BIFROST CSPRead ori');
        LowerPermissions.AddPermissionSet('CSP Read Test ori');
        GlobalLanguage(1039);
        ChangeRequests.OpenView();
        ChangeRequests.Filter.SetFilter(Status, '*');
        ChangeRequests.GoToKey(Request.Id);
        Assert.AreEqual('Beiðninni var hafnað.', ChangeRequests."Result Text".Value(), 'The read role, new row.');
        ChangeRequests.GoToKey(Released.Id);
        Assert.AreEqual('Beiðnin var afturkölluð. Engu var beitt.', ChangeRequests."Result Text".Value(), 'The read role, released row.');
        ChangeRequests.Close();
        GlobalLanguage(1033);
        LowerPermissions.SetOutsideO365Scope();
    end;

    local procedure VerifyDecided(Kind: Enum "CSP Result Kind ori"; WriteLanguage: Integer; ReadLanguage: Integer)
    var
        Request: Record "CSP Change Request ori";
    begin
        Initialize();
        Decide(Kind, WriteLanguage, Request);
        Assert.AreEqual(Kind, Request."Result Kind", 'The stored kind.');
        GlobalLanguage(WriteLanguage);
        Assert.AreEqual(CopyStr(ExpectedText(Kind, WriteLanguage, Request."Expires At"), 1, 250), Request."Result Text", 'Result Text is stored in the language of the person who acted.');
        GlobalLanguage(1033);
        VerifyRequestSurfaces(Request, Kind, ReadLanguage);
        VerifyRequestSurfaces(Request, Kind, WriteLanguage);
    end;

    local procedure VerifyReleasedRow(Kind: Enum "CSP Result Kind ori"; StoredLanguage: Integer)
    var
        Request: Record "CSP Change Request ori";
        ChangeType: Enum "CSP Change Type ori";
        Status: Enum "CSP Request Status ori";
    begin
        ChangeType := ChangeType::TestChange;
        case Kind of
            Kind::Applied:
                Status := Status::Applied;
            Kind::Rejected:
                Status := Status::Rejected;
            Kind::Cancelled:
                Status := Status::Cancelled;
            Kind::Expired:
                Status := Status::Expired;
            Kind::Changed:
                Status := Status::Failed;
            Kind::Validated:
                Status := Status::Validated;
            Kind::BulkSummary:
                begin
                    ChangeType := ChangeType::UserBulk;
                    Status := Status::Applied;
                end;
            else begin
                ChangeType := ChangeType::UserSyncM365;
                Status := Status::Pending;
                if Kind = Kind::M365Applied then
                    Status := Status::Applied;
                if Kind = Kind::M365Expired then
                    Status := Status::Expired;
            end;
        end;
        // The stored expiry time is in another format and another value than the reader sees.
        InsertRow(Request, ChangeType, Status, ExpectedText(Kind, StoredLanguage, CreateDateTime(20200102D, 030400T)));
        Assert.AreEqual(Request."Result Kind"::" ", Request."Result Kind", 'A released row has no kind.');
        VerifyRequestSurfaces(Request, Kind, 1033);
        VerifyRequestSurfaces(Request, Kind, 1039);
    end;

    local procedure VerifyRequestSurfaces(var Request: Record "CSP Change Request ori"; Kind: Enum "CSP Result Kind ori"; Language: Integer)
    var
        Expected: Text;
    begin
        GlobalLanguage(Language);
        Expected := ExpectedText(Kind, Language, Request."Expires At");
        GlobalLanguage(1033);
        VerifySurfaces(Request, Language, Expected);
    end;

    local procedure VerifyReceived(ReceivedText: Text)
    var
        Request: Record "CSP Change Request ori";
        ResultText: Text;
        Language: Integer;
    begin
        foreach Language in GetLanguages() do begin
            Initialize();
            CreateTestRequest(Request);
            GlobalLanguage(Language);
            Mgt.RecordApplyFailure(Request.Id, ReceivedText, ResultText);
            GlobalLanguage(1033);
            Request.Get(Request.Id);
            Assert.AreEqual(Request.Status::Failed, Request.Status, 'Failed.');
            Assert.AreEqual(Request."Result Kind"::Received, Request."Result Kind", 'The text is marked as received.');
            Assert.AreEqual(ReceivedText, Request."Result Text", 'Stored as received.');
            VerifySurfaces(Request, 1033, ReceivedText);
            VerifySurfaces(Request, 1039, ReceivedText);
        end;
    end;

    local procedure VerifyUnchanged(ChangeType: Enum "CSP Change Type ori"; Status: Enum "CSP Request Status ori"; StoredText: Text)
    var
        Request: Record "CSP Change Request ori";
    begin
        InsertRow(Request, ChangeType, Status, StoredText);
        VerifySurfaces(Request, 1033, StoredText);
        VerifySurfaces(Request, 1039, StoredText);
    end;

    local procedure VerifyInvalid(KindOrdinal: Integer; ArgsText: Text)
    var
        Request: Record "CSP Change Request ori";
        RecRef: RecordRef;
        OutStr: OutStream;
    begin
        InsertRow(Request, "CSP Change Type ori"::TestChange, "CSP Request Status ori"::Rejected, 'Stored text');
        if ArgsText <> '' then begin
            Request."Result Args".CreateOutStream(OutStr, TextEncoding::UTF8);
            OutStr.WriteText(ArgsText);
            Request.Modify();
        end;
        RecRef.GetTable(Request);
        RecRef.Field(Request.FieldNo("Result Kind")).Value := KindOrdinal;
        RecRef.Modify();
        Request.Get(Request.Id);
        VerifySurfaces(Request, 1033, 'Stored text');
        VerifySurfaces(Request, 1039, 'Stored text');
    end;

    local procedure VerifyFingerprintAndAudit(FirstLanguage: Integer; SecondLanguage: Integer)
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Audit: Record "CSP Change Audit ori";
        Kind: Enum "CSP Result Kind ori";
        Fingerprint: Text;
        ResultText: Text;
    begin
        Initialize();
        CreateTestRequest(Request);
        Fingerprint := Request.Fingerprint;
        Assert.AreNotEqual('', Fingerprint, 'The request has a fingerprint.');
        GlobalLanguage(FirstLanguage);
        Assert.IsTrue(Mgt.Validate(Request.Id, TempLines, ResultText), 'Validate: ' + ResultText);
        Assert.AreEqual(ExpectedText(Kind::Validated, FirstLanguage, 0DT), ResultText, 'The caller gets the text in their own language.');
        GlobalLanguage(1033);
        Request.Get(Request.Id);
        Assert.AreEqual(Fingerprint, Request.Fingerprint, 'Fingerprint after the result was stored.');
        VerifyRequestSurfaces(Request, Kind::Validated, SecondLanguage);
        GlobalLanguage(SecondLanguage);
        Assert.IsTrue(Mgt.Confirm(Request.Id, ResultText), 'Apply in the other language: ' + ResultText);
        Assert.AreEqual(ExpectedText(Kind::Applied, SecondLanguage, 0DT), ResultText, 'The caller gets the text in their own language.');
        GlobalLanguage(1033);
        Request.Get(Request.Id);
        VerifyRequestSurfaces(Request, Kind::Applied, FirstLanguage);
        Request.Get(Request.Id);
        Assert.AreEqual(Fingerprint, Request.Fingerprint, 'Fingerprint after Apply and reading.');

        Audit.SetRange("Request Id", Request.Id);
        Assert.AreEqual(3, Audit.Count(), 'Created, Validated and Applied: one audit row each.');
        Assert.AreEqual(ExpectedText(Kind::Validated, FirstLanguage, 0DT), AuditDetail(Request.Id, "CSP Audit Event ori"::Validated), 'The Validated audit text.');
        Assert.AreEqual(ExpectedText(Kind::Applied, SecondLanguage, 0DT), AuditDetail(Request.Id, "CSP Audit Event ori"::Applied), 'The Applied audit text.');
    end;

    local procedure AuditDetail(RequestId: Guid; AuditEvent: Enum "CSP Audit Event ori"): Text
    var
        Audit: Record "CSP Change Audit ori";
    begin
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", AuditEvent);
        Audit.FindFirst();
        exit(Audit.Detail);
    end;

    /// <summary>Reads the result in Get, List, the request list and the confirmation page, and proves that reading writes nothing.</summary>
    local procedure VerifySurfaces(var Request: Record "CSP Change Request ori"; Language: Integer; Expected: Text)
    var
        OnlyRequest: Record "CSP Change Request ori";
        ChangeRequests: TestPage "CSP Change Requests ori";
        ChangeConfirm: TestPage "CSP Change Confirm ori";
        Where: Text;
        Before: Text;
    begin
        Where := StrSubstNo(' (%1, status %2, language %3)', Request."Result Text", Request.Status.AsInteger(), Language);
        Mock.Configure(true, false, false, false, false);
        M365Session.Set(Mock);
        Before := TablesSnapshot(Request);
        Assert.AreEqual(Expected, GetResult(Request.Id, Language), 'CSP.ChangeRequest.Get' + Where);
        Assert.AreEqual(Expected, ListResult(Request.Id, Language), 'CSP.ChangeRequests.List' + Where);
        OnlyRequest.SetRange(Id, Request.Id);
        GlobalLanguage(Language);
        ChangeRequests.Trap();
        Page.Run(Page::"CSP Change Requests ori", OnlyRequest);
        Assert.AreEqual(Expected, ChangeRequests."Result Text".Value(), 'The request list' + Where);
        ChangeRequests.Close();
        ChangeConfirm.Trap();
        Page.Run(Page::"CSP Change Confirm ori", OnlyRequest);
        Assert.AreEqual(Expected, ChangeConfirm."Result Text".Value(), 'The confirmation page' + Where);
        ChangeConfirm.Close();
        GlobalLanguage(1033);
        Assert.AreEqual(Before, TablesSnapshot(Request), 'Reading must not write' + Where);
        Assert.AreEqual(0, Mock.WizardRuns() + Mock.Reads(), 'Reading must not start the wizard' + Where);
        M365Session.Reset();
    end;

    /// <summary>Brings a request to the result with the real decision, in the given language.</summary>
    local procedure Decide(Kind: Enum "CSP Result Kind ori"; Language: Integer; var Request: Record "CSP Change Request ori")
    var
        TempLines: Record "CSP Change Line ori" temporary;
        ResultText: Text;
    begin
        case Kind of
            Kind::BulkSummary:
                DecideBulk(Language, Request);
            Kind::M365Expired, Kind::M365BeforeError, Kind::M365WizardError, Kind::M365AfterError, Kind::M365NoChange, Kind::M365Applied:
                DecideM365(Kind, Language, Request);
            else begin
                CreateTestRequest(Request);
                if Kind = Kind::Expired then
                    Expire(Request);
                if Kind = Kind::Changed then
                    State.SetFingerprint('state-2');
                GlobalLanguage(Language);
                case Kind of
                    Kind::Applied:
                        Assert.IsTrue(Mgt.Confirm(Request.Id, ResultText), 'Apply: ' + ResultText);
                    Kind::Rejected:
                        Assert.IsTrue(Mgt.Reject(Request.Id, ResultText), 'Reject: ' + ResultText);
                    Kind::Cancelled:
                        Assert.IsTrue(Mgt.Cancel(Request.Id, ResultText), 'Cancel: ' + ResultText);
                    Kind::Expired, Kind::Changed:
                        Assert.IsFalse(Mgt.Confirm(Request.Id, ResultText), 'Apply must be refused.');
                    Kind::Validated:
                        Assert.IsTrue(Mgt.Validate(Request.Id, TempLines, ResultText), 'Validate: ' + ResultText);
                end;
                Assert.AreEqual(ExpectedText(Kind, Language, Request."Expires At"), ResultText, 'The caller gets the text in their own language.');
                GlobalLanguage(1033);
            end;
        end;
        Request.Get(Request.Id);
    end;

    local procedure DecideBulk(Language: Integer; var Request: Record "CSP Change Request ori")
    var
        Payload: JsonObject;
        Steps: JsonArray;
        LastUser: Guid;
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        LastUser := NewUser();
        Steps.Add(SettingsStep(NewUser(), 'Bulk One'));
        Steps.Add(SettingsStep(NewUser(), 'Bulk Two'));
        Steps.Add(SettingsStep(LastUser, 'Bulk Three'));
        Payload.Add('steps', Steps);
        Request.Get(Mgt.Create("CSP Change Type ori"::UserBulk, Payload, 'x', ConfirmUrl));
        // Step 3 has nothing left to change, so it fails alone.
        SetFullName(LastUser, 'Bulk Three');
        GlobalLanguage(Language);
        Assert.IsTrue(Mgt.Confirm(Request.Id, ResultText), 'Bulk: ' + ResultText);
        GlobalLanguage(1033);
    end;

    local procedure DecideM365(Kind: Enum "CSP Result Kind ori"; Language: Integer; var Request: Record "CSP Change Request ori")
    var
        Applier: Codeunit "CSP M365 Sync Applier ori";
        Payload: JsonObject;
        NoArgs: List of [Text];
        ConfirmUrl: Text;
        ResultText: Text;
    begin
        Mock.Configure(true, Kind = Kind::M365BeforeError, Kind = Kind::M365AfterError, Kind = Kind::M365WizardError, Kind = Kind::M365NoChange);
        M365Session.Set(Mock);
        Request.Get(Mgt.Create("CSP Change Type ori"::UserSyncM365, Payload, "CSP Target Kind ori"::M365Sync, NoArgs, false, ConfirmUrl));
        if Kind = Kind::M365Expired then
            Expire(Request);
        GlobalLanguage(Language);
        Assert.AreEqual(Kind = Kind::M365Applied, Applier.ApplyFromWizard(Request.Id, ResultText), 'The wizard result: ' + ResultText);
        Assert.AreEqual(ExpectedText(Kind, Language, Request."Expires At"), ResultText, 'The caller gets the text in their own language.');
        GlobalLanguage(1033);
        M365Session.Reset();
    end;

    local procedure ExpectedText(Kind: Enum "CSP Result Kind ori"; Language: Integer; ExpiresAt: DateTime): Text
    var
        Icelandic: Boolean;
    begin
        Icelandic := Language = 1039;
        case Kind of
            Kind::Applied:
                exit(Pick(Icelandic, 'Breytingin var framkvæmd.', 'The change was applied.'));
            Kind::Rejected:
                exit(Pick(Icelandic, 'Beiðninni var hafnað.', 'The request was rejected.'));
            Kind::Cancelled:
                exit(Pick(Icelandic, 'Beiðnin var afturkölluð. Engu var beitt.', 'The request was cancelled. Nothing was applied.'));
            Kind::Expired:
                exit(Pick(Icelandic, StrSubstNo('Beiðnin rann út %1.', ExpiresAt), StrSubstNo('The request expired at %1.', ExpiresAt)));
            Kind::Changed:
                exit(Pick(Icelandic, 'Ástandið breyttist eftir að beiðnin var undirbúin. Undirbúðu nýja beiðni.', 'The state changed after the request was prepared. Prepare a new request.'));
            Kind::Validated:
                exit(Pick(Icelandic, 'Prufukeyrslan tókst með 1 línum og 0 viðvörunum. Engu var beitt.', 'The dry-run passed with 1 lines and 0 warnings. Nothing was applied.'));
            Kind::BulkSummary:
                exit(Pick(Icelandic, '2 af 3 skrefum framkvæmd, 1 mistókust.', '2 of 3 steps applied, 1 failed.'));
            Kind::M365Expired:
                exit(Pick(Icelandic, StrSubstNo('Beiðnin rann út %1. Notendur gætu hafa breyst; undirbúðu nýja beiðni.', ExpiresAt), StrSubstNo('The request expired at %1. Users may have changed; stage a new request.', ExpiresAt)));
            Kind::M365BeforeError:
                exit(Pick(Icelandic, 'Ekki tókst að lesa fjölda notenda (X count read failed); leiðarvísirinn var ekki opnaður.', 'User counts could not be read (X count read failed); the wizard was not opened.'));
            Kind::M365WizardError:
                exit(Pick(Icelandic, 'Uppfærsluleiðarvísirinn stöðvaðist: X wizard failed. Breytingum fyrir villuna er ekki snúið við; reyndu aftur eða afturkallaðu.', 'The update wizard stopped: X wizard failed. Changes made before the error are not rolled back; apply again or cancel.'));
            Kind::M365AfterError:
                exit(Pick(Icelandic, 'Leiðarvísinum var lokað en ekki tókst að lesa fjölda notenda (X count read failed). Breytingum er ekki snúið við; athugaðu notendur og reyndu aftur eða afturkallaðu.', 'The wizard closed but user counts could not be read (X count read failed). Changes made in the wizard are not rolled back; check users, then apply again or cancel.'));
            Kind::M365NoChange:
                exit(Pick(Icelandic, 'Engin breyting á fjölda notenda fannst; reyndu aftur eða afturkallaðu.', 'No change in user counts was detected; apply again or cancel.'));
            Kind::M365Applied:
                exit(Pick(Icelandic, 'Microsoft 365 leiðarvísinum lauk og fjöldi notenda breyttist.', 'The Microsoft 365 wizard completed and user counts changed.'));
        end;
        Assert.Fail('No expected text for the kind.');
    end;

    local procedure Pick(Icelandic: Boolean; IcelandicText: Text; EnglishText: Text): Text
    begin
        if Icelandic then
            exit(IcelandicText);
        exit(EnglishText);
    end;

    local procedure CreateTestRequest(var Request: Record "CSP Change Request ori")
    var
        Payload: JsonObject;
        ConfirmUrl: Text;
    begin
        Payload.Add('value', 1);
        Request.Get(Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'Result text test', ConfirmUrl));
    end;

    local procedure FlagPayload(Name: Text) Payload: JsonObject
    begin
        Payload.Add(Name, true);
    end;

    local procedure Expire(var Request: Record "CSP Change Request ori")
    begin
        Request."Expires At" := CurrentDateTime() - 60000;
        Request.Modify();
        Request.Get(Request.Id);
    end;

    /// <summary>Inserts a row shaped like one from 28.0.1: a result text and no kind.</summary>
    local procedure InsertRow(var Request: Record "CSP Change Request ori"; ChangeType: Enum "CSP Change Type ori"; Status: Enum "CSP Request Status ori"; StoredText: Text)
    var
        Payload: JsonObject;
        Steps: JsonArray;
    begin
        Clear(Request);
        Request.Init();
        Request.Id := CreateGuid();
        Request.Type := ChangeType;
        Request.Status := Status;
        Request."Target Summary" := 'Result text test';
        Request."Requested By" := CopyStr(UserId(), 1, MaxStrLen(Request."Requested By"));
        Request."Requested At" := CurrentDateTime();
        Request."Expires At" := CurrentDateTime() + 3600000;
        Request."Result Text" := CopyStr(StoredText, 1, MaxStrLen(Request."Result Text"));
        if ChangeType = ChangeType::UserBulk then
            Payload.Add('steps', Steps);
        Request.SetPayload(Payload);
        Request.Insert();
        Request.Get(Request.Id);
    end;

    local procedure SettingsStep(UserSid: Guid; FullName: Text) Result: JsonObject
    var
        Payload: JsonObject;
    begin
        Payload.Add('userSecurityId', Format(UserSid, 0, 4));
        Payload.Add('fullName', FullName);
        Result.Add('changeType', 'UserSettings');
        Result.Add('payload', Payload);
    end;

    local procedure SetFullName(UserSid: Guid; FullName: Text)
    var
        User: Record User;
    begin
        User.Get(UserSid);
        User."Full Name" := CopyStr(FullName, 1, MaxStrLen(User."Full Name"));
        User.Modify();
    end;

    local procedure GetLanguages() Languages: List of [Integer]
    begin
        Languages.Add(1033);
        Languages.Add(1039);
    end;

    local procedure GetBooleans() Values: List of [Boolean]
    begin
        Values.Add(false);
        Values.Add(true);
    end;

    local procedure GetResult(RequestId: Guid; Language: Integer): Text
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", StrSubstNo('{"requestId":"%1"}', LowerCase(Format(RequestId, 0, 4))), Language);
        Assert.IsTrue(Response.Get('resultText', Token), 'Get must answer resultText. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure ListResult(RequestId: Guid; Language: Integer): Text
    var
        Response: JsonObject;
        Requests: JsonToken;
        Entry: JsonToken;
        Token: JsonToken;
    begin
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", StrSubstNo('{"requestedBy":"%1","limit":500}', UserId()), Language);
        Assert.IsTrue(Response.Get('requests', Requests), 'List must answer requests. ' + LastResponse);
        foreach Entry in Requests.AsArray() do begin
            Entry.AsObject().Get('requestId', Token);
            if Token.AsValue().AsText() = LowerCase(Format(RequestId, 0, 4)) then begin
                Entry.AsObject().Get('resultText', Token);
                exit(Token.AsValue().AsText());
            end;
        end;
        Assert.Fail('The List has no entry for the request. ' + CopyStr(LastResponse, 1, 300));
    end;

    local procedure TablesSnapshot(var Request: Record "CSP Change Request ori") Result: Text
    var
        AllRequests: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        RecRef: RecordRef;
    begin
        Result := StrSubstNo('%1|%2|', AllRequests.Count(), Audit.Count()) + Snapshot(Request);
        Audit.SetRange("Request Id", Request.Id);
        if Audit.FindSet() then
            repeat
                RecRef.GetTable(Audit);
                Result += RowText(RecRef);
                RecRef.Close();
            until Audit.Next() = 0;
    end;

    local procedure Snapshot(var Request: Record "CSP Change Request ori"): Text
    var
        Fresh: Record "CSP Change Request ori";
        RecRef: RecordRef;
    begin
        Fresh.Get(Request.Id);
        RecRef.GetTable(Fresh);
        exit(RowText(RecRef));
    end;

    local procedure RowText(var RecRef: RecordRef) Result: Text
    var
        Field: FieldRef;
        Index: Integer;
    begin
        for Index := 1 to RecRef.FieldCount() do begin
            Field := RecRef.FieldIndex(Index);
            if Field.Class() = FieldClass::Normal then
                Result += FieldText(Field);
        end;
        Result += FieldText(RecRef.Field(RecRef.SystemIdNo()));
        Result += FieldText(RecRef.Field(RecRef.SystemCreatedAtNo()));
        Result += FieldText(RecRef.Field(RecRef.SystemCreatedByNo()));
        Result += FieldText(RecRef.Field(RecRef.SystemModifiedAtNo()));
        Result += FieldText(RecRef.Field(RecRef.SystemModifiedByNo()));
    end;

    local procedure FieldText(Field: FieldRef): Text
    var
        TempBlob: Codeunit "Temp Blob";
        Base64Convert: Codeunit "Base64 Convert";
        InStr: InStream;
        Value: Text;
    begin
        if Field.Type() <> FieldType::Blob then
            exit(StrSubstNo('%1=%2|', Field.Name(), Format(Field.Value(), 0, 9)));
        Field.CalcField();
        TempBlob.FromFieldRef(Field);
        if TempBlob.HasValue() then begin
            TempBlob.CreateInStream(InStr);
            Value := Base64Convert.ToBase64(InStr);
        end;
        exit(StrSubstNo('%1=', Field.Name()) + Value + '|');
    end;

    local procedure NewUser(): Guid
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPT189' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
    end;

    local procedure Clock(): DateTime
    begin
        exit(CreateDateTime(20260601D, 120000T));
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
        Elevated: Record "CSP Elevated Access ori";
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Elevated.DeleteAll();
        ElevationMgt.SetClock(Clock());
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := CspRoleTok;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
        State.Reset();
        M365Session.Reset();
        GlobalLanguage(1033);
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; RequestText: Text; LanguageId: Integer): JsonObject
    var
        Request: JsonObject;
    begin
        Request.ReadFrom(RequestText);
        exit(Call(MessageType, Request, LanguageId));
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; RequestJson: JsonObject; LanguageId: Integer) Response: JsonObject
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
        RequestText: Text;
    begin
        RequestJson.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'csp-189-test', '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseBlob, ContentType, ResponseTime, true);
        ResponseBlob.CreateInStream(ResponseStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseStream);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'JSON response. ' + CopyStr(LastResponse, 1, 300));
    end;
}

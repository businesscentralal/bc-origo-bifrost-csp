namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Reflection;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Issue #38: native recording page actions, bilingual Dispatcher contracts, minimal proposals and separately confirmed grants.</summary>
codeunit 98464 "CSP Recording Tst ori"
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
        Roles: List of [Code[20]];
        RequestIds: List of [Guid];
        LastResponse: Text;
        ConfirmTarget: Guid;
        ConfirmRole: Code[20];
        LastAssignedRole: Text;
        LastMessage: Text;
        LastQuestion: Text;
        ConfirmReply: Boolean;

    /// <summary>AC01PrepareGet in language 1033.</summary>
    [Test]
    procedure Scenario_AC01PrepareGet1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyPrepareGet(1033);
        Cleanup();
    end;

    /// <summary>AC01PrepareGet in language 1039.</summary>
    [Test]
    procedure Scenario_AC01PrepareGet1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyPrepareGet(1039);
        Cleanup();
    end;

    /// <summary>AC01NativeRecording in language 1033.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_AC01NativeRecording1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyNativeRecording(1033);
        Cleanup();
    end;

    /// <summary>AC01NativeRecording in language 1039.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_AC01NativeRecording1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyNativeRecording(1039);
        Cleanup();
    end;

    /// <summary>AC01WrongOwner in language 1033.</summary>
    [Test]
    procedure Scenario_AC01WrongOwner1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyWrongOwner(1033);
        Cleanup();
    end;

    /// <summary>AC01WrongOwner in language 1039.</summary>
    [Test]
    procedure Scenario_AC01WrongOwner1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyWrongOwner(1039);
        Cleanup();
    end;

    /// <summary>AC02NarrowCover in language 1033.</summary>
    [Test]
    procedure Scenario_AC02NarrowCover1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyNarrowCover(1033);
        Cleanup();
    end;

    /// <summary>AC02NarrowCover in language 1039.</summary>
    [Test]
    procedure Scenario_AC02NarrowCover1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyNarrowCover(1039);
        Cleanup();
    end;

    /// <summary>AC02FallbackAndUnused in language 1033.</summary>
    [Test]
    procedure Scenario_AC02FallbackAndUnused1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyFallbackAndUnused(1033);
        Cleanup();
    end;

    /// <summary>AC02FallbackAndUnused in language 1039.</summary>
    [Test]
    procedure Scenario_AC02FallbackAndUnused1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyFallbackAndUnused(1039);
        Cleanup();
    end;

    /// <summary>AC02Indirect in language 1033.</summary>
    [Test]
    procedure Scenario_AC02Indirect1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyIndirect(1033);
        Cleanup();
    end;

    /// <summary>AC02Indirect in language 1039.</summary>
    [Test]
    procedure Scenario_AC02Indirect1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyIndirect(1039);
        Cleanup();
    end;

    /// <summary>AC02TwoObjectCover in language 1033.</summary>
    [Test]
    procedure Scenario_AC02TwoObjectCover1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyTwoObjectCover(1033);
        Cleanup();
    end;

    /// <summary>AC02TwoObjectCover in language 1039.</summary>
    [Test]
    procedure Scenario_AC02TwoObjectCover1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyTwoObjectCover(1039);
        Cleanup();
    end;

    /// <summary>AC03ApplyAndRetest in language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('ConfirmationPage,ResultMessage')]
    procedure Scenario_AC03ApplyAndRetest1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyApplyAndRetest(1033);
        Cleanup();
    end;

    /// <summary>AC03ApplyAndRetest in language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('ConfirmationPage,ResultMessage')]
    procedure Scenario_AC03ApplyAndRetest1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyApplyAndRetest(1039);
        Cleanup();
    end;

    /// <summary>AC04NoBroadOrRemoval in language 1033.</summary>
    [Test]
    procedure Scenario_AC04NoBroadOrRemoval1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyNoBroadOrRemoval(1033);
        Cleanup();
    end;

    /// <summary>AC04NoBroadOrRemoval in language 1039.</summary>
    [Test]
    procedure Scenario_AC04NoBroadOrRemoval1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyNoBroadOrRemoval(1039);
        Cleanup();
    end;

    /// <summary>AC05Gate in language 1033.</summary>
    [Test]
    procedure Scenario_AC05Gate1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyGate(1033);
        Cleanup();
    end;

    /// <summary>AC05Gate in language 1039.</summary>
    [Test]
    procedure Scenario_AC05Gate1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyGate(1039);
        Cleanup();
    end;

    /// <summary>AC05Contracts in language 1033.</summary>
    [Test]
    procedure Scenario_AC05Contracts1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyContracts(1033);
        Cleanup();
    end;

    /// <summary>AC05Contracts in language 1039.</summary>
    [Test]
    procedure Scenario_AC05Contracts1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyContracts(1039);
        Cleanup();
    end;

    /// <summary>Help errors chapter per type in language 1033 (PR #60 receipt finding).</summary>
    [Test]
    procedure Scenario_AC05ErrorsPerType1033()
    begin
        // [SCENARIO] Each recording type documents only the refusals it can return, with its own guidance.
        Initialize();
        VerifyErrorsPerType(1033);
        Cleanup();
    end;

    /// <summary>Help errors chapter per type in language 1039 (PR #60 receipt finding).</summary>
    [Test]
    procedure Scenario_AC05ErrorsPerType1039()
    begin
        // [SCENARIO] Each recording type documents only the refusals it can return, with its own guidance.
        Initialize();
        VerifyErrorsPerType(1039);
        Cleanup();
    end;

    /// <summary>InvalidInput in language 1033.</summary>
    [Test]
    procedure Scenario_InvalidInput1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyInvalidInput(1033);
        Cleanup();
    end;

    /// <summary>InvalidInput in language 1039.</summary>
    [Test]
    procedure Scenario_InvalidInput1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyInvalidInput(1039);
        Cleanup();
    end;

    /// <summary>CSP#104 AC08. Replaying the Prepare example with a demo user returns recordingUrl. Language 1033.</summary>
    [Test]
    procedure Scenario_AC08_Recording1033()
    begin
        Initialize();
        VerifyPublishedRecording(1033);
        Cleanup();
    end;

    /// <summary>CSP#104 AC08. Replaying the Prepare example with a demo user returns recordingUrl. Language 1039.</summary>
    [Test]
    procedure Scenario_AC08_Recording1039()
    begin
        Initialize();
        VerifyPublishedRecording(1039);
        Cleanup();
    end;

    /// <summary>TaskBounds in language 1033.</summary>
    [Test]
    procedure Scenario_TaskBounds1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyTaskBounds(1033);
        Cleanup();
    end;

    /// <summary>TaskBounds in language 1039.</summary>
    [Test]
    procedure Scenario_TaskBounds1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyTaskBounds(1039);
        Cleanup();
    end;

    /// <summary>InvalidRecordingState in language 1033.</summary>
    [Test]
    procedure Scenario_InvalidRecordingState1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyInvalidRecordingState(1033);
        Cleanup();
    end;

    /// <summary>InvalidRecordingState in language 1039.</summary>
    [Test]
    procedure Scenario_InvalidRecordingState1039()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyInvalidRecordingState(1039);
        Cleanup();
    end;

    /// <summary>Two sets can supply separate missing rights on the same object (1033).</summary>
    [Test]
    procedure Scenario_AC02SplitRights1033()
    begin
        Initialize();
        VerifySplitRights(1033);
        Cleanup();
    end;

    /// <summary>Two sets can supply separate missing rights on the same object (1039).</summary>
    [Test]
    procedure Scenario_AC02SplitRights1039()
    begin
        Initialize();
        VerifySplitRights(1039);
        Cleanup();
    end;

    /// <summary>The response help of Prepare and Get lists exactly the fields of the answers (1033).</summary>
    [Test]
    procedure Scenario_ResponseHelpPrepareGet1033()
    begin
        // [SCENARIO CSP#164] The response help of Prepare and Get lists exactly the fields of the answers.
        Initialize();
        VerifyPrepareGetResponseHelp(1033);
        Cleanup();
    end;

    /// <summary>The response help of Prepare and Get lists exactly the fields of the answers (1039).</summary>
    [Test]
    procedure Scenario_ResponseHelpPrepareGet1039()
    begin
        // [SCENARIO CSP#164] The response help of Prepare and Get lists exactly the fields of the answers.
        Initialize();
        VerifyPrepareGetResponseHelp(1039);
        Cleanup();
    end;

    /// <summary>The response help of Analyse lists exactly the fields of the answer, at every level (1033).</summary>
    [Test]
    procedure Scenario_ResponseHelpAnalyse1033()
    begin
        // [SCENARIO CSP#164] The response help of Analyse lists exactly the fields of the answer, at every level.
        Initialize();
        VerifyAnalyseResponseHelp(1033);
        Cleanup();
    end;

    /// <summary>The response help of Analyse lists exactly the fields of the answer, at every level (1039).</summary>
    [Test]
    procedure Scenario_ResponseHelpAnalyse1039()
    begin
        // [SCENARIO CSP#164] The response help of Analyse lists exactly the fields of the answer, at every level.
        Initialize();
        VerifyAnalyseResponseHelp(1039);
        Cleanup();
    end;

    /// <summary>The examples send JSON objects and show recordingId without nextStep (1033).</summary>
    [Test]
    procedure Scenario_ExampleShapes1033()
    begin
        // [SCENARIO CSP#164] The examples send JSON objects and show recordingId without nextStep.
        Initialize();
        VerifyExampleShapes(1033);
        Cleanup();
    end;

    /// <summary>The examples send JSON objects and show recordingId without nextStep (1039).</summary>
    [Test]
    procedure Scenario_ExampleShapes1039()
    begin
        // [SCENARIO CSP#164] The examples send JSON objects and show recordingId without nextStep.
        Initialize();
        VerifyExampleShapes(1039);
        Cleanup();
    end;

    /// <summary>The recorded permissions name each object type in English, on the recording page and on the list itself.</summary>
    [Test]
    procedure Scenario_ObjectTypeNames1033()
    begin
        Initialize();
        VerifyObjectTypeNames(1033, 'Table Data,Table,2,Report,4,Codeunit,XMLport,MenuSuite,Page,Query,System');
        Cleanup();
    end;

    /// <summary>The recorded permissions name each object type in Icelandic, on the recording page and on the list itself.</summary>
    [Test]
    procedure Scenario_ObjectTypeNames1039()
    begin
        Initialize();
        VerifyObjectTypeNames(1039, 'Töflugögn,Tafla,2,Skýrsla,4,Kóðaeining,XMLport,MenuSuite,Síða,Fyrirspurn,Kerfi');
        Cleanup();
    end;

    /// <summary>A type number the app does not know is shown as the number, never blank.</summary>
    [Test]
    procedure Scenario_ObjectTypeUnknownNumber()
    var
        Recording: Record "CSP Recording ori";
        RecordingPage: TestPage "CSP Recording ori";
    begin
        Initialize();
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        AddTypedEntry(Recording.Id, 11, Page::"CSP Recording ori");
        AddTypedEntry(Recording.Id, 99, Page::"CSP Recording ori");
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        RecordingPage.Entries.Last();
        Assert.AreEqual('99', RecordingPage.Entries."Object Type".Value(), 'Type 99 has no name and shows its number.');
        RecordingPage.Entries.Previous();
        Assert.AreEqual('11', RecordingPage.Entries."Object Type".Value(), 'The first number after the known types shows its number.');
        RecordingPage.Close();
        Cleanup();
    end;

    /// <summary>A user with only the recording permission set sees the names in their own recording.</summary>
    [Test]
    procedure Scenario_ObjectTypeNames_RecorderSetOnly()
    var
        Recording: Record "CSP Recording ori";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        Initialize();
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        Recording."User Security ID" := UserSecurityId();
        Recording.Modify();
        AddTypedEntry(Recording.Id, 8, Page::"CSP Recording ori");
        PreviousLanguage := GlobalLanguage(1033);
        PermissionsMock.Set('BIFROST CSPRec ori');
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        RecordingPage.Entries.First();
        Assert.AreEqual('Table Data', RecordingPage.Entries."Object Type".Value(), 'The owner sees the name of type 0.');
        RecordingPage.Entries.Last();
        Assert.AreEqual('Page', RecordingPage.Entries."Object Type".Value(), 'The owner sees the name of type 8.');
        RecordingPage.Close();
        PermissionsMock.Set('SUPER');
        GlobalLanguage(PreviousLanguage);
        Cleanup();
    end;

    /// <summary>The message types still return the object type as a number (1033).</summary>
    [Test]
    procedure Scenario_ObjectTypeNumberInMessages1033()
    begin
        Initialize();
        VerifyObjectTypeNumbers(1033);
        Cleanup();
    end;

    /// <summary>The message types still return the object type as a number (1039).</summary>
    [Test]
    procedure Scenario_ObjectTypeNumberInMessages1039()
    begin
        Initialize();
        VerifyObjectTypeNumbers(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: a failed save keeps the captured entries, and a second Stop saves the same entries. Language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_StopRetryAfterFailedSave1033()
    begin
        // [SCENARIO] CSP#185: a failed save keeps the captured entries, and a second Stop saves the same entries.
        Initialize();
        VerifyStopRetry(1033);
        Cleanup();
    end;

    /// <summary>CSP#185: a failed save keeps the captured entries, and a second Stop saves the same entries. Language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_StopRetryAfterFailedSave1039()
    begin
        // [SCENARIO] CSP#185: a failed save keeps the captured entries, and a second Stop saves the same entries.
        Initialize();
        VerifyStopRetry(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: a recording of more than 2000 objects is refused and frees the session. Language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_StopTooManyObjects1033()
    begin
        // [SCENARIO] CSP#185: a recording of more than 2000 objects is refused and frees the session.
        Initialize();
        VerifyTooManyObjects(1033);
        Cleanup();
    end;

    /// <summary>CSP#185: a recording of more than 2000 objects is refused and frees the session. Language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_StopTooManyObjects1039()
    begin
        // [SCENARIO] CSP#185: a recording of more than 2000 objects is refused and frees the session.
        Initialize();
        VerifyTooManyObjects(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: the proposal uses the preferred ID only when it is free. Language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_PreferredRoleId1033()
    begin
        // [SCENARIO] CSP#185: the proposal uses the preferred ID only when it is free.
        Initialize();
        VerifyPreferredRoleId(1033);
        Cleanup();
    end;

    /// <summary>CSP#185: the proposal uses the preferred ID only when it is free. Language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_PreferredRoleId1039()
    begin
        // [SCENARIO] CSP#185: the proposal uses the preferred ID only when it is free.
        Initialize();
        VerifyPreferredRoleId(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: a recording with a draft set from 28.0.1 is analysed and applied, and the draft set is unchanged. Language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('ConfirmationPage,ResultMessage')]
    procedure Scenario_OldDraftKept1033()
    begin
        // [SCENARIO] CSP#185: a recording with a draft set from 28.0.1 is analysed and applied, and the draft set is unchanged.
        Initialize();
        VerifyOldDraftKept(1033);
        Cleanup();
    end;

    /// <summary>CSP#185: a recording with a draft set from 28.0.1 is analysed and applied, and the draft set is unchanged. Language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('ConfirmationPage,ResultMessage')]
    procedure Scenario_OldDraftKept1039()
    begin
        // [SCENARIO] CSP#185: a recording with a draft set from 28.0.1 is analysed and applied, and the draft set is unchanged.
        Initialize();
        VerifyOldDraftKept(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: Apply refuses when the approved ID is taken after the proposal. Language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('ConfirmationPageIdTaken,ResultMessage')]
    procedure Scenario_RoleIdTakenBeforeApply1033()
    begin
        // [SCENARIO] CSP#185: Apply refuses when the approved ID is taken after the proposal.
        Initialize();
        VerifyRoleIdTaken(1033);
        Cleanup();
    end;

    /// <summary>CSP#185: Apply refuses when the approved ID is taken after the proposal. Language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    [HandlerFunctions('ConfirmationPageIdTaken,ResultMessage')]
    procedure Scenario_RoleIdTakenBeforeApply1039()
    begin
        // [SCENARIO] CSP#185: Apply refuses when the approved ID is taken after the proposal.
        Initialize();
        VerifyRoleIdTaken(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: captions and help do not describe a draft permission set. Language 1033.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_NoDraftTexts1033()
    begin
        // [SCENARIO] CSP#185: captions and help do not describe a draft permission set.
        Initialize();
        VerifyNoDraftTexts(1033);
        Cleanup();
    end;

    /// <summary>CSP#185: captions and help do not describe a draft permission set. Language 1039.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_NoDraftTexts1039()
    begin
        // [SCENARIO] CSP#185: captions and help do not describe a draft permission set.
        Initialize();
        VerifyNoDraftTexts(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: an ordinary user sees the entries of their own recording only. Language 1033.</summary>
    [Test]
    procedure Scenario_OwnerSeesEntries1033()
    begin
        // [SCENARIO] CSP#185: the entries part opens for the recorded user, and other recordings stay hidden.
        Initialize();
        VerifyOwnerSeesEntries(1033);
        Cleanup();
    end;

    /// <summary>CSP#185: an ordinary user sees the entries of their own recording only. Language 1039.</summary>
    [Test]
    procedure Scenario_OwnerSeesEntries1039()
    begin
        // [SCENARIO] CSP#185: the entries part opens for the recorded user, and other recordings stay hidden.
        Initialize();
        VerifyOwnerSeesEntries(1039);
        Cleanup();
    end;

    /// <summary>CSP#185: the recording role reads permission sets and permissions but cannot create them.</summary>
    [Test]
    procedure Scenario_RecordingRoleRights()
    var
        Expanded: Record "Expanded Permission";
        TableId: Integer;
    begin
        // [SCENARIO] CSP#185: BIFROST CSPRec ori has read and no other right on the three security tables.
        Initialize();
        Expanded.SetRange("Role ID", 'BIFROST CSPRec ori');
        Expanded.SetRange("Object Type", Expanded."Object Type"::"Table Data");
        foreach TableId in SecurityTables() do begin
            Expanded.SetRange("Object ID", TableId);
            Assert.IsTrue(Expanded.FindFirst(), 'The recording page needs read on table ' + Format(TableId));
            Assert.AreNotEqual(0, Expanded."Read Permission", 'Read on table ' + Format(TableId));
            Assert.AreEqual(0, Expanded."Insert Permission" + Expanded."Modify Permission" + Expanded."Delete Permission", 'Only read on table ' + Format(TableId));
        end;
        Cleanup();
    end;

    /// <summary>CSP#185: a user with the recording role and the sign-in role starts and stops a recording.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_StopWithRecordingRole()
    var
        Recording: Record "CSP Recording ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
        EntriesPage: TestPage "CSP Recording Entries ori";
        PartHasEntries: Boolean;
        ListHasEntries: Boolean;
    begin
        // [SCENARIO] CSP#185: Start and Stop work with BIFROST CSPRec ori and LOGIN, without a right to create permission sets.
        Initialize();
        PrepareOwnRecording(Recording, 1033);
        PermissionsMock.SetExactPermissionSet('BIFROST CSPRec ori');
        PermissionsMock.Assign('LOGIN');
        Mgt.Start(Recording);
        Mgt.Stop(Recording);
        // The owner filter of the recorded entries must work with the recording role, for a user without a CSP role.
        GateSession.Set(TargetUser."User Security ID");
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        PartHasEntries := RecordingPage.Entries.First();
        RecordingPage.Close();
        EntriesPage.OpenView();
        ListHasEntries := EntriesPage.First();
        EntriesPage.Close();
        GateSession.UseSignedInUser();
        PermissionsMock.Set('SUPER');
        Assert.IsTrue(PartHasEntries, 'The restricted owner sees the recorded entries.');
        Assert.IsTrue(ListHasEntries, 'The restricted owner sees the recorded entries in the list.');
        Recording.Get(Recording.Id);
        Assert.AreEqual(Recording.Status::Recorded, Recording.Status, 'The restricted user completes the recording.');
        Cleanup();
    end;

    /// <summary>CSP#186: a running recording is found again without a link, and Stop saves its entries. Language 1033.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_SearchReturnsToRecording1033()
    begin
        // [SCENARIO] CSP#186: a running recording is found again without a link, and Stop saves its entries.
        Initialize();
        VerifySearchReturnsToRecording(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: a running recording is found again without a link, and Stop saves its entries. Language 1039.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_SearchReturnsToRecording1039()
    begin
        // [SCENARIO] CSP#186: a running recording is found again without a link, and Stop saves its entries.
        Initialize();
        VerifySearchReturnsToRecording(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: a cancelled question changes nothing; Discard drops the capture and the next Start works in the same session. Language 1033.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage,DiscardQuestion')]
    procedure Scenario_DiscardInRecordingSession1033()
    begin
        // [SCENARIO] CSP#186: a cancelled question changes nothing; Discard drops the capture and the next Start works in the same session.
        Initialize();
        VerifyDiscardInRecordingSession(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: a cancelled question changes nothing; Discard drops the capture and the next Start works in the same session. Language 1039.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage,DiscardQuestion')]
    procedure Scenario_DiscardInRecordingSession1039()
    begin
        // [SCENARIO] CSP#186: a cancelled question changes nothing; Discard drops the capture and the next Start works in the same session.
        Initialize();
        VerifyDiscardInRecordingSession(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: a recording that this session does not hold, also from 28.0.1, offers only Discard. Language 1033.</summary>
    [Test]
    [HandlerFunctions('DiscardQuestion')]
    procedure Scenario_DiscardFromOtherSession1033()
    begin
        // [SCENARIO] CSP#186: a recording that this session does not hold, also from 28.0.1, offers only Discard.
        Initialize();
        VerifyDiscardFromOtherSession(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: a recording that this session does not hold, also from 28.0.1, offers only Discard. Language 1039.</summary>
    [Test]
    [HandlerFunctions('DiscardQuestion')]
    procedure Scenario_DiscardFromOtherSession1039()
    begin
        // [SCENARIO] CSP#186: a recording that this session does not hold, also from 28.0.1, offers only Discard.
        Initialize();
        VerifyDiscardFromOtherSession(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: Stop, Start and opening the page release a recording that was discarded in another session. Language 1033.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_StopAfterDiscardElsewhere1033()
    begin
        // [SCENARIO] CSP#186: Stop, Start and opening the page release a recording that was discarded in another session.
        Initialize();
        VerifyStopAfterDiscardElsewhere(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: Stop, Start and opening the page release a recording that was discarded in another session. Language 1039.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage')]
    procedure Scenario_StopAfterDiscardElsewhere1039()
    begin
        // [SCENARIO] CSP#186: Stop, Start and opening the page release a recording that was discarded in another session.
        Initialize();
        VerifyStopAfterDiscardElsewhere(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: a CSP user discards the recording of another user in every open state, a third user cannot see or discard it. Language 1033.</summary>
    [Test]
    [HandlerFunctions('DiscardQuestion')]
    procedure Scenario_DiscardRights1033()
    begin
        // [SCENARIO] CSP#186: a CSP user discards the recording of another user in every open state, a third user cannot see or discard it.
        Initialize();
        VerifyDiscardRights(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: a CSP user discards the recording of another user in every open state, a third user cannot see or discard it. Language 1039.</summary>
    [Test]
    [HandlerFunctions('DiscardQuestion')]
    procedure Scenario_DiscardRights1039()
    begin
        // [SCENARIO] CSP#186: a CSP user discards the recording of another user in every open state, a third user cannot see or discard it.
        Initialize();
        VerifyDiscardRights(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: the page opens on the own running recording, the own newest, the newest of all, or empty with disabled actions. Language 1033.</summary>
    [Test]
    procedure Scenario_PageOpensOn1033()
    begin
        // [SCENARIO] CSP#186: the page opens on the own running recording, the own newest, the newest of all, or empty with disabled actions.
        Initialize();
        VerifyPageOpensOn(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: the page opens on the own running recording, the own newest, the newest of all, or empty with disabled actions. Language 1039.</summary>
    [Test]
    procedure Scenario_PageOpensOn1039()
    begin
        // [SCENARIO] CSP#186: the page opens on the own running recording, the own newest, the newest of all, or empty with disabled actions.
        Initialize();
        VerifyPageOpensOn(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: a page opened with a filter shows that recording, also while another recording runs. Language 1033.</summary>
    [Test]
    procedure Scenario_PageKeepsLink1033()
    begin
        // [SCENARIO] CSP#186: a page opened with a filter shows that recording, also while another recording runs.
        Initialize();
        VerifyPageKeepsLink(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: a page opened with a filter shows that recording, also while another recording runs. Language 1039.</summary>
    [Test]
    procedure Scenario_PageKeepsLink1039()
    begin
        // [SCENARIO] CSP#186: a page opened with a filter shows that recording, also while another recording runs.
        Initialize();
        VerifyPageKeepsLink(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: the recorded user discards from another company, but cannot start there. Language 1033.</summary>
    [Test]
    procedure Scenario_DiscardOtherCompany1033()
    begin
        // [SCENARIO] CSP#186: the recorded user discards from another company, but cannot start there.
        Initialize();
        VerifyDiscardOtherCompany(1033);
        Cleanup();
    end;

    /// <summary>CSP#186: the recorded user discards from another company, but cannot start there. Language 1039.</summary>
    [Test]
    procedure Scenario_DiscardOtherCompany1039()
    begin
        // [SCENARIO] CSP#186: the recorded user discards from another company, but cannot start there.
        Initialize();
        VerifyDiscardOtherCompany(1039);
        Cleanup();
    end;

    /// <summary>CSP#186: the recording role is enough to open the page, see the user name and discard the own running recording.</summary>
    [Test]
    [HandlerFunctions('RecordingMessage,DiscardQuestion')]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_DiscardWithRecordingRole()
    var
        Recording: Record "CSP Recording ori";
        OtherRecording: Record "CSP Recording ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
        ShownUser: Text;
        OtherRefused: Boolean;
    begin
        // [GIVEN] An own recording and one of another user, and a user with only BIFROST CSPRec ori and LOGIN.
        Initialize();
        PrepareOwnRecording(Recording, 1033);
        SeedState(OtherRecording, TargetUser."User Security ID", OtherRecording.Status::Recording);
        PermissionsMock.SetExactPermissionSet('BIFROST CSPRec ori');
        PermissionsMock.Assign('LOGIN');
        GateSession.Set(TargetUser."User Security ID");

        // [WHEN] The user starts and discards on the page. The other recording cannot be discarded.
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        ShownUser := RecordingPage.RecordedUser.Value();
        RecordingPage.StartRecording.Invoke();
        ConfirmReply := true;
        RecordingPage.DiscardRecording.Invoke();
        RecordingPage.Close();
        Commit();
        asserterror Mgt.Discard(OtherRecording);
        OtherRefused := GetLastErrorText().Contains('CSP');
        GateSession.UseSignedInUser();
        PermissionsMock.Set('SUPER');

        // [THEN] Only the own recording is discarded.
        Assert.AreEqual(UserId(), ShownUser, 'The recording role shows the user name.');
        Assert.IsTrue(OtherRefused, 'The refusal is about the CSP role: ' + GetLastErrorText());
        AssertState(Recording, Recording.Status::Discarded);
        AssertState(OtherRecording, OtherRecording.Status::Recording);
        Cleanup();
    end;

    /// <summary>CSP#186: BIFROST CSP ori is enough to discard the recording of another user.</summary>
    [Test]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure Scenario_DiscardWithCspRole()
    var
        Recording: Record "CSP Recording ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        ShownUser: Text;
    begin
        // [SCENARIO] CSP#186: a user with BIFROST CSP ori, without SUPER, discards the running recording of another user.
        Initialize();
        SeedState(Recording, TargetUser."User Security ID", Recording.Status::Recording);
        PermissionsMock.SetExactPermissionSet('BIFROST CSP ori');
        PermissionsMock.Assign('LOGIN');
        ShownUser := Mgt.RecordedUserName(Recording);
        Mgt.Discard(Recording);
        PermissionsMock.Set('SUPER');
        Assert.AreEqual(TargetUser."User Name", ShownUser, 'The CSP role shows the user name.');
        AssertState(Recording, Recording.Status::Discarded);
        Cleanup();
    end;

    /// <summary>CSP#186: a discarded recording cannot be discarded again, and the page does not offer it.</summary>
    [Test]
    procedure Scenario_DiscardTwice()
    var
        Recording: Record "CSP Recording ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
    begin
        // [SCENARIO] CSP#186: Discard is refused in the state discarded.
        Initialize();
        SeedState(Recording, UserSecurityId(), Recording.Status::Discarded);
        OpenRecordingPage(RecordingPage, Recording);
        AssertActions(RecordingPage, false, false, false, false);
        RecordingPage.Close();
        Commit();
        asserterror Mgt.Discard(Recording);
        AssertState(Recording, Recording.Status::Discarded);
        Cleanup();
    end;

    local procedure VerifyObjectTypeNames(LanguageId: Integer; ExpectedNames: Text)
    var
        Recording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        RecordingPage: TestPage "CSP Recording ori";
        EntriesPage: TestPage "CSP Recording Entries ori";
        Names: List of [Text];
        TypeNo: Integer;
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A completed recording whose rows were stored directly, as before this change
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        for TypeNo := 1 to 10 do
            AddTypedEntry(Recording.Id, TypeNo, Page::"CSP Recording ori");
        Names := ExpectedNames.Split(',');
        PreviousLanguage := GlobalLanguage(LanguageId);
        // [WHEN] The recording page and the list are opened
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        EntriesPage.OpenView();
        // [THEN] Every row shows the name of its type, in key order
        RecordingPage.Entries.First();
        for TypeNo := 0 to 10 do begin
            Assert.AreEqual(Names.Get(TypeNo + 1), RecordingPage.Entries."Object Type".Value(), StrSubstNo('Part, type %1.', TypeNo));
            Entry.SetRange("Recording ID", Recording.Id);
            Entry.SetRange("Object Type", TypeNo);
            Entry.FindFirst();
            EntriesPage.GoToRecord(Entry);
            Assert.AreEqual(Names.Get(TypeNo + 1), EntriesPage."Object Type".Value(), StrSubstNo('List, type %1.', TypeNo));
            Assert.AreEqual(TypeNo < 10, RecordingPage.Entries.Next(), 'The part has one row for each type.');
        end;
        EntriesPage.Close();
        RecordingPage.Close();
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifyObjectTypeNumbers(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        AddTypedEntry(Recording.Id, 8, Page::"CSP Recording ori");
        Request.Add('recordingId', Format(Recording.Id, 0, 4));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        AssertObjectTypeNumbers(Response.GetArray('entries'));
        Response := Analyse(Recording, LanguageId);
        AssertObjectTypeNumbers(Response.GetArray('missing'));
    end;

    local procedure AssertObjectTypeNumbers(Rows: JsonArray)
    var
        RowToken: JsonToken;
        TypeToken: JsonToken;
        TypeText: Text;
        Found: List of [Text];
    begin
        foreach RowToken in Rows do begin
            RowToken.AsObject().Get('objectType', TypeToken);
            TypeToken.WriteTo(TypeText);
            Found.Add(TypeText);
        end;
        Assert.AreEqual(2, Found.Count(), LastResponse);
        Assert.IsTrue(Found.Contains('0') and Found.Contains('8'), 'objectType is a JSON number. ' + LastResponse);
    end;

    local procedure AddTypedEntry(RecordingId: Guid; TypeNo: Integer; ObjectId: Integer)
    var
        Entry: Record "CSP Recording Entry ori";
    begin
        Entry."Recording ID" := RecordingId;
        Entry."Object Type" := TypeNo;
        Entry."Object ID" := ObjectId;
        Entry."Execute Permission" := 1;
        Entry.Insert();
    end;

    local procedure VerifySplitRights(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        Response: JsonObject;
    begin
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        Entry.Get(Recording.Id, 0, Database::"XREC Standard Tst ori");
        Entry."Insert Permission" := 1;
        Entry.Modify();
        Response := Analyse(Recording, LanguageId);
        Assert.AreEqual(2, Response.GetArray('missing').Count(), 'Both distinct object rights are missing.');
        Assert.AreEqual(2, Response.GetArray('standardCover').Count(), 'Read and insert sets together form the cover.');
        Assert.AreEqual(0, Response.GetArray('fallbackPermissions').Count(), 'A two-set cover avoids a custom set.');
    end;

    local procedure VerifyPrepareGet(LanguageId: Integer)
    var
        Assignment: Record "Access Control";
        TenantSet: Record "Tenant Permission Set";
        Response: JsonObject;
        Request: JsonObject;
        RecordingId: Guid;
        BeforeAssignments: Integer;
        BeforeSets: Integer;
    begin
        BeforeAssignments := Assignment.Count();
        BeforeSets := TenantSet.Count();
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", PrepareInput('X task'), LanguageId);
        Assert.AreEqual('requested', Response.GetText('state'), LastResponse);
        Assert.IsTrue(Response.GetText('draftRoleId').StartsWith('CSP-'), 'The preferred ID follows the CSP-user-date naming convention.');
        Assert.IsTrue(StrLen(Response.GetText('draftRoleId')) <= 20, 'Native Role ID limit.');
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        Assert.IsTrue(Response.GetText('recordingUrl').Contains('page=73741180'), 'The response links to the recording page.');
        Assert.IsTrue(UpperCase(Response.GetText('recordingUrl')).Contains(UpperCase(Format(RecordingId, 0, 4))), 'The deep link is filtered to the requested recording.');
        Request.Add('recordingId', Response.GetText('recordingId'));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.AreEqual(0, Response.GetArray('entries').Count(), 'A new request has no recording yet.');
        Assert.AreEqual(BeforeAssignments, Assignment.Count(), 'Prepare/Get never assign anything.');
        Assert.AreEqual(BeforeSets, TenantSet.Count(), 'Prepare does not create a permission set.');
    end;

    local procedure VerifyNativeRecording(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        Fixture: Record "XREC Standard Tst ori";
        Assignment: Record "Access Control";
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
        RecordingPage: TestPage "CSP Recording ori";
        Request: JsonObject;
        Response: JsonObject;
        RecordingId: Guid;
        PreviousLanguage: Integer;
        BeforeSets: Integer;
        BeforePermissions: Integer;
    begin
        BeforeSets := TenantSet.Count();
        BeforePermissions := Permission.Count();
        Request.Add('userSecurityId', Format(UserSecurityId(), 0, 4));
        Request.Add('task', 'X open recording fixture');
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        Recording.Get(RecordingId);
        if not Fixture.Get(1) then begin
            Fixture."Entry No." := 1;
            Fixture.Insert();
        end;
        PreviousLanguage := GlobalLanguage(LanguageId);
        PermissionsMock.Stop();
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        RecordingPage.StartRecording.Invoke();
        Fixture.Get(1);
        RecordingPage.StopRecording.Invoke();
        RecordingPage.Close();
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        GlobalLanguage(PreviousLanguage);
        Recording.Get(RecordingId);
        Assert.AreEqual(Recording.Status::Recorded, Recording.Status, 'The native page action completes the recording.');
        Assert.IsTrue(Entry.Get(Recording.Id, 0, Database::"XREC Standard Tst ori"), 'Native recorder observed the fixture read.');
        Assert.AreEqual(1, Entry."Read Permission", 'Direct read is preserved.');
        Assert.AreEqual(BeforeSets, TenantSet.Count(), 'Stop creates no tenant permission set.');
        Assert.AreEqual(BeforePermissions, Permission.Count(), 'Stop creates no tenant permission.');
        Assignment.SetRange("Role ID", Recording."Draft Role ID");
        Assert.IsTrue(Assignment.IsEmpty(), 'Recording assigns nothing.');
        Clear(Request);
        Request.Add('recordingId', Format(Recording.Id, 0, 4));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.IsTrue(Response.GetArray('entries').Count() > 0, 'Get exposes native recorded entries.');
        Fixture.Delete();
    end;

    local procedure VerifyOwnerSeesEntries(LanguageId: Integer)
    var
        OwnRecording: Record "CSP Recording ori";
        OtherRecording: Record "CSP Recording ori";
        LaterRecording: Record "CSP Recording ori";
        OtherEntry: Record "CSP Recording Entry ori";
        VisibleEntry: Record "CSP Recording Entry ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
        EntriesPage: TestPage "CSP Recording Entries ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] One recording of the signed-in user and one of another user. The signed-in user has no CSP role.
        SeedRecording(OwnRecording, Database::"XREC Standard Tst ori", 1);
        OwnRecording."User Security ID" := UserSecurityId();
        OwnRecording.Modify();
        SeedRecording(OtherRecording, Database::"XREC Second Tst ori", 1);
        GateSession.Set(TargetUser."User Security ID");
        PreviousLanguage := GlobalLanguage(LanguageId);

        // [WHEN] The user opens the own recording. [THEN] The part shows its entry.
        OpenRecordingPage(RecordingPage, OwnRecording);
        Assert.IsTrue(RecordingPage.Entries.First(), 'The owner sees the recorded entries.');
        Assert.AreEqual(Database::"XREC Standard Tst ori", RecordingPage.Entries."Object ID".AsInteger(), 'The entry of the own recording.');
        RecordingPage.Close();

        // [WHEN] The user opens the list directly. [THEN] The entry of the other user is not there.
        OtherEntry.Get(OtherRecording.Id, 0, Database::"XREC Second Tst ori");
        EntriesPage.OpenView();
        Assert.IsFalse(EntriesPage.GoToRecord(OtherEntry), 'Entries of another user stay hidden.');
        EntriesPage.Close();

        // [WHEN] The user gets a recording after the filter is set. [THEN] Its entry is visible and the other user's is not.
        Mgt.FilterVisibleEntries(VisibleEntry);
        SeedRecording(LaterRecording, Database::"XREC Standard Tst ori", 1);
        LaterRecording."User Security ID" := UserSecurityId();
        LaterRecording.Modify();
        VisibleEntry.SetRange("Recording ID", LaterRecording.Id);
        Assert.RecordIsNotEmpty(VisibleEntry);
        VisibleEntry.SetRange("Recording ID", OtherRecording.Id);
        Assert.RecordIsEmpty(VisibleEntry);
        GlobalLanguage(PreviousLanguage);
        GateSession.UseSignedInUser();
    end;

    local procedure SecurityTables() Tables: List of [Integer]
    begin
        Tables.Add(Database::"Tenant Permission Set");
        Tables.Add(Database::"Tenant Permission");
        Tables.Add(Database::"Access Control");
    end;

    local procedure PrepareOwnRecording(var Recording: Record "CSP Recording ori"; LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        RecordingId: Guid;
    begin
        Request.Add('userSecurityId', Format(UserSecurityId(), 0, 4));
        Request.Add('task', 'X own recording');
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        Recording.Get(RecordingId);
    end;

    local procedure OpenRecordingPage(var RecordingPage: TestPage "CSP Recording ori"; Recording: Record "CSP Recording ori")
    begin
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
    end;

    local procedure VerifyStopRetry(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        OtherRecording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        Fixture: Record "XREC Standard Tst ori";
        LateFixture: Record "XREC Second Tst ori";
        SaveFailure: Codeunit "XREC Save Failure ori";
        RecordingPage: TestPage "CSP Recording ori";
        OtherPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A started recording that has seen one fixture table, and a save that fails after the first entry.
        PrepareOwnRecording(Recording, LanguageId);
        PrepareOwnRecording(OtherRecording, LanguageId);
        // The native recorder observes a read only when the table has a row.
        if not Fixture.Get(1) then begin
            Fixture."Entry No." := 1;
            Fixture.Insert();
        end;
        if not LateFixture.Get(1) then begin
            LateFixture."Entry No." := 1;
            LateFixture.Insert();
        end;
        PreviousLanguage := GlobalLanguage(LanguageId);
        PermissionsMock.Stop();
        OpenRecordingPage(RecordingPage, Recording);
        RecordingPage.StartRecording.Invoke();
        Commit();
        Fixture.Get(1);
        BindSubscription(SaveFailure);

        // [WHEN] The user stops. [THEN] The save fails, no entry is left and the state is still recording.
        asserterror RecordingPage.StopRecording.Invoke();
        Assert.ExpectedError('XREC simulated save failure');
        UnbindSubscription(SaveFailure);
        Assert.AreEqual(1, SaveFailure.InsertedRows(), 'The save failed after the first entry was inserted.');
        Entry.SetRange("Recording ID", Recording.Id);
        Assert.IsTrue(Entry.IsEmpty(), 'The failed save leaves no entries.');
        Recording.Get(Recording.Id);
        Assert.AreEqual(Recording.Status::Recording, Recording.Status, 'The failed save leaves the state recording.');

        // [THEN] Another recording cannot start while the captured entries wait.
        OpenRecordingPage(OtherPage, OtherRecording);
        asserterror OtherPage.StartRecording.Invoke();
        OtherPage.Close();
        OtherRecording.Get(OtherRecording.Id);
        Assert.AreEqual(OtherRecording.Status::Requested, OtherRecording.Status, 'The waiting entries block a new recording.');

        // [WHEN] The user reads another table and stops again. [THEN] Exactly the entries of the first capture are saved.
        LateFixture.Get(1);
        RecordingPage.StopRecording.Invoke();
        RecordingPage.Close();
        Recording.Get(Recording.Id);
        Assert.AreEqual(Recording.Status::Recorded, Recording.Status, 'The second Stop completes the recording.');
        Assert.AreEqual(Recording."Entry Count", Entry.Count(), 'Every captured entry is saved once.');
        Assert.IsTrue(Entry.Get(Recording.Id, 0, Database::"XREC Standard Tst ori"), 'The capture before the failure is saved.');
        Assert.IsFalse(Entry.Get(Recording.Id, 0, Database::"XREC Second Tst ori"), 'The second Stop does not capture again.');

        // [THEN] The session is free for the next recording, which starts without the old entries.
        StartAndStop(OtherRecording);
        Assert.IsFalse(Entry.Get(OtherRecording.Id, 0, Database::"XREC Standard Tst ori"), 'The old entries are released.');
        RestoreMock(PreviousLanguage);
        Fixture.Delete();
        LateFixture.Delete();
    end;

    local procedure StartAndStop(var Recording: Record "CSP Recording ori")
    var
        RecordingPage: TestPage "CSP Recording ori";
    begin
        OpenRecordingPage(RecordingPage, Recording);
        RecordingPage.StartRecording.Invoke();
        RecordingPage.StopRecording.Invoke();
        RecordingPage.Close();
        Recording.Get(Recording.Id);
        Assert.AreEqual(Recording.Status::Recorded, Recording.Status, 'A new recording works in the same session.');
    end;

    local procedure RestoreMock(PreviousLanguage: Integer)
    begin
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifyTooManyObjects(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        NextRecording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        TableMetadata: Record "Table Metadata";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
        Opened: Integer;
    begin
        // [GIVEN] A recording that touches more than 2000 tables.
        PrepareOwnRecording(Recording, LanguageId);
        PrepareOwnRecording(NextRecording, LanguageId);
        PreviousLanguage := GlobalLanguage(LanguageId);
        PermissionsMock.Stop();
        OpenRecordingPage(RecordingPage, Recording);
        RecordingPage.StartRecording.Invoke();
        Commit();
        if TableMetadata.FindSet() then
            repeat
                if TryCheckTable(TableMetadata.ID) then
                    Opened += 1;
            until TableMetadata.Next() = 0;
        Assert.IsTrue(Opened > 2000, 'The fixture touches more than 2000 tables: ' + Format(Opened));

        // [WHEN] The user stops. [THEN] It is refused, and nothing is saved.
        asserterror RecordingPage.StopRecording.Invoke();
        Assert.IsTrue(GetLastErrorText().Contains('2000'), GetLastErrorText());
        Entry.SetRange("Recording ID", Recording.Id);
        Assert.IsTrue(Entry.IsEmpty(), 'A refused recording saves no entries.');
        Recording.Get(Recording.Id);
        Assert.AreEqual(Recording.Status::Recording, Recording.Status, 'The refused recording keeps its state.');

        // [THEN] The captured entries are dropped, and a new recording can start in the same session.
        asserterror RecordingPage.StopRecording.Invoke();
        Assert.IsFalse(GetLastErrorText().Contains('2000'), 'The second Stop has no captured entries: ' + GetLastErrorText());
        RecordingPage.Close();
        StartAndStop(NextRecording);
        RestoreMock(PreviousLanguage);
    end;

    [TryFunction]
    local procedure TryCheckTable(TableId: Integer)
    var
        AnyRecord: RecordRef;
    begin
        // The recorder observes the permission check, also for a table without rows.
        AnyRecord.Open(TableId);
        if AnyRecord.ReadPermission() then;
        AnyRecord.Close();
    end;

    local procedure ProposedRoleId(Recording: Record "CSP Recording ori"; LanguageId: Integer): Text
    var
        Proposal: JsonObject;
        StepToken: JsonToken;
    begin
        Proposal := Analyse(Recording, LanguageId).GetObject('proposal');
        Assert.IsFalse(Proposal.GetBoolean('retainsRecordingDraft'), 'No draft permission set is kept.');
        Assert.AreEqual(2, Proposal.GetArray('steps').Count(), LastResponse);
        Proposal.GetArray('steps').Get(1, StepToken);
        LastAssignedRole := StepToken.AsObject().GetObject('payload').GetText('roleId');
        Proposal.GetArray('steps').Get(0, StepToken);
        Assert.AreEqual(StepToken.AsObject().GetObject('payload').GetText('roleId'), LastAssignedRole, 'The assignment uses the ID of the new set.');
        exit(LastAssignedRole);
    end;

    local procedure SeedWithPreferredId(var Recording: Record "CSP Recording ori"; LanguageId: Integer)
    var
        Response: JsonObject;
        RecordingId: Guid;
    begin
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", PrepareInput('X preferred ID'), LanguageId);
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        Recording.Get(RecordingId);
        Recording.Status := Recording.Status::Recorded;
        Recording."Recorded At" := CurrentDateTime();
        Recording.Modify();
        AddEntry(Recording.Id, Database::"XREC Fallback Tst ori", 1);
    end;

    local procedure SeedTenantSet(RoleId: Code[20])
    var
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
    begin
        TenantSet."Role ID" := RoleId;
        TenantSet.Name := 'X draft from 28.0.1';
        TenantSet.Insert();
        Permission."Role ID" := RoleId;
        Permission."Object Type" := Permission."Object Type"::"Table Data";
        Permission."Object ID" := Database::"XREC Second Tst ori";
        Permission."Read Permission" := Permission."Read Permission"::Yes;
        Permission.Insert();
        Roles.Add(RoleId);
    end;

    local procedure VerifyPreferredRoleId(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        OtherRecording: Record "CSP Recording ori";
        TenantSet: Record "Tenant Permission Set";
        Assignment: Record "Access Control";
        Permission: Record "Tenant Permission";
        NullGuid: Guid;
        PreferredId: Code[20];
        NewId: Code[20];
    begin
        // [GIVEN] A recording whose preferred ID is free. [THEN] The proposal uses it.
        SeedWithPreferredId(Recording, LanguageId);
        PreferredId := Recording."Draft Role ID";
        Assert.AreEqual(PreferredId, ProposedRoleId(Recording, LanguageId), 'A free preferred ID is used.');

        // [WHEN] A permission set has the ID. [THEN] The proposal uses another free ID.
        SeedTenantSet(PreferredId);
        NewId := CopyStr(ProposedRoleId(Recording, LanguageId), 1, 20);
        Assert.AreNotEqual(PreferredId, NewId, 'The ID of an existing set is not used.');
        Assert.IsFalse(TenantSet.Get(NullGuid, NewId), 'The other ID is free.');
        Permission.SetRange("Role ID", PreferredId);
        Permission.DeleteAll();
        TenantSet.Get(NullGuid, PreferredId);
        TenantSet.Delete();

        // [WHEN] Only an old assignment has the ID. [THEN] Neither the preferred ID nor a new ID with an assignment is used.
        Assign(PreferredId, true);
        NewId := CopyStr(ProposedRoleId(Recording, LanguageId), 1, 20);
        Assert.AreNotEqual(PreferredId, NewId, 'An ID with an old assignment is not used.');
        Assign(NewId, true);
        Assert.AreNotEqual(NewId, ProposedRoleId(Recording, LanguageId), 'The next free ID has no old assignment either.');
        Assert.AreNotEqual(PreferredId, LastAssignedRole, 'The preferred ID is still in use.');
        Assignment.SetRange("User Security ID", TargetUser."User Security ID");
        Assignment.DeleteAll();
        Assert.AreEqual(PreferredId, ProposedRoleId(Recording, LanguageId), 'The ID is checked again in each analysis.');

        // [WHEN] Another recording has reserved the ID. [THEN] It is not used.
        SeedRecording(OtherRecording, Database::"XREC Fallback Tst ori", 1);
        OtherRecording."Draft Role ID" := PreferredId;
        OtherRecording.Modify();
        Assert.AreNotEqual(PreferredId, ProposedRoleId(Recording, LanguageId), 'An ID reserved by another recording is not used.');
    end;

    local procedure VerifyOldDraftKept(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
        Assignment: Record "Access Control";
        NullGuid: Guid;
    begin
        // [GIVEN] A completed recording and its draft permission set, as 28.0.1 left them.
        SeedWithPreferredId(Recording, LanguageId);
        SeedTenantSet(Recording."Draft Role ID");

        // [WHEN] The administrator prepares and applies the proposal.
        ApplyProposal(Recording, LanguageId);

        // [THEN] The new set has another ID, and the old draft is unchanged and unassigned.
        AssertRequestStatus(Recording, "CSP Request Status ori"::Applied);
        Assert.AreNotEqual(Recording."Draft Role ID", ConfirmRole, 'The old draft ID is not reused.');
        Assert.IsTrue(TenantSet.Get(NullGuid, ConfirmRole), 'The new set is created.');
        TenantSet.Get(NullGuid, Recording."Draft Role ID");
        Assert.AreEqual('X draft from 28.0.1', TenantSet.Name, 'The old draft keeps its name.');
        Permission.SetRange("Role ID", Recording."Draft Role ID");
        Assert.AreEqual(1, Permission.Count(), 'The old draft keeps its permissions.');
        Assert.IsTrue(Permission.Get(NullGuid, Recording."Draft Role ID", 0, Database::"XREC Second Tst ori"), 'The old permission is unchanged.');
        Assignment.SetRange("Role ID", Recording."Draft Role ID");
        Assert.IsTrue(Assignment.IsEmpty(), 'The old draft is not assigned.');
        Assignment.SetRange("Role ID", ConfirmRole);
        Assert.AreEqual(1, Assignment.Count(), 'The new set is assigned.');
    end;

    local procedure ApplyProposal(var Recording: Record "CSP Recording ori"; LanguageId: Integer)
    var
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        ConfirmRole := CopyStr(ProposedRoleId(Recording, LanguageId), 1, 20);
        ConfirmTarget := TargetUser."User Security ID";
        Roles.Add(ConfirmRole);
        PreviousLanguage := GlobalLanguage(LanguageId);
        PermissionsMock.Stop();
        OpenRecordingPage(RecordingPage, Recording);
        RecordingPage.PrepareProposal.Invoke();
        RecordingPage.Close();
        RestoreMock(PreviousLanguage);
        Recording.Get(Recording.Id);
        RequestIds.Add(Recording."Change Request ID");
    end;

    local procedure AssertRequestStatus(Recording: Record "CSP Recording ori"; Expected: Enum "CSP Request Status ori")
    var
        Request: Record "CSP Change Request ori";
    begin
        Request.Get(Recording."Change Request ID");
        Assert.AreEqual(Expected, Request.Status, 'State of the change request.');
    end;

    local procedure VerifyRoleIdTaken(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        TenantSet: Record "Tenant Permission Set";
        Assignment: Record "Access Control";
        BeforeSets: Integer;
    begin
        // [GIVEN] A proposal with the preferred ID. [WHEN] Another permission set takes the ID before Apply.
        SeedWithPreferredId(Recording, LanguageId);
        BeforeSets := TenantSet.Count();
        ApplyProposal(Recording, LanguageId);

        // [THEN] Apply refuses: no other ID is used and nothing is assigned.
        Assert.AreEqual(Recording."Draft Role ID", ConfirmRole, 'The proposal has the preferred ID.');
        Assert.IsTrue(LastMessage.Contains(ConfirmRole), 'The refusal names the ID: ' + LastMessage);
        Assert.AreEqual(BeforeSets + 1, TenantSet.Count(), 'Only the other permission set exists.');
        Assignment.SetRange("User Security ID", TargetUser."User Security ID");
        Assert.IsTrue(Assignment.IsEmpty(), 'Nothing is assigned.');
    end;

    /// <summary>Creates a permission set with the proposed ID after the proposal, then exercises Apply.</summary>
    [PageHandler]
    procedure ConfirmationPageIdTaken(var Confirmation: TestPage "CSP Change Confirm ori")
    begin
        SeedTenantSet(ConfirmRole);
        Commit();
        Confirmation.Apply.Invoke();
        Confirmation.Close();
    end;

    local procedure PreferredIdCaption(): Text
    var
        Recording: Record "CSP Recording ori";
    begin
        exit(Recording.FieldCaption("Draft Role ID"));
    end;

    local procedure VerifyNoDraftTexts(LanguageId: Integer)
    var
        TypeName: Text;
        HelpText: Text;
        PreviousLanguage: Integer;
    begin
        PreviousLanguage := GlobalLanguage(LanguageId);
        if LanguageId = 1039 then
            Assert.AreEqual('Auðkenni heimildasamstæðu í tillögu', PreferredIdCaption(), 'Icelandic caption.')
        else
            Assert.AreEqual('Proposed Permission Set ID', PreferredIdCaption(), 'English caption.');
        GlobalLanguage(PreviousLanguage);
        foreach TypeName in 'CSP.PermissionRecording.Prepare,CSP.PermissionRecording.Get,CSP.PermissionRecording.Analyse'.Split(',') do begin
            HelpChapter(TypeName, 'notes', LanguageId).WriteTo(HelpText);
            Assert.IsTrue(HelpText.Contains('no permission set is created'), TypeName + ': ' + HelpText);
            Assert.IsFalse(LowerCase(HelpText).Contains('draft'), TypeName + ': ' + HelpText);
        end;
        Assert.IsTrue(FieldDescription(ResponseFields('CSP.PermissionRecording.Prepare', LanguageId), 'draftRoleId').Contains('Preferred ID'), 'draftRoleId is a preferred ID.');
        Assert.IsTrue(FieldDescription(ResponseFields('CSP.PermissionRecording.Get', LanguageId), 'draftRoleId').Contains('Preferred ID'), 'draftRoleId is a preferred ID.');
        ResponseFields('CSP.PermissionRecording.Analyse', LanguageId).WriteTo(HelpText);
        Assert.IsTrue(HelpText.Contains('Always false. No draft permission set is created'), HelpText);
    end;

    local procedure FieldDescription(Fields: JsonArray; FieldName: Text) Description: Text
    var
        FieldToken: JsonToken;
    begin
        foreach FieldToken in Fields do
            if FieldToken.AsObject().GetText('name') = FieldName then
                FieldToken.WriteTo(Description);
    end;

    local procedure VerifySearchReturnsToRecording(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        NewerRecording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        Fixture: Record "XREC Standard Tst ori";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A started recording and a newer request of the same user.
        PrepareOwnRecording(Recording, LanguageId);
        PrepareOwnRecording(NewerRecording, LanguageId);
        EnsureFixture(Fixture);
        PreviousLanguage := GlobalLanguage(LanguageId);
        PermissionsMock.Stop();
        OpenRecordingPage(RecordingPage, Recording);
        AssertActions(RecordingPage, true, false, false, true);
        Assert.AreEqual(UserId(), RecordingPage.RecordedUser.Value(), 'The page shows whose recording it is.');
        RecordingPage.StartRecording.Invoke();

        // [THEN] The message and the guidance say how to come back.
        Assert.IsTrue(LastMessage.Contains(InLanguage(LanguageId, 'search for "CSP Permission Recording"', 'leitaðu svo að „CSP heimildaupptaka“')), LastMessage);
        Assert.AreEqual(LastMessage, RecordingPage.Guidance.Value(), 'The guidance says the same as the message.');
        AssertActions(RecordingPage, false, true, false, true);
        RecordingPage.Close();
        Fixture.Get(1);

        // [WHEN] The user opens the page from search. [THEN] It shows the running recording, and Stop saves the entries.
        RecordingPage.OpenView();
        Assert.AreEqual(Recording."Draft Role ID", RecordingPage."Draft Role ID".Value(), 'The page returns to the running recording.');
        AssertActions(RecordingPage, false, true, false, true);
        RecordingPage.StopRecording.Invoke();
        AssertActions(RecordingPage, false, false, true, true);
        RecordingPage.Close();
        RestoreMock(PreviousLanguage);
        AssertState(Recording, Recording.Status::Recorded);
        Assert.IsTrue(Entry.Get(Recording.Id, 0, Database::"XREC Standard Tst ori"), 'The entry of the task is saved.');
        Fixture.Delete();
    end;

    local procedure VerifyDiscardInRecordingSession(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        NextRecording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        Fixture: Record "XREC Standard Tst ori";
        RecorderSession: Codeunit "CSP Recorder Session ori";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A running recording that has seen the fixture table.
        PrepareOwnRecording(Recording, LanguageId);
        PrepareOwnRecording(NextRecording, LanguageId);
        EnsureFixture(Fixture);
        PreviousLanguage := GlobalLanguage(LanguageId);
        PermissionsMock.Stop();
        OpenRecordingPage(RecordingPage, Recording);
        RecordingPage.StartRecording.Invoke();
        Fixture.Get(1);

        // [WHEN] The user answers No. [THEN] The recording goes on.
        ConfirmReply := false;
        RecordingPage.DiscardRecording.Invoke();
        Assert.IsTrue(LastQuestion.Contains(InLanguage(LanguageId, 'What was captured is lost.', 'Það sem tekið var upp glatast.')), LastQuestion);
        AssertState(Recording, Recording.Status::Recording);
        Assert.AreEqual(Recording.Id, RecorderSession.ActiveRecordingId(), 'No keeps the recorder running.');
        AssertActions(RecordingPage, false, true, false, true);

        // [WHEN] The user answers Yes. [THEN] The recording is discarded and the session is free.
        ConfirmReply := true;
        RecordingPage.DiscardRecording.Invoke();
        AssertActions(RecordingPage, false, false, false, false);
        RecordingPage.Close();
        AssertState(Recording, Recording.Status::Discarded);
        Entry.SetRange("Recording ID", Recording.Id);
        Assert.IsTrue(Entry.IsEmpty(), 'Discard saves no entries.');
        Assert.IsTrue(IsNullGuid(RecorderSession.ActiveRecordingId()), 'Discard frees the session.');

        // [THEN] The next recording starts in the same session, without the dropped entries.
        StartAndStop(NextRecording);
        Assert.IsFalse(Entry.Get(NextRecording.Id, 0, Database::"XREC Standard Tst ori"), 'The dropped entries are not saved later.');
        RestoreMock(PreviousLanguage);
        Fixture.Delete();
    end;

    local procedure VerifyDiscardFromOtherSession(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] An own recording in the state recording that this session does not hold.
        SeedState(Recording, UserSecurityId(), Recording.Status::Recording);
        PreviousLanguage := GlobalLanguage(LanguageId);

        // [THEN] The page says so and offers only Discard. Stop is also refused in the code.
        OpenRecordingPage(RecordingPage, Recording);
        AssertActions(RecordingPage, false, false, false, true);
        Assert.IsTrue(RecordingPage.Guidance.Value().Contains(InLanguage(LanguageId, 'started in another session', 'hafin í annarri setu')), RecordingPage.Guidance.Value());
        Commit();
        asserterror Mgt.Stop(Recording);
        Assert.IsTrue(GetLastErrorText().Contains(InLanguage(LanguageId, 'started in another session', 'hafin í annarri setu')), GetLastErrorText());

        // [WHEN] The user discards. [THEN] The state is discarded.
        ConfirmReply := true;
        RecordingPage.DiscardRecording.Invoke();
        RecordingPage.Close();
        AssertState(Recording, Recording.Status::Discarded);
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifyStopAfterDiscardElsewhere(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        SecondRecording: Record "CSP Recording ori";
        ThirdRecording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        RecorderSession: Codeunit "CSP Recorder Session ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A running recording that is discarded in another session.
        PrepareOwnRecording(Recording, LanguageId);
        PrepareOwnRecording(SecondRecording, LanguageId);
        PrepareOwnRecording(ThirdRecording, LanguageId);
        PreviousLanguage := GlobalLanguage(LanguageId);
        PermissionsMock.Stop();
        OpenRecordingPage(RecordingPage, Recording);
        RecordingPage.StartRecording.Invoke();
        DiscardElsewhere(Recording);

        // [WHEN] The user stops. [THEN] A message says it was discarded, and nothing is saved.
        RecordingPage.StopRecording.Invoke();
        RecordingPage.Close();
        Assert.IsTrue(LastMessage.Contains(InLanguage(LanguageId, 'discarded in another session', 'hafnað í annarri setu')), LastMessage);
        AssertState(Recording, Recording.Status::Discarded);
        Entry.SetRange("Recording ID", Recording.Id);
        Assert.IsTrue(Entry.IsEmpty(), 'A late Stop saves no entries.');
        Assert.IsTrue(IsNullGuid(RecorderSession.ActiveRecordingId()), 'A late Stop frees the session.');

        // [WHEN] The next recording is also discarded elsewhere. [THEN] Start of another recording works.
        Mgt.Start(SecondRecording);
        DiscardElsewhere(SecondRecording);
        Mgt.Start(ThirdRecording);
        Assert.AreEqual(ThirdRecording.Id, RecorderSession.ActiveRecordingId(), 'Start releases the discarded recording.');

        // [WHEN] That one is discarded elsewhere too and the page is opened. [THEN] The session is free.
        DiscardElsewhere(ThirdRecording);
        RecordingPage.OpenView();
        RecordingPage.Close();
        Assert.IsTrue(IsNullGuid(RecorderSession.ActiveRecordingId()), 'Opening the page releases the discarded recording.');
        RestoreMock(PreviousLanguage);
    end;

    local procedure VerifyDiscardRights(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Linked: Record "CSP Recording ori";
        ThirdUser: Record User;
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
        State: Enum "CSP Recording Status ori";
        States: List of [Enum "CSP Recording Status ori"];
        PreviousLanguage: Integer;
    begin
        PreviousLanguage := GlobalLanguage(LanguageId);
        ThirdUser."User Security ID" := CreateGuid();
        States.Add(State::Requested);
        States.Add(State::Recording);
        States.Add(State::Recorded);
        foreach State in States do begin
            // [WHEN] A third user without a CSP role tries. [THEN] The recording is hidden and Discard is refused.
            SeedState(Recording, TargetUser."User Security ID", State);
            GateSession.Set(ThirdUser."User Security ID");
            RecordingPage.OpenView();
            Assert.IsFalse(RecordingPage.GoToRecord(Recording), 'A third user does not see the recording.');
            RecordingPage.Close();
            Linked.Get(Recording.Id);
            Linked.SetRecFilter();
            RecordingPage.Trap();
            Page.Run(Page::"CSP Recording ori", Linked);
            AssertEmptyPage(RecordingPage);
            Commit();
            asserterror Mgt.Discard(Recording);
            Assert.IsTrue(GetLastErrorText().Contains(InLanguage(LanguageId, 'can discard this recording', 'getur hafnað þessari upptöku')), GetLastErrorText());
            AssertState(Recording, State);

            // [WHEN] A CSP user discards. [THEN] The question names the user and the task, and the state is discarded.
            GateSession.UseSignedInUser();
            OpenRecordingPage(RecordingPage, Recording);
            AssertActions(RecordingPage, false, false, State = State::Recorded, true);
            Assert.AreEqual(TargetUser."User Name", RecordingPage.RecordedUser.Value(), 'The page shows whose recording it is.');
            ConfirmReply := true;
            RecordingPage.DiscardRecording.Invoke();
            RecordingPage.Close();
            Assert.IsTrue(LastQuestion.Contains(TargetUser."User Name") and LastQuestion.Contains(Recording."Task Description"), LastQuestion);
            AssertState(Recording, Recording.Status::Discarded);
        end;
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifyPageOpensOn(LanguageId: Integer)
    var
        Existing: Record "CSP Recording ori";
        OldRunning: Record "CSP Recording ori";
        ForeignRunning: Record "CSP Recording ori";
        OwnNewest: Record "CSP Recording ori";
        NewestOfAll: Record "CSP Recording ori";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] No recordings. Test isolation restores the rows.
        Existing.DeleteAll();
        PreviousLanguage := GlobalLanguage(LanguageId);

        // [THEN] The page opens empty, says why, and every action is disabled, also for a user without a CSP role.
        RecordingPage.OpenView();
        AssertEmptyPage(RecordingPage);
        GateSession.Set(TargetUser."User Security ID");
        RecordingPage.OpenView();
        AssertEmptyPage(RecordingPage);

        // [WHEN] Only another user has a recording. [THEN] A CSP user opens on it, and an ordinary user sees nothing.
        SeedRequested(NewestOfAll, TargetUser."User Security ID", NewestOfAll.Status::Requested, 50);
        RecordingPage.OpenView();
        AssertEmptyPage(RecordingPage);
        GateSession.UseSignedInUser();
        AssertOpensOn(NewestOfAll);

        // [WHEN] The user has recordings that are not running. [THEN] The newest own one is shown.
        SeedRequested(OldRunning, UserSecurityId(), OldRunning.Status::Recorded, 10);
        SeedRequested(OwnNewest, UserSecurityId(), OwnNewest.Status::Requested, 40);
        AssertOpensOn(OwnNewest);

        // [WHEN] One is running in another company. [THEN] It goes before a newer request.
        SeedRequested(ForeignRunning, UserSecurityId(), ForeignRunning.Status::Recording, 30);
        ForeignRunning."Company Name" := 'X OTHER COMPANY';
        ForeignRunning.Modify();
        AssertOpensOn(ForeignRunning);

        // [WHEN] An older one is running in this company. [THEN] It goes first.
        OldRunning.Status := OldRunning.Status::Recording;
        OldRunning.Modify();
        AssertOpensOn(OldRunning);
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifyPageKeepsLink(LanguageId: Integer)
    var
        Linked: Record "CSP Recording ori";
        Running: Record "CSP Recording ori";
        RecordingPage: TestPage "CSP Recording ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] A running recording and an older one that is opened with its own filter, as recordingUrl does.
        SeedRequested(Linked, UserSecurityId(), Linked.Status::Recorded, 10);
        SeedRequested(Running, UserSecurityId(), Running.Status::Recording, 20);
        PreviousLanguage := GlobalLanguage(LanguageId);
        Linked.SetRecFilter();
        RecordingPage.Trap();
        Page.Run(Page::"CSP Recording ori", Linked);

        // [THEN] The linked recording is shown.
        Assert.AreEqual(Linked."Task Description", RecordingPage."Task Description".Value(), 'The link decides which recording is shown.');
        AssertActions(RecordingPage, false, false, true, true);
        RecordingPage.Close();
        GlobalLanguage(PreviousLanguage);
    end;

    local procedure VerifyDiscardOtherCompany(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        PreviousLanguage: Integer;
    begin
        // [GIVEN] An own request for another company. The user has no CSP role.
        SeedState(Recording, UserSecurityId(), Recording.Status::Requested);
        Recording."Company Name" := 'X OTHER COMPANY';
        Recording.Modify();
        GateSession.Set(TargetUser."User Security ID");
        PreviousLanguage := GlobalLanguage(LanguageId);
        Commit();

        // [WHEN] The user starts here. [THEN] It is refused.
        asserterror Mgt.Start(Recording);
        Assert.IsTrue(GetLastErrorText().Contains(InLanguage(LanguageId, 'in the requested company', 'í umbeðnu fyrirtæki')), GetLastErrorText());
        AssertState(Recording, Recording.Status::Requested);

        // [WHEN] The user discards here, also when the recording is running there. [THEN] It works.
        Recording.Status := Recording.Status::Recording;
        Recording.Modify();
        Mgt.Discard(Recording);
        AssertState(Recording, Recording.Status::Discarded);
        GateSession.UseSignedInUser();
        GlobalLanguage(PreviousLanguage);
    end;

    /// <summary>The native recorder observes a read only when the table has a row.</summary>
    local procedure EnsureFixture(var Fixture: Record "XREC Standard Tst ori")
    begin
        if Fixture.Get(1) then
            exit;
        Fixture."Entry No." := 1;
        Fixture.Insert();
    end;

    /// <summary>What Discard in another session leaves: the state is discarded while this session still holds the recorder.</summary>
    local procedure DiscardElsewhere(Recording: Record "CSP Recording ori")
    begin
        Recording.Get(Recording.Id);
        Recording.Status := Recording.Status::Discarded;
        Recording.Modify();
        Commit();
    end;

    local procedure SeedState(var Recording: Record "CSP Recording ori"; UserSid: Guid; State: Enum "CSP Recording Status ori")
    begin
        SeedRequested(Recording, UserSid, State, 0);
    end;

    local procedure SeedRequested(var Recording: Record "CSP Recording ori"; UserSid: Guid; State: Enum "CSP Recording Status ori"; Minutes: Integer)
    begin
        Recording.Init();
        Recording.Id := CreateGuid();
        Recording."User Security ID" := UserSid;
        Recording."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Recording."Company Name"));
        Recording."Task Description" := CopyStr('X task ' + Format(Recording.Id, 0, 4), 1, MaxStrLen(Recording."Task Description"));
        Recording.Status := State;
        Recording."Requested At" := CurrentDateTime() + Minutes * 60000;
        Recording.Insert();
        RecordingIds.Add(Recording.Id);
    end;

    local procedure AssertOpensOn(Expected: Record "CSP Recording ori")
    var
        RecordingPage: TestPage "CSP Recording ori";
    begin
        RecordingPage.OpenView();
        Assert.AreEqual(Expected."Task Description", RecordingPage."Task Description".Value(), 'The page opens on the expected recording.');
        RecordingPage.Close();
    end;

    local procedure AssertEmptyPage(var RecordingPage: TestPage "CSP Recording ori")
    begin
        Assert.IsFalse(RecordingPage.Guidance.Visible(), 'The instructional text of the page takes the place of the guidance.');
        Assert.AreEqual('', RecordingPage."Task Description".Value(), 'No recording is shown.');
        Assert.IsFalse(RecordingPage.StartRecording.Enabled(), 'Start is disabled.');
        Assert.IsFalse(RecordingPage.StopRecording.Enabled(), 'Stop is disabled.');
        Assert.IsFalse(RecordingPage.PrepareProposal.Enabled(), 'Prepare proposal is disabled.');
        Assert.IsFalse(RecordingPage.DiscardRecording.Enabled(), 'Discard is disabled.');
        RecordingPage.Close();
    end;

    local procedure AssertActions(var RecordingPage: TestPage "CSP Recording ori"; StartVisible: Boolean; StopVisible: Boolean; ProposalVisible: Boolean; DiscardVisible: Boolean)
    begin
        Assert.AreEqual(StartVisible, RecordingPage.StartRecording.Visible(), 'Start recording is visible');
        Assert.AreEqual(StopVisible, RecordingPage.StopRecording.Visible(), 'Stop recording is visible');
        Assert.AreEqual(ProposalVisible, RecordingPage.PrepareProposal.Visible(), 'Prepare proposal is visible');
        Assert.AreEqual(DiscardVisible, RecordingPage.DiscardRecording.Visible(), 'Discard is visible');
    end;

    local procedure AssertState(Recording: Record "CSP Recording ori"; Expected: Enum "CSP Recording Status ori")
    begin
        Recording.Get(Recording.Id);
        Assert.AreEqual(Expected, Recording.Status, 'The state of the recording.');
    end;

    local procedure InLanguage(LanguageId: Integer; EnglishText: Text; IcelandicText: Text): Text
    begin
        if LanguageId = 1039 then
            exit(IcelandicText);
        exit(EnglishText);
    end;

    /// <summary>Keeps the message of the recording page.</summary>
    [MessageHandler]
    procedure RecordingMessage(MessageText: Text[1024])
    begin
        LastMessage := MessageText;
    end;

    /// <summary>Answers the Discard question with ConfirmReply.</summary>
    [ConfirmHandler]
    procedure DiscardQuestion(Question: Text[1024]; var Reply: Boolean)
    begin
        LastQuestion := Question;
        Reply := ConfirmReply;
    end;

    local procedure VerifyWrongOwner(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingPage: TestPage "CSP Recording ori";
        Response: JsonObject;
        RecordingId: Guid;
    begin
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", PrepareInput('X another user task'), LanguageId);
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        Recording.Get(RecordingId);
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        Assert.IsFalse(RecordingPage.StartRecording.Visible(), 'An administrator does not see Start on a recording of another user.');
        RecordingPage.Close();
        asserterror Mgt.Start(Recording);
        Recording.Get(RecordingId);
        Assert.AreEqual(Recording.Status::Requested, Recording.Status, 'An administrator cannot record for another user.');
    end;

    local procedure VerifyNarrowCover(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Response: JsonObject;
        Item: JsonToken;
    begin
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        Response := Analyse(Recording, LanguageId);
        Assert.AreEqual(1, Response.GetArray('missing').Count(), LastResponse);
        Assert.AreEqual(1, Response.GetArray('standardCover').Count(), LastResponse);
        Response.GetArray('standardCover').Get(0, Item);
        Assert.AreEqual('XREC NARROW ORI', Item.AsObject().GetText('roleId'), 'Use the narrowest standard set.');
        Assert.AreEqual(0, Response.GetArray('fallbackPermissions').Count(), 'No custom set where a narrow installed set fits.');
    end;

    local procedure VerifyFallbackAndUnused(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        TenantSet: Record "Tenant Permission Set";
        Assignment: Record "Access Control";
        Requests: Record "CSP Change Request ori";
        Response: JsonObject;
        BeforeSets: Integer;
        BeforeAssignments: Integer;
        BeforeRequests: Integer;
    begin
        SeedRecording(Recording, Database::"XREC Fallback Tst ori", 1);
        Assign('XREC Narrow ori', false);
        BeforeSets := TenantSet.Count();
        BeforeAssignments := Assignment.Count();
        BeforeRequests := Requests.Count();
        Response := Analyse(Recording, LanguageId);
        Assert.AreEqual(0, Response.GetArray('standardCover').Count(), 'Security administration alias cannot be suggested.');
        Assert.AreEqual(1, Response.GetArray('fallbackPermissions').Count(), LastResponse);
        Assert.AreEqual(1, Response.GetArray('unusedSets').Count(), 'Assigned narrow set has no recorded use.');
        Assert.AreEqual(2, Response.GetObject('proposal').GetArray('steps').Count(), 'Create and assign are one atomic proposal.');
        Assert.AreEqual(BeforeSets, TenantSet.Count(), 'Analysis creates no set.');
        Assert.AreEqual(BeforeAssignments, Assignment.Count(), 'Analysis changes no assignment.');
        Assert.AreEqual(BeforeRequests, Requests.Count(), 'Analysis is not staging.');
    end;

    local procedure VerifyIndirect(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Response: JsonObject;
        Item: JsonToken;
    begin
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 2);
        Response := Analyse(Recording, LanguageId);
        Response.GetArray('standardCover').Get(0, Item);
        Assert.AreEqual('XREC INDIRECT ORI', Item.AsObject().GetText('roleId'), 'An indirect recording must not be promoted to direct.');
    end;

    local procedure VerifyTwoObjectCover(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Response: JsonObject;
        Item: JsonToken;
    begin
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        AddEntry(Recording.Id, Database::"XREC Second Tst ori", 1);
        Response := Analyse(Recording, LanguageId);
        Assert.AreEqual(2, Response.GetArray('missing').Count(), LastResponse);
        Assert.AreEqual(1, Response.GetArray('standardCover').Count(), 'One two-object set covers both needs.');
        Response.GetArray('standardCover').Get(0, Item);
        Assert.AreEqual('XREC BROAD ORI', Item.AsObject().GetText('roleId'), LastResponse);
    end;

    local procedure VerifyApplyAndRetest(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        SecondRecording: Record "CSP Recording ori";
        Request: Record "CSP Change Request ori";
        Permission: Record "Tenant Permission";
        Assignment: Record "Access Control";
        RecordingPage: TestPage "CSP Recording ori";
        Response: JsonObject;
        StepToken: JsonToken;
        NullGuid: Guid;
    begin
        SeedRecording(Recording, Database::"XREC Fallback Tst ori", 1);
        Response := Analyse(Recording, LanguageId);
        Response.GetObject('proposal').GetArray('steps').Get(0, StepToken);
        ConfirmRole := CopyStr(StepToken.AsObject().GetObject('payload').GetText('roleId'), 1, 20);
        Roles.Add(ConfirmRole);
        ConfirmTarget := TargetUser."User Security ID";
        // Native effective-permission APIs must see the actual target, not the test runner's mock SUPER.
        PermissionsMock.Stop();
        RecordingPage.OpenView();
        RecordingPage.GoToRecord(Recording);
        RecordingPage.PrepareProposal.Invoke();
        RecordingPage.Close();
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Recording.Get(Recording.Id);
        RequestIds.Add(Recording."Change Request ID");
        Request.Get(Recording."Change Request ID");
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'The user confirmation page applies the bundle.');
        Permission.SetRange("Role ID", ConfirmRole);
        Assert.AreEqual(1, Permission.Count(), 'Fallback grants exactly one missing object.');
        Permission.Get(NullGuid, ConfirmRole, 0, Database::"XREC Fallback Tst ori");
        Assert.AreEqual(1, Permission."Read Permission", 'Only the recorded read is granted.');
        Assert.AreEqual(0, Permission."Modify Permission", 'No surplus modify grant.');
        Assignment.SetRange("User Security ID", ConfirmTarget);
        Assert.AreEqual(1, Assignment.Count(), 'Exactly one assignment in the requested company.');
        SeedRecording(SecondRecording, Database::"XREC Fallback Tst ori", 1);
        Response := Analyse(SecondRecording, LanguageId);
        Assert.AreEqual(0, Response.GetArray('missing').Count(), 'The second task recording has no missing rights.');
        Assert.AreEqual(0, Response.GetObject('proposal').GetArray('steps').Count(), 'Retest proposes no redundant writes.');
    end;

    /// <summary>Asserts staging changed nothing, then exercises the existing Apply action.</summary>
    [PageHandler]
    procedure ConfirmationPage(var Confirmation: TestPage "CSP Change Confirm ori")
    var
        Assignment: Record "Access Control";
        TenantSet: Record "Tenant Permission Set";
        NullGuid: Guid;
    begin
        Assignment.SetRange("User Security ID", ConfirmTarget);
        Assignment.SetRange("Role ID", ConfirmRole);
        Assert.IsTrue(Assignment.IsEmpty(), 'No assignment before Apply.');
        Assert.IsFalse(TenantSet.Get(NullGuid, ConfirmRole), 'No tenant set before Apply.');
        // Mirror the client action boundary before the existing bool-Codeunit.Run confirmation runner.
        // RequiredTestIsolation remains Codeunit, so even explicitly committed fixture changes roll back.
        Commit();
        Confirmation.Apply.Invoke();
        Confirmation.Close();
    end;

    /// <summary>Consumes the confirmation page outcome without changing its behavior.</summary>
    [MessageHandler]
    procedure ResultMessage(MessageText: Text[1024])
    begin
        Assert.IsTrue(MessageText <> '', 'Confirmation reports its outcome.');
        LastMessage := MessageText;
    end;

    local procedure VerifyNoBroadOrRemoval(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Response: JsonObject;
        Item: JsonToken;
    begin
        SeedRecording(Recording, Database::"XREC Fallback Tst ori", 1);
        Response := Analyse(Recording, LanguageId);
        foreach Item in Response.GetArray('standardCover') do begin
            Assert.AreNotEqual('SUPER', Item.AsObject().GetText('roleId'), 'Never suggest SUPER.');
            Assert.AreNotEqual('SECURITY', Item.AsObject().GetText('roleId'), 'Never suggest SECURITY.');
            Assert.AreNotEqual('XREC SecAlias ori', Item.AsObject().GetText('roleId'), 'Never suggest a security administration alias.');
        end;
        Assert.AreEqual(0, Response.GetObject('proposal').GetArray('removals').Count(), 'Unused permissions never cause automatic removal.');
        Assert.AreEqual(0, Response.GetArray('standardCover').Count(), 'Only unsafe standard grants exist for this fixture.');
    end;

    local procedure VerifyGate(LanguageId: Integer)
    var
        MessageType: Enum "Message Type ori";
        Implementation: Interface "Msg Interface ori";
        Request: JsonObject;
        Response: JsonObject;
        Index: Integer;
    begin
        GateSession.Set(TargetUser."User Security ID");
        for Index := 73741180 to 73741182 do begin
            MessageType := "Message Type ori".FromInteger(Index);
            Implementation := MessageType;
            Assert.IsFalse(Implementation.IsEnabled(), 'Ordinary recorder is not a CSP operator.');
            Response := Dispatch(MessageType, Request, LanguageId);
            Assert.AreEqual('PermissionDenied', Response.GetText('code'), LastResponse);
        end;
        GateSession.UseSignedInUser();
    end;

    local procedure VerifyContracts(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.ReadFrom('{"messageTypes":["CSP.PermissionRecording.Prepare","CSP.PermissionRecording.Get","CSP.PermissionRecording.Analyse"]}');
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, LanguageId);
        Assert.IsFalse(Response.Contains('code'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('CSP.PermissionRecording.Analyse'), 'All approved contracts are discoverable.');
        if LanguageId = 1039 then
            Assert.IsTrue(LastResponse.Contains('uppt'), 'Icelandic help is present.')
        else
            Assert.IsTrue(LastResponse.Contains('recording'), 'English help is present.');
    end;

    local procedure VerifyPrepareGetResponseHelp(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Answer: JsonObject;
        Request: JsonObject;
        Fields: JsonArray;
        ConditionalFields: JsonArray;
        RecordingId: Guid;
    begin
        // [GIVEN] A user who can record, and the documented fields of Prepare. [WHEN] Prepare answers. [THEN] Both hold the same fields and types.
        // Only "warnings" is conditional. It is absent here; codeunit 98478 compares it with a real warning.
        AssignRecordingSet();
        Fields := ResponseFields('CSP.PermissionRecording.Prepare', LanguageId);
        ConditionalFields := FieldsOfShape(Fields, 'Only when');
        Assert.AreEqual(1, ConditionalFields.Count(), 'Prepare has one conditional field.');
        Assert.AreEqual('warnings', ConditionalFields.GetObject(0).GetText('name'), 'The conditional field.');
        Fields.RemoveAt(FieldIndex(Fields, 'warnings'));
        Answer := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", PrepareInput('X task'), LanguageId);
        Evaluate(RecordingId, Answer.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        CompareFields(Fields, Answer, 'Prepare');

        // [WHEN] Get has the ID of a new request. [THEN] The fields for that shape match, and entries is an empty array.
        Fields := ResponseFields('CSP.PermissionRecording.Get', LanguageId);
        Request.Add('recordingId', Format(RecordingId, 0, 4));
        Answer := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        CompareFields(FieldsOfShape(Fields, 'Only with recordingId'), Answer, 'Get new request');
        Assert.AreEqual(0, Answer.GetArray('entries').Count(), LastResponse);
        Assert.AreEqual('00000000-0000-0000-0000-000000000000', Answer.GetText('changeRequestId'), 'No proposal is staged.');

        // [WHEN] The recording has an entry. [THEN] The fields of the entry match too.
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        Clear(Request);
        Request.Add('recordingId', Format(Recording.Id, 0, 4));
        Answer := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.AreEqual(1, Answer.GetArray('entries').Count(), LastResponse);
        CompareFields(FieldsOfShape(Fields, 'Only with recordingId'), Answer, 'Get by ID');

        // [WHEN] Get has no ID. [THEN] The list fields match.
        Clear(Request);
        Answer := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.AreNotEqual(0, Answer.GetArray('recordings').Count(), LastResponse);
        CompareFields(FieldsOfShape(Fields, 'Only without recordingId'), Answer, 'Get list');
        Assert.AreEqual(Fields.Count(), FieldsOfShape(Fields, 'Only with recordingId').Count() + FieldsOfShape(Fields, 'Only without recordingId').Count(), 'Each Get field says when it is present.');
    end;

    local procedure VerifyAnalyseResponseHelp(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Answer: JsonObject;
        Fields: JsonArray;
        ArrayName: Text;
    begin
        // [GIVEN] A recording that fills every array: one covered right, one fallback, one framework read and one unused set.
        SeedRecording(Recording, Database::"XREC Second Tst ori", 1);
        AddEntry(Recording.Id, Database::"XREC Fallback Tst ori", 1);
        AddEntry(Recording.Id, Database::"CSP Recording ori", 1);
        Assign('XREC Narrow ori', false);

        // [WHEN] Analyse answers.
        Fields := ResponseFields('CSP.PermissionRecording.Analyse', LanguageId);
        Answer := Analyse(Recording, LanguageId);

        // [THEN] No array is empty, so every documented level is compared.
        foreach ArrayName in 'missing,frameworkExcluded,unusedSets,standardCover,fallbackPermissions'.Split(',') do
            Assert.AreNotEqual(0, Answer.GetArray(ArrayName).Count(), ArrayName + ': ' + LastResponse);
        Assert.AreEqual(3, Answer.GetObject('proposal').GetArray('steps').Count(), LastResponse);
        CompareFields(Fields, Answer, 'Analyse');
    end;

    local procedure VerifyExampleShapes(LanguageId: Integer)
    var
        Example: JsonObject;
        Answer: JsonObject;
    begin
        Example := HelpChapter('CSP.PermissionRecording.Prepare', 'examples', LanguageId).AsArray().GetObject(0);
        Assert.IsTrue(Example.GetObject('response').Contains('recordingId'), 'The example answer shows recordingId.');
        Assert.IsFalse(Example.GetObject('response').Contains('nextStep'), 'Prepare returns no nextStep.');

        // The example IDs do not exist, so a request that is read correctly ends as RecordNotFound.
        Example := HelpChapter('CSP.PermissionRecording.Get', 'examples', LanguageId).AsArray().GetObject(0);
        Answer := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Example.GetObject('request'), LanguageId);
        Assert.AreEqual('RecordNotFound', Answer.GetText('code'), LastResponse);
        Example := HelpChapter('CSP.PermissionRecording.Analyse', 'examples', LanguageId).AsArray().GetObject(0);
        Answer := Dispatch("Message Type ori"::"CSP.PermissionRecording.Analyse", Example.GetObject('request'), LanguageId);
        Assert.AreEqual('RecordNotFound', Answer.GetText('code'), LastResponse);
    end;

    local procedure ResponseFields(MessageTypeName: Text; LanguageId: Integer): JsonArray
    var
        Chapter: JsonToken;
        English: JsonToken;
        ChapterText: Text;
        EnglishText: Text;
    begin
        Chapter := HelpChapter(MessageTypeName, 'response', LanguageId);
        English := HelpChapter(MessageTypeName, 'response', 1033);
        Chapter.WriteTo(ChapterText);
        English.WriteTo(EnglishText);
        Assert.AreEqual(EnglishText, ChapterText, 'The response fields are described in English in every language.');
        exit(Chapter.AsObject().GetArray('fields'));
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
        Assert.IsFalse(Response.Contains('code'), LastResponse);
        Assert.IsTrue(Response.GetArray('result').GetObject(0).Get(ChapterName, Chapter), LastResponse);
    end;

    local procedure FieldsOfShape(Fields: JsonArray; Presence: Text) Result: JsonArray
    var
        Field: JsonToken;
    begin
        foreach Field in Fields do
            if Field.AsObject().GetText('description').StartsWith(Presence) then
                Result.Add(Field.Clone());
    end;

    local procedure FieldIndex(Fields: JsonArray; FieldName: Text): Integer
    var
        Index: Integer;
    begin
        for Index := 0 to Fields.Count() - 1 do
            if Fields.GetObject(Index).GetText('name') = FieldName then
                exit(Index);
        Assert.Fail('Not documented: ' + FieldName);
    end;

    /// <summary>Compares names and JSON types in both directions. Only "status", which Foundation adds, is left out.</summary>
    local procedure CompareFields(Fields: JsonArray; Answer: JsonObject; Path: Text)
    var
        Field: JsonToken;
        Value: JsonToken;
        Element: JsonToken;
        Documented: List of [Text];
        FieldName: Text;
    begin
        foreach Field in Fields do begin
            FieldName := Field.AsObject().GetText('name');
            Assert.IsFalse(Documented.Contains(FieldName), Path + ' documents a field twice: ' + FieldName);
            Documented.Add(FieldName);
            Assert.AreNotEqual('', Field.AsObject().GetText('description'), Path + ' describes ' + FieldName);
            Assert.IsTrue(Answer.Get(FieldName, Value), Path + ' documents a field that is not returned: ' + FieldName);
            Assert.AreEqual(JsonTypeOf(Value), Field.AsObject().GetText('type'), Path + ' type of ' + FieldName);
            if Field.AsObject().Contains('children') then
                if Value.IsArray() then
                    foreach Element in Value.AsArray() do
                        CompareFields(Field.AsObject().GetArray('children'), Element.AsObject(), Path + '.' + FieldName)
                else
                    CompareFields(Field.AsObject().GetArray('children'), Value.AsObject(), Path + '.' + FieldName);
        end;
        foreach FieldName in Answer.Keys() do
            if FieldName <> 'status' then
                Assert.IsTrue(Documented.Contains(FieldName), Path + ' returns a field that is not documented: ' + FieldName);
    end;

    local procedure JsonTypeOf(Value: JsonToken): Text
    var
        ValueText: Text;
    begin
        if Value.IsArray() then
            exit('array');
        if Value.IsObject() then
            exit('object');
        Value.WriteTo(ValueText);
        if ValueText.StartsWith('"') then
            exit('string');
        if ValueText in ['true', 'false'] then
            exit('boolean');
        exit('integer');
    end;

    local procedure VerifyInvalidInput(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        RecordingId: Guid;
    begin
        Request := PrepareInput('');
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Assert.AreEqual('InvalidParameterFormat', Response.GetText('code'), LastResponse);
        Request := PrepareInput('X task');
        Request.Add('userName', TargetUser."User Name");
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Assert.AreEqual('InvalidParameterFormat', Response.GetText('code'), LastResponse);
        Request := PrepareInput('X task');
        Request.Add('unknown', true);
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Assert.AreEqual('UnknownParameter', Response.GetText('code'), LastResponse);
        Clear(Request);
        RecordingId := CreateGuid();
        Request.Add('recordingId', Format(RecordingId, 0, 4));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.AreEqual('RecordNotFound', Response.GetText('code'), LastResponse);
        VerifyRecordingNotFound(RecordingId, LanguageId);
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Analyse", Request, LanguageId);
        Assert.AreEqual('RecordNotFound', Response.GetText('code'), LastResponse);
        VerifyRecordingNotFound(RecordingId, LanguageId);
        Clear(Request);
        Request.Add('limit', 0);
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.AreEqual('InvalidParameterFormat', Response.GetText('code'), LastResponse);
    end;

    local procedure VerifyRecordingNotFound(RecordingId: Guid; LanguageId: Integer)
    begin
        Assert.IsTrue(LastResponse.Contains(Format(RecordingId, 0, 4)), 'The refusal names the missing recording: ' + LastResponse);
        Assert.IsTrue(LastResponse.Contains('"recordingId"'), 'The refusal names the recordingId parameter: ' + LastResponse);
        if LanguageId = 1039 then begin
            Assert.IsTrue(LastResponse.Contains('Upptaka'), 'Icelandic recording refusal: ' + LastResponse);
            Assert.IsFalse(LastResponse.Contains('notandi eða fyrirtæki'), 'A missing recording is not a missing user or company: ' + LastResponse);
        end else begin
            Assert.IsTrue(LastResponse.Contains('Recording'), 'English recording refusal: ' + LastResponse);
            Assert.IsFalse(LastResponse.Contains('user or company'), 'A missing recording is not a missing user or company: ' + LastResponse);
        end;
    end;

    local procedure VerifyErrorsPerType(LanguageId: Integer)
    var
        Errors: Text;
    begin
        Errors := ReadErrorsChapter('CSP.PermissionRecording.Prepare', LanguageId);
        Assert.IsTrue(Errors.Contains('MissingParameter'), 'Prepare documents a missing user: ' + Errors);
        Assert.IsTrue(Errors.Contains('companyName'), 'Prepare RecordNotFound names user or company: ' + Errors);
        Assert.IsFalse(Errors.Contains('PreconditionFailed'), 'Prepare has no state precondition: ' + Errors);
        if LanguageId = 1039 then
            Assert.IsFalse(Errors.Contains('GUID upptöku'), 'Prepare has no recordingId: ' + Errors)
        else
            Assert.IsFalse(Errors.Contains('Recording GUID'), 'Prepare has no recordingId: ' + Errors);

        Errors := ReadErrorsChapter('CSP.PermissionRecording.Get', LanguageId);
        Assert.IsTrue(Errors.Contains('RecordNotFound'), 'Get documents a missing recording: ' + Errors);
        Assert.IsTrue(Errors.Contains('limit'), 'Get documents paging refusals: ' + Errors);
        Assert.IsFalse(Errors.Contains('PreconditionFailed'), 'Get has no state precondition: ' + Errors);
        Assert.IsFalse(Errors.Contains('MissingParameter'), 'Get has no required user: ' + Errors);
        VerifyNoTaskGuidance(Errors, LanguageId);

        Errors := ReadErrorsChapter('CSP.PermissionRecording.Analyse', LanguageId);
        Assert.IsTrue(Errors.Contains('RecordNotFound'), 'Analyse documents a missing recording: ' + Errors);
        Assert.IsTrue(Errors.Contains('PreconditionFailed'), 'Analyse documents the recording state: ' + Errors);
        Assert.IsFalse(Errors.Contains('MissingParameter'), 'Analyse has no required user: ' + Errors);
        Assert.IsFalse(Errors.Contains('limit'), 'Analyse has no paging: ' + Errors);
        VerifyNoTaskGuidance(Errors, LanguageId);
    end;

    local procedure VerifyNoTaskGuidance(Errors: Text; LanguageId: Integer)
    begin
        if LanguageId = 1039 then begin
            Assert.IsFalse(Errors.Contains('Verkefnalýsing'), 'No task guidance for a type without task: ' + Errors);
            Assert.IsFalse(Errors.Contains('notandi eða fyrirtæki'), 'No user/company guidance: ' + Errors);
        end else begin
            Assert.IsFalse(Errors.Contains('Task description'), 'No task guidance for a type without task: ' + Errors);
            Assert.IsFalse(Errors.Contains('user or company'), 'No user/company guidance: ' + Errors);
        end;
    end;

    local procedure ReadErrorsChapter(MessageTypeName: Text; LanguageId: Integer): Text
    var
        Request: JsonObject;
        Response: JsonObject;
        MessageTypes: JsonArray;
        Chapters: JsonArray;
        Results: JsonArray;
        Token: JsonToken;
        TypeErrors: Text;
    begin
        MessageTypes.Add(MessageTypeName);
        Chapters.Add('errors');
        Request.Add('messageTypes', MessageTypes);
        Request.Add('chapters', Chapters);
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, LanguageId);
        Assert.IsFalse(Response.Contains('code'), LastResponse);
        Response.Get('result', Token);
        Results := Token.AsArray();
        Assert.AreEqual(1, Results.Count(), 'One type is described: ' + LastResponse);
        Results.Get(0, Token);
        Assert.AreEqual(MessageTypeName, Token.AsObject().GetText('name'), 'The requested type is described.');
        // Only the type's own errors array; the shared Foundation conventions list every code.
        Token.AsObject().Get('errors', Token);
        Token.WriteTo(TypeErrors);
        exit(TypeErrors);
    end;

    local procedure VerifyTaskBounds(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        RecordingId: Guid;
    begin
        Request := PrepareInput(PadStr('X', 250, 'X'));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        Assert.AreEqual(250, StrLen(Response.GetText('task')), 'The exact maximum is accepted.');
        Request := PrepareInput(PadStr('X', 251, 'X'));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Assert.AreEqual('InvalidParameterFormat', Response.GetText('code'), 'Do not silently truncate task descriptions.');
    end;

    local procedure VerifyInvalidRecordingState(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Response: JsonObject;
    begin
        SeedRecording(Recording, Database::"XREC Standard Tst ori", 1);
        Recording.Status := Recording.Status::Requested;
        Recording.Modify();
        Response := Analyse(Recording, LanguageId);
        Assert.AreEqual('PreconditionFailed', Response.GetText('code'), 'A request without a completed recording cannot produce a proposal.');
    end;

    local procedure Initialize()
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        GateSession.UseSignedInUser();
        Cleanup();
        Clear(LastMessage);
        Clear(LastQuestion);
        ConfirmReply := false;
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('XREC-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, 50);
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert();
    end;

    local procedure SeedRecording(var Recording: Record "CSP Recording ori"; ObjectId: Integer; ReadRight: Integer)
    begin
        Recording.Init();
        Recording.Id := CreateGuid();
        Recording."User Security ID" := TargetUser."User Security ID";
        Recording."Company Name" := CopyStr(CompanyName(), 1, 30);
        Recording."Task Description" := 'X recorded task';
        Recording.Status := Recording.Status::Recorded;
        Recording."Recorded At" := CurrentDateTime();
        Recording."Entry Count" := 1;
        Recording.Insert();
        RecordingIds.Add(Recording.Id);
        AddEntry(Recording.Id, ObjectId, ReadRight);
    end;

    local procedure AddEntry(RecordingId: Guid; ObjectId: Integer; ReadRight: Integer)
    var
        Entry: Record "CSP Recording Entry ori";
    begin
        Entry."Recording ID" := RecordingId;
        Entry."Object Type" := 0;
        Entry."Object ID" := ObjectId;
        Entry."Read Permission" := ReadRight;
        Entry.Insert();
    end;

    local procedure Assign(RoleId: Code[20]; Tenant: Boolean)
    var
        Assignment: Record "Access Control";
    begin
        Assignment."User Security ID" := TargetUser."User Security ID";
        Assignment."Role ID" := RoleId;
        Assignment."Company Name" := CopyStr(CompanyName(), 1, 30);
        if Tenant then
            Assignment.Scope := Assignment.Scope::Tenant
        else
            Evaluate(Assignment."App ID", '70caae4d-a6b2-4d94-9145-1440168ae2c0');
        Assignment.Insert();
    end;

    local procedure AssignRecordingSet()
    var
        Assignment: Record "Access Control";
    begin
        Assignment."User Security ID" := TargetUser."User Security ID";
        Assignment."Role ID" := 'BIFROST CSPRec ori';
        Assignment."Company Name" := CopyStr(CompanyName(), 1, 30);
        Evaluate(Assignment."App ID", '8f42bceb-ae75-4611-b786-3775d870a86c');
        Assignment.Insert();
    end;

    local procedure PrepareInput(TaskDescription: Text) Request: JsonObject
    begin
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Request.Add('task', TaskDescription);
    end;

    local procedure VerifyPublishedRecording(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        RecordingId: Guid;
    begin
        Request := PublishedExampleRequest(LanguageId);
        Assert.IsTrue(Request.Contains('userName'), LastResponse);
        Assert.IsTrue(Request.Contains('task'), LastResponse);
        Substitute(Request, '<existing-demo-user-name>', TargetUser."User Name");
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Prepare", Request, LanguageId);
        Assert.IsTrue(Response.GetText('recordingUrl').Contains('page=73741180'), 'The example replay returns recordingUrl. ' + LastResponse);
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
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
    begin
        Types.Add('CSP.PermissionRecording.Prepare');
        Chapters.Add('examples');
        HelpRequest.Add('messageTypes', Types);
        HelpRequest.Add('chapters', Chapters);
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", HelpRequest, LanguageId);
        Assert.IsFalse(Response.Contains('code'), LastResponse);
        Assert.IsTrue(Response.Get('result', ResultToken), LastResponse);
        Assert.IsTrue(ResultToken.AsArray().Get(0, RowToken), LastResponse);
        Assert.IsTrue(RowToken.AsObject().Get('examples', ExamplesToken), LastResponse);
        Assert.IsTrue(ExamplesToken.AsArray().Get(0, ExampleToken), LastResponse);
        Assert.IsTrue(ExampleToken.AsObject().Get('request', RequestToken), LastResponse);
        Assert.IsTrue(RequestToken.IsObject(), 'The published request must be a JSON object. ' + LastResponse);
        Request := RequestToken.AsObject();
    end;

    local procedure Substitute(var Request: JsonObject; Placeholder: Text; Value: Text)
    var
        RequestText: Text;
        Position: Integer;
        Updated: Text;
    begin
        Request.WriteTo(RequestText);
        Position := StrPos(RequestText, Placeholder);
        Assert.AreNotEqual(0, Position, RequestText);
        Updated := CopyStr(RequestText, 1, Position - 1) + Value + CopyStr(RequestText, Position + StrLen(Placeholder));
        Clear(Request);
        Assert.IsTrue(Request.ReadFrom(Updated), Updated);
    end;

    local procedure Analyse(Recording: Record "CSP Recording ori"; LanguageId: Integer): JsonObject
    var
        Request: JsonObject;
    begin
        Request.Add('recordingId', Format(Recording.Id, 0, 4));
        exit(Dispatch("Message Type ori"::"CSP.PermissionRecording.Analyse", Request, LanguageId));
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

    local procedure Cleanup()
    var
        Recording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
        Assignment: Record "Access Control";
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        RecordingId: Guid;
        RequestId: Guid;
        RoleId: Code[20];
    begin
        GateSession.UseSignedInUser();
        foreach RecordingId in RecordingIds do begin
            Entry.SetRange("Recording ID", RecordingId);
            Entry.DeleteAll();
            if Recording.Get(RecordingId) then begin
                if Recording."Draft Role ID" <> '' then
                    Roles.Add(Recording."Draft Role ID");
                Recording.Delete();
            end;
        end;
        foreach RoleId in Roles do begin
            Permission.SetRange("Role ID", RoleId);
            Permission.DeleteAll();
            TenantSet.SetRange("Role ID", RoleId);
            TenantSet.DeleteAll();
        end;
        foreach RequestId in RequestIds do begin
            Audit.SetRange("Request Id", RequestId);
            Audit.DeleteAll();
            if Request.Get(RequestId) then
                Request.Delete();
        end;
        if not IsNullGuid(TargetUser."User Security ID") then begin
            Assignment.SetRange("User Security ID", TargetUser."User Security ID");
            Assignment.DeleteAll();
            if TargetUser.Find() then
                TargetUser.Delete();
            Clear(TargetUser);
        end;
        Clear(RecordingIds);
        Clear(Roles);
        Clear(RequestIds);
    end;
}

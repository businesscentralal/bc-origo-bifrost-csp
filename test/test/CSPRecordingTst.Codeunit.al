namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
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
    procedure Scenario_AC01NativeRecording1033()
    begin
        // [SCENARIO] Exercise the issue acceptance criterion through the user or Dispatcher surface.
        Initialize();
        VerifyNativeRecording(1033);
        Cleanup();
    end;

    /// <summary>AC01NativeRecording in language 1039.</summary>
    [Test]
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
        Assert.IsTrue(Response.GetText('draftRoleId').StartsWith('CSP-'), 'Draft follows the CSP-user-date naming convention.');
        Assert.IsTrue(StrLen(Response.GetText('draftRoleId')) <= 20, 'Native Role ID limit.');
        Evaluate(RecordingId, Response.GetText('recordingId'));
        RecordingIds.Add(RecordingId);
        Assert.IsTrue(Response.GetText('recordingUrl').Contains('page=73741180'), 'The response links to the recording page.');
        Assert.IsTrue(UpperCase(Response.GetText('recordingUrl')).Contains(UpperCase(Format(RecordingId, 0, 4))), 'The deep link is filtered to the requested recording.');
        Request.Add('recordingId', Response.GetText('recordingId'));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.AreEqual(0, Response.GetArray('entries').Count(), 'A new request has no recording yet.');
        Assert.AreEqual(BeforeAssignments, Assignment.Count(), 'Prepare/Get never assign anything.');
        Assert.AreEqual(BeforeSets, TenantSet.Count(), 'Prepare does not create the native draft.');
    end;

    local procedure VerifyNativeRecording(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
        Entry: Record "CSP Recording Entry ori";
        Fixture: Record "XREC Standard Tst ori";
        Assignment: Record "Access Control";
        RecordingPage: TestPage "CSP Recording ori";
        Request: JsonObject;
        Response: JsonObject;
        RecordingId: Guid;
        PreviousLanguage: Integer;
    begin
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
        Assignment.SetRange("Role ID", Recording."Draft Role ID");
        Assert.IsTrue(Assignment.IsEmpty(), 'The draft is never assigned.');
        Clear(Request);
        Request.Add('recordingId', Format(Recording.Id, 0, 4));
        Response := Dispatch("Message Type ori"::"CSP.PermissionRecording.Get", Request, LanguageId);
        Assert.IsTrue(Response.GetArray('entries').Count() > 0, 'Get exposes native recorded entries.');
        Fixture.Delete();
    end;

    local procedure VerifyWrongOwner(LanguageId: Integer)
    var
        Recording: Record "CSP Recording ori";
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
        asserterror RecordingPage.StartRecording.Invoke();
        RecordingPage.Close();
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

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Threading;

/// <summary>Tests of the job queue change types and the CSP.JobQueue.Prepare message type.</summary>
codeunit 98442 "CSP JobQueue Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        LastResponse: Text;

    /// <summary>JobQueueHold requests retain their 1440-minute review window.</summary>
    [Test]
    procedure Scenario_AC01_JobQueueHold_Expiry1440()
    begin
        // Story #51, AC01 | Time: pure minute calculation, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] The JobQueueHold change type.
        // [WHEN] The typed expiry is calculated.
        // [THEN] The review window is 1440 minutes.
        Assert.AreEqual(1440, Mgt.GetExpiryMinutes("CSP Change Type ori"::JobQueueHold), 'JobQueueHold expiry in minutes.');
    end;

    /// <summary>JobQueueReady requests retain their 1440-minute review window.</summary>
    [Test]
    procedure Scenario_AC02_JobQueueReady_Expiry1440()
    begin
        // Story #51, AC02 | Time: pure minute calculation, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] The JobQueueReady change type.
        // [WHEN] The typed expiry is calculated.
        // [THEN] The review window is 1440 minutes.
        Assert.AreEqual(1440, Mgt.GetExpiryMinutes("CSP Change Type ori"::JobQueueReady), 'JobQueueReady expiry in minutes.');
    end;

    /// <summary>JobQueueRestart requests retain their 1440-minute review window.</summary>
    [Test]
    procedure Scenario_AC03_JobQueueRestart_Expiry1440()
    begin
        // Story #51, AC03 | Time: pure minute calculation, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] The JobQueueRestart change type.
        // [WHEN] The typed expiry is calculated.
        // [THEN] The review window is 1440 minutes.
        Assert.AreEqual(1440, Mgt.GetExpiryMinutes("CSP Change Type ori"::JobQueueRestart), 'JobQueueRestart expiry in minutes.');
    end;

    /// <summary>JobQueueReassign requests retain their 1440-minute review window.</summary>
    [Test]
    procedure Scenario_AC04_JobQueueReassign_Expiry1440()
    begin
        // Story #51, AC04 | Time: pure minute calculation, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] The JobQueueReassign change type.
        // [WHEN] The typed expiry is calculated.
        // [THEN] The review window is 1440 minutes.
        Assert.AreEqual(1440, Mgt.GetExpiryMinutes("CSP Change Type ori"::JobQueueReassign), 'JobQueueReassign expiry in minutes.');
    end;

    /// <summary>AccessControl requests retain their 60-minute review window.</summary>
    [Test]
    procedure Scenario_AC05_AccessControl_Expiry60()
    begin
        // Story #51, AC05 | Time: pure minute calculation, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] The AccessControl change type.
        // [WHEN] The typed expiry is calculated.
        // [THEN] The review window is 60 minutes.
        Assert.AreEqual(60, Mgt.GetExpiryMinutes("CSP Change Type ori"::AccessControl), 'AccessControl expiry in minutes.');
    end;

    /// <summary>UserState requests retain their 60-minute review window.</summary>
    [Test]
    procedure Scenario_AC06_UserState_Expiry60()
    begin
        // Story #51, AC06 | Time: pure minute calculation, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] The UserState change type.
        // [WHEN] The typed expiry is calculated.
        // [THEN] The review window is 60 minutes.
        Assert.AreEqual(60, Mgt.GetExpiryMinutes("CSP Change Type ori"::UserState), 'UserState expiry in minutes.');
    end;

    /// <summary>Bundle requests retain their 60-minute review window.</summary>
    [Test]
    procedure Scenario_AC07_Bundle_Expiry60()
    begin
        // Story #51, AC07 | Time: pure minute calculation, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] The Bundle change type.
        // [WHEN] The typed expiry is calculated.
        // [THEN] The review window is 60 minutes.
        Assert.AreEqual(60, Mgt.GetExpiryMinutes("CSP Change Type ori"::Bundle), 'Bundle expiry in minutes.');
    end;

    /// <summary>Create persists the complete 24-hour window for job queue owner reassignment.</summary>
    [Test]
    procedure Scenario_AC08_ReassignCreate_ExpiresAfter24h()
    var
        Entry: Record "Job Queue Entry";
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
    begin
        // Story #51, AC08 | Time: persisted Requested At, WorkDate ignored | Risk: None
        Initialize();
        // [GIVEN] A job queue entry on hold and a different target owner.
        NewEntry(Entry, Entry.Status::"On Hold");
        // [WHEN] Prepare creates a pending reassignment request.
        RequestId := Prepare("CSP Change Type ori"::JobQueueReassign, ReassignPayload(Entry.ID, NewUser()));
        Request.Get(RequestId);
        // [THEN] It expires exactly 1440 minutes after staging and remains pending.
        Assert.AreEqual(Request."Requested At" + 1440 * 60000, Request."Expires At", 'Reassign expires exactly 24 hours after staging.');
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'Staging must not apply the request.');
    end;

    /// <summary>Hold applies only after the confirmation.</summary>
    [Test]
    procedure Scenario_AC01_Hold_Applies()
    var
        Entry: Record "Job Queue Entry";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::Ready);
        RequestId := Prepare("CSP Change Type ori"::JobQueueHold, EntryPayload(Entry.ID));
        Assert.AreEqual(Entry.Status::Ready, GetStatus(Entry.ID), 'Nothing applies before the confirmation.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.AreEqual(Entry.Status::"On Hold", GetStatus(Entry.ID), 'The entry must be on hold.');
    end;

    /// <summary>Set Ready applies to an entry on hold.</summary>
    [Test]
    procedure Scenario_AC01_Ready_Applies()
    var
        Entry: Record "Job Queue Entry";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::"On Hold");
        RequestId := Prepare("CSP Change Type ori"::JobQueueReady, EntryPayload(Entry.ID));
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.AreEqual(Entry.Status::Ready, GetStatus(Entry.ID), 'The entry must be ready.');
    end;

    /// <summary>Hold and Ready work on several entries in one request.</summary>
    [Test]
    procedure Scenario_AC01_Hold_ManyEntries_Applies()
    var
        First: Record "Job Queue Entry";
        Second: Record "Job Queue Entry";
        Payload: JsonObject;
        Ids: JsonArray;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        NewEntry(First, First.Status::Ready);
        NewEntry(Second, Second.Status::Error);
        Ids.Add(Format(First.ID, 0, 4));
        Ids.Add(Format(Second.ID, 0, 4));
        Payload.Add('entryIds', Ids);
        RequestId := Prepare("CSP Change Type ori"::JobQueueHold, Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.AreEqual(First.Status::"On Hold", GetStatus(First.ID), 'First entry.');
        Assert.AreEqual(First.Status::"On Hold", GetStatus(Second.ID), 'Second entry.');
    end;

    /// <summary>Restart of an errored entry resets the error; applying twice is refused.</summary>
    [Test]
    procedure Scenario_AC02_Restart_ErroredEntry_Applies_TwiceRefused()
    var
        Entry: Record "Job Queue Entry";
        RequestId: Guid;
        SecondId: Guid;
        ResultText: Text;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::Error);
        RequestId := Prepare("CSP Change Type ori"::JobQueueRestart, EntryPayload(Entry.ID));
        SecondId := Prepare("CSP Change Type ori"::JobQueueRestart, EntryPayload(Entry.ID));
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.AreEqual(Entry.Status::Ready, GetStatus(Entry.ID), 'The entry must be ready again.');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'The same request cannot be applied twice.');
        Assert.IsFalse(Mgt.Confirm(SecondId, ResultText), 'A second request for the already restarted entry must be refused.');
    end;

    /// <summary>An entry that is ready cannot be restarted.</summary>
    [Test]
    procedure Scenario_AC01_Restart_ReadyEntry_Refused()
    var
        Entry: Record "Job Queue Entry";
        Response: JsonObject;
        Token: JsonToken;
    begin
        Initialize();
        AssignCspRole();
        NewEntry(Entry, Entry.Status::Ready);
        Response := Call(1033, 'JobQueueRestart', EntryPayload(Entry.ID));
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'A ready entry cannot be restarted. ' + LastResponse);
    end;

    /// <summary>Reassign changes the user.</summary>
    [Test]
    procedure Scenario_AC01_Reassign_Applies()
    var
        Entry: Record "Job Queue Entry";
        NewUserName: Text;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::"On Hold");
        NewUserName := NewUser();
        RequestId := Prepare("CSP Change Type ori"::JobQueueReassign, ReassignPayload(Entry.ID, NewUserName));
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Entry.Get(Entry.ID);
        Assert.AreEqual(UpperCase(NewUserName), UpperCase(Entry."User ID"), 'The user must be changed.');
    end;

    /// <summary>Reassign warns when the new owner lacks permission to run the object.</summary>
    [Test]
    procedure Scenario_AC03_Reassign_WarnsOnMissingPermission()
    var
        Entry: Record "Job Queue Entry";
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        FixtureUser: Record User;
        RequestId: Guid;
        FixtureNameTok: Label 'CSPJQ-NOEXEC-FIXTURE', Locked = true;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::"On Hold");
        Entry."Object ID to Run" := Codeunit::"CSP Test Applier Tst ori";
        Entry."Job Queue Category Code" := '';
        Entry.Modify();
        FixtureUser.SetRange("User Name", FixtureNameTok);
        if not FixtureUser.FindFirst() then begin
            FixtureUser.Init();
            FixtureUser."User Security ID" := CreateGuid();
            FixtureUser."User Name" := FixtureNameTok;
            FixtureUser.State := FixtureUser.State::Enabled;
            FixtureUser.Insert(true);
        end;
        RequestId := Prepare("CSP Change Type ori"::JobQueueReassign, ReassignPayload(Entry.ID, FixtureUser."User Name"));
        Request.Get(RequestId);
        PermissionsMock.Stop();
        Mgt.Describe(Request, TempLines);
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        TempLines.SetRange(Warning, true);
        Assert.AreEqual(1, TempLines.Count(), 'A user without any permission must give exactly one warning.');
        TempLines.FindFirst();
        Assert.IsTrue(TempLines.Description.Contains(FixtureUser."User Name"), 'The missing-permission warning must name the new user.');
        Assert.IsTrue(TempLines.Description.Contains('98407'), 'The missing-permission warning must name the noncritical codeunit.');
    end;

    /// <summary>The preview shows the status before and after, and a critical job gets a warning.</summary>
    [Test]
    procedure Scenario_AC01_Describe_ShowsBeforeAfter_CriticalWarning()
    var
        Entry: Record "Job Queue Entry";
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::Ready);
        Entry."Job Queue Category Code" := 'POSTING';
        Entry.Modify();
        RequestId := Prepare("CSP Change Type ori"::JobQueueHold, EntryPayload(Entry.ID));
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Before, 'Ready');
        TempLines.SetRange(After, 'On Hold');
        Assert.AreEqual(1, TempLines.Count(), 'The preview must show Ready to On Hold once.');
        TempLines.Reset();
        TempLines.SetRange(Warning, true);
        Assert.AreEqual(1, TempLines.Count(), 'A posting job must be flagged as critical.');
    end;

    /// <summary>A change after the request was prepared makes the confirmation fail.</summary>
    [Test]
    procedure Scenario_AC01_StaleFingerprint_Refused()
    var
        Entry: Record "Job Queue Entry";
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::Ready);
        RequestId := Prepare("CSP Change Type ori"::JobQueueHold, EntryPayload(Entry.ID));
        Entry.Get(Entry.ID);
        Entry."User ID" := 'CHANGED';
        Entry.Modify();
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A stale request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a stale request.');
        Assert.AreEqual(Entry.Status::Ready, GetStatus(Entry.ID), 'Nothing may be applied.');
    end;

    /// <summary>A confirmer without permission on job queue entries is refused.</summary>
    [Test]
    procedure Scenario_AC01_ConfirmerWithoutPermission_Refused()
    var
        Entry: Record "Job Queue Entry";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        NewEntry(Entry, Entry.Status::Ready);
        RequestId := Prepare("CSP Change Type ori"::JobQueueHold, EntryPayload(Entry.ID));
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without permission must be refused.');
        PermissionsMock.Set('SUPER');
        Assert.AreEqual(Entry.Status::Ready, GetStatus(Entry.ID), 'Nothing may be applied.');
    end;

    /// <summary>The English notes chapter includes the complete review window.</summary>
    [Test]
    procedure Scenario_AC10_HelpNotes_1033()
    begin
        // Story #51, AC10 | Time: none, WorkDate ignored | Risk: None
        VerifyHelpNotes(1033);
    end;

    /// <summary>The Icelandic call retains the English runtime help contract.</summary>
    [Test]
    procedure Scenario_AC10_HelpNotes_1039()
    begin
        // Story #51, AC10 | Time: none, WorkDate ignored | Risk: None
        VerifyHelpNotes(1039);
    end;

    local procedure VerifyHelpNotes(LanguageId: Integer)
    var
        PrepareMessage: Codeunit "CSP Msg JobQueue Prepare ori";
        Notes: Text;
        HasNotes: Boolean;
        OriginalLanguage: Integer;
    begin
        Initialize();
        // Help is an agent surface with no page action; exercise the contract directly.
        OriginalLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        HasNotes := PrepareMessage.GetNotes(Notes);
        GlobalLanguage(OriginalLanguage);
        Assert.IsTrue(HasNotes, 'The notes chapter must be available.');
        Assert.IsTrue(Notes.Contains('The request expires after 24 hours.'), 'The notes must contain the request expiry sentence.');
        Assert.IsTrue(Notes.Contains('JobQueueReassign'), 'The notes must retain the reassign payload contract.');
    end;

    /// <summary>Through the Dispatcher in English.</summary>
    [Test]
    procedure Scenario_AC04_Prepare_Dispatcher_1033()
    begin
        Initialize();
        VerifyPrepare(1033, 'must be one of');
    end;

    /// <summary>Through the Dispatcher in Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_Prepare_Dispatcher_1039()
    begin
        Initialize();
        VerifyPrepare(1039, 'verður að vera');
    end;

    local procedure VerifyPrepare(LanguageId: Integer; ExpectedText: Text)
    var
        Entry: Record "Job Queue Entry";
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        Token: JsonToken;
    begin
        AssignCspRole();
        NewEntry(Entry, Entry.Status::Ready);
        Response := Call(LanguageId, 'JobQueueHold', EntryPayload(Entry.ID));
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'A CSP user must be able to prepare. ' + LastResponse);
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request must be pending.');
        Assert.AreEqual(Request."Requested At" + 24 * 3600000, Request."Expires At", 'The Dispatcher stages a full 24-hour review window.');
        Assert.AreEqual(Entry.Status::Ready, GetStatus(Entry.ID), 'Nothing may be applied by the call.');
        Response := Call(LanguageId, 'Nonsense', EntryPayload(Entry.ID));
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'An unknown change type must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error must be in the call language. ' + LastResponse);
        Response := Call(LanguageId, 'JobQueueHold', EntryPayload(CreateGuid()));
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'An unknown entry must be an error.');
    end;

    local procedure Call(LanguageId: Integer; ChangeType: Text; ChangePayload: JsonObject) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        RequestText: Text;
        ResponseText: Text;
        TaskId: Guid;
        MessageId: Guid;
        ResponseTime: Duration;
        Payload: JsonObject;
    begin
        Payload.Add('changeType', ChangeType);
        Payload.Add('payload', ChangePayload);
        Payload.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.JobQueue.Prepare", "Message Version ori"::"1.0", 'csp-jobqueue-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    local procedure Prepare(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject): Guid
    var
        ConfirmUrl: Text;
    begin
        exit(Mgt.Create(ChangeType, Payload, 'x', ConfirmUrl));
    end;

    local procedure EntryPayload(EntryId: Guid) Payload: JsonObject
    begin
        Payload.Add('entryId', Format(EntryId, 0, 4));
    end;

    local procedure ReassignPayload(EntryId: Guid; UserName: Text) Payload: JsonObject
    begin
        Payload := EntryPayload(EntryId);
        Payload.Add('userId', UserName);
    end;

    local procedure GetStatus(EntryId: Guid): Option
    var
        Entry: Record "Job Queue Entry";
    begin
        Entry.Get(EntryId);
        exit(Entry.Status);
    end;

    local procedure NewEntry(var Entry: Record "Job Queue Entry"; NewStatus: Option)
    begin
        Entry.Init();
        Entry.ID := CreateGuid();
        Entry."Object Type to Run" := Entry."Object Type to Run"::Codeunit;
        Entry."Object ID to Run" := Codeunit::"CSP Gate ori";
        Entry.Description := 'CSP test job';
        Entry.Insert();
        Entry.Status := NewStatus;
        Entry."User ID" := 'CSPTESTOWNER';
        Entry.Modify();
    end;

    local procedure NewUser(): Text
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPJQ' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Enabled;
        User.Insert(true);
        exit(User."User Name");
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

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
    end;
}

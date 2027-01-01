namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Staging v2 message types through Foundation's Dispatcher (issue #53): CSP.ChangeRequests.List,
/// CSP.ChangeRequest.Preview, CSP.ChangeRequest.Cancel and CSP.ChangeAudit.Get, their refusals before any write,
/// the Foundation role extensions and the generic Data.Records write and insert guard on the staging tables.
/// </summary>
codeunit 98414 "CSP Staging Msg Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        State: Codeunit "CSP Test State Tst ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        PermissionsMock: Codeunit "Permissions Mock";
        TestUser: Codeunit "CSP Test Gate User ori";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        TestSetTok: Label 'CSP Stg Msg Test ori', Locked = true;
        OtherUserTok: Label 'CSPSTG53OTHER', Locked = true;
        MissingEnTok: Label 'Provide requestId.', Locked = true;
        MissingIsTok: Label 'Tilgreindu requestId.', Locked = true;
        NotGuidEnTok: Label 'requestId must be a GUID.', Locked = true;
        NotGuidIsTok: Label 'requestId verður að vera GUID.', Locked = true;
        ProvideEnTok: Label 'Send requestId in data and call again.', Locked = true;
        ProvideIsTok: Label 'Sendu requestId í data og kallaðu aftur.', Locked = true;
        SendIdEnTok: Label 'Send the id that was returned when the change was prepared.', Locked = true;
        SendIdIsTok: Label 'Sendu auðkennið sem kom þegar breytingin var undirbúin.', Locked = true;
        ExpiredEnTok: Label 'Change request %1 expired at %2 and cannot be previewed.', Locked = true;
        ExpiredIsTok: Label 'Breytingarbeiðni %1 rann út %2 og ekki er hægt að forskoða hana.', Locked = true;
        ClosedEnTok: Label 'Change request %1 is Expired and cannot be previewed.', Locked = true;
        ClosedIsTok: Label 'Breytingarbeiðni %1 er Expired og ekki er hægt að forskoða hana.', Locked = true;
        NextStepEnTok: Label 'Prepare the change again and preview the new request.', Locked = true;
        NextStepIsTok: Label 'Undirbúðu breytinguna aftur og forskoðaðu nýju beiðnina.', Locked = true;
        EmptyGuid: Guid;
        LastResponse: Text;

    // ---------- CSP.ChangeRequests.List ----------

    /// <summary>AC01: List without parameters returns requests newest Requested At first, in English.</summary>
    [Test]
    procedure Scenario_AC01_List_Default_1033()
    begin
        VerifyListDefault(1033);
    end;

    /// <summary>AC01: List without parameters returns requests newest Requested At first, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC01_List_Default_1039()
    begin
        VerifyListDefault(1039);
    end;

    /// <summary>AC02: List with status Cancelled returns only Cancelled requests.</summary>
    [Test]
    procedure Scenario_AC02_List_StatusFilter()
    var
        Response: JsonObject;
        Requests: JsonArray;
        Entry: JsonToken;
        CancelledId: Guid;
        PendingId: Guid;
        ResultText: Text;
        FoundCancelled: Boolean;
    begin
        Initialize(true);
        CancelledId := NewRequest();
        Assert.IsTrue(Mgt.Cancel(CancelledId, ResultText), ResultText);
        PendingId := NewRequest();

        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", 1033, '{"status":"Cancelled","limit":500}');

        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Requests := ArrayValue(Response, 'requests');
        foreach Entry in Requests do begin
            Assert.AreEqual('Cancelled', TextValue(Entry.AsObject(), 'requestStatus'), 'Only Cancelled requests are listed.');
            Assert.AreNotEqual(IdText(PendingId), TextValue(Entry.AsObject(), 'requestId'), 'A pending request is not listed.');
            if TextValue(Entry.AsObject(), 'requestId') = IdText(CancelledId) then
                FoundCancelled := true;
        end;
        Assert.IsTrue(FoundCancelled, 'The cancelled request is listed. ' + LastResponse);
    end;

    /// <summary>AC03: List reports an open request past expiry as requestStatus Expired.</summary>
    [Test]
    procedure Scenario_AC03_List_PastExpiry_Effective()
    var
        Response: JsonObject;
        Requests: JsonArray;
        Entry: JsonToken;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewExpiredRequest('CSPLIST53A');
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", 1033, '{"requestedBy":"CSPLIST53A"}');
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Requests := ArrayValue(Response, 'requests');
        Assert.AreEqual(1, Requests.Count(), LastResponse);
        Requests.Get(0, Entry);
        Assert.AreEqual(IdText(RequestId), TextValue(Entry.AsObject(), 'requestId'), LastResponse);
        Assert.AreEqual('Expired', TextValue(Entry.AsObject(), 'requestStatus'), 'An open request past its expiry is reported as Expired.');
    end;

    /// <summary>AC04: List of a Pending request past expiry leaves its stored Status Pending and writes no audit row.</summary>
    [Test]
    procedure Scenario_AC04_List_PastExpiry_StoredPending()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewExpiredRequest('CSPLIST53B');
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", 1033, '{"requestedBy":"CSPLIST53B"}');
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The list must not store Expired.');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'The list must not write an audit row.');
    end;

    /// <summary>AC05: List with an unknown status name returns InvalidParameter.</summary>
    [Test]
    procedure Scenario_AC05_List_BadStatus()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", 1033, '{"status":"Done"}');
        CheckRefusal(Response, 'InvalidParameter', 'status');
    end;

    /// <summary>AC06: List with limit 501 returns InvalidParameter.</summary>
    [Test]
    procedure Scenario_AC06_List_BadLimit()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", 1033, '{"limit":501}');
        CheckRefusal(Response, 'InvalidParameter', 'limit');
    end;

    /// <summary>List refuses a key it does not accept.</summary>
    [Test]
    procedure Scenario_List_UnknownKey()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", 1033, '{"payload":"x"}');
        CheckRefusal(Response, 'UnknownParameter', 'payload');
    end;

    // ---------- CSP.ChangeRequest.Preview ----------

    /// <summary>AC07: Preview of a Pending request returns requestStatus Validated, in English.</summary>
    [Test]
    procedure Scenario_AC07_Preview_Status_1033()
    begin
        VerifyPreviewStatus(1033);
    end;

    /// <summary>AC07: Preview of a Pending request returns requestStatus Validated, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC07_Preview_Status_1039()
    begin
        VerifyPreviewStatus(1039);
    end;

    /// <summary>AC08: Preview of a Pending request returns its dry-run lines with matching lineCount.</summary>
    [Test]
    procedure Scenario_AC08_Preview_Lines()
    var
        Response: JsonObject;
        Lines: JsonArray;
        Line: JsonToken;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, RequestBody(NewRequest()));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Lines := ArrayValue(Response, 'lines');
        Assert.AreEqual(1, Lines.Count(), 'The test applier describes one line. ' + LastResponse);
        Assert.AreEqual(Format(Lines.Count()), TextValue(Response, 'lineCount'), 'lineCount matches the lines.');
        Lines.Get(0, Line);
        Assert.AreEqual('Test value', TextValue(Line.AsObject(), 'description'), LastResponse);
        Assert.AreEqual('after', TextValue(Line.AsObject(), 'after'), LastResponse);
        Assert.AreEqual('0', TextValue(Response, 'warningCount'), LastResponse);
    end;

    /// <summary>AC09: Preview leaves the test target table unchanged.</summary>
    [Test]
    procedure Scenario_AC09_Preview_NoTargetWrite()
    var
        Target: Record "CSP Test Target Tst ori";
        Response: JsonObject;
        TargetBefore: Integer;
    begin
        Initialize(true);
        TargetBefore := Target.Count();
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, RequestBody(NewRequest()));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual(TargetBefore, Target.Count(), 'Preview must not write target data.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Preview must not apply.');
    end;

    /// <summary>AC10: Preview of an Applied request returns PreconditionFailed.</summary>
    [Test]
    procedure Scenario_AC10_Preview_NotOpen_Code()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, RequestBody(NewAppliedRequest()));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
    end;

    /// <summary>AC11: Preview of an Applied request adds no audit row.</summary>
    [Test]
    procedure Scenario_AC11_Preview_NotOpen_NoAudit()
    var
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewAppliedRequest();
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, RequestBody(RequestId));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'A refused preview must not write an audit row.');
    end;

    /// <summary>AC12: Preview of an open request past expiry returns PreconditionFailed.</summary>
    [Test]
    procedure Scenario_AC12_Preview_Expired_Code()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, RequestBody(NewExpiredRequest('')));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
    end;

    /// <summary>AC13: Preview of a Pending request past expiry leaves its stored Status Pending and adds no audit row.</summary>
    [Test]
    procedure Scenario_AC13_Preview_Expired_StoredPending()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewExpiredRequest('');
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, RequestBody(RequestId));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'A refused preview must not store Expired.');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'A refused preview must not write an audit row.');
    end;

    /// <summary>CSP#184 AC1: the refusal of an expired request gives the expiry time and the next step, and writes nothing. Language 1033.</summary>
    [Test]
    procedure Scenario_184_Preview_Expired_Text1033()
    begin
        VerifyExpiredPreview(1033, ExpiredEnTok, NextStepEnTok);
    end;

    /// <summary>CSP#184 AC1: the refusal of an expired request gives the expiry time and the next step, and writes nothing. Language 1039.</summary>
    [Test]
    procedure Scenario_184_Preview_Expired_Text1039()
    begin
        VerifyExpiredPreview(1039, ExpiredIsTok, NextStepIsTok);
    end;

    /// <summary>CSP#184 AC1: a request stored as Expired is refused with the text for a closed request. Language 1033.</summary>
    [Test]
    procedure Scenario_184_Preview_StoredExpired_Text1033()
    begin
        VerifyClosedPreview(1033, ClosedEnTok, NextStepEnTok);
    end;

    /// <summary>CSP#184 AC1: a request stored as Expired is refused with the text for a closed request. Language 1039.</summary>
    [Test]
    procedure Scenario_184_Preview_StoredExpired_Text1039()
    begin
        VerifyClosedPreview(1039, ClosedIsTok, NextStepIsTok);
    end;

    /// <summary>AC14: Preview after the fingerprint changed returns validated false; the request becomes Failed (existing lifecycle).</summary>
    [Test]
    procedure Scenario_AC14_Preview_FingerprintChanged()
    var
        Request: Record "CSP Change Request ori";
        Target: Record "CSP Test Target Tst ori";
        Response: JsonObject;
        RequestId: Guid;
        TargetBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        State.SetFingerprint('changed');
        TargetBefore := Target.Count();
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, RequestBody(RequestId));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('false', TextValue(Response, 'validated'), LastResponse);
        Assert.AreEqual('Failed', TextValue(Response, 'requestStatus'), LastResponse);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'A changed target fails the request.');
        Assert.AreEqual(TargetBefore, Target.Count(), 'Target data stays unchanged.');
    end;

    /// <summary>Preview refuses a key it does not accept.</summary>
    [Test]
    procedure Scenario_Preview_UnknownKey()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, '{"requestId":"11111111-1111-1111-1111-111111111111","apply":true}');
        CheckRefusal(Response, 'UnknownParameter', 'apply');
    end;

    /// <summary>Preview refuses a request id that is not a GUID, and an unknown request id.</summary>
    [Test]
    procedure Scenario_Preview_BadRequestId()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, '{"requestId":"not-a-guid"}');
        CheckRefusal(Response, 'InvalidParameterFormat', 'requestId');
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, '{}');
        CheckRefusal(Response, 'MissingParameter', 'requestId');
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", 1033, '{"requestId":"11111111-1111-1111-1111-111111111111"}');
        CheckRefusal(Response, 'RecordNotFound', 'requestId');
    end;

    // ---------- requestId of the four types (CSP#200) ----------

    /// <summary>CSP#200: an omitted, empty, blank or null requestId is refused as missing by all four types and nothing is written, in English.</summary>
    [Test]
    procedure Scenario_200_MissingRequestId_1033()
    begin
        VerifyMissingRequestId(1033, MissingEnTok, ProvideEnTok);
    end;

    /// <summary>CSP#200: a requestId that is not a GUID is refused by all four types and nothing is written, in English.</summary>
    [Test]
    procedure Scenario_200_MalformedRequestId_1033()
    begin
        VerifyMalformedRequestId(1033, NotGuidEnTok, SendIdEnTok);
    end;

    /// <summary>CSP#200: all four types accept a valid requestId with and without braces, in English.</summary>
    [Test]
    procedure Scenario_200_ValidRequestId_1033()
    begin
        VerifyValidRequestId(1033, false);
        VerifyValidRequestId(1033, true);
    end;

    /// <summary>CSP#200: an omitted, empty, blank or null requestId is refused as missing by all four types and nothing is written, in Icelandic.</summary>
    [Test]
    procedure Scenario_200_MissingRequestId_1039()
    begin
        VerifyMissingRequestId(1039, MissingIsTok, ProvideIsTok);
    end;

    /// <summary>CSP#200: a requestId that is not a GUID is refused by all four types and nothing is written, in Icelandic.</summary>
    [Test]
    procedure Scenario_200_MalformedRequestId_1039()
    begin
        VerifyMalformedRequestId(1039, NotGuidIsTok, SendIdIsTok);
    end;

    /// <summary>CSP#200: all four types accept a valid requestId with and without braces, in Icelandic.</summary>
    [Test]
    procedure Scenario_200_ValidRequestId_1039()
    begin
        VerifyValidRequestId(1039, false);
        VerifyValidRequestId(1039, true);
    end;

    // ---------- CSP.ChangeRequest.Cancel ----------

    /// <summary>AC15: Cancel of the caller's own Pending request stores Status Cancelled, in English.</summary>
    [Test]
    procedure Scenario_AC15_Cancel_Own_1033()
    begin
        VerifyCancelOwn(1033);
    end;

    /// <summary>AC15: Cancel of the caller's own Pending request stores Status Cancelled, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC15_Cancel_Own_1039()
    begin
        VerifyCancelOwn(1039);
    end;

    /// <summary>AC16: Cancel of another user's request returns PermissionDenied, in the call language.</summary>
    [Test]
    procedure Scenario_AC16_Cancel_OtherUser_Code()
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Cancel", 1039, RequestBody(NewOtherUserRequest()));
        CheckRefusal(Response, 'PermissionDenied', 'requestId');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('Aðeins'), 'The refusal must be in the call language. ' + LastResponse);
    end;

    /// <summary>AC17: Cancel of another user's request adds no audit row and keeps the request open.</summary>
    [Test]
    procedure Scenario_AC17_Cancel_OtherUser_NoAudit()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewOtherUserRequest();
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Cancel", 1033, RequestBody(RequestId));
        CheckRefusal(Response, 'PermissionDenied', 'requestId');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'A refused cancel must not write an audit row.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'A refused cancel leaves the request pending.');
    end;

    /// <summary>AC18: Cancel of an Applied request returns PreconditionFailed.</summary>
    [Test]
    procedure Scenario_AC18_Cancel_NotOpen_Code()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Cancel", 1033, RequestBody(NewAppliedRequest()));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
    end;

    /// <summary>AC19: Cancel of an Applied request adds no audit row.</summary>
    [Test]
    procedure Scenario_AC19_Cancel_NotOpen_NoAudit()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewAppliedRequest();
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Cancel", 1033, RequestBody(RequestId));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'A refused cancel must not write an audit row.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'A refused cancel leaves the request applied.');
    end;

    /// <summary>AC20: Cancel by a non-CSP caller returns PermissionDenied and writes nothing.</summary>
    [Test]
    procedure Scenario_AC20_Cancel_NonCsp()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        AuditBefore := AuditCount(RequestId);
        UseNonCspUser();
        Response := Call("Message Type ori"::"Test.CSP.ChangeRequest.Cancel", 1033, RequestBody(RequestId));
        TestUser.Set(EmptyGuid);
        CheckGateRefusal(Response);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The gate refusal leaves the request pending.');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'The gate refusal writes no audit row.');
    end;

    /// <summary>Cancel refuses a key it does not accept.</summary>
    [Test]
    procedure Scenario_Cancel_UnknownKey()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Cancel", 1033, '{"requestId":"11111111-1111-1111-1111-111111111111","reason":"x"}');
        CheckRefusal(Response, 'UnknownParameter', 'reason');
    end;

    // ---------- CSP.ChangeAudit.Get ----------

    /// <summary>AC21: ChangeAudit.Get returns Created, Validated, Cancelled rows in Entry No. order, in English.</summary>
    [Test]
    procedure Scenario_AC21_Audit_Rows_1033()
    begin
        VerifyAuditRows(1033);
    end;

    /// <summary>AC21: ChangeAudit.Get returns Created, Validated, Cancelled rows in Entry No. order, in Icelandic.</summary>
    [Test]
    procedure Scenario_AC21_Audit_Rows_1039()
    begin
        VerifyAuditRows(1039);
    end;

    /// <summary>AC22: ChangeAudit.Get with an unknown requestId returns RecordNotFound.</summary>
    [Test]
    procedure Scenario_AC22_Audit_Unknown()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeAudit.Get", 1033, '{"requestId":"11111111-1111-1111-1111-111111111111"}');
        CheckRefusal(Response, 'RecordNotFound', 'requestId');
    end;

    /// <summary>ChangeAudit.Get refuses a key it does not accept.</summary>
    [Test]
    procedure Scenario_ChangeAudit_UnknownKey()
    var
        Response: JsonObject;
    begin
        Initialize(true);
        Response := Call("Message Type ori"::"CSP.ChangeAudit.Get", 1033, '{"requestId":"11111111-1111-1111-1111-111111111111","entryNo":1}');
        CheckRefusal(Response, 'UnknownParameter', 'entryNo');
    end;

    // ---------- Gate per type ----------

    /// <summary>The CSP gate refuses CSP.ChangeRequests.List for a non-CSP user.</summary>
    [Test]
    procedure Scenario_Gate_List_NonCsp()
    begin
        VerifyGate("Message Type ori"::"Test.CSP.ChangeRequests.List", '{}');
    end;

    /// <summary>The CSP gate refuses CSP.ChangeRequest.Preview for a non-CSP user.</summary>
    [Test]
    procedure Scenario_Gate_Preview_NonCsp()
    begin
        VerifyGate("Message Type ori"::"Test.CSP.ChangeRequest.Preview", '{"requestId":"11111111-1111-1111-1111-111111111111"}');
    end;

    /// <summary>The CSP gate refuses CSP.ChangeRequest.Cancel for a non-CSP user.</summary>
    [Test]
    procedure Scenario_Gate_Cancel_NonCsp()
    begin
        VerifyGate("Message Type ori"::"Test.CSP.ChangeRequest.Cancel", '{"requestId":"11111111-1111-1111-1111-111111111111"}');
    end;

    /// <summary>The CSP gate refuses CSP.ChangeAudit.Get for a non-CSP user.</summary>
    [Test]
    procedure Scenario_Gate_ChangeAudit_NonCsp()
    begin
        VerifyGate("Message Type ori"::"Test.CSP.ChangeAudit.Get", '{"requestId":"11111111-1111-1111-1111-111111111111"}');
    end;

    // ---------- Permission sets ----------

    /// <summary>AC23: with only BIFROST CSP ori and the test set, Cancel succeeds.</summary>
    [Test]
    procedure Scenario_AC23_Cancel_CspSetOnly()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        PermissionsMock.Set(CspRoleTok);
        LowerPermissions.AddPermissionSet(TestSetTok);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Cancel", 1033, RequestBody(RequestId));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('Cancelled', TextValue(Response, 'requestStatus'), LastResponse);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Cancelled, Request.Status, 'Cancel stores Cancelled with the CSP set only.');
    end;

    /// <summary>AC24: with only BIFROST Full ori and the test set, a non-CSP user's Cancel is refused by the gate.</summary>
    [Test]
    procedure Scenario_AC24_FoundationFull_GateRefuses()
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        UseNonCspUser();
        PermissionsMock.Set('BIFROST Full ori');
        LowerPermissions.AddPermissionSet(TestSetTok);
        Response := Call("Message Type ori"::"Test.CSP.ChangeRequest.Cancel", 1033, RequestBody(RequestId));
        TestUser.Set(EmptyGuid);
        PermissionsMock.Set('SUPER');
        CheckGateRefusal(Response);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The gate refusal leaves the request pending.');
    end;

    /// <summary>AC25: with only BIFROST Read ori and the test set, a non-CSP user's ChangeAudit.Get is refused by the gate.</summary>
    [Test]
    procedure Scenario_AC25_FoundationRead_GateRefuses()
    var
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        UseNonCspUser();
        PermissionsMock.Set('BIFROST Read ori');
        LowerPermissions.AddPermissionSet(TestSetTok);
        Response := Call("Message Type ori"::"Test.CSP.ChangeAudit.Get", 1033, RequestBody(RequestId));
        TestUser.Set(EmptyGuid);
        PermissionsMock.Set('SUPER');
        CheckGateRefusal(Response);
    end;

    // ---------- Generic Data.Records guard ----------

    /// <summary>AC27: Data.Records.Set modifying a CSP Change Request row is refused and the row is unchanged.</summary>
    [Test]
    procedure Scenario_AC27_GenericWrite_Request()
    var
        Request: Record "CSP Change Request ori";
        TempArgument: Record "Message Argument ori" temporary;
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Assert.IsTrue(TempArgument.IsTableWriteRestrictedForDataRecords(Database::"CSP Change Request ori", true), 'Change requests are closed to generic writes, also with force.');
        Response := Call("Message Type ori"::"Data.Records.Set", 1033,
            '{"tableName":"CSP Change Request ori","data":[{"primaryKey":{"Id":"' + IdText(RequestId) + '"},"fields":{"Status":"Applied","TargetSummary":"hack"}}]}');
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The generic write must not change the status.');
        Assert.AreEqual('Target', Request."Target Summary", 'The generic write must not change the request.');
    end;

    /// <summary>AC28: Data.Records.Set on CSP Change Audit is refused and no audit row changes.</summary>
    [Test]
    procedure Scenario_AC28_GenericWrite_Audit()
    var
        Audit: Record "CSP Change Audit ori";
        TempArgument: Record "Message Argument ori" temporary;
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Audit.SetRange("Request Id", RequestId);
        Audit.FindFirst();
        AuditBefore := Audit.Count();
        Assert.IsTrue(TempArgument.IsTableWriteRestrictedForDataRecords(Database::"CSP Change Audit ori", true), 'The audit is closed to generic writes.');
        Response := Call("Message Type ori"::"Data.Records.Set", 1033,
            '{"tableName":"CSP Change Audit ori","data":[{"primaryKey":{"EntryNo":' + Format(Audit."Entry No.", 0, 9) + '},"fields":{"Detail":"hack"}}]}');
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Audit.Get(Audit."Entry No.");
        Assert.AreNotEqual('hack', Audit.Detail, 'The generic write must not change the audit row.');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'The generic write must not add an audit row.');
    end;

    /// <summary>AC29: Data.Records.Set modifying a CSP Change Step row is refused and the row is unchanged.</summary>
    [Test]
    procedure Scenario_AC29_GenericWrite_Step()
    var
        Step: Record "CSP Change Step ori";
        TempArgument: Record "Message Argument ori" temporary;
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Step.Init();
        Step."Request Id" := RequestId;
        Step."Step No." := 1;
        Step."Result Text" := 'seed';
        Step.Insert();
        Assert.IsTrue(TempArgument.IsTableWriteRestrictedForDataRecords(Database::"CSP Change Step ori", true), 'Change steps are closed to generic writes.');
        Response := Call("Message Type ori"::"Data.Records.Set", 1033,
            '{"tableName":"CSP Change Step ori","data":[{"primaryKey":{"RequestId":"' + IdText(RequestId) + '","StepNo":1},"fields":{"ResultText":"hack"}}]}');
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Step.Get(RequestId, 1);
        Assert.AreEqual('seed', Step."Result Text", 'The generic write must not change the step.');
    end;

    /// <summary>AC30: Data.Records.Set inserting a new CSP Change Request row is refused and nothing is inserted.</summary>
    [Test]
    procedure Scenario_AC30_GenericInsert_Request()
    var
        Request: Record "CSP Change Request ori";
        TempArgument: Record "Message Argument ori" temporary;
        RecRef: RecordRef;
        Response: JsonObject;
        NewId: Guid;
    begin
        Initialize(true);
        NewId := CreateGuid();
        RecRef.Open(Database::"CSP Change Request ori");
        Assert.IsTrue(TempArgument.IsTableInsertRestrictedForDataRecords(Database::"CSP Change Request ori", RecRef, true, false), 'Change requests are closed to generic inserts.');
        Response := Call("Message Type ori"::"Data.Records.Set", 1033,
            '{"tableName":"CSP Change Request ori","data":[{"primaryKey":{"Id":"' + IdText(NewId) + '"},"fields":{"Status":"Applied","TargetSummary":"hack"}}]}');
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.IsFalse(Request.Get(NewId), 'The generic insert must not create a request.');
    end;

    /// <summary>AC31: Data.Records.Set inserting a new CSP Change Step row is refused and nothing is inserted.</summary>
    [Test]
    procedure Scenario_AC31_GenericInsert_Step()
    var
        Step: Record "CSP Change Step ori";
        TempArgument: Record "Message Argument ori" temporary;
        RecRef: RecordRef;
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        RecRef.Open(Database::"CSP Change Step ori");
        Assert.IsTrue(TempArgument.IsTableInsertRestrictedForDataRecords(Database::"CSP Change Step ori", RecRef, true, false), 'Change steps are closed to generic inserts.');
        Response := Call("Message Type ori"::"Data.Records.Set", 1033,
            '{"tableName":"CSP Change Step ori","data":[{"primaryKey":{"RequestId":"' + IdText(RequestId) + '","StepNo":7},"fields":{"ResultText":"hack"}}]}');
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.IsFalse(Step.Get(RequestId, 7), 'The generic insert must not create a step.');
    end;

    /// <summary>AC32: Data.Records.Get on CSP Change Request still returns rows.</summary>
    [Test]
    procedure Scenario_AC32_GenericRead_Allowed()
    var
        TempArgument: Record "Message Argument ori" temporary;
        Response: JsonObject;
        RequestId: Guid;
    begin
        Initialize(true);
        RequestId := NewRequest();
        Assert.IsFalse(TempArgument.IsTableReadRestrictedForDataRecords(Database::"CSP Change Request ori"), 'Reads stay open.');
        Response := Call("Message Type ori"::"Data.Records.Get", 1033,
            '{"tableName":"CSP Change Request ori","tableView":"WHERE(Id=CONST(' + Format(RequestId) + '))"}');
        Assert.AreNotEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(LastResponse.ToLower().Contains(IdText(RequestId)), 'The generic read returns the request. ' + LastResponse);
    end;

    /// <summary>Full help assembles all staging contracts through Foundation in both supported sessions.</summary>
    [Test]
    procedure StagingContracts_FullHelp_1033()
    begin
        VerifyFullContracts(1033);
    end;

    /// <summary>Foundation keeps public chapters English even in an Icelandic session (#777).</summary>
    [Test]
    procedure StagingContracts_FullHelp_1039()
    begin
        VerifyFullContracts(1039);
    end;

    /// <summary>Malformed optional filters return structured dispatcher errors in both languages.</summary>
    [Test]
    procedure List_MalformedFilters_1033()
    begin
        VerifyMalformedFilters(1033);
    end;

    /// <summary>Malformed optional filters return structured dispatcher errors in Icelandic.</summary>
    [Test]
    procedure List_MalformedFilters_1039()
    begin
        VerifyMalformedFilters(1039);
    end;

    local procedure VerifyMalformedFilters(LanguageId: Integer)
    var
        KeyName: Text;
        MalformedValue: Text;
        Response: JsonObject;
        Keys: List of [Text];
        Values: List of [Text];
    begin
        // CSP#53 review regression: supplied malformed filters must never become unfiltered reads or throw.
        Initialize(true);
        Keys.Add('status');
        Keys.Add('requestedBy');
        Keys.Add('limit');
        Values.Add('null');
        Values.Add('{}');
        Values.Add('[]');
        Values.Add('true');
        foreach KeyName in Keys do
            foreach MalformedValue in Values do begin
                Response := Call("Message Type ori"::"CSP.ChangeRequests.List", LanguageId, '{"' + KeyName + '":' + MalformedValue + '}');
                CheckRefusal(Response, 'InvalidParameter', KeyName);
            end;
    end;

    local procedure VerifyFullContracts(LanguageId: Integer)
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        ContractInterface: Interface "Msg Contract ori";
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        Contract: JsonObject;
        Envelope: JsonObject;
        Subject: JsonToken;
        Description: JsonToken;
        Related: JsonToken;
        Entry: JsonToken;
        ChapterName: Text;
        ChapterNames: List of [Text];
        SavedLanguageId: Integer;
    begin
        // CSP#53 review regression: assembly validates related names; direct interface proves translated labels.
        Initialize(true);
        SavedLanguageId := GlobalLanguage();
        GlobalLanguage(LanguageId);
        MessageTypes.Add("Message Type ori"::"CSP.ChangeRequests.List");
        MessageTypes.Add("Message Type ori"::"CSP.ChangeRequest.Preview");
        MessageTypes.Add("Message Type ori"::"CSP.ChangeRequest.Cancel");
        MessageTypes.Add("Message Type ori"::"CSP.ChangeAudit.Get");
        ChapterNames := 'envelope,target,parameters,response,errors,effect,related,workflow'.Split(',');
        foreach MessageType in MessageTypes do begin
            Clear(Contract);
            Assert.IsTrue(ContractMgt.GetContract(MessageType, Contract), 'Full contract must assemble.');
            foreach ChapterName in ChapterNames do
                Assert.IsTrue(Contract.Contains(ChapterName), 'Missing chapter ' + ChapterName);
            Contract.Get('related', Related);
            foreach Entry in Related.AsArray() do begin
                Assert.IsTrue(Entry.IsObject(), 'Related entries must be objects.');
                Assert.AreNotEqual('', TextValue(Entry.AsObject(), 'name'), 'Related name is required.');
                Assert.AreNotEqual('', TextValue(Entry.AsObject(), 'useInsteadWhen'), 'Related guidance is required.');
            end;
            ContractInterface := MessageType;
            Clear(Envelope);
            Assert.IsTrue(ContractInterface.GetEnvelope(Envelope), 'Envelope is declared.');
            Envelope.Get('subject', Subject);
            Subject.AsObject().Get('description', Description);
            if LanguageId = 1039 then
                Assert.IsTrue(Description.AsValue().AsText().Contains('Viðfangsefnið'), 'CSP labels must support Icelandic.');
        end;
        GlobalLanguage(SavedLanguageId);
    end;

    // ---------- helpers ----------

    local procedure VerifyListDefault(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        Requests: JsonArray;
        Entry: JsonToken;
        OlderId: Guid;
        NewerId: Guid;
        Latest: DateTime;
    begin
        Initialize(true);
        Request.SetCurrentKey("Requested At");
        if Request.FindLast() then
            Latest := Request."Requested At";
        if Latest < CurrentDateTime() then
            Latest := CurrentDateTime();
        Request.Reset();
        OlderId := NewRequest();
        NewerId := NewRequest();
        Request.Get(OlderId);
        Request."Requested At" := Latest + 1800000;
        Request.Modify();
        Request.Get(NewerId);
        Request."Requested At" := Latest + 3600000;
        Request.Modify();
        Request.Reset();

        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", LanguageId, '{}');

        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Requests := ArrayValue(Response, 'requests');
        Assert.AreEqual(Format(Requests.Count()), TextValue(Response, 'count'), 'count matches the list.');
        Assert.IsTrue(Requests.Count() >= 2, LastResponse);
        Requests.Get(0, Entry);
        Assert.AreEqual(IdText(NewerId), TextValue(Entry.AsObject(), 'requestId'), 'Newest Requested At first.');
        Assert.AreEqual('Pending', TextValue(Entry.AsObject(), 'requestStatus'), 'Status names stay the contract names.');
        Assert.AreEqual('TestChange', TextValue(Entry.AsObject(), 'type'), LastResponse);
        Requests.Get(1, Entry);
        Assert.AreEqual(IdText(OlderId), TextValue(Entry.AsObject(), 'requestId'), 'The older request follows.');
    end;

    /// <summary>CSP#128 AC1, AC2, AC4: Preview and the confirmation page show the company scope, in English.</summary>
    [Test]
    procedure Scenario_CSP128_Preview_CompanyLine_1033()
    begin
        VerifyCompanyPreview(1033, 'Company', 'All companies');
    end;

    /// <summary>CSP#128 AC1, AC2, AC4: Preview and the confirmation page show the company scope, in Icelandic.</summary>
    [Test]
    procedure Scenario_CSP128_Preview_CompanyLine_1039()
    begin
        VerifyCompanyPreview(1039, 'Fyrirtæki', 'Öll fyrirtæki');
    end;

    local procedure VerifyCompanyPreview(LanguageId: Integer; CompanyCaption: Text; AllCompanies: Text)
    begin
        // Story #128, AC1, AC2, AC4 | Time: None | Risk: None
        Initialize(true);
        VerifyCompanyScope(LanguageId, CompanyCaption, CompanyName(), CompanyName());
        VerifyCompanyScope(LanguageId, CompanyCaption, '', AllCompanies);
    end;

    local procedure VerifyCompanyScope(LanguageId: Integer; CompanyCaption: Text; Company: Text; Expected: Text)
    var
        Request: Record "CSP Change Request ori";
        ConfirmPage: TestPage "CSP Change Confirm ori";
        Response: JsonObject;
        Payload: JsonObject;
        Lines: JsonArray;
        Line: JsonToken;
        RequestId: Guid;
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        Payload.Add('action', 'Add');
        Payload.Add('userSecurityId', Format(NewDisabledUser(), 0, 4));
        Payload.Add('roleId', 'D365 BASIC');
        if Company <> '' then
            Payload.Add('companyName', Company);
        RequestId := Mgt.Create("CSP Change Type ori"::AccessControl, Payload, 'Target', ConfirmUrl);

        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", LanguageId, RequestBody(RequestId));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('true', TextValue(Response, 'validated'), LastResponse);
        Lines := ArrayValue(Response, 'lines');
        Assert.AreEqual(3, Lines.Count(), 'User, permission set and company. ' + LastResponse);
        Assert.AreEqual('3', TextValue(Response, 'lineCount'), 'lineCount includes the company line. ' + LastResponse);
        Assert.AreEqual('0', TextValue(Response, 'warningCount'), LastResponse);
        Lines.Get(2, Line);
        Assert.AreEqual(CompanyCaption, TextValue(Line.AsObject(), 'description'), LastResponse);
        Assert.AreEqual(Expected, TextValue(Line.AsObject(), 'before'), LastResponse);
        Assert.AreEqual(Expected, TextValue(Line.AsObject(), 'after'), LastResponse);
        Assert.AreEqual('false', TextValue(Line.AsObject(), 'warning'), LastResponse);

        Request.Get(RequestId);
        Request.SetRecFilter();
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        ConfirmPage.Trap();
        Page.Run(Page::"CSP Change Confirm ori", Request);
        Assert.IsTrue(ConfirmPage.Lines.First(), 'The page shows the lines.');
        Assert.IsTrue(ConfirmPage.Lines.Next(), 'The permission set line.');
        Assert.IsTrue(ConfirmPage.Lines.Next(), 'The company line.');
        Assert.AreEqual(CompanyCaption, ConfirmPage.Lines.Description.Value(), 'The company line on the page.');
        Assert.AreEqual(Expected, ConfirmPage.Lines.Before.Value(), 'Before on the page.');
        Assert.AreEqual(Expected, ConfirmPage.Lines.After.Value(), 'After on the page.');
        Assert.IsFalse(ConfirmPage.Lines.Next(), 'The company line is the last line.');
        ConfirmPage.Close();
        GlobalLanguage(SavedLanguage);
    end;

    local procedure NewDisabledUser(): Guid
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPSTG' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
    end;

    local procedure VerifyPreviewStatus(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", LanguageId, RequestBody(RequestId));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('true', TextValue(Response, 'validated'), LastResponse);
        Assert.AreEqual('Validated', TextValue(Response, 'requestStatus'), LastResponse);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Validated, Request.Status, 'Preview stores Validated.');
        Assert.AreEqual(AuditBefore + 1, AuditCount(RequestId), 'Preview adds one audit row.');
    end;

    local procedure VerifyCancelOwn(LanguageId: Integer)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Cancel", LanguageId, RequestBody(RequestId));
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual('Cancelled', TextValue(Response, 'requestStatus'), LastResponse);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Cancelled, Request.Status, 'Cancel stores Cancelled.');
        Assert.AreEqual(AuditBefore + 1, AuditCount(RequestId), 'Cancel adds one audit row.');
        Assert.AreEqual(0, State.GetAppliedCount(), 'Cancel must not apply.');
    end;

    local procedure VerifyAuditRows(LanguageId: Integer)
    var
        Response: JsonObject;
        Entries: JsonArray;
        Entry: JsonToken;
        RequestId: Guid;
        ResultText: Text;
        PreviousEntryNo: Integer;
        EntryNo: Integer;
        Events: Text;
    begin
        Initialize(true);
        PreviousEntryNo := 0;
        RequestId := NewRequest();
        Call("Message Type ori"::"CSP.ChangeRequest.Preview", LanguageId, RequestBody(RequestId));
        Assert.IsTrue(Mgt.Cancel(RequestId, ResultText), ResultText);

        Response := Call("Message Type ori"::"CSP.ChangeAudit.Get", LanguageId, RequestBody(RequestId));

        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Entries := ArrayValue(Response, 'entries');
        Assert.AreEqual(Format(Entries.Count()), TextValue(Response, 'count'), LastResponse);
        foreach Entry in Entries do begin
            Evaluate(EntryNo, TextValue(Entry.AsObject(), 'entryNo'));
            Assert.IsTrue(EntryNo > PreviousEntryNo, 'Rows come in Entry No. order.');
            PreviousEntryNo := EntryNo;
            if Events <> '' then
                Events += ',';
            Events += TextValue(Entry.AsObject(), 'auditEvent');
        end;
        Assert.AreEqual('Created,Validated,Cancelled', Events, 'Audit events in order, contract names in either language. ' + LastResponse);
    end;

    local procedure VerifyGate(MessageType: Enum "Message Type ori"; RequestText: Text)
    var
        Response: JsonObject;
    begin
        Initialize(false);
        UseNonCspUser();
        Response := Call(MessageType, 1033, RequestText);
        TestUser.Set(EmptyGuid);
        CheckGateRefusal(Response);
    end;

    local procedure CheckGateRefusal(Response: JsonObject)
    var
        Token: JsonToken;
    begin
        CheckRefusal(Response, 'PermissionDenied', '');
        Response.Get('nextStep', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('BIFROST CSP ori'), 'The gate refusal names the CSP permission set. ' + LastResponse);
    end;

    local procedure VerifyExpiredPreview(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewExpiredRequest('');
        Request.Get(RequestId);
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", LanguageId, RequestBody(RequestId));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
        Assert.AreEqual(StrSubstNo(ExpectedError, IdText(RequestId), Format(Request."Expires At", 0, 9)), TextValue(Response, 'error'), LastResponse);
        Assert.AreEqual(ExpectedNextStep, TextValue(Response, 'nextStep'), LastResponse);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'A refused preview must not store Expired.');
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'A refused preview must not write an audit row.');
    end;

    local procedure VerifyClosedPreview(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        RequestId: Guid;
        AuditBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewExpiredRequest('');
        Request.Get(RequestId);
        Request.Status := Request.Status::Expired;
        Request.Modify();
        AuditBefore := AuditCount(RequestId);
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Preview", LanguageId, RequestBody(RequestId));
        CheckRefusal(Response, 'PreconditionFailed', 'requestId');
        Assert.AreEqual(StrSubstNo(ExpectedError, IdText(RequestId)), TextValue(Response, 'error'), LastResponse);
        Assert.AreEqual(ExpectedNextStep, TextValue(Response, 'nextStep'), LastResponse);
        Assert.AreEqual(AuditBefore, AuditCount(RequestId), 'A refused preview must not write an audit row.');
    end;

    local procedure VerifyMissingRequestId(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        RequestText: Text;
    begin
        foreach RequestText in MissingRequestTexts() do
            VerifyRefusedRequestId(LanguageId, RequestText, 'MissingParameter', ExpectedError, ExpectedNextStep);
    end;

    local procedure VerifyMalformedRequestId(LanguageId: Integer; ExpectedError: Text; ExpectedNextStep: Text)
    var
        RequestText: Text;
    begin
        foreach RequestText in MalformedRequestTexts() do
            VerifyRefusedRequestId(LanguageId, RequestText, 'InvalidParameterFormat', ExpectedError, ExpectedNextStep);
    end;

    local procedure VerifyRefusedRequestId(LanguageId: Integer; RequestText: Text; ExpectedCode: Text; ExpectedError: Text; ExpectedNextStep: Text)
    var
        Audit: Record "CSP Change Audit ori";
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        MessageType: Enum "Message Type ori";
        RequestId: Guid;
        AuditBefore: Integer;
        RequestsBefore: Integer;
    begin
        Initialize(true);
        RequestId := NewRequest();
        RequestsBefore := Request.Count();
        AuditBefore := Audit.Count();
        foreach MessageType in RequestIdTypes() do begin
            Response := Call(MessageType, LanguageId, RequestText);
            CheckRefusal(Response, ExpectedCode, 'requestId');
            Assert.AreEqual(ExpectedError, TextValue(Response, 'error'), Format(MessageType) + ' ' + RequestText);
            Assert.AreEqual(ExpectedNextStep, TextValue(Response, 'nextStep'), Format(MessageType) + ' ' + RequestText);
            Assert.AreEqual(RequestsBefore, Request.Count(), 'A refused call must not add or remove a request.');
            Assert.AreEqual(AuditBefore, Audit.Count(), 'A refused call must not write an audit row.');
            Request.Get(RequestId);
            Assert.AreEqual(Request.Status::Pending, Request.Status, 'A refused call must not change a request.');
        end;
        Assert.AreEqual(0, State.GetAppliedCount(), 'A refused call must not apply.');
    end;

    local procedure VerifyValidRequestId(LanguageId: Integer; Braces: Boolean)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        MessageType: Enum "Message Type ori";
        ExpectedStatus: Enum "CSP Request Status ori";
        RequestId: Guid;
        AuditBefore: Integer;
        ExpectedAuditRows: Integer;
    begin
        foreach MessageType in RequestIdTypes() do begin
            Initialize(true);
            RequestId := NewRequest();
            AuditBefore := AuditCount(RequestId);
            ExpectedStatus := ExpectedStatus::Pending;
            ExpectedAuditRows := 0;
            case MessageType of
                "Message Type ori"::"CSP.ChangeRequest.Preview":
                    begin
                        ExpectedStatus := ExpectedStatus::Validated;
                        ExpectedAuditRows := 1;
                    end;
                "Message Type ori"::"CSP.ChangeRequest.Cancel":
                    begin
                        ExpectedStatus := ExpectedStatus::Cancelled;
                        ExpectedAuditRows := 1;
                    end;
            end;

            if Braces then
                Response := Call(MessageType, LanguageId, '{"requestId":"{' + IdText(RequestId) + '}"}')
            else
                Response := Call(MessageType, LanguageId, RequestBody(RequestId));

            Assert.AreEqual('Success', TextValue(Response, 'status'), Format(MessageType) + ' ' + LastResponse);
            Assert.AreEqual(IdText(RequestId), TextValue(Response, 'requestId'), Format(MessageType) + ' ' + LastResponse);
            Request.Get(RequestId);
            Assert.AreEqual(ExpectedStatus, Request.Status, Format(MessageType) + ' stored an unexpected status.');
            Assert.AreEqual(AuditBefore + ExpectedAuditRows, AuditCount(RequestId), Format(MessageType) + ' wrote an unexpected number of audit rows.');
        end;
    end;

    local procedure RequestIdTypes() MessageTypes: List of [Enum "Message Type ori"]
    begin
        MessageTypes.Add("Message Type ori"::"CSP.ChangeRequest.Get");
        MessageTypes.Add("Message Type ori"::"CSP.ChangeRequest.Preview");
        MessageTypes.Add("Message Type ori"::"CSP.ChangeRequest.Cancel");
        MessageTypes.Add("Message Type ori"::"CSP.ChangeAudit.Get");
    end;

    local procedure MissingRequestTexts() RequestTexts: List of [Text]
    begin
        RequestTexts.Add('{}');
        RequestTexts.Add('{"requestId":""}');
        RequestTexts.Add('{"requestId":"   "}');
        RequestTexts.Add('{"requestId":"{}"}');
        RequestTexts.Add('{"requestId":null}');
        RequestTexts.Add('{"requestId":{}}');
        RequestTexts.Add('{"requestId":[]}');
    end;

    local procedure MalformedRequestTexts() RequestTexts: List of [Text]
    begin
        RequestTexts.Add('{"requestId":"not-a-guid"}');
        RequestTexts.Add('{"requestId":"x"}');
        RequestTexts.Add('{"requestId":"{"}');
        RequestTexts.Add('{"requestId":"{11111111-1111-1111-1111-111111111111"}');
        RequestTexts.Add('{"requestId":1}');
        RequestTexts.Add('{"requestId":"00000000-0000-0000-0000-000000000000"}');
    end;

    local procedure CheckRefusal(Response: JsonObject; ExpectedCode: Text; ExpectedParameter: Text)
    var
        Token: JsonToken;
    begin
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual(ExpectedCode, TextValue(Response, 'code'), LastResponse);
        if ExpectedParameter <> '' then begin
            Assert.IsTrue(Response.Get('parameter', Token), 'The error must name the parameter. ' + LastResponse);
            Assert.AreEqual(ExpectedParameter, Token.AsValue().AsText(), LastResponse);
        end;
    end;

    /// <summary>A disabled user (no licence seat) with no CSP set and no SUPER, for the type's own refusal.</summary>
    local procedure UseNonCspUser()
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPSTG' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        TestUser.Set(User."User Security ID");
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; LanguageId: Integer; RequestText: Text) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'csp-staging-msg-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON. ' + ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 1000);
    end;

    local procedure RequestBody(RequestId: Guid): Text
    begin
        exit('{"requestId":"' + IdText(RequestId) + '"}');
    end;

    local procedure IdText(RequestId: Guid): Text
    begin
        exit(LowerCase(Format(RequestId, 0, 4)));
    end;

    local procedure NewRequest(): Guid
    var
        ConfirmUrl: Text;
        Payload: JsonObject;
    begin
        State.Reset();
        Payload.Add('value', 1);
        exit(Mgt.Create("CSP Change Type ori"::TestChange, Payload, 'Target', ConfirmUrl));
    end;

    local procedure NewExpiredRequest(RequestedBy: Code[50]): Guid
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
    begin
        RequestId := NewRequest();
        Request.Get(RequestId);
        Request.Status := Request.Status::Pending;
        Request."Expires At" := CurrentDateTime() - 60000;
        if RequestedBy <> '' then
            Request."Requested By" := RequestedBy;
        Request.Modify();
        exit(RequestId);
    end;

    local procedure NewOtherUserRequest(): Guid
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
    begin
        RequestId := NewRequest();
        Request.Get(RequestId);
        Request."Requested By" := OtherUserTok;
        Request.Modify();
        exit(RequestId);
    end;

    local procedure NewAppliedRequest(): Guid
    var
        RequestId: Guid;
        ResultText: Text;
    begin
        RequestId := NewRequest();
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply the test change. ' + ResultText);
        exit(RequestId);
    end;

    local procedure AuditCount(RequestId: Guid): Integer
    var
        Audit: Record "CSP Change Audit ori";
    begin
        Audit.SetRange("Request Id", RequestId);
        exit(Audit.Count());
    end;

    local procedure TextValue(Response: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(Name, Token), 'Missing ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure ArrayValue(Response: JsonObject; Name: Text): JsonArray
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(Name, Token), 'Missing ' + Name + '. ' + LastResponse);
        exit(Token.AsArray());
    end;

    local procedure Initialize(AsCsp: Boolean)
    var
        AccessControl: Record "Access Control";
    begin
        TestUser.Set(EmptyGuid);
        PermissionsMock.Set('SUPER');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        if not AsCsp then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := CspRoleTok;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;
}

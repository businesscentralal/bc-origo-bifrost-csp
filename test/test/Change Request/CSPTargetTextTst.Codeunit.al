namespace Origo.Bifrost.CSP.Test;

using Microsoft.Warehouse.Activity.History;
using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.DataAdministration;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Text;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// CSP#114: the Target text of a change request follows the viewer's language. Every prepare variant is prepared in one
/// language through the real message type and read in the other, in both directions. The stored Target Summary, the
/// Created audit text and the MCP snapshots stay in the prepare language.
/// </summary>
codeunit 98449 "CSP Target Text Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Mock: Codeunit "CSP M365 Sync Mock ori";
        M365Session: Codeunit "CSP M365 Sync Session ori";
        GateSession: Codeunit "CSP Gate Session ori";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        PlainRoleTok: Label 'D365 BASIC', Locked = true;
        LastResponse: Text;

    [Test]
    procedure Scenario_AC01_RetentionPolicy_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::RetentionPolicy, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC01_RetentionPolicy_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::RetentionPolicy, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC02_Feature_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::Feature, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC02_Feature_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::Feature, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC03_AccessAdd_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessAdd, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC03_AccessAdd_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessAdd, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC04_AccessRemove_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessRemove, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC04_AccessRemove_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessRemove, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC05_AccessExtend_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessExtend, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC05_AccessExtend_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessExtend, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC06_AccessAddDefault_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessAddDefault, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC06_AccessAddDefault_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessAddDefault, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC07_AccessAddUntil_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessAddUntil, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC07_AccessAddUntil_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::AccessAddUntil, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC08_RoleTemplate_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::RoleTemplate, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC08_RoleTemplate_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::RoleTemplate, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC09_PermissionCleanup_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::PermissionCleanup, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC09_PermissionCleanup_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::PermissionCleanup, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC10_PermissionCompare_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::PermissionCompare, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC10_PermissionCompare_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::PermissionCompare, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC11_TenantPermissionSet_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::TenantPermissionSet, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC11_TenantPermissionSet_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::TenantPermissionSet, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC12_UsageLimits_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::UsageLimits, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC12_UsageLimits_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::UsageLimits, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC13_M365Sync_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::M365Sync, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC13_M365Sync_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::M365Sync, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC14_UserState_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserState, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC14_UserState_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserState, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC15_UserSettings_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserSettings, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC15_UserSettings_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserSettings, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC16_UserCopy_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserCopy, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC16_UserCopy_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserCopy, 1039, 1033);
    end;

    [Test]
    procedure Scenario_AC17_UserBulk_1033To1039()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserBulk, 1033, 1039);
    end;

    [Test]
    procedure Scenario_AC17_UserBulk_1039To1033()
    begin
        VerifyMatrix("CSP Target Kind ori"::UserBulk, 1039, 1033);
    end;

    /// <summary>AC14a: arguments of 4000 characters with JSON-special and Icelandic characters round-trip without loss.</summary>
    [Test]
    procedure Scenario_AC14a_BlobLosslessRoundTrip()
    var
        Request: Record "CSP Change Request ori";
        Args: List of [Text];
        Role: Text;
        UserName: Text;
        NewLine: Text[1];
        ConfirmUrl: Text;
        RequestId: Guid;
    begin
        Initialize();
        Role := PadStr('', 4000, 'r');
        NewLine[1] := 10;
        UserName := 'a"b\c,d|e]f' + NewLine + 'þæðöÞÆÐÖ' + PadStr('', 3900, 'u');
        Args.Add(Role);
        Args.Add(UserName);
        RequestId := Mgt.Create("CSP Change Type ori"::TestChange, TestPayload(), "CSP Target Kind ori"::AccessAdd, Args, false, ConfirmUrl);
        Request.Get(RequestId);
        Assert.AreEqual(StrSubstNo('Add permission set %1 to user %2', Role, UserName), Request.GetTargetText(), 'No truncation or loss.');
        GlobalLanguage(1039);
        Assert.AreEqual(StrSubstNo('Bæta heimildasamstæðunni %1 við notandann %2', Role, UserName), Request.GetTargetText(), 'Icelandic, no truncation or loss.');
        GlobalLanguage(1033);
        Mgt.Cancel(RequestId, ConfirmUrl);
    end;

    /// <summary>AC19: a wrong argument count or a blank kind is refused at Create, with no request and no audit row.</summary>
    [Test]
    procedure Scenario_AC14b_InvalidMetadataRefusedOnCreate()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Args: List of [Text];
        ConfirmUrl: Text;
        Requests: Integer;
        AuditRows: Integer;
    begin
        Initialize();
        Requests := Request.Count();
        AuditRows := Audit.Count();
        Args.Add('one');
        asserterror Mgt.Create("CSP Change Type ori"::TestChange, TestPayload(), "CSP Target Kind ori"::AccessAdd, Args, false, ConfirmUrl);
        Assert.ExpectedError('The display metadata for target kind');
        Clear(Args);
        asserterror Mgt.Create("CSP Change Type ori"::TestChange, TestPayload(), "CSP Target Kind ori"::" ", Args, false, ConfirmUrl);
        Assert.ExpectedError('The display metadata for target kind');
        Assert.AreEqual(Requests, Request.Count(), 'No change request.');
        Assert.AreEqual(AuditRows, Audit.Count(), 'No audit row.');
    end;

    [Test]
    procedure Scenario_AC20_BlankKind_ReturnsStored()
    var
        Request: Record "CSP Change Request ori";
        Before: Text;
    begin
        Initialize();
        InsertDirect(Request, "CSP Target Kind ori"::" ", '', false);
        Before := Snapshot(Request);
        Assert.AreEqual('Stored text', Request.GetTargetText(), 'Legacy rows show the stored text.');
        Assert.AreEqual(Before, Snapshot(Request), 'No write.');
    end;

    [Test]
    procedure Scenario_AC21_NonJsonBlob_ReturnsStored()
    var
        Request: Record "CSP Change Request ori";
        Before: Text;
    begin
        Initialize();
        InsertDirect(Request, "CSP Target Kind ori"::Feature, 'not json', true);
        Before := Snapshot(Request);
        Assert.AreEqual('Stored text', Request.GetTargetText(), 'Stored text.');
        Assert.AreEqual(Before, Snapshot(Request), 'No write.');
    end;

    [Test]
    procedure Scenario_AC21b_EmptyBlob_ReturnsStored()
    var
        Request: Record "CSP Change Request ori";
        Before: Text;
    begin
        Initialize();
        InsertDirect(Request, "CSP Target Kind ori"::Feature, '', false);
        Before := Snapshot(Request);
        Assert.AreEqual('Stored text', Request.GetTargetText(), 'A missing Blob shows the stored text.');
        Assert.AreEqual(Before, Snapshot(Request), 'No write.');
        Request.Delete();
        InsertDirect(Request, "CSP Target Kind ori"::Feature, '', true);
        Before := Snapshot(Request);
        Assert.AreEqual('Stored text', Request.GetTargetText(), 'An empty Blob shows the stored text.');
        Assert.AreEqual(Before, Snapshot(Request), 'No write.');
    end;

    [Test]
    procedure Scenario_AC21c_InvalidUtf8Blob_ReturnsStored()
    var
        Request: Record "CSP Change Request ori";
        OutStr: OutStream;
        Before: Text;
        Index: Integer;
    begin
        Initialize();
        InsertDirect(Request, "CSP Target Kind ori"::Feature, '', false);
        Request."Target Args".CreateOutStream(OutStr);
        for Index := 1 to 4 do begin
            OutStr.Write(255);
            OutStr.Write(254);
        end;
        Request.Modify();
        Before := Snapshot(Request);
        Assert.AreEqual('Stored text', Request.GetTargetText(), 'Undecodable bytes show the stored text.');
        Assert.AreEqual(Before, Snapshot(Request), 'No write.');
    end;

    [Test]
    procedure Scenario_AC22_NonStringElement_ReturnsStored()
    begin
        Initialize();
        VerifyStoredFallback("CSP Target Kind ori"::Feature, '[5]');
        VerifyStoredFallback("CSP Target Kind ori"::Feature, '[{"a":"b"}]');
        VerifyStoredFallback("CSP Target Kind ori"::Feature, '[null]');
        VerifyStoredFallback("CSP Target Kind ori"::Feature, '[true]');
    end;

    [Test]
    procedure Scenario_AC23_ArgCount_ReturnsStored()
    begin
        Initialize();
        VerifyStoredFallback("CSP Target Kind ori"::AccessAdd, '["only one"]');
        VerifyStoredFallback("CSP Target Kind ori"::UsageLimits, '["extra"]');
        VerifyStoredFallback("CSP Target Kind ori"::Feature, '[]');
    end;

    [Test]
    procedure Scenario_AC24_UnknownKind_ReturnsStored()
    var
        Request: Record "CSP Change Request ori";
        RecRef: RecordRef;
        Before: Text;
    begin
        Initialize();
        InsertDirect(Request, "CSP Target Kind ori"::Feature, '["x"]', true);
        RecRef.GetTable(Request);
        RecRef.Field(Request.FieldNo("Target Kind")).Value := 99;
        RecRef.Modify();
        RecRef.SetTable(Request);
        Before := Snapshot(Request);
        Assert.AreEqual('Stored text', Request.GetTargetText(), 'An undeclared kind shows the stored text.');
        Assert.AreEqual(Before, Snapshot(Request), 'No write.');
    end;

    /// <summary>AC25: one prepare in 1033, read in 1039: the snapshots and the Created audit text stay as stored.</summary>
    [Test]
    procedure Scenario_GetListPrepareSnapshotsUnchanged()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Response: JsonObject;
        Data: JsonObject;
        Token: JsonToken;
        UserSid: Guid;
        RequestId: Guid;
        Saved: Text;
        Needle: Text;
        GetText: Text;
        ListText: Text;
    begin
        Initialize();
        UserSid := NewUser();
        Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", AccessRequest('Add', UserSid), 1033);
        Response.Get('data', Token);
        Data := Token.AsObject();
        Data.Get('summary', Token);
        Saved := Token.AsValue().AsText();
        Data.Get('requestId', Token);
        Evaluate(RequestId, Token.AsValue().AsText());
        Request.Get(RequestId);
        Assert.AreEqual(Request."Target Summary", Saved, 'The Prepare summary is the stored Target Summary.');
        GlobalLanguage(1039);
        Needle := '"targetSummary":"' + Saved + '"';
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", StrSubstNo('{"requestId":"%1"}', LowerCase(Format(RequestId, 0, 4))), 1039);
        Response.WriteTo(GetText);
        Assert.IsTrue(GetText.Contains(Needle), 'Get targetSummary stays as stored. ' + GetText);
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", StrSubstNo('{"requestedBy":"%1","limit":500}', UserId()), 1039);
        Response.WriteTo(ListText);
        Assert.IsTrue(ListText.Contains(Needle), 'List targetSummary stays as stored. ' + ListText);
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", Audit."Audit Event"::Created);
        Audit.FindFirst();
        Assert.AreEqual(Saved, Audit.Detail, 'The Created audit text stays as stored.');
        Assert.AreEqual('Add permission set D365 BASIC to user ' + UserNameOf(UserSid), Request."Target Summary", 'Stored in 1033.');
        Assert.AreNotEqual(Saved, Request.GetTargetText(), 'The page text follows 1039.');
        GlobalLanguage(1033);
    end;

    /// <summary>Regression: a fractional-second validUntil keeps the normalized text in the response, the payload, the summary, the audit text, Blob argument 3 and the Get and List message types.</summary>
    [Test]
    procedure Scenario_FractionalValidUntil_NormalizedEverywhere()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Body: JsonObject;
        Response: JsonObject;
        Data: JsonObject;
        Token: JsonToken;
        Args: JsonArray;
        UserSid: Guid;
        RequestId: Guid;
        ValidUntil: Text;
        ExpectedValidUntil: Text;
        ExpectedSummary: Text;
    begin
        Initialize();
        UserSid := NewUser();
        Body := AccessRequest('Add', UserSid);
        Body.Add('validUntil', Format(Clock() + 3600000, 0, 9).Replace('Z', '') + '.567Z');
        Body.Add('reason', 'Fix posting setup');
        Body.Add('approveAutoRevoke', true);
        Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", Body, 1033);
        Response.Get('data', Token);
        Data := Token.AsObject();
        Data.Get('validUntil', Token);
        ValidUntil := Token.AsValue().AsText();
        ExpectedValidUntil := Format(Clock() + 3600000, 0, 9);
        Assert.AreEqual(ExpectedValidUntil, ValidUntil, 'The response carries the normalized value.');
        Data.Get('requestId', Token);
        Evaluate(RequestId, Token.AsValue().AsText());
        Request.Get(RequestId);
        Request.GetPayload().Get('validUntil', Token);
        Assert.AreEqual(ExpectedValidUntil, Token.AsValue().AsText(), 'The stored payload validUntil.');
        ExpectedSummary := StrSubstNo('Add permission set D365 BASIC to user %1 until %2', UserNameOf(UserSid), ExpectedValidUntil);
        Assert.AreEqual(ExpectedSummary, Request."Target Summary", 'The stored summary as on main.');
        Assert.AreEqual(ExpectedSummary, GetTargetSummary(RequestId), 'CSP.ChangeRequest.Get targetSummary.');
        Assert.AreEqual(ExpectedSummary, ListTargetSummary(RequestId), 'CSP.ChangeRequests.List targetSummary.');
        Data.Get('summary', Token);
        Assert.AreEqual(Request."Target Summary", Token.AsValue().AsText(), 'The Prepare summary.');
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", Audit."Audit Event"::Created);
        Audit.FindFirst();
        Assert.AreEqual(Request."Target Summary", Audit.Detail, 'The Created audit text.');
        Args.ReadFrom(ReadArgs(Request));
        Args.Get(2, Token);
        Assert.AreEqual(ValidUntil, Token.AsValue().AsText(), 'Blob argument 3 is the normalized value.');
    end;

    /// <summary>AC26: the fingerprint is unchanged by the display metadata and a cross-language Apply passes it.</summary>
    [Test]
    procedure Scenario_ApplyFingerprintCrossLanguage()
    begin
        VerifyFingerprint(1033, 1039);
        VerifyFingerprint(1039, 1033);
    end;

    /// <summary>AC27: rendering the text, the request list and the request card writes nothing and starts no provider call.</summary>
    [Test]
    procedure Scenario_RenderNoWrites()
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        NoArgs: List of [Text];
        ConfirmUrl: Text;
        RequestId: Guid;
    begin
        Initialize();
        Mock.Configure(true, false, false, false, false);
        M365Session.Set(Mock);
        RequestId := Mgt.Create("CSP Change Type ori"::UserSyncM365, Payload, "CSP Target Kind ori"::M365Sync, NoArgs, false, ConfirmUrl);
        Request.Get(RequestId);

        VerifyRenderedTextWritesNothing(Request, 1039);
        VerifyListWritesNothing(Request, 1033);
        VerifyListWritesNothing(Request, 1039);
        VerifyCardWritesNothing(Request, 1033);
        VerifyCardWritesNothing(Request, 1039);
        M365Session.Reset();
    end;

    /// <summary>AC28: with only the CSP read role the Change Requests page renders the Target in the viewer's language.</summary>
    [Test]
    procedure Scenario_AC28_CSPReadRendersList()
    var
        Args: List of [Text];
        ChangeRequests: TestPage "CSP Change Requests ori";
        ConfirmUrl: Text;
        RequestId: Guid;
    begin
        Initialize();
        Args.Add('XROLE');
        Args.Add('XUSER');
        RequestId := Mgt.Create("CSP Change Type ori"::TestChange, TestPayload(), "CSP Target Kind ori"::AccessAdd, Args, false, ConfirmUrl);
        LowerPermissions.SetExactPermissionSet('BIFROST CSPRead ori');
        LowerPermissions.AddPermissionSet('CSP Read Test ori');
        GlobalLanguage(1039);
        ChangeRequests.OpenView();
        ChangeRequests.Filter.SetFilter(Status, '*');
        ChangeRequests.GoToKey(RequestId);
        Assert.AreEqual('Bæta heimildasamstæðunni XROLE við notandann XUSER', ChangeRequests."Target Summary".Value(), 'The read role sees the Icelandic Target.');
        ChangeRequests.Close();
        GlobalLanguage(1033);
        LowerPermissions.SetOutsideO365Scope();
    end;

    /// <summary>AC29: the read role cannot prepare: the new Create refuses before any row.</summary>
    [Test]
    procedure Scenario_AC29_CSPReadCannotPrepare()
    var
        Request: Record "CSP Change Request ori";
        Args: List of [Text];
        ConfirmUrl: Text;
        Requests: Integer;
    begin
        Initialize();
        Requests := Request.Count();
        Args.Add('XROLE');
        Args.Add('XUSER');
        LowerPermissions.SetExactPermissionSet('BIFROST CSPRead ori');
        LowerPermissions.AddPermissionSet('CSP Read Test ori');
        asserterror Mgt.Create("CSP Change Type ori"::TestChange, TestPayload(), "CSP Target Kind ori"::AccessAdd, Args, false, ConfirmUrl);
        Assert.ExpectedError('CSP Change Request');
        LowerPermissions.SetOutsideO365Scope();
        Assert.AreEqual(Requests, Request.Count(), 'No row.');
    end;

    local procedure VerifyStoredFallback(Kind: Enum "CSP Target Kind ori"; ArgsText: Text)
    var
        Request: Record "CSP Change Request ori";
        Before: Text;
    begin
        InsertDirect(Request, Kind, ArgsText, true);
        Before := Snapshot(Request);
        Assert.AreEqual('Stored text', Request.GetTargetText(), 'The stored text for ' + ArgsText);
        Assert.AreEqual(Before, Snapshot(Request), 'No write.');
    end;

    local procedure VerifyFingerprint(PrepareLanguage: Integer; ApplyLanguage: Integer)
    var
        Setup: Record "Retention Policy Setup";
        Request: Record "CSP Change Request ori";
        Applier: Interface "CSP Change Applier ori";
        Response: JsonObject;
        RequestId: Guid;
        Fingerprint: Text;
        ResultText: Text;
    begin
        Initialize();
        InitializePolicy();
        Setup.Get(Database::"Registered Whse. Activity Hdr.");
        Response := Call("Message Type ori"::"CSP.Maintenance.Prepare", RetentionRequest(not Setup.Enabled), PrepareLanguage);
        RequestId := RequestIdOf(Response);
        Request.Get(RequestId);
        Applier := Request.Type;
        Fingerprint := Request.Fingerprint;
        GlobalLanguage(ApplyLanguage);
        Assert.AreEqual(Fingerprint, Applier.Fingerprint(Request), 'The fingerprint does not depend on the display metadata or language.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Cross-language Apply: ' + ResultText);
        GlobalLanguage(1033);
    end;

    local procedure VerifyMatrix(Kind: Enum "CSP Target Kind ori"; PrepareLanguage: Integer; ViewLanguage: Integer)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Args: List of [Text];
        ArgsJson: JsonArray;
        Value: Text;
        ExpectedArgs: Text;
        RequestId: Guid;
    begin
        Initialize();
        RequestId := PrepareKind(Kind, PrepareLanguage, Args);
        Request.Get(RequestId);
        Assert.AreEqual(Kind, Request."Target Kind", 'Target Kind.');
        foreach Value in Args do
            ArgsJson.Add(Value);
        ArgsJson.WriteTo(ExpectedArgs);
        Assert.AreEqual(ExpectedArgs, ReadArgs(Request), 'The Blob arguments.');
        Assert.AreEqual(ExpectedText(Kind, PrepareLanguage, Args), Request."Target Summary", 'The stored Target Summary is the prepare-language text.');
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", Audit."Audit Event"::Created);
        Audit.FindFirst();
        Assert.AreEqual(Request."Target Summary", Audit.Detail, 'The Created audit text.');
        GlobalLanguage(ViewLanguage);
        Assert.AreEqual(ExpectedText(Kind, ViewLanguage, Args), Request.GetTargetText(), 'The viewer-language text.');
        GlobalLanguage(1033);
    end;

    local procedure PrepareKind(Kind: Enum "CSP Target Kind ori"; Language: Integer; var Args: List of [Text]): Guid
    var
        Response: JsonObject;
        Request: JsonObject;
        Inner: JsonObject;
        Steps: JsonArray;
        UserSid: Guid;
        OtherSid: Guid;
        RequestId: Guid;
        ResultText: Text;
        UserName: Text;
    begin
        case Kind of
            Kind::RetentionPolicy:
                begin
                    InitializePolicy();
                    Response := Call("Message Type ori"::"CSP.Maintenance.Prepare", RetentionRequest(true), Language);
                    Args.Add(Format(Database::"Registered Whse. Activity Hdr."));
                end;
            Kind::Feature:
                Response := Call("Message Type ori"::"CSP.Maintenance.Prepare", FeatureRequest(Args), Language);
            Kind::AccessAdd, Kind::AccessRemove:
                begin
                    UserSid := NewUser();
                    UserName := UserNameOf(UserSid);
                    if Kind = Kind::AccessRemove then begin
                        AssignRole(UserSid, PlainRoleTok);
                        Request := AccessRequest('Remove', UserSid);
                    end else
                        Request := AccessRequest('Add', UserSid);
                    Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, Language);
                    Args.Add(PlainRoleTok);
                    Args.Add(UserName);
                end;
            Kind::AccessAddUntil:
                begin
                    UserSid := NewUser();
                    Request := AccessRequest('Add', UserSid);
                    AddElevation(Request, Clock() + 3600000);
                    Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, Language);
                    Args.Add(PlainRoleTok);
                    Args.Add(UserNameOf(UserSid));
                    Args.Add(DataText(Response, 'validUntil'));
                end;
            Kind::AccessExtend:
                begin
                    UserSid := NewUser();
                    Request := AccessRequest('Add', UserSid);
                    AddElevation(Request, Clock() + 3600000);
                    Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, 1033);
                    Evaluate(RequestId, DataText(Response, 'requestId'));
                    Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Grant: ' + ResultText);
                    Clear(Request);
                    Request := AccessRequest('Extend', UserSid);
                    AddElevation(Request, Clock() + 7200000);
                    Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, Language);
                    Args.Add(PlainRoleTok);
                    Args.Add(UserNameOf(UserSid));
                    Args.Add(DataText(Response, 'validUntil'));
                end;
            Kind::AccessAddDefault:
                begin
                    UserSid := NewUser();
                    Request := AccessRequest('Add', UserSid);
                    Request.Replace('roleId', 'SECURITY');
                    Request.Add('reason', 'Fix posting setup');
                    Request.Add('approveAutoRevoke', true);
                    Response := Call("Message Type ori"::"CSP.AccessControl.Prepare", Request, Language);
                    Args.Add('SECURITY');
                    Args.Add(UserNameOf(UserSid));
                end;
            Kind::RoleTemplate:
                begin
                    CreateTemplate('XT114-SALES', PlainRoleTok);
                    UserSid := NewUser();
                    Steps.Add(Format(UserSid, 0, 4));
                    Inner.Add('action', 'ApplyTemplate');
                    Inner.Add('template', 'XT114-SALES');
                    Inner.Add('userSecurityIds', Steps);
                    Request.Add('payload', Inner);
                    Response := Call("Message Type ori"::"CSP.PermissionSets.Prepare", Request, Language);
                    Args.Add('XT114-SALES');
                end;
            Kind::PermissionCleanup:
                begin
                    UserSid := NewUser();
                    OtherSid := NewUser();
                    AssignRole(UserSid, PlainRoleTok);
                    AssignRole(UserSid, 'D365 READ');
                    AssignRole(OtherSid, PlainRoleTok);
                    Inner.Add('action', 'Cleanup');
                    Steps.Add(AssignmentRow(UserSid, PlainRoleTok));
                    Steps.Add(AssignmentRow(OtherSid, PlainRoleTok));
                    Inner.Add('assignments', Steps);
                    Request.Add('payload', Inner);
                    Response := Call("Message Type ori"::"CSP.PermissionSets.Prepare", Request, Language);
                end;
            Kind::PermissionCompare:
                begin
                    UserSid := NewUser();
                    OtherSid := NewUser();
                    AssignRole(OtherSid, PlainRoleTok);
                    AssignRole(UserSid, 'D365 READ');
                    Inner.Add('action', 'Compare');
                    Inner.Add('userSecurityId', Format(UserSid, 0, 4));
                    Inner.Add('sourceUserSecurityId', Format(OtherSid, 0, 4));
                    Request.Add('payload', Inner);
                    Response := Call("Message Type ori"::"CSP.PermissionSets.Prepare", Request, Language);
                end;
            Kind::TenantPermissionSet:
                begin
                    Inner.Add('action', 'Create');
                    Inner.Add('roleId', 'XCSP114-T');
                    Inner.Add('name', 'CSP114 test');
                    Steps.Add(PermissionLine());
                    Inner.Add('addPermissions', Steps);
                    Request.Add('payload', Inner);
                    Response := Call("Message Type ori"::"CSP.PermissionSets.Prepare", Request, Language);
                    Args.Add('XCSP114-T');
                end;
            Kind::UsageLimits:
                begin
                    EnsureRunnerSetup();
                    Response := Call("Message Type ori"::"CSP.UsageLimit.Prepare", '{"companyQuota":0}', Language);
                end;
            Kind::M365Sync:
                begin
                    GateSession.UseSignedInUser();
                    M365Session.Reset();
                    Mock.Configure(true, false, false, false, false);
                    M365Session.Set(Mock);
                    Response := Call("Message Type ori"::"CSP.Users.SyncFromM365", '{}', Language);
                    M365Session.Reset();
                end;
            Kind::UserState, Kind::UserSettings, Kind::UserCopy, Kind::UserBulk:
                Response := Call("Message Type ori"::"CSP.Users.Prepare", UserRequest(Kind), Language);
        end;
        exit(RequestIdOf(Response));
    end;

    local procedure UserRequest(Kind: Enum "CSP Target Kind ori") Request: JsonObject
    var
        Payload: JsonObject;
        Step: JsonObject;
        Steps: JsonArray;
        UserSid: Guid;
        TemplateSid: Guid;
    begin
        UserSid := NewUser();
        case Kind of
            Kind::UserState:
                begin
                    Request.Add('changeType', 'UserState');
                    Payload.Add('userSecurityId', Format(UserSid, 0, 4));
                    Payload.Add('state', 'Enabled');
                end;
            Kind::UserSettings:
                begin
                    Request.Add('changeType', 'UserSettings');
                    Payload.Add('userSecurityId', Format(UserSid, 0, 4));
                    Payload.Add('fullName', 'CSP114 Test');
                end;
            Kind::UserCopy:
                begin
                    TemplateSid := NewUser();
                    AssignRole(TemplateSid, PlainRoleTok);
                    Request.Add('changeType', 'UserCopy');
                    Payload.Add('userSecurityId', Format(UserSid, 0, 4));
                    Payload.Add('templateUserSecurityId', Format(TemplateSid, 0, 4));
                end;
            Kind::UserBulk:
                begin
                    Request.Add('changeType', 'UserBulk');
                    Step.Add('changeType', 'UserSettings');
                    Step.Add('payload', SettingsPayload(UserSid));
                    Steps.Add(Step);
                    Payload.Add('steps', Steps);
                end;
        end;
        Request.Add('payload', Payload);
    end;

    local procedure SettingsPayload(UserSid: Guid) Result: JsonObject
    begin
        Result.Add('userSecurityId', Format(UserSid, 0, 4));
        Result.Add('fullName', 'CSP114 Test');
    end;

    local procedure ExpectedText(Kind: Enum "CSP Target Kind ori"; Language: Integer; Args: List of [Text]): Text
    var
        A1: Text;
        A2: Text;
        A3: Text;
    begin
        if Args.Count() > 0 then
            A1 := Args.Get(1);
        if Args.Count() > 1 then
            A2 := Args.Get(2);
        if Args.Count() > 2 then
            A3 := Args.Get(3);
        if Language = 1039 then
            case Kind of
                Kind::RetentionPolicy:
                    exit(StrSubstNo('Varðveislustefna fyrir töflu %1', A1));
                Kind::Feature:
                    exit(StrSubstNo('Eiginleiki %1', A1));
                Kind::AccessAdd:
                    exit(StrSubstNo('Bæta heimildasamstæðunni %1 við notandann %2', A1, A2));
                Kind::AccessRemove:
                    exit(StrSubstNo('Fjarlægja heimildasamstæðuna %1 af notandanum %2', A1, A2));
                Kind::AccessExtend:
                    exit(StrSubstNo('Framlengja heimildasamstæðuna %1 fyrir notandann %2 til %3', A1, A2, A3));
                Kind::AccessAddDefault:
                    exit(StrSubstNo('Bæta heimildasamstæðunni %1 við notandann %2 í 2 klukkustundir eftir að beiðnin er framkvæmd', A1, A2));
                Kind::AccessAddUntil:
                    exit(StrSubstNo('Bæta heimildasamstæðunni %1 við notandann %2 til %3', A1, A2, A3));
                Kind::RoleTemplate:
                    exit(StrSubstNo('Hlutverkasniðmát %1', A1));
                Kind::PermissionCleanup:
                    exit('Hreinsun heimilda');
                Kind::PermissionCompare:
                    exit('Heimildasamstæður samræmdar við annan notanda');
                Kind::TenantPermissionSet:
                    exit(StrSubstNo('Heimildasamstæða leigjanda %1', A1));
                Kind::UsageLimits:
                    exit('Notkunarmörk');
                Kind::M365Sync:
                    exit('Undirbúa uppfærslu Microsoft 365 notenda til yfirferðar og framkvæmdar í Business Central.');
                Kind::UserState:
                    exit('Staða notanda');
                Kind::UserSettings:
                    exit('Stillingar notanda');
                Kind::UserCopy:
                    exit('Afrita frá fyrirmyndarnotanda');
                Kind::UserBulk:
                    exit('Magnbreyting notenda');
            end
        else
            case Kind of
                Kind::RetentionPolicy:
                    exit(StrSubstNo('Retention policy for table %1', A1));
                Kind::Feature:
                    exit(StrSubstNo('Feature %1', A1));
                Kind::AccessAdd:
                    exit(StrSubstNo('Add permission set %1 to user %2', A1, A2));
                Kind::AccessRemove:
                    exit(StrSubstNo('Remove permission set %1 from user %2', A1, A2));
                Kind::AccessExtend:
                    exit(StrSubstNo('Extend permission set %1 for user %2 until %3', A1, A2, A3));
                Kind::AccessAddDefault:
                    exit(StrSubstNo('Add permission set %1 to user %2 for 2 hours after Apply', A1, A2));
                Kind::AccessAddUntil:
                    exit(StrSubstNo('Add permission set %1 to user %2 until %3', A1, A2, A3));
                Kind::RoleTemplate:
                    exit(StrSubstNo('Role template %1', A1));
                Kind::PermissionCleanup:
                    exit('Permission clean-up');
                Kind::PermissionCompare:
                    exit('Permission sets aligned with another user');
                Kind::TenantPermissionSet:
                    exit(StrSubstNo('Tenant permission set %1', A1));
                Kind::UsageLimits:
                    exit('Usage limits');
                Kind::M365Sync:
                    exit('Stage a Microsoft 365 user update for review and application in Business Central.');
                Kind::UserState:
                    exit('User state');
                Kind::UserSettings:
                    exit('User settings');
                Kind::UserCopy:
                    exit('Copy from template user');
                Kind::UserBulk:
                    exit('User bulk change');
            end;
    end;

    local procedure RetentionRequest(Enabled: Boolean) Result: JsonObject
    var
        Payload: JsonObject;
    begin
        Result.Add('changeType', 'RetentionPolicy');
        Payload.Add('tableId', Database::"Registered Whse. Activity Hdr.");
        Payload.Add('enabled', Enabled);
        Result.Add('payload', Payload);
    end;

    local procedure FeatureRequest(var Args: List of [Text]) Result: JsonObject
    var
        FeatureKey: Record "Feature Key";
        Payload: JsonObject;
    begin
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        FeatureKey.FindFirst();
        Result.Add('changeType', 'FeatureToggle');
        Payload.Add('featureId', FeatureKey.ID);
        Payload.Add('enabled', FeatureKey.Enabled <> FeatureKey.Enabled::"All Users");
        Result.Add('payload', Payload);
        Args.Add(FeatureKey.ID);
    end;

    local procedure InitializePolicy()
    var
        Setup: Record "Retention Policy Setup";
    begin
        if not Setup.Get(Database::"Registered Whse. Activity Hdr.") then begin
            Setup.Init();
            Setup.Validate("Table Id", Database::"Registered Whse. Activity Hdr.");
            Setup.Insert(true);
        end;
    end;

    local procedure AccessRequest(Action: Text; UserSid: Guid) Request: JsonObject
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

    local procedure PermissionLine() Item: JsonObject
    begin
        Item.Add('objectType', 'Table Data');
        Item.Add('objectId', 18);
        Item.Add('read', 'Yes');
        Item.Add('insert', '');
        Item.Add('modify', '');
        Item.Add('delete', '');
        Item.Add('execute', '');
    end;

    local procedure AssignmentRow(UserSid: Guid; RoleId: Code[20]) Result: JsonObject
    begin
        Result.Add('userSecurityId', Format(UserSid, 0, 4));
        Result.Add('roleId', RoleId);
    end;

    local procedure CreateTemplate(TemplateCode: Code[20]; RoleId: Code[20])
    var
        RoleTemplate: Record "CSP Role Template ori";
        RoleTemplateLine: Record "CSP Role Template Line ori";
    begin
        if RoleTemplate.Get(TemplateCode) then
            exit;
        RoleTemplate.Code := TemplateCode;
        RoleTemplate.Description := 'CSP114 test template';
        RoleTemplate.Insert(true);
        RoleTemplateLine.Init();
        RoleTemplateLine."Template Code" := TemplateCode;
        RoleTemplateLine."Line No." := 10000;
        RoleTemplateLine.Validate("Role ID", RoleId);
        RoleTemplateLine.Insert(true);
    end;

    local procedure TestPayload() Result: JsonObject
    begin
        Result.Add('value', 1);
    end;

    local procedure InsertDirect(var Request: Record "CSP Change Request ori"; Kind: Enum "CSP Target Kind ori"; ArgsText: Text; WriteArgs: Boolean)
    var
        OutStr: OutStream;
    begin
        Request.Init();
        Request.Id := CreateGuid();
        Request.Type := "CSP Change Type ori"::TestChange;
        Request."Target Summary" := 'Stored text';
        Request."Target Kind" := Kind;
        Request."Requested By" := 'CSP114';
        Request.Insert();
        if WriteArgs then begin
            Clear(Request."Target Args");
            Request."Target Args".CreateOutStream(OutStr, TextEncoding::UTF8);
            OutStr.WriteText(ArgsText);
            Request.Modify();
        end;
        Request.Get(Request.Id);
    end;

    local procedure VerifyRenderedTextWritesNothing(var Request: Record "CSP Change Request ori"; LanguageId: Integer)
    var
        Before: Text;
    begin
        Before := TablesSnapshot(Request);
        GlobalLanguage(LanguageId);
        Assert.AreNotEqual('', Request.GetTargetText(), 'Rendered.');
        GlobalLanguage(1033);
        AssertNothingHappened(Request, Before, 'GetTargetText');
    end;

    local procedure VerifyListWritesNothing(var Request: Record "CSP Change Request ori"; LanguageId: Integer)
    var
        OnlyRequest: Record "CSP Change Request ori";
        ChangeRequests: TestPage "CSP Change Requests ori";
        Before: Text;
    begin
        Mock.Configure(true, false, false, false, false);
        M365Session.Set(Mock);
        Before := TablesSnapshot(Request);
        GlobalLanguage(LanguageId);
        // Filtered to this request: the page must not depend on rows that other tests left behind.
        ChangeRequests.Trap();
        OnlyRequest.SetRange(Id, Request.Id);
        Page.Run(Page::"CSP Change Requests ori", OnlyRequest);
        Assert.AreEqual(Request.GetTargetText(), ChangeRequests."Target Summary".Value(), 'The list renders the Target.');
        ChangeRequests.Close();
        GlobalLanguage(1033);
        AssertNothingHappened(Request, Before, StrSubstNo('List %1', LanguageId));
    end;

    local procedure VerifyCardWritesNothing(var Request: Record "CSP Change Request ori"; LanguageId: Integer)
    var
        OnlyRequest: Record "CSP Change Request ori";
        ChangeConfirm: TestPage "CSP Change Confirm ori";
        Before: Text;
    begin
        Mock.Configure(true, false, false, false, false);
        M365Session.Set(Mock);
        Before := TablesSnapshot(Request);
        GlobalLanguage(LanguageId);
        // Filtered to this request: the page must not depend on rows that other tests left behind.
        ChangeConfirm.Trap();
        OnlyRequest.SetRange(Id, Request.Id);
        Page.Run(Page::"CSP Change Confirm ori", OnlyRequest);
        Assert.AreEqual(Request.GetTargetText(), ChangeConfirm."Target Summary".Value(), 'The card renders the Target.');
        ChangeConfirm.Close();
        GlobalLanguage(1033);
        AssertNothingHappened(Request, Before, StrSubstNo('Card %1', LanguageId));
    end;

    local procedure AssertNothingHappened(var Request: Record "CSP Change Request ori"; Before: Text; Surface: Text)
    begin
        Assert.AreEqual(Before, TablesSnapshot(Request), Surface + ': no write.');
        Assert.AreEqual(0, Mock.WizardRuns(), Surface + ': no wizard run.');
        Assert.AreEqual(0, Mock.Reads(), Surface + ': no count read.');
    end;

    /// <summary>The row counts of the request and audit tables, the request row and its audit rows.</summary>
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

    /// <summary>Every normal field of the row, the system fields and the contents of its Blobs.</summary>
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

    local procedure GetTargetSummary(RequestId: Guid): Text
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Response := Call("Message Type ori"::"CSP.ChangeRequest.Get", StrSubstNo('{"requestId":"%1"}', LowerCase(Format(RequestId, 0, 4))), 1033);
        Assert.IsTrue(Response.Get('targetSummary', Token), 'Get must answer targetSummary. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure ListTargetSummary(RequestId: Guid): Text
    var
        Response: JsonObject;
        Requests: JsonToken;
        Entry: JsonToken;
        Token: JsonToken;
    begin
        Response := Call("Message Type ori"::"CSP.ChangeRequests.List", StrSubstNo('{"requestedBy":"%1","limit":500}', UserId()), 1033);
        Assert.IsTrue(Response.Get('requests', Requests), 'List must answer requests. ' + LastResponse);
        foreach Entry in Requests.AsArray() do begin
            Entry.AsObject().Get('requestId', Token);
            if Token.AsValue().AsText() = LowerCase(Format(RequestId, 0, 4)) then begin
                Entry.AsObject().Get('targetSummary', Token);
                exit(Token.AsValue().AsText());
            end;
        end;
        Assert.Fail('The List has no entry for the request. ' + CopyStr(LastResponse, 1, 300));
    end;

    local procedure ReadRaw(var Request: Record "CSP Change Request ori"): Text
    var
        InStr: InStream;
        Text: Text;
        Total: Text;
    begin
        Request.CalcFields("Target Args");
        if not Request."Target Args".HasValue() then
            exit('<none>');
        Request."Target Args".CreateInStream(InStr, TextEncoding::Windows);
        while not InStr.EOS() do begin
            InStr.ReadText(Text);
            Total += Text;
        end;
        exit(Total);
    end;

    local procedure ReadArgs(var Request: Record "CSP Change Request ori"): Text
    var
        InStr: InStream;
        Text: Text;
    begin
        Request.CalcFields("Target Args");
        if not Request."Target Args".HasValue() then
            exit('<none>');
        Request."Target Args".CreateInStream(InStr, TextEncoding::UTF8);
        InStr.ReadText(Text);
        exit(Text);
    end;

    local procedure DataText(Response: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
        Data: JsonToken;
    begin
        Assert.IsTrue(Response.Get('data', Data), 'The response must carry data. ' + LastResponse);
        Assert.IsTrue(Data.AsObject().Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure RequestIdOf(Response: JsonObject): Guid
    var
        Token: JsonToken;
        Data: JsonToken;
        RequestId: Guid;
    begin
        Assert.IsFalse(Response.Contains('error'), 'The prepare must succeed. ' + LastResponse);
        if not Response.Get('requestId', Token) then begin
            Assert.IsTrue(Response.Get('data', Data), 'No request id. ' + LastResponse);
            Assert.IsTrue(Data.AsObject().Get('requestId', Token), 'No request id. ' + LastResponse);
        end;
        Evaluate(RequestId, Token.AsValue().AsText());
        exit(RequestId);
    end;

    local procedure NewUser(): Guid
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPT114' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
    end;

    local procedure UserNameOf(UserSid: Guid): Text
    var
        User: Record User;
    begin
        User.Get(UserSid);
        exit(User."User Name");
    end;

    local procedure AssignRole(UserSid: Guid; RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
        AggregatePermissionSet: Record "Aggregate Permission Set";
    begin
        AggregatePermissionSet.SetRange("Role ID", RoleId);
        AggregatePermissionSet.FindFirst();
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := RoleId;
        AccessControl."App ID" := AggregatePermissionSet."App ID";
        AccessControl.Scope := AggregatePermissionSet.Scope;
        AccessControl.Insert();
    end;

    local procedure EnsureRunnerSetup()
    var
        UserSetup: Record "User Setup ori";
    begin
        if UserSetup.Get(UserSecurityId()) then
            exit;
        UserSetup.Init();
        UserSetup."User Security ID" := UserSecurityId();
        UserSetup.Insert(false);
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
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'csp-114-test', '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseBlob, ContentType, ResponseTime, true);
        ResponseBlob.CreateInStream(ResponseStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseStream);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'JSON response. ' + CopyStr(LastResponse, 1, 300));
    end;
}

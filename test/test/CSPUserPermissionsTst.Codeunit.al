namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Exercises CSP.UserPermissions.Get through Dispatcher with isolated demo users and permission sets.</summary>
codeunit 98430 "CSP User Permissions Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        TargetUser: Record User;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        RoleId: Code[20];
        LastResponse: Text;

    /// <summary>SingleObject ReturnsRightsAndSources in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_SingleObject_ReturnsRightsAndSources1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifySingleObject(1033);
    end;

    /// <summary>SingleObject ReturnsRightsAndSources in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_SingleObject_ReturnsRightsAndSources1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifySingleObject(1039);
    end;

    /// <summary>UserNameAndSubject ResolveSameUser in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_UserNameAndSubject_ResolveSameUser1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyIdentifiers(1033);
    end;

    /// <summary>UserNameAndSubject ResolveSameUser in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_UserNameAndSubject_ResolveSameUser1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyIdentifiers(1039);
    end;

    /// <summary>MissingIdentifier Refused in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_MissingIdentifier_Refused1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyMissing(1033);
    end;

    /// <summary>MissingIdentifier Refused in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_MissingIdentifier_Refused1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyMissing(1039);
    end;

    /// <summary>InvalidInput Refused in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_InvalidInput_Refused1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyInvalid(1033);
    end;

    /// <summary>InvalidInput Refused in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_InvalidInput_Refused1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyInvalid(1039);
    end;

    /// <summary>UnknownUser Refused in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_UnknownUser_Refused1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyUnknownUser(1033);
    end;

    /// <summary>UnknownUser Refused in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_UnknownUser_Refused1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyUnknownUser(1039);
    end;

    /// <summary>UnknownCompany Refused in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_UnknownCompany_Refused1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyUnknownCompany(1033);
    end;

    /// <summary>UnknownCompany Refused in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_UnknownCompany_Refused1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyUnknownCompany(1039);
    end;

    /// <summary>UnknownObject Refused in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_UnknownObject_Refused1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyUnknownObject(1033);
    end;

    /// <summary>UnknownObject Refused in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_UnknownObject_Refused1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyUnknownObject(1039);
    end;

    /// <summary>Pagination IsBounded in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Pagination_IsBounded1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyPaging(1033);
    end;

    /// <summary>Pagination IsBounded in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Pagination_IsBounded1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyPaging(1039);
    end;

    /// <summary>NoAssignment ReturnsNoRights in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_NoAssignment_MatchesPlatformAndNoAssignedSource1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyNoRights(1033);
    end;

    /// <summary>NoAssignment ReturnsNoRights in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_NoAssignment_MatchesPlatformAndNoAssignedSource1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyNoRights(1039);
    end;

    /// <summary>NonCsp HiddenAndRefused in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_NonCsp_HiddenAndRefused1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyGate(1033);
    end;

    /// <summary>NonCsp HiddenAndRefused in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_NonCsp_HiddenAndRefused1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyGate(1039);
    end;

    /// <summary>Contract DeclaresReadAndParameters in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Contract_DeclaresReadAndParameters1033()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyContract(1033);
    end;

    /// <summary>Contract DeclaresReadAndParameters in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Contract_DeclaresReadAndParameters1039()
    begin
        // [SCENARIO] The approved permission read preserves authorization and returns a stable contract.
        Initialize();
        VerifyContract(1039);
    end;

    /// <summary>Microsoft's admin boundary refuses a non-admin reading another user in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_NonAdmin_OtherUserRefused1033()
    var
        AccessControl: Record "Access Control";
        Response: JsonObject;
    begin
        // [GIVEN] CSP membership without SUPER or SECURITY administrator assignments.
        Initialize();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'SUPER', 'SECURITY');
        AccessControl.DeleteAll();
        // [WHEN] The caller requests another user's effective permissions through Dispatcher.
        asserterror Response := Call(SingleObjectRequest(), '', 1033);
        // [THEN] Microsoft's administrator check refuses the read.
        Assert.IsTrue(GetLastErrorText().Contains('SUPER'), 'The Microsoft admin restriction must be preserved. ' + GetLastErrorText());
    end;

    /// <summary>Microsoft's admin boundary refuses a non-admin reading another user in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_NonAdmin_OtherUserRefused1039()
    var
        AccessControl: Record "Access Control";
        Response: JsonObject;
    begin
        // [GIVEN] CSP membership without SUPER or SECURITY administrator assignments.
        Initialize();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'SUPER', 'SECURITY');
        AccessControl.DeleteAll();
        // [WHEN] The caller requests another user's effective permissions through Dispatcher.
        asserterror Response := Call(SingleObjectRequest(), '', 1039);
        // [THEN] Microsoft's administrator check refuses the read.
        Assert.IsTrue(GetLastErrorText().Contains('SUPER'), 'The Microsoft admin restriction must be preserved. ' + GetLastErrorText());
    end;

    /// <summary>CSP#104 AC05. The published data object, with the documented user substitution and no subject, returns Success. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_UserPermissions1033()
    begin
        Initialize();
        VerifyPublishedPermissions(1033);
    end;

    /// <summary>CSP#104 AC05. The published data object, with the documented user substitution and no subject, returns Success. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_UserPermissions1039()
    begin
        Initialize();
        VerifyPublishedPermissions(1039);
    end;

    local procedure VerifySingleObject(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        Changes: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Response: JsonObject;
        Entry: JsonObject;
        Source: JsonObject;
        Token: JsonToken;
        Entries: JsonArray;
        Sources: JsonArray;
        Index: Integer;
        FoundSource: Boolean;
        BeforeAssignments: Integer;
        BeforeChanges: Integer;
        BeforeAudit: Integer;
    begin
        // [GIVEN] A disabled demo user with tenant-defined read/indirect-modify permissions.
        BeforeAssignments := AccessControl.Count();
        BeforeChanges := Changes.Count();
        BeforeAudit := Audit.Count();
        // [WHEN] The administrator reads a single object's permissions.
        Response := Call(SingleObjectRequest(), '', LanguageId);
        AssertSuccess(Response);
        Response.Get('permissions', Token);
        Entries := Token.AsArray();
        Assert.AreEqual(1, Entries.Count(), LastResponse);
        Entries.Get(0, Token);
        Entry := Token.AsObject();
        AssertMatchesPlatform(Entry);
        Assert.AreEqual('Yes', TextValue(Entry, 'read'), LastResponse);
        Entry.Get('sources', Token);
        Sources := Token.AsArray();
        for Index := 0 to Sources.Count() - 1 do begin
            Sources.Get(Index, Token);
            Source := Token.AsObject();
            if TextValue(Source, 'permissionSet') = RoleId then begin
                FoundSource := true;
                Assert.AreEqual('PermissionSet', TextValue(Source, 'source'), LastResponse);
                Assert.AreEqual('Yes', TextValue(Source, 'read'), LastResponse);
                Assert.AreEqual('Indirect', TextValue(Source, 'modify'), LastResponse);
                Assert.AreEqual('None', TextValue(Source, 'insert'), LastResponse);
                Assert.AreEqual('None', TextValue(Source, 'delete'), LastResponse);
            end;
        end;
        // [THEN] Effective rights and their source agree; business and staging data are untouched.
        Assert.IsTrue(FoundSource, 'The tenant permission set must be identified. ' + LastResponse);
        Assert.AreEqual(BeforeAssignments, AccessControl.Count(), 'The read must not change assignments.');
        Assert.AreEqual(BeforeChanges, Changes.Count(), 'The read must not stage a change.');
        Assert.AreEqual(BeforeAudit, Audit.Count(), 'The read must not write change audit rows.');
    end;

    local procedure VerifyIdentifiers(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.Add('userName', TargetUser."User Name");
        Request.Add('objectType', 0);
        Request.Add('objectId', 18);
        Response := Call(Request, '', LanguageId);
        AssertSuccess(Response);
        Assert.AreEqual(Format(TargetUser."User Security ID", 0, 4), TextValue(Response, 'userSecurityId'), LastResponse);
        Request.Remove('userName');
        Response := Call(Request, TargetUser."User Name", LanguageId);
        AssertSuccess(Response);
        Response := Call(Request, Format(TargetUser."User Security ID", 0, 4), LanguageId);
        AssertSuccess(Response);
    end;

    local procedure VerifyMissing(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        AssertFailure(Call(Request, '', LanguageId), 'MissingParameter');
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        Request: JsonObject;
        InvalidRequests: List of [Text];
        InvalidRequest: Text;
    begin
        InvalidRequests.Add('{"objectType":2}');
        InvalidRequests.Add('{"objectId":18}');
        InvalidRequests.Add('{"objectType":0,"objectId":-1}');
        InvalidRequests.Add('{"top":0}');
        InvalidRequests.Add('{"top":501}');
        InvalidRequests.Add('{"skip":-1}');
        InvalidRequests.Add('{"skip":1000001}');
        InvalidRequests.Add('{"top":true}');
        InvalidRequests.Add('{"top":"1"}');
        InvalidRequests.Add('{"top":1.5}');
        InvalidRequests.Add('{"objectType":{}}');
        InvalidRequests.Add('{"companyName":null}');
        foreach InvalidRequest in InvalidRequests do begin
            Clear(Request);
            Request.ReadFrom(InvalidRequest);
            Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
            AssertFailure(Call(Request, '', LanguageId), 'InvalidParameterFormat');
        end;
        Request := SingleObjectRequest();
        Request.Replace('userSecurityId', 'invalid-guid');
        // A supplied invalid identifier must not fall back to a valid subject.
        AssertFailure(Call(Request, TargetUser."User Name", LanguageId), 'InvalidParameterFormat');
    end;

    local procedure VerifyUnknownUser(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        Request := SingleObjectRequest();
        Request.Replace('userSecurityId', Format(CreateGuid(), 0, 4));
        AssertFailure(Call(Request, '', LanguageId), 'RecordNotFound');
    end;

    local procedure VerifyUnknownCompany(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        Request := SingleObjectRequest();
        Request.Add('companyName', 'CSP-NO-SUCH-COMPANY');
        AssertFailure(Call(Request, '', LanguageId), 'RecordNotFound');
        Request.Replace('companyName', '');
        AssertFailure(Call(Request, '', LanguageId), 'RecordNotFound');
    end;

    local procedure VerifyUnknownObject(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        Request := SingleObjectRequest();
        Request.Replace('objectId', 2147483647);
        AssertFailure(Call(Request, '', LanguageId), 'RecordNotFound');
    end;

    local procedure VerifyPaging(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        FirstId: Integer;
        Entries: JsonArray;
        Entry: JsonObject;
    begin
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Request.Add('objectType', 0);
        Request.Add('top', 1);
        Response := Call(Request, '', LanguageId);
        AssertSuccess(Response);
        Response.Get('count', Token);
        Assert.AreEqual(1, Token.AsValue().AsInteger(), LastResponse);
        Response.Get('hasMore', Token);
        Assert.IsTrue(Token.AsValue().AsBoolean(), LastResponse);
        Response.Get('nextSkip', Token);
        Assert.AreEqual(1, Token.AsValue().AsInteger(), LastResponse);
        Response.Get('permissions', Token);
        Entries := Token.AsArray();
        Entries.Get(0, Token);
        Entry := Token.AsObject();
        Assert.IsFalse(Entry.Contains('sources'), 'List mode does not calculate every source.');
        Entry.Get('objectId', Token);
        FirstId := Token.AsValue().AsInteger();
        Request.Add('skip', 1);
        Response := Call(Request, '', LanguageId);
        AssertSuccess(Response);
        Response.Get('permissions', Token);
        Entries := Token.AsArray();
        Entries.Get(0, Token);
        Entry := Token.AsObject();
        Entry.Get('objectId', Token);
        Assert.IsTrue(Token.AsValue().AsInteger() > FirstId, 'Second page must advance.');
        Request.Replace('skip', 1000000);
        Request.Replace('top', 500);
        Response := Call(Request, '', LanguageId);
        AssertSuccess(Response);
        Response.Get('count', Token);
        Assert.AreEqual(0, Token.AsValue().AsInteger(), LastResponse);
        Assert.IsFalse(Response.Contains('nextSkip'), 'Empty final page must not offer a continuation.');
    end;

    local procedure VerifyNoRights(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        Response: JsonObject;
        Entry: JsonObject;
        Entries: JsonArray;
        Sources: JsonArray;
        Token: JsonToken;
        Source: JsonObject;
        SourceIndex: Integer;
    begin
        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        AccessControl.DeleteAll();
        Response := Call(SingleObjectRequest(), '', LanguageId);
        AssertSuccess(Response);
        Response.Get('permissions', Token);
        Entries := Token.AsArray();
        Entries.Get(0, Token);
        Entry := Token.AsObject();
        // No assignment does not imply no effective rights: Microsoft may add inherent rights.
        AssertMatchesPlatform(Entry);
        Entry.Get('sources', Token);
        Sources := Token.AsArray();
        for SourceIndex := 0 to Sources.Count() - 1 do begin
            Sources.Get(SourceIndex, Token);
            Source := Token.AsObject();
            Assert.AreNotEqual('PermissionSet', TextValue(Source, 'source'), 'A user without assignments must have no assigned permission-set source.');
        end;
    end;

    local procedure VerifyGate(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        SecurityAccessControl: Record "Access Control";
        TempSuperAccessControl: Record "Access Control" temporary;
        SecurityCreated: Boolean;
        MessageType: Interface "Msg Interface ori";
        Response: JsonObject;
        ErrorText: Text;
    begin
        // SECURITY allows restoring the caller's assignments without passing the CSP gate.
        SecurityAccessControl.SetRange("User Security ID", UserSecurityId());
        SecurityAccessControl.SetRange("Role ID", 'SECURITY');
        SecurityAccessControl.SetRange("Company Name", '');
        SecurityAccessControl.SetRange(Scope, SecurityAccessControl.Scope::System);
        SecurityCreated := SecurityAccessControl.IsEmpty();
        if SecurityCreated then begin
            SecurityAccessControl.Init();
            SecurityAccessControl."User Security ID" := UserSecurityId();
            SecurityAccessControl."Role ID" := 'SECURITY';
            SecurityAccessControl.Scope := SecurityAccessControl.Scope::System;
            SecurityAccessControl.Insert();
        end;
        // A non-CSP caller must have neither CSP membership nor all-companies SUPER.
        // The test runner rolls back these assignment changes with the test codeunit.
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'BIFROST CSP ori', 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        AccessControl.SetRange(Scope, AccessControl.Scope::System);
        if AccessControl.FindSet() then
            repeat
                TempSuperAccessControl := AccessControl;
                TempSuperAccessControl.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        MessageType := "Message Type ori"::"CSP.UserPermissions.Get";
        Assert.IsFalse(MessageType.IsEnabled(), 'Non-CSP user must not see the type.');
        Response := Dispatch("Message Type ori"::"CSP.UserPermissions.Get", SingleObjectRequest(), '', LanguageId, true);
        AssertFailure(Response, 'PermissionDenied');
        ErrorText := TextValue(Response, 'error');
        if LanguageId = 1039 then
            Assert.IsTrue(ErrorText.Contains('CSP-notendur'), LastResponse)
        else
            Assert.IsTrue(ErrorText.Contains('Support/CSP users'), LastResponse);
        Assert.IsTrue(TextValue(Response, 'nextStep').Contains('BIFROST CSP ori'), LastResponse);
        // Restore before the test runner ends this test and validates tenant administrators.
        if TempSuperAccessControl.FindSet() then
            repeat
                AccessControl := TempSuperAccessControl;
                AccessControl.Insert();
            until TempSuperAccessControl.Next() = 0;
        if SecurityCreated then
            SecurityAccessControl.Delete();
    end;

    local procedure VerifyContract(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.Add('messageType', 'CSP.UserPermissions.Get');
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, 'CSP.UserPermissions.Get', LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(LastResponse.Contains('userSecurityId'), 'Help must publish the user selector.');
        Assert.IsTrue(LastResponse.Contains('objectType'), 'Help must publish object filters.');
        Assert.IsTrue(LastResponse.Contains('read'), 'Help must declare a read effect.');
        Assert.IsTrue(LastResponse.Contains('BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)'), 'Help must name every accepted gate assignment.');
        Assert.IsTrue(LastResponse.Contains('Assign BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies).'), 'PermissionDenied help must explain every accepted assignment.');
    end;

    local procedure AssertMatchesPlatform(Entry: JsonObject)
    var
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        PermissionRef: RecordRef;
        PermissionValue: Variant;
        Rights: List of [Text];
        Right: Text;
        ExpectedRight: Text;
        RightValue: Integer;
        FieldNumber: Integer;
    begin
        // The oracle is Microsoft's native API, including inherent and entitlement effects.
        // Fixture source rights are asserted separately; MCP additionally checks committed
        // demo fixtures outside the test runner's permission-mocking transaction.
        PermissionRef.Open(2000000005, true);
        PermissionValue := PermissionRef;
        PermissionRef.SetTable(PermissionValue);
        PermissionsMock.Stop();
        EffectivePermissionsMgt.PopulatePermissionRecordWithEffectivePermissionsForObject(PermissionValue, TargetUser."User Security ID", CopyStr(CompanyName(), 1, 50), 0, 18);
        PermissionRef.GetTable(PermissionValue);
        Rights.AddRange('read', 'insert', 'modify', 'delete', 'execute');
        FieldNumber := 6;
        foreach Right in Rights do begin
            RightValue := PermissionRef.Field(FieldNumber).Value();
            case RightValue of
                1:
                    ExpectedRight := 'Yes';
                2:
                    ExpectedRight := 'Indirect';
                else
                    ExpectedRight := 'None';
            end;
            Assert.AreEqual(ExpectedRight, TextValue(Entry, Right), 'The serialized ' + Right + ' right must match Microsoft effective permissions. ' + LastResponse);
            FieldNumber += 1;
        end;
        PermissionRef.Close();
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
    end;

    local procedure Initialize()
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        TenantPermission: Record "Tenant Permission";
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        AssignRole(UserSecurityId(), 'BIFROST CSP ori', false);
        Clear(TargetUser);
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('CSP-DEMO-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(TargetUser."User Name"));
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert(true);
        RoleId := CopyStr('CSPT-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(RoleId));
        TenantPermissionSet.Init();
        TenantPermissionSet."Role ID" := RoleId;
        TenantPermissionSet.Insert();
        TenantPermission.Init();
        TenantPermission."Role ID" := RoleId;
        TenantPermission."Object Type" := TenantPermission."Object Type"::"Table Data";
        TenantPermission."Object ID" := 18;
        TenantPermission."Read Permission" := TenantPermission."Read Permission"::Yes;
        TenantPermission."Insert Permission" := TenantPermission."Insert Permission"::" ";
        TenantPermission."Delete Permission" := TenantPermission."Delete Permission"::" ";
        TenantPermission."Execute Permission" := TenantPermission."Execute Permission"::" ";
        TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::Indirect;
        TenantPermission.Insert();
        AssignRole(TargetUser."User Security ID", RoleId, true);
    end;

    local procedure AssignRole(SecurityId: Guid; NewRoleId: Code[20]; IsTenant: Boolean)
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", SecurityId);
        AccessControl.SetRange("Role ID", NewRoleId);
        if not AccessControl.IsEmpty() then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := SecurityId;
        AccessControl."Role ID" := NewRoleId;
        if IsTenant then
            AccessControl.Scope := AccessControl.Scope::Tenant
        else begin
            AccessControl.Scope := AccessControl.Scope::System;
            Evaluate(AccessControl."App ID", '8f42bceb-ae75-4611-b786-3775d870a86c');
        end;
        AccessControl.Insert();
    end;

    local procedure SingleObjectRequest() Request: JsonObject
    begin
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Request.Add('objectType', 0);
        Request.Add('objectId', 18);
    end;

    local procedure Call(Request: JsonObject; Subject: Text; LanguageId: Integer): JsonObject
    begin
        exit(Dispatch("Message Type ori"::"CSP.UserPermissions.Get", Request, Subject, LanguageId));
    end;

    local procedure Dispatch(MessageType: Enum "Message Type ori"; Request: JsonObject; Subject: Text; LanguageId: Integer): JsonObject
    begin
        exit(Dispatch(MessageType, Request, Subject, LanguageId, false));
    end;

    local procedure Dispatch(MessageType: Enum "Message Type ori"; Request: JsonObject; Subject: Text; LanguageId: Integer; GateRefusal: Boolean) Response: JsonObject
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
    begin
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        if GateRefusal then begin
            // Test the real assignment gate through Dispatcher without committing the
            // temporary removal of the tenant's only administrator or recalculating it.
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", CopyStr(Subject, 1, 250), '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
            ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
            ResponseContent.Read(ResponseInStream);
        end else begin
            // Native effective rights must use committed fixture users and real permissions.
            PermissionsMock.Stop();
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", CopyStr(Subject, 1, 250), '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        end;
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Clear(LastResponse);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'Dispatcher must return JSON. ' + CopyStr(LastResponse, 1, 500));
    end;

    local procedure AssertSuccess(Response: JsonObject)
    begin
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
    end;

    local procedure AssertFailure(Response: JsonObject; ExpectedCode: Text)
    begin
        Assert.AreEqual('Error', TextValue(Response, 'status'), LastResponse);
        Assert.AreEqual(ExpectedCode, TextValue(Response, 'code'), LastResponse);
    end;

    local procedure TextValue(Value: JsonObject; Property: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), 'Missing ' + Property + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure VerifyPublishedPermissions(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request := PublishedExampleRequest(LanguageId);
        Assert.IsTrue(Request.Contains('userName'), LastResponse);
        Assert.AreEqual(0, NumberValue(Request, 'objectType'), LastResponse);
        Assert.AreEqual(18, NumberValue(Request, 'objectId'), LastResponse);
        Assert.IsFalse(Request.Contains('subject'), 'The example must not hide the user in subject.');
        Assert.IsFalse(Request.Contains('type'), 'The example must be the data object, not an envelope.');
        Substitute(Request, 'CSP-DEMO', TargetUser."User Name");
        Response := Call(Request, '', LanguageId);
        AssertSuccess(Response);
        Assert.AreEqual(TargetUser."User Name", TextValue(Response, 'userName'), LastResponse);
    end;

    local procedure NumberValue(Value: JsonObject; Property: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), LastResponse);
        exit(Token.AsValue().AsInteger());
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
        Types.Add('CSP.UserPermissions.Get');
        Chapters.Add('examples');
        HelpRequest.Add('messageTypes', Types);
        HelpRequest.Add('chapters', Chapters);
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", HelpRequest, '', LanguageId);
        AssertSuccess(Response);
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
        Assert.AreNotEqual(0, Position, 'The example must document ' + Placeholder + '. ' + RequestText);
        Updated := CopyStr(RequestText, 1, Position - 1) + Value + CopyStr(RequestText, Position + StrLen(Placeholder));
        Clear(Request);
        Assert.IsTrue(Request.ReadFrom(Updated), Updated);
    end;
}

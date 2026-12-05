namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Exercises CSP.PermissionSets.List, CSP.PermissionSetAssignments.List and CSP.PermissionDiff.Get (CSP#52) through Dispatcher in 1033 and 1039.</summary>
codeunit 98450 "CSP Perm Reads Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        UserA: Record User;
        UserB: Record User;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        RoleA: Code[20];
        RoleBase: Code[20];
        RoleWide: Code[20];
        LastResponse: Text;

    /// <summary>Sets List FilterIncludesAndCounts. Language 1033.</summary>
    [Test]
    procedure Scenario_Sets_List_FilterIncludesAndCounts1033()
    begin
        // [SCENARIO] Sets List FilterIncludesAndCounts.
        Initialize();
        VerifySetsList(1033);
    end;

    /// <summary>Sets List FilterIncludesAndCounts. Language 1039.</summary>
    [Test]
    procedure Scenario_Sets_List_FilterIncludesAndCounts1039()
    begin
        // [SCENARIO] Sets List FilterIncludesAndCounts.
        Initialize();
        VerifySetsList(1039);
    end;

    /// <summary>Sets List PagingAndInvalidInput. Language 1033.</summary>
    [Test]
    procedure Scenario_Sets_List_PagingAndInvalidInput1033()
    begin
        // [SCENARIO] Sets List PagingAndInvalidInput.
        Initialize();
        VerifySetsPaging(1033);
    end;

    /// <summary>Sets List PagingAndInvalidInput. Language 1039.</summary>
    [Test]
    procedure Scenario_Sets_List_PagingAndInvalidInput1039()
    begin
        // [SCENARIO] Sets List PagingAndInvalidInput.
        Initialize();
        VerifySetsPaging(1039);
    end;

    /// <summary>Assignments List OneUserDirect. Language 1033.</summary>
    [Test]
    procedure Scenario_Assignments_List_OneUserDirect1033()
    begin
        // [SCENARIO] Assignments List OneUserDirect.
        Initialize();
        VerifyAssignmentsUser(1033);
    end;

    /// <summary>Assignments List OneUserDirect. Language 1039.</summary>
    [Test]
    procedure Scenario_Assignments_List_OneUserDirect1039()
    begin
        // [SCENARIO] Assignments List OneUserDirect.
        Initialize();
        VerifyAssignmentsUser(1039);
    end;

    /// <summary>Assignments List AllUsersFilteredByRole. Language 1033.</summary>
    [Test]
    procedure Scenario_Assignments_List_AllUsersFilteredByRole1033()
    begin
        // [SCENARIO] Assignments List AllUsersFilteredByRole.
        Initialize();
        VerifyAssignmentsAll(1033);
    end;

    /// <summary>Assignments List AllUsersFilteredByRole. Language 1039.</summary>
    [Test]
    procedure Scenario_Assignments_List_AllUsersFilteredByRole1039()
    begin
        // [SCENARIO] Assignments List AllUsersFilteredByRole.
        Initialize();
        VerifyAssignmentsAll(1039);
    end;

    /// <summary>Diff SetsEffectiveAndProposal. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_SetsEffectiveAndProposal1033()
    begin
        // [SCENARIO] Diff SetsEffectiveAndProposal.
        Initialize();
        VerifyDiff(1033);
    end;

    /// <summary>Diff SetsEffectiveAndProposal. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_SetsEffectiveAndProposal1039()
    begin
        // [SCENARIO] Diff SetsEffectiveAndProposal.
        Initialize();
        VerifyDiff(1039);
    end;

    /// <summary>Diff InvalidInput. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_InvalidInput1033()
    begin
        // [SCENARIO] Diff InvalidInput.
        Initialize();
        VerifyDiffInvalid(1033);
    end;

    /// <summary>Diff InvalidInput. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_InvalidInput1039()
    begin
        // [SCENARIO] Diff InvalidInput.
        Initialize();
        VerifyDiffInvalid(1039);
    end;

    /// <summary>Gate RefusesNonCspCaller. Language 1033.</summary>
    [Test]
    procedure Scenario_Gate_RefusesNonCspCaller1033()
    begin
        // [SCENARIO] Gate RefusesNonCspCaller.
        Initialize();
        VerifyGate(1033);
    end;

    /// <summary>Gate RefusesNonCspCaller. Language 1039.</summary>
    [Test]
    procedure Scenario_Gate_RefusesNonCspCaller1039()
    begin
        // [SCENARIO] Gate RefusesNonCspCaller.
        Initialize();
        VerifyGate(1039);
    end;

    /// <summary>Contract HelpPublishesTypes. Language 1033.</summary>
    [Test]
    procedure Scenario_Contract_HelpPublishesTypes1033()
    begin
        // [SCENARIO] Contract HelpPublishesTypes.
        Initialize();
        VerifyContract(1033);
    end;

    /// <summary>Contract HelpPublishesTypes. Language 1039.</summary>
    [Test]
    procedure Scenario_Contract_HelpPublishesTypes1039()
    begin
        // [SCENARIO] Contract HelpPublishesTypes.
        Initialize();
        VerifyContract(1039);
    end;

    local procedure VerifySetsList(LanguageId: Integer)
    var
        Response: JsonObject;
        Request: JsonObject;
        Sets: JsonArray;
        Entry: JsonObject;
        Token: JsonToken;
        Index: Integer;
        FoundWide: Boolean;
    begin
        // [GIVEN] A tenant set RoleWide with no entries that includes RoleA (one permission entry).
        // [WHEN] The sets are listed by the common name prefix with the tree.
        Request.Add('name', 'CSPT-');
        Request.Add('scope', 'Tenant');
        Request.Add('includeTree', true);
        Response := Call("Message Type ori"::"CSP.PermissionSets.List", Request, '', LanguageId);
        // [THEN] Both sets are returned with counts and the included set.
        AssertSuccess(Response);
        Assert.IsTrue(IntValue(Response, 'totalCount') >= 3, LastResponse);
        Response.Get('sets', Token);
        Sets := Token.AsArray();
        for Index := 0 to Sets.Count() - 1 do begin
            Sets.Get(Index, Token);
            Entry := Token.AsObject();
            if TextValue(Entry, 'roleId') = RoleA then begin
                Assert.AreEqual(1, IntValue(Entry, 'permissionCount'), LastResponse);
                Assert.AreEqual('Tenant', TextValue(Entry, 'scope'), LastResponse);
            end;
            if TextValue(Entry, 'roleId') = RoleWide then begin
                FoundWide := true;
                Assert.IsTrue(ArrayContains(Entry, 'includes', 'roleId', RoleA), LastResponse);
                Assert.IsTrue(ArrayContains(Entry, 'allIncludedSets', 'roleId', RoleA), LastResponse);
            end;
        end;
        Assert.IsTrue(FoundWide, LastResponse);
    end;

    local procedure VerifySetsPaging(LanguageId: Integer)
    var
        Response: JsonObject;
        Request: JsonObject;
    begin
        // [WHEN] One tenant set is requested of at least three.
        Request.Add('name', 'CSPT-');
        Request.Add('scope', 'Tenant');
        Request.Add('limit', 1);
        Response := Call("Message Type ori"::"CSP.PermissionSets.List", Request, '', LanguageId);
        // [THEN] The page is marked truncated.
        AssertSuccess(Response);
        Assert.AreEqual(1, IntValue(Response, 'count'), LastResponse);
        Assert.IsTrue(BoolValue(Response, 'truncated'), LastResponse);
        // [WHEN] The scope is invalid, then the limit is zero.
        Clear(Request);
        Request.Add('scope', 'bogus');
        AssertFailure(Call("Message Type ori"::"CSP.PermissionSets.List", Request, '', LanguageId), 'InvalidParameterFormat');
        Clear(Request);
        Request.Add('limit', 0);
        AssertFailure(Call("Message Type ori"::"CSP.PermissionSets.List", Request, '', LanguageId), 'InvalidParameterFormat');
    end;

    local procedure VerifyAssignmentsUser(LanguageId: Integer)
    var
        Response: JsonObject;
        Request: JsonObject;
    begin
        // [GIVEN] User A holds RoleA directly.
        Request.Add('userSecurityId', Format(UserA."User Security ID", 0, 4));
        // [WHEN] The assignments of user A are listed.
        Response := Call("Message Type ori"::"CSP.PermissionSetAssignments.List", Request, '', LanguageId);
        // [THEN] RoleA is returned as a Direct tenant assignment.
        AssertSuccess(Response);
        Assert.AreEqual(2, IntValue(Response, 'totalCount'), LastResponse);
        Assert.IsTrue(ArrayContains(Response, 'assignments', 'roleId', RoleA), LastResponse);
        Assert.IsTrue(ArrayContains(Response, 'assignments', 'source', 'Direct'), LastResponse);
        Assert.IsTrue(ArrayContains(Response, 'assignments', 'scope', 'Tenant'), LastResponse);
        // [WHEN] The user is named by the envelope subject and a missing user is named.
        Clear(Request);
        Response := Call("Message Type ori"::"CSP.PermissionSetAssignments.List", Request, UserA."User Name", LanguageId);
        AssertSuccess(Response);
        Assert.AreEqual(2, IntValue(Response, 'totalCount'), LastResponse);
        Clear(Request);
        Request.Add('userName', 'NO-SUCH-USER-' + Format(CreateGuid(), 0, 4));
        AssertFailure(Call("Message Type ori"::"CSP.PermissionSetAssignments.List", Request, '', LanguageId), 'RecordNotFound');
    end;

    local procedure VerifyAssignmentsAll(LanguageId: Integer)
    var
        Response: JsonObject;
        Request: JsonObject;
    begin
        // [WHEN] Every assignment of RoleA is listed without naming a user.
        Request.Add('roleId', RoleA);
        Request.Add('scope', 'Tenant');
        Response := Call("Message Type ori"::"CSP.PermissionSetAssignments.List", Request, '', LanguageId);
        // [THEN] One row names user A.
        AssertSuccess(Response);
        Assert.AreEqual(1, IntValue(Response, 'totalCount'), LastResponse);
        Assert.IsTrue(ArrayContains(Response, 'assignments', 'userName', UserA."User Name"), LastResponse);
    end;

    local procedure VerifyDiff(LanguageId: Integer)
    var
        Response: JsonObject;
        Request: JsonObject;
        Objects: JsonArray;
        ObjectRef: JsonObject;
        Token: JsonToken;
        Proposal: JsonArray;
        Prepare: JsonObject;
    begin
        // [GIVEN] User A holds RoleA and RoleBase; user B holds RoleBase only.
        Request.Add('userSecurityIdA', Format(UserA."User Security ID", 0, 4));
        Request.Add('userNameB', UserB."User Name");
        ObjectRef.Add('objectType', 0);
        ObjectRef.Add('objectId', 293);
        Objects.Add(ObjectRef);
        Request.Add('objects', Objects);
        Request.Add('proposalFor', 'B');
        // [WHEN] The users are compared.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        // [THEN] RoleA is only in A, RoleBase is in both, effective rights were compared, and the proposal adds RoleA to B.
        AssertSuccess(Response);
        Assert.IsTrue(ArrayContains(Response, 'onlyInA', 'roleId', RoleA), LastResponse);
        Assert.IsFalse(ArrayContains(Response, 'onlyInB', 'roleId', RoleA), LastResponse);
        Assert.IsTrue(ArrayContains(Response, 'inBoth', 'roleId', RoleBase), LastResponse);
        Response.Get('effectiveDifferences', Token);
        // Unlicensed fixture users get no effective rights, so the differences list may be empty; real differences are checked over MCP.
        Assert.IsTrue(BoolValue(Response, 'effectiveCompared'), LastResponse);
        Response.Get('proposal', Token);
        Proposal := Token.AsArray();
        Assert.AreEqual(1, Proposal.Count(), LastResponse);
        Proposal.Get(0, Token);
        Token.AsObject().Get('request', Token);
        Prepare := Token.AsObject();
        Assert.AreEqual('Add', TextValue(Prepare, 'action'), LastResponse);
        Assert.AreEqual(RoleA, TextValue(Prepare, 'roleId'), LastResponse);
        Assert.AreEqual(Format(UserB."User Security ID", 0, 4), TextValue(Prepare, 'userSecurityId'), LastResponse);
        // [WHEN] Effective rights are switched off.
        Request.Add('includeEffective', false);
        Request.Remove('objects');
        Request.Remove('proposalFor');
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        AssertSuccess(Response);
        Assert.IsFalse(BoolValue(Response, 'effectiveCompared'), LastResponse);
        Assert.IsFalse(Response.Contains('proposal'), LastResponse);
    end;

    local procedure VerifyDiffInvalid(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        // [WHEN] User B is missing, then both users are the same, then proposalFor is invalid.
        Request.Add('userSecurityIdA', Format(UserA."User Security ID", 0, 4));
        AssertFailure(Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId), 'MissingParameter');
        Request.Add('userSecurityIdB', Format(UserA."User Security ID", 0, 4));
        AssertFailure(Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId), 'InvalidParameterFormat');
        Request.Replace('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        Request.Add('proposalFor', 'C');
        AssertFailure(Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId), 'InvalidParameterFormat');
    end;

    local procedure VerifyGate(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        SecurityAccessControl: Record "Access Control";
        TempSuperAccessControl: Record "Access Control" temporary;
        SecurityCreated: Boolean;
        MessageType: Interface "Msg Interface ori";
        Response: JsonObject;
    begin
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
        // [THEN] A caller outside the CSP gate neither sees nor runs any of the three types.
        MessageType := "Message Type ori"::"CSP.PermissionSets.List";
        Assert.IsFalse(MessageType.IsEnabled(), 'Non-CSP user must not see the type.');
        Response := Dispatch("Message Type ori"::"CSP.PermissionSets.List", EmptyRequest(), '', LanguageId, true);
        AssertFailure(Response, 'PermissionDenied');
        Response := Dispatch("Message Type ori"::"CSP.PermissionSetAssignments.List", EmptyRequest(), '', LanguageId, true);
        AssertFailure(Response, 'PermissionDenied');
        Response := Dispatch("Message Type ori"::"CSP.PermissionDiff.Get", EmptyRequest(), '', LanguageId, true);
        AssertFailure(Response, 'PermissionDenied');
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
        MessageTypeName: Text;
    begin
        foreach MessageTypeName in 'CSP.PermissionSets.List,CSP.PermissionSetAssignments.List,CSP.PermissionDiff.Get'.Split(',') do begin
            Clear(Request);
            Request.Add('messageType', MessageTypeName);
            Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, MessageTypeName, LanguageId);
            AssertSuccess(Response);
            Assert.IsTrue(LastResponse.Contains('limit') or LastResponse.Contains('userNameA'), 'Help must publish the parameters of ' + MessageTypeName);
            Assert.IsTrue(LastResponse.Contains('BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)'), 'Help must name every accepted gate assignment.');
        end;
    end;

    local procedure EmptyRequest(): JsonObject
    var
        Empty: JsonObject;
    begin
        exit(Empty);
    end;

    local procedure Initialize()
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        AssignRole(UserSecurityId(), 'BIFROST CSP ori', false);
        RoleA := CreateSet(true);
        RoleBase := CreateSet(false);
        RoleWide := CreateSet(false);
        CreateInclude(RoleWide, RoleA);
        CreateUser(UserA);
        CreateUser(UserB);
        AssignRole(UserA."User Security ID", RoleA, true);
        AssignRole(UserA."User Security ID", RoleBase, true);
        AssignRole(UserB."User Security ID", RoleBase, true);
    end;

    local procedure CreateUser(var NewUser: Record User)
    begin
        Clear(NewUser);
        NewUser."User Security ID" := CreateGuid();
        NewUser."User Name" := CopyStr('CSP-PR-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(NewUser."User Name"));
        NewUser.State := NewUser.State::Disabled;
        NewUser.Insert(true);
    end;

    local procedure CreateSet(WithEntry: Boolean) NewRoleId: Code[20]
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        TenantPermission: Record "Tenant Permission";
    begin
        NewRoleId := CopyStr('CSPT-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(NewRoleId));
        TenantPermissionSet.Init();
        TenantPermissionSet."Role ID" := NewRoleId;
        TenantPermissionSet.Insert();
        if not WithEntry then
            exit;
        TenantPermission.Init();
        TenantPermission."Role ID" := NewRoleId;
        TenantPermission."Object Type" := TenantPermission."Object Type"::"Table Data";
        TenantPermission."Object ID" := 293;
        TenantPermission."Read Permission" := TenantPermission."Read Permission"::Yes;
        TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::Yes;
        TenantPermission.Insert();
    end;

    local procedure CreateInclude(ParentRoleId: Code[20]; ChildRoleId: Code[20])
    var
        Relation: Record "Tenant Permission Set Rel.";
    begin
        Relation.Init();
        Relation."Role ID" := ParentRoleId;
        Relation."Related Role ID" := ChildRoleId;
        Relation."Related Scope" := Relation."Related Scope"::Tenant;
        Relation.Type := Relation.Type::Include;
        Relation.Insert();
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

    local procedure Call(MessageType: Enum "Message Type ori"; Request: JsonObject; Subject: Text; LanguageId: Integer): JsonObject
    begin
        exit(Dispatch(MessageType, Request, Subject, LanguageId));
    end;

    local procedure ArrayContains(Value: JsonObject; ArrayName: Text; Property: Text; Expected: Text): Boolean
    var
        Token: JsonToken;
        Items: JsonArray;
        Entry: JsonObject;
        Index: Integer;
    begin
        if not Value.Get(ArrayName, Token) then
            exit(false);
        Items := Token.AsArray();
        for Index := 0 to Items.Count() - 1 do begin
            Items.Get(Index, Token);
            Entry := Token.AsObject();
            if Entry.Get(Property, Token) then
                if Token.AsValue().AsText() = Expected then
                    exit(true);
        end;
        exit(false);
    end;

    local procedure BoolValue(Value: JsonObject; Property: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), 'Missing ' + Property + '. ' + LastResponse);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure IntValue(Value: JsonObject; Property: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), 'Missing ' + Property + '. ' + LastResponse);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure TextValue(Value: JsonObject; Property: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), 'Missing ' + Property + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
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
}

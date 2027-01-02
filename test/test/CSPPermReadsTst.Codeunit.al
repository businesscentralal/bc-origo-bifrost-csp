namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Exercises CSP.PermissionSets.List, CSP.PermissionSetAssignments.List and CSP.PermissionDiff.Get (CSP#52) through Dispatcher in 1033 and 1039.</summary>
codeunit 98463 "CSP Perm Reads Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        UserA: Record User;
        UserB: Record User;
        UserC: Record User;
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

    /// <summary>Diff DefaultFollowsIncludedSets. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_DefaultFollowsIncludedSets1033()
    begin
        // [SCENARIO] Without objects, the effective comparison covers the objects of sets a differing set includes.
        Initialize();
        VerifyDiffDefaultInherited(1033);
    end;

    /// <summary>Diff DefaultFollowsIncludedSets. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_DefaultFollowsIncludedSets1039()
    begin
        // [SCENARIO] Without objects, the effective comparison covers the objects of sets a differing set includes.
        Initialize();
        VerifyDiffDefaultInherited(1039);
    end;

    /// <summary>Diff WildcardMarksIncomplete. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_WildcardMarksIncomplete1033()
    begin
        // [SCENARIO] A differing set that covers all objects of a type marks the default scan incomplete.
        Initialize();
        VerifyDiffWildcard(1033);
    end;

    /// <summary>Diff WildcardMarksIncomplete. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_WildcardMarksIncomplete1039()
    begin
        // [SCENARIO] A differing set that covers all objects of a type marks the default scan incomplete.
        Initialize();
        VerifyDiffWildcard(1039);
    end;

    /// <summary>Assignments UnknownSourceWithoutGroups. Language 1033.</summary>
    [Test]
    procedure Scenario_Assignments_UnknownSourceWithoutGroups1033()
    begin
        // [SCENARIO] Without readable security groups, a row listed without a user is never claimed as Direct.
        Initialize();
        VerifyUnknownSource(1033);
    end;

    /// <summary>Assignments UnknownSourceWithoutGroups. Language 1039.</summary>
    [Test]
    procedure Scenario_Assignments_UnknownSourceWithoutGroups1039()
    begin
        // [SCENARIO] Without readable security groups, a row listed without a user is never claimed as Direct.
        Initialize();
        VerifyUnknownSource(1039);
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

    /// <summary>A permission set ID with zero, one or two separators comes back whole in the differences and the proposal (CSP#152). Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_PipedIdStaysWhole1033()
    begin
        // [SCENARIO] A permission set ID with zero, one or two separators comes back whole in the differences and the proposal.
        Initialize();
        VerifyPipedDiff(1033);
    end;

    /// <summary>A permission set ID with zero, one or two separators comes back whole in the differences and the proposal (CSP#152). Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_PipedIdStaysWhole1039()
    begin
        // [SCENARIO] A permission set ID with zero, one or two separators comes back whole in the differences and the proposal.
        Initialize();
        VerifyPipedDiff(1039);
    end;

    /// <summary>The default objects are those of the set the user holds, not of a set with the shorter ID (CSP#152). Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_PipedIdNamesItsOwnObjects1033()
    begin
        // [SCENARIO] The default objects are those of the set the user holds, not of a set with the shorter ID.
        Initialize();
        VerifyPipedObjects(1033);
    end;

    /// <summary>The default objects are those of the set the user holds, not of a set with the shorter ID (CSP#152). Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_PipedIdNamesItsOwnObjects1039()
    begin
        // [SCENARIO] The default objects are those of the set the user holds, not of a set with the shorter ID.
        Initialize();
        VerifyPipedObjects(1039);
    end;

    /// <summary>The proposal goes unchanged to CSP.AccessControl.Prepare and names the set of the donor (CSP#152). Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_PipedProposalPrepares1033()
    begin
        // [SCENARIO] The proposal goes unchanged to CSP.AccessControl.Prepare and names the set of the donor.
        Initialize();
        VerifyPipedPrepare(1033);
    end;

    /// <summary>The proposal goes unchanged to CSP.AccessControl.Prepare and names the set of the donor (CSP#152). Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_PipedProposalPrepares1039()
    begin
        // [SCENARIO] The proposal goes unchanged to CSP.AccessControl.Prepare and names the set of the donor.
        Initialize();
        VerifyPipedPrepare(1039);
    end;

    /// <summary>The include tree follows a set whose ID contains the separator (CSP#152). Language 1033.</summary>
    [Test]
    procedure Scenario_Sets_List_PipedIdInIncludeTree1033()
    begin
        // [SCENARIO] The include tree follows a set whose ID contains the separator.
        Initialize();
        VerifyPipedTree(1033);
    end;

    /// <summary>The include tree follows a set whose ID contains the separator (CSP#152). Language 1039.</summary>
    [Test]
    procedure Scenario_Sets_List_PipedIdInIncludeTree1039()
    begin
        // [SCENARIO] The include tree follows a set whose ID contains the separator.
        Initialize();
        VerifyPipedTree(1039);
    end;

    /// <summary>SUPER held only by the donor is left out of the proposal, stays in the difference and gives one warning. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_SuperLeftOutOfProposal1033()
    begin
        // [SCENARIO] SUPER held only by the donor is left out of the proposal, stays in the difference and gives one warning.
        Initialize();
        VerifySuperLeftOut(1033);
    end;

    /// <summary>SUPER held only by the donor is left out of the proposal, stays in the difference and gives one warning. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_SuperLeftOutOfProposal1039()
    begin
        // [SCENARIO] SUPER held only by the donor is left out of the proposal, stays in the difference and gives one warning.
        Initialize();
        VerifySuperLeftOut(1039);
    end;

    /// <summary>The same for SECURITY, with user A as the receiver. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_SecurityLeftOutOfProposal1033()
    begin
        // [SCENARIO] The same for SECURITY, with user A as the receiver.
        Initialize();
        VerifySecurityLeftOut(1033);
    end;

    /// <summary>The same for SECURITY, with user A as the receiver. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_SecurityLeftOutOfProposal1039()
    begin
        // [SCENARIO] The same for SECURITY, with user A as the receiver.
        Initialize();
        VerifySecurityLeftOut(1039);
    end;

    /// <summary>Lower-case ids are left out as well, and each set is named once. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_PrivilegedKeysIgnoreCase1033()
    begin
        // [SCENARIO] Lower-case ids are left out as well, and each set is named once.
        Initialize();
        VerifyPrivilegedCase(1033);
    end;

    /// <summary>Lower-case ids are left out as well, and each set is named once. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_PrivilegedKeysIgnoreCase1039()
    begin
        // [SCENARIO] Lower-case ids are left out as well, and each set is named once.
        Initialize();
        VerifyPrivilegedCase(1039);
    end;

    /// <summary>No warning without proposalFor, for sets of the receiver or for sets both users hold. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_NoWarningWhenNothingLeftOut1033()
    begin
        // [SCENARIO] No warning without proposalFor, for sets of the receiver or for sets both users hold.
        Initialize();
        VerifyNoWarning(1033);
    end;

    /// <summary>No warning without proposalFor, for sets of the receiver or for sets both users hold. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_NoWarningWhenNothingLeftOut1039()
    begin
        // [SCENARIO] No warning without proposalFor, for sets of the receiver or for sets both users hold.
        Initialize();
        VerifyNoWarning(1039);
    end;

    /// <summary>Prepare accepts every proposed request unchanged, and the sets left out when the warning is followed. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_EveryProposalPrepares1033()
    begin
        // [SCENARIO] Prepare accepts every proposed request unchanged, and the sets left out when the warning is followed.
        Initialize();
        VerifyProposalPrepares(1033);
    end;

    /// <summary>Prepare accepts every proposed request unchanged, and the sets left out when the warning is followed. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_EveryProposalPrepares1039()
    begin
        // [SCENARIO] Prepare accepts every proposed request unchanged, and the sets left out when the warning is followed.
        Initialize();
        VerifyProposalPrepares(1039);
    end;

    /// <summary>The help says that SUPER and SECURITY are left out, in the same English text in both languages. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_HelpNamesLeftOutSets1033()
    begin
        // [SCENARIO] The help says that SUPER and SECURITY are left out, in the same English text in both languages.
        Initialize();
        VerifyLeftOutHelp(1033);
    end;

    /// <summary>The help says that SUPER and SECURITY are left out, in the same English text in both languages. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_HelpNamesLeftOutSets1039()
    begin
        // [SCENARIO] The help says that SUPER and SECURITY are left out, in the same English text in both languages.
        Initialize();
        VerifyLeftOutHelp(1039);
    end;

    /// <summary>Issue 206: the help of CSP.PermissionDiff.Get names each answered field, with and without effective rights, proposal and warnings. Language 1033.</summary>
    [Test]
    procedure Scenario_Diff_HelpMatchesAnswer1033()
    begin
        // [SCENARIO] The help chapter and the answers are compared through Dispatcher.
        Initialize();
        VerifyDiffHelp(1033);
    end;

    /// <summary>Issue 206: the help of CSP.PermissionDiff.Get names each answered field, with and without effective rights, proposal and warnings. Language 1039.</summary>
    [Test]
    procedure Scenario_Diff_HelpMatchesAnswer1039()
    begin
        // [SCENARIO] The help chapter and the answers are compared through Dispatcher.
        Initialize();
        VerifyDiffHelp(1039);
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

    /// <summary>The nine object type numbers in the help of objects are accepted (CSP#204). Language 1033.</summary>
    [Test]
    procedure Scenario_204_Diff_ObjectTypeNumbers1033()
    begin
        Initialize();
        VerifyObjectTypesAccepted(1033);
    end;

    /// <summary>The nine object type numbers in the help of objects are accepted (CSP#204). Language 1039.</summary>
    [Test]
    procedure Scenario_204_Diff_ObjectTypeNumbers1039()
    begin
        Initialize();
        VerifyObjectTypesAccepted(1039);
    end;

    /// <summary>Other numbers, names and incomplete entries of objects are refused (CSP#204). Language 1033.</summary>
    [Test]
    procedure Scenario_204_Diff_ObjectsRefused1033()
    begin
        Initialize();
        VerifyObjectsRefused(1033);
    end;

    /// <summary>Other numbers, names and incomplete entries of objects are refused (CSP#204). Language 1039.</summary>
    [Test]
    procedure Scenario_204_Diff_ObjectsRefused1039()
    begin
        Initialize();
        VerifyObjectsRefused(1039);
    end;

    /// <summary>The help of objects lists the numbers, and the published example runs (CSP#204). Language 1033.</summary>
    [Test]
    procedure Scenario_204_Diff_ObjectsHelpAndExample1033()
    begin
        Initialize();
        VerifyObjectsHelp(1033);
    end;

    /// <summary>The help of objects lists the numbers, and the published example runs (CSP#204). Language 1039.</summary>
    [Test]
    procedure Scenario_204_Diff_ObjectsHelpAndExample1039()
    begin
        Initialize();
        VerifyObjectsHelp(1039);
    end;

    local procedure VerifyObjectTypesAccepted(LanguageId: Integer)
    var
        TypeNumber: Text;
    begin
        foreach TypeNumber in '0,1,3,5,6,7,8,9,10'.Split(',') do begin
            AssertSuccess(Call("Message Type ori"::"CSP.PermissionDiff.Get", ObjectsRequest('[{"objectType":' + TypeNumber + ',"objectId":18}]'), '', LanguageId));
            Assert.IsTrue(LastResponse.Contains('"effectiveCompared":true'), 'objectType ' + TypeNumber + ': ' + LastResponse);
        end;
    end;

    local procedure VerifyObjectsRefused(LanguageId: Integer)
    begin
        // Numbers the help does not list, and an objectId that is not positive, are refused on objects.
        AssertObjectsRefused('[{"objectType":2,"objectId":18}]', 'objects', LanguageId);
        AssertObjectsRefused('[{"objectType":11,"objectId":18}]', 'objects', LanguageId);
        AssertObjectsRefused('[{"objectType":-1,"objectId":18}]', 'objects', LanguageId);
        AssertObjectsRefused('[{"objectType":0,"objectId":0}]', 'objects', LanguageId);
        // Both keys are required in each entry, also after a valid one.
        AssertObjectsRefused('[{"objectId":18}]', 'objects', LanguageId);
        AssertObjectsRefused('[{"objectType":0,"objectId":18},{"objectType":0}]', 'objects', LanguageId);
        // A name is not a number.
        AssertObjectsRefused('[{"objectType":"TableData","objectId":18}]', 'objectType', LanguageId);
    end;

    local procedure AssertObjectsRefused(ObjectsText: Text; ExpectedParameter: Text; LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", ObjectsRequest(ObjectsText), '', LanguageId);
        AssertFailure(Response, 'InvalidParameterFormat');
        Assert.AreEqual(ExpectedParameter, TextValue(Response, 'parameter'), ObjectsText + ' ' + LastResponse);
    end;

    local procedure VerifyObjectsHelp(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Examples: JsonToken;
        Example: JsonToken;
        Data: JsonToken;
        Found: Integer;
    begin
        // [WHEN] The help of CSP.PermissionDiff.Get is read.
        Request.Add('messageType', 'CSP.PermissionDiff.Get');
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, 'CSP.PermissionDiff.Get', LanguageId);
        AssertSuccess(Response);
        // [THEN] The English text names each number and says what an entry needs.
        Assert.IsTrue(LastResponse.Contains('each entry needs both. objectType is a number, not a name: 0 TableData, 1 Table, 3 Report, 5 Codeunit, 6 XMLport, 7 MenuSuite, 8 Page, 9 Query, 10 System. objectId is a positive whole number.'), LastResponse);
        // [THEN] The example with objects runs for two existing users.
        Assert.IsTrue(Response.SelectToken('$..examples', Examples), 'The help has no examples chapter.');
        foreach Example in Examples.AsArray() do
            if Example.SelectToken('request.data.objects', Data) then begin
                Found += 1;
                Example.SelectToken('request.data', Data);
                Request := Data.AsObject();
            end;
        Assert.AreEqual(1, Found, 'One example shows objects.');
        Request.Replace('userNameA', UserA."User Name");
        Request.Replace('userNameB', UserB."User Name");
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(BoolValue(Response, 'effectiveCompared'), LastResponse);
    end;

    local procedure ObjectsRequest(ObjectsText: Text) Request: JsonObject
    var
        Objects: JsonArray;
    begin
        Objects.ReadFrom(ObjectsText);
        Request.Add('userSecurityIdA', Format(UserA."User Security ID", 0, 4));
        Request.Add('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        Request.Add('objects', Objects);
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

    local procedure VerifyDiffDefaultInherited(LanguageId: Integer)
    var
        DiffGet: Codeunit "CSP Perm Diff Get ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Response: JsonObject;
        Request: JsonObject;
        AssignedC: Dictionary of [Text, Text];
        AssignedB: Dictionary of [Text, Text];
        ObjectKeys: List of [Text];
        NullGuid: Guid;
        Capped: Boolean;
        Incomplete: Boolean;
    begin
        // [GIVEN] User C holds RoleWide (no entries of its own; it includes RoleA, table data 293) and RoleBase; user B holds RoleBase.
        // [WHEN] The users are compared without objects.
        Request.Add('userSecurityIdA', Format(UserC."User Security ID", 0, 4));
        Request.Add('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        // [THEN] RoleWide is only in C, the comparison ran and was complete.
        AssertSuccess(Response);
        Assert.IsTrue(ArrayContains(Response, 'onlyInA', 'roleId', RoleWide), LastResponse);
        Assert.IsTrue(BoolValue(Response, 'effectiveCompared'), LastResponse);
        Assert.IsFalse(BoolValue(Response, 'effectiveCapped'), LastResponse);
        Assert.IsFalse(BoolValue(Response, 'effectiveIncomplete'), LastResponse);
        // [THEN] The default candidates include table data 293 inherited from RoleA through RoleWide.
        AssignedC.Add(Helper.PermissionSetKey(true, NullGuid, RoleWide), 'Direct');
        AssignedC.Add(Helper.PermissionSetKey(true, NullGuid, RoleBase), 'Direct');
        AssignedB.Add(Helper.PermissionSetKey(true, NullGuid, RoleBase), 'Direct');
        DiffGet.CollectDefaultObjects(AssignedC, AssignedB, ObjectKeys, Capped, Incomplete);
        Assert.IsTrue(ObjectKeys.Contains('0|293'), 'Inherited table data 293 must be a default candidate.');
        Assert.AreEqual(1, ObjectKeys.Count(), 'Only the inherited object is a candidate.');
        Assert.IsFalse(Capped, 'Capped');
        Assert.IsFalse(Incomplete, 'Incomplete');
    end;

    local procedure VerifyDiffWildcard(LanguageId: Integer)
    var
        TenantPermission: Record "Tenant Permission";
        DiffGet: Codeunit "CSP Perm Diff Get ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        AssignedA: Dictionary of [Text, Text];
        AssignedB: Dictionary of [Text, Text];
        ObjectKeys: List of [Text];
        NullGuid: Guid;
        RoleAll: Code[20];
        RoleTop: Code[20];
        Capped: Boolean;
        Incomplete: Boolean;
    begin
        GlobalLanguage(LanguageId);
        // [GIVEN] RoleTop includes RoleAll, which reads all table data (Object ID 0), and only user A holds RoleTop.
        RoleAll := CreateSet(false);
        TenantPermission.Init();
        TenantPermission."Role ID" := RoleAll;
        TenantPermission."Object Type" := TenantPermission."Object Type"::"Table Data";
        TenantPermission."Object ID" := 0;
        TenantPermission."Read Permission" := TenantPermission."Read Permission"::Yes;
        TenantPermission.Insert();
        RoleTop := CreateSet(false);
        CreateInclude(RoleTop, RoleAll);
        AssignedA.Add(Helper.PermissionSetKey(true, NullGuid, RoleTop), 'Direct');
        // [WHEN] The default candidates are collected.
        DiffGet.CollectDefaultObjects(AssignedA, AssignedB, ObjectKeys, Capped, Incomplete);
        GlobalLanguage(1033);
        // [THEN] No object can be listed for the wildcard and the scan is marked incomplete.
        Assert.AreEqual(0, ObjectKeys.Count(), 'A wildcard entry names no single object.');
        Assert.IsTrue(Incomplete, 'A wildcard entry must mark the scan incomplete.');
        Assert.IsFalse(Capped, 'Capped');
    end;

    local procedure VerifyUnknownSource(LanguageId: Integer)
    var
        TempGroup: Record "Security Group Buffer" temporary;
        AssignList: Codeunit "CSP Perm Assign List ori";
        Response: JsonObject;
        Request: JsonObject;
        GroupSid: Guid;
        GroupCode: Text;
    begin
        // [GIVEN] A security group buffer row whose group user holds assignments.
        GroupSid := CreateGuid();
        TempGroup.Code := 'CSPTGRP';
        TempGroup."Group User SID" := GroupSid;
        TempGroup.Insert();
        // [WHEN] The groups are readable, [THEN] the group's row is SecurityGroup and a user's row Direct.
        Assert.AreEqual('SecurityGroup', AssignList.HolderSource(GroupSid, true, TempGroup, GroupCode), 'Group row with groups loaded');
        Assert.AreEqual('CSPTGRP', GroupCode, 'Group code');
        Assert.AreEqual('Direct', AssignList.HolderSource(UserA."User Security ID", true, TempGroup, GroupCode), 'User row with groups loaded');
        // [WHEN] The groups could not be read, [THEN] no row is attributed: Unknown, without a group code.
        Assert.AreEqual('Unknown', AssignList.HolderSource(GroupSid, false, TempGroup, GroupCode), 'Group row without groups');
        Assert.AreEqual('', GroupCode, 'No group code without groups');
        Assert.AreEqual('Unknown', AssignList.HolderSource(UserA."User Security ID", false, TempGroup, GroupCode), 'User row without groups');
        // [THEN] With readable groups the dispatcher still lists the all-users row of RoleA as Direct and partial false.
        Request.Add('roleId', RoleA);
        Request.Add('scope', 'Tenant');
        Response := Call("Message Type ori"::"CSP.PermissionSetAssignments.List", Request, '', LanguageId);
        AssertSuccess(Response);
        Assert.IsFalse(BoolValue(Response, 'partial'), LastResponse);
        Assert.IsTrue(ArrayContains(Response, 'assignments', 'source', 'Direct'), LastResponse);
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

    local procedure VerifyPipedDiff(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Entry: JsonObject;
        RoleIds: List of [Code[20]];
        PipedRoleId: Code[20];
    begin
        // [GIVEN] The donor holds X, X|Y and X|Y|Z; the recipient holds only the set both users share.
        CreatePipedSets(RoleIds);
        foreach PipedRoleId in RoleIds do
            AssignRole(UserA."User Security ID", PipedRoleId, true);
        Request.Add('userSecurityIdA', Format(UserA."User Security ID", 0, 4));
        Request.Add('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        Request.Add('includeEffective', false);
        Request.Add('proposalFor', 'B');
        // [WHEN] The users are compared.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        // [THEN] Each ID is whole and appears once in onlyInA and in the proposal, with scope, app, company and user unchanged.
        AssertSuccess(Response);
        Assert.AreEqual(RoleIds.Count() + 1, ArrayCount(Response, 'onlyInA'), LastResponse);
        Assert.AreEqual(RoleIds.Count() + 1, ArrayCount(Response, 'proposal'), LastResponse);
        foreach PipedRoleId in RoleIds do begin
            Assert.AreEqual(1, CountRole(Response, 'onlyInA', PipedRoleId, Entry), 'onlyInA ' + PipedRoleId + '. ' + LastResponse);
            AssertTenantSet(Entry);
            Assert.AreEqual('Direct', TextValue(Entry, 'source'), LastResponse);
            GetProposalRequest(Response, PipedRoleId, Entry);
            AssertTenantSet(Entry);
            Assert.AreEqual('Add', TextValue(Entry, 'action'), LastResponse);
            Assert.AreEqual(Format(UserB."User Security ID", 0, 4), TextValue(Entry, 'userSecurityId'), LastResponse);
            Assert.AreEqual(CompanyName(), TextValue(Entry, 'companyName'), LastResponse);
        end;
        // [WHEN] The recipient holds the sets too, [THEN] inBoth has the whole IDs.
        foreach PipedRoleId in RoleIds do
            AssignRole(UserB."User Security ID", PipedRoleId, true);
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        AssertSuccess(Response);
        foreach PipedRoleId in RoleIds do begin
            Assert.AreEqual(1, CountRole(Response, 'inBoth', PipedRoleId, Entry), 'inBoth ' + PipedRoleId + '. ' + LastResponse);
            AssertTenantSet(Entry);
        end;
    end;

    local procedure VerifyPipedObjects(LanguageId: Integer)
    var
        DiffGet: Codeunit "CSP Perm Diff Get ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Request: JsonObject;
        Response: JsonObject;
        Assigned: Dictionary of [Text, Text];
        NoneAssigned: Dictionary of [Text, Text];
        ObjectKeys: List of [Text];
        RoleIds: List of [Code[20]];
        NullGuid: Guid;
        Index: Integer;
        Capped: Boolean;
        Incomplete: Boolean;
    begin
        // [GIVEN] X, X|Y and X|Y|Z name table data 291, 292 and 294.
        CreatePipedSets(RoleIds);
        for Index := 1 to RoleIds.Count() do begin
            Clear(Assigned);
            Clear(ObjectKeys);
            Assigned.Add(Helper.PermissionSetKey(true, NullGuid, RoleIds.Get(Index)), 'Direct');
            // [WHEN] The default objects of a user who holds one of them are collected.
            GlobalLanguage(LanguageId);
            DiffGet.CollectDefaultObjects(Assigned, NoneAssigned, ObjectKeys, Capped, Incomplete);
            GlobalLanguage(1033);
            // [THEN] Only the object of that set is a candidate, not the object of a set with a shorter ID.
            Assert.AreEqual(1, ObjectKeys.Count(), 'One object for ' + RoleIds.Get(Index));
            Assert.AreEqual('0|' + Format(PipedObjectId(Index), 0, 9), ObjectKeys.Get(1), 'Object of ' + RoleIds.Get(Index));
            Assert.IsFalse(Capped, 'Capped');
            Assert.IsFalse(Incomplete, 'Incomplete');
        end;
        // [THEN] The same comparison without an objects list runs through Dispatcher.
        AssignRole(UserA."User Security ID", RoleIds.Get(2), true);
        Request.Add('userSecurityIdA', Format(UserA."User Security ID", 0, 4));
        Request.Add('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(BoolValue(Response, 'effectiveCompared'), LastResponse);
        Assert.IsFalse(BoolValue(Response, 'effectiveIncomplete'), LastResponse);
    end;

    local procedure VerifyPipedPrepare(LanguageId: Integer)
    var
        ChangeRequest: Record "CSP Change Request ori";
        Request: JsonObject;
        DiffResponse: JsonObject;
        PrepareRequest: JsonObject;
        PrepareResponse: JsonObject;
        Payload: JsonObject;
        Token: JsonToken;
        RoleIds: List of [Code[20]];
        RequestId: Guid;
        Index: Integer;
    begin
        // [GIVEN] The donor holds X|Y and X|Y|Z; X exists but nobody holds it.
        CreatePipedSets(RoleIds);
        for Index := 2 to RoleIds.Count() do
            AssignRole(UserA."User Security ID", RoleIds.Get(Index), true);
        Request.Add('userSecurityIdA', Format(UserA."User Security ID", 0, 4));
        Request.Add('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        Request.Add('includeEffective', false);
        Request.Add('proposalFor', 'B');
        DiffResponse := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        AssertSuccess(DiffResponse);
        for Index := 2 to RoleIds.Count() do begin
            // [WHEN] The request object of the proposal is sent unchanged.
            GetProposalRequest(DiffResponse, RoleIds.Get(Index), PrepareRequest);
            PrepareResponse := Call("Message Type ori"::"CSP.AccessControl.Prepare", PrepareRequest, '', LanguageId);
            // [THEN] A pending Add request names the set of the donor, the recipient, the scope and the company.
            AssertSuccess(PrepareResponse);
            PrepareResponse.Get('data', Token);
            Evaluate(RequestId, TextValue(Token.AsObject(), 'requestId'));
            Assert.AreEqual(RoleIds.Get(Index), TextValue(Token.AsObject(), 'roleId'), LastResponse);
            Assert.IsTrue(ChangeRequest.Get(RequestId), LastResponse);
            Assert.AreEqual(ChangeRequest.Type::AccessControl, ChangeRequest.Type, 'Request type');
            Assert.AreEqual(ChangeRequest.Status::Pending, ChangeRequest.Status, 'Request status');
            Payload := ChangeRequest.GetPayload();
            Assert.AreEqual('Add', TextValue(Payload, 'action'), 'Stored action');
            Assert.AreEqual(RoleIds.Get(Index), TextValue(Payload, 'roleId'), 'Stored roleId');
            Assert.AreEqual('Tenant', TextValue(Payload, 'scope'), 'Stored scope');
            Assert.AreEqual(Format(UserB."User Security ID", 0, 4), TextValue(Payload, 'userSecurityId'), 'Stored recipient');
            Assert.AreEqual(CompanyName(), TextValue(Payload, 'companyName'), 'Stored company');
            ChangeRequest.Delete();
        end;
        // [THEN] Nothing was assigned to the recipient: neither the donor's sets nor the set with the shorter ID.
        for Index := 1 to RoleIds.Count() do
            Assert.IsFalse(HasRole(UserB."User Security ID", RoleIds.Get(Index)), 'Prepare must not assign ' + RoleIds.Get(Index));
    end;

    local procedure VerifyPipedTree(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        SetEntry: JsonObject;
        Entry: JsonObject;
        RoleIds: List of [Code[20]];
        Leaves: List of [Code[20]];
        Parent: Code[20];
        Index: Integer;
        LeafIndex: Integer;
    begin
        // [GIVEN] X, X|Y and X|Y|Z each include a leaf of their own, and a parent includes one of them at a time.
        CreatePipedSets(RoleIds);
        for Index := 1 to RoleIds.Count() do begin
            Leaves.Add(CreateSet(false));
            CreateInclude(RoleIds.Get(Index), Leaves.Get(Index));
        end;
        Request.Add('scope', 'Tenant');
        Request.Add('includeTree', true);
        Request.Add('name', '');
        for Index := 1 to RoleIds.Count() do begin
            Parent := CreateSet(false);
            CreateInclude(Parent, RoleIds.Get(Index));
            // [WHEN] The parent is listed with its include tree.
            Request.Replace('name', Parent);
            Response := Call("Message Type ori"::"CSP.PermissionSets.List", Request, '', LanguageId);
            // [THEN] The whole ID is a direct include and in the tree, followed by its own leaf only.
            AssertSuccess(Response);
            Assert.AreEqual(1, CountRole(Response, 'sets', Parent, SetEntry), LastResponse);
            Assert.AreEqual(1, CountRole(SetEntry, 'includes', RoleIds.Get(Index), Entry), LastResponse);
            Assert.AreEqual(2, ArrayCount(SetEntry, 'allIncludedSets'), LastResponse);
            Assert.AreEqual(1, CountRole(SetEntry, 'allIncludedSets', RoleIds.Get(Index), Entry), LastResponse);
            AssertTenantSet(Entry);
            Assert.AreEqual(1, CountRole(SetEntry, 'allIncludedSets', Leaves.Get(Index), Entry), LastResponse);
            AssertTenantSet(Entry);
            // [WHEN] The set itself is the root, [THEN] the tree has its own leaf only.
            Request.Replace('name', RoleIds.Get(Index));
            Response := Call("Message Type ori"::"CSP.PermissionSets.List", Request, '', LanguageId);
            AssertSuccess(Response);
            Assert.AreEqual(1, CountRole(Response, 'sets', RoleIds.Get(Index), SetEntry), LastResponse);
            Assert.AreEqual(1, ArrayCount(SetEntry, 'allIncludedSets'), LastResponse);
            for LeafIndex := 1 to Leaves.Count() do
                Assert.AreEqual(LeafIndex = Index, CountRole(SetEntry, 'allIncludedSets', Leaves.Get(LeafIndex), Entry) = 1, LastResponse);
        end;
        // [THEN] Without includeTree the answer has the direct includes and no tree.
        Request.Remove('includeTree');
        Response := Call("Message Type ori"::"CSP.PermissionSets.List", Request, '', LanguageId);
        AssertSuccess(Response);
        Assert.AreEqual(1, CountRole(Response, 'sets', RoleIds.Get(3), SetEntry), LastResponse);
        Assert.AreEqual(1, ArrayCount(SetEntry, 'includes'), LastResponse);
        Assert.IsFalse(SetEntry.Contains('allIncludedSets'), LastResponse);
    end;

    local procedure VerifySuperLeftOut(LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        // [GIVEN] User A holds SUPER, RoleA and RoleBase; user B holds RoleBase.
        AssignSystemSet(UserA."User Security ID", 'SUPER');
        // [WHEN] A proposal for user B is requested.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest('B'), '', LanguageId);
        // [THEN] SUPER is in the difference, only RoleA is proposed, and the warning names SUPER.
        AssertSuccess(Response);
        Assert.IsTrue(ArrayContains(Response, 'onlyInA', 'roleId', 'SUPER'), LastResponse);
        Assert.AreEqual(1, ArrayCount(Response, 'proposal'), LastResponse);
        AssertProposed(Response, RoleA);
        AssertLeftOutWarning(Response, 'SUPER', LanguageId);
    end;

    local procedure VerifySecurityLeftOut(LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        // [GIVEN] User B holds SECURITY and RoleBase; user A also holds RoleBase.
        AssignSystemSet(UserB."User Security ID", 'SECURITY');
        // [WHEN] A proposal for user A is requested.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest('A'), '', LanguageId);
        // [THEN] SECURITY is in the difference, the proposal is an empty array, and the warning names SECURITY.
        AssertSuccess(Response);
        Assert.IsTrue(ArrayContains(Response, 'onlyInB', 'roleId', 'SECURITY'), LastResponse);
        Assert.AreEqual(0, ArrayCount(Response, 'proposal'), LastResponse);
        AssertLeftOutWarning(Response, 'SECURITY', LanguageId);
    end;

    local procedure VerifyPrivilegedCase(LanguageId: Integer)
    var
        DiffGet: Codeunit "CSP Perm Diff Get ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Donor: Dictionary of [Text, Text];
        Receiver: Dictionary of [Text, Text];
        LeftOutRoleIds: List of [Text];
        Proposal: JsonArray;
        Token: JsonToken;
        NullGuid: Guid;
    begin
        // [GIVEN] Donor keys with super and security in lower case, SUPER again under another scope and app, and RoleA.
        Donor.Add(Helper.PermissionSetKey(false, NullGuid, 'super'), 'Direct');
        Donor.Add(Helper.PermissionSetKey(true, NullGuid, 'SUPER'), 'Direct');
        Donor.Add(Helper.PermissionSetKey(false, CreateGuid(), 'SUPER'), 'Direct');
        Donor.Add(Helper.PermissionSetKey(false, NullGuid, 'security'), 'Direct');
        Donor.Add(Helper.PermissionSetKey(true, NullGuid, RoleA), 'Direct');
        // [WHEN] The proposal is built.
        GlobalLanguage(LanguageId);
        DiffGet.BuildProposal(Donor, Receiver, UserB, CompanyName(), Proposal, LeftOutRoleIds);
        GlobalLanguage(1033);
        // [THEN] Only RoleA is proposed, and each privileged set is named once.
        Assert.AreEqual(1, Proposal.Count(), 'Only the ordinary set is proposed.');
        Proposal.Get(0, Token);
        Token.AsObject().Get('request', Token);
        Assert.AreEqual(RoleA, TextValue(Token.AsObject(), 'roleId'), 'Proposed set');
        Assert.AreEqual(2, LeftOutRoleIds.Count(), 'Each set is named once.');
        Assert.IsTrue(LeftOutRoleIds.Contains('SUPER'), 'SUPER');
        Assert.IsTrue(LeftOutRoleIds.Contains('SECURITY'), 'SECURITY');
    end;

    local procedure VerifyNoWarning(LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        // [GIVEN] Only user A holds SUPER; both users hold SECURITY.
        AssignSystemSet(UserA."User Security ID", 'SUPER');
        AssignSystemSet(UserA."User Security ID", 'SECURITY');
        AssignSystemSet(UserB."User Security ID", 'SECURITY');
        // [WHEN] No proposal is requested.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest(''), '', LanguageId);
        // [THEN] The difference names SUPER, without proposal and warnings.
        AssertSuccess(Response);
        Assert.IsTrue(ArrayContains(Response, 'onlyInA', 'roleId', 'SUPER'), LastResponse);
        Assert.IsTrue(ArrayContains(Response, 'inBoth', 'roleId', 'SECURITY'), LastResponse);
        Assert.IsFalse(Response.Contains('proposal'), LastResponse);
        Assert.IsFalse(Response.Contains('warnings'), LastResponse);
        // [WHEN] The proposal is for user A, who is the only one with SUPER.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest('A'), '', LanguageId);
        // [THEN] Nothing is proposed and nothing was left out.
        AssertSuccess(Response);
        Assert.AreEqual(0, ArrayCount(Response, 'proposal'), LastResponse);
        Assert.IsFalse(Response.Contains('warnings'), LastResponse);
        // [WHEN] The proposal is for user B.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest('B'), '', LanguageId);
        // [THEN] The warning names SUPER but not SECURITY, which both users hold.
        AssertSuccess(Response);
        AssertLeftOutWarning(Response, 'SUPER', LanguageId);
    end;

    local procedure VerifyProposalPrepares(LanguageId: Integer)
    var
        DiffResponse: JsonObject;
        PrepareRequest: JsonObject;
        ItemToken: JsonToken;
        RequestToken: JsonToken;
        ProposalToken: JsonToken;
        PrivilegedRoleId: Text;
        SecondRole: Code[20];
        Prepared: Integer;
    begin
        // [GIVEN] User A holds SUPER, SECURITY and two ordinary sets that user B does not hold.
        SecondRole := CreateSet(true);
        AssignRole(UserA."User Security ID", SecondRole, true);
        AssignSystemSet(UserA."User Security ID", 'SUPER');
        AssignSystemSet(UserA."User Security ID", 'SECURITY');
        DiffResponse := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest('B'), '', LanguageId);
        AssertSuccess(DiffResponse);
        AssertProposed(DiffResponse, RoleA);
        AssertProposed(DiffResponse, SecondRole);
        AssertLeftOutWarning(DiffResponse, 'SECURITY, SUPER', LanguageId);
        // [WHEN] Every proposed request is sent unchanged.
        DiffResponse.Get('proposal', ProposalToken);
        foreach ItemToken in ProposalToken.AsArray() do begin
            ItemToken.AsObject().Get('request', RequestToken);
            // [THEN] Each one becomes a pending request.
            AssertPrepared(Call("Message Type ori"::"CSP.AccessControl.Prepare", RequestToken.AsObject(), '', LanguageId));
            Prepared += 1;
        end;
        Assert.AreEqual(2, Prepared, 'Both ordinary sets are proposed.');
        foreach PrivilegedRoleId in 'SUPER,SECURITY'.Split(',') do begin
            // [WHEN] A set that was left out is sent without a reason, with the reason only, and as the warning says.
            Clear(PrepareRequest);
            PrepareRequest.Add('action', 'Add');
            PrepareRequest.Add('userSecurityId', Format(UserB."User Security ID", 0, 4));
            PrepareRequest.Add('roleId', PrivilegedRoleId);
            // [THEN] Prepare refuses the first two and accepts the third.
            AssertFailure(Call("Message Type ori"::"CSP.AccessControl.Prepare", PrepareRequest, '', LanguageId), 'PreconditionFailed');
            PrepareRequest.Add('reason', 'CSP#188 test');
            AssertFailure(Call("Message Type ori"::"CSP.AccessControl.Prepare", PrepareRequest, '', LanguageId), 'PreconditionFailed');
            PrepareRequest.Add('approveAutoRevoke', true);
            AssertPrepared(Call("Message Type ori"::"CSP.AccessControl.Prepare", PrepareRequest, '', LanguageId));
        end;
        // [THEN] Nothing was assigned to user B.
        Assert.IsFalse(HasRole(UserB."User Security ID", RoleA), 'Prepare must not assign RoleA.');
        Assert.IsFalse(HasRole(UserB."User Security ID", SecondRole), 'Prepare must not assign the second set.');
        Assert.IsFalse(HasRole(UserB."User Security ID", 'SUPER'), 'Prepare must not assign SUPER.');
        Assert.IsFalse(HasRole(UserB."User Security ID", 'SECURITY'), 'Prepare must not assign SECURITY.');
    end;

    local procedure VerifyLeftOutHelp(LanguageId: Integer)
    var
        Request: JsonObject;
        Expected: Text;
    begin
        // [WHEN] The help of CSP.PermissionDiff.Get is read.
        Request.Add('messageType', 'CSP.PermissionDiff.Get');
        AssertSuccess(Dispatch("Message Type ori"::"Help.Implementation.Get", Request, 'CSP.PermissionDiff.Get', LanguageId));
        // [THEN] Parameter, response, workflow, overview and notes carry the English text in both languages.
        foreach Expected in 'SUPER and SECURITY are never proposed; warnings names them.|SUPER or SECURITY was left out of proposal; otherwise the field is absent.|SUPER and SECURITY are not in proposal: get the reason from the person who needs the access|the sets only the other holds, except SUPER and SECURITY.|SUPER and SECURITY stay in onlyInA or onlyInB but are left out of proposal'.Split('|') do
            Assert.IsTrue(LastResponse.Contains(Expected), 'Help must say: ' + Expected);
    end;

    local procedure DiffRequest(ProposalFor: Text) Request: JsonObject
    begin
        Request.Add('userSecurityIdA', Format(UserA."User Security ID", 0, 4));
        Request.Add('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        Request.Add('includeEffective', false);
        if ProposalFor <> '' then
            Request.Add('proposalFor', ProposalFor);
    end;

    local procedure AssertProposed(Response: JsonObject; RoleId: Text)
    var
        PrepareRequest: JsonObject;
    begin
        GetProposalRequest(Response, RoleId, PrepareRequest);
    end;

    // The one warning names exactly the expected sets (comma-separated, in any order), in the language of the call.
    local procedure AssertLeftOutWarning(Response: JsonObject; ExpectedRoleIds: Text; LanguageId: Integer)
    var
        Token: JsonToken;
        Warning: JsonObject;
        Message: Text;
        NextStep: Text;
        RoleId: Text;
        MessageStart: Text;
    begin
        Assert.AreEqual(1, ArrayCount(Response, 'warnings'), LastResponse);
        Response.Get('warnings', Token);
        Token.AsArray().Get(0, Token);
        Warning := Token.AsObject();
        Assert.AreEqual('PrivilegedSetsNotProposed', TextValue(Warning, 'code'), LastResponse);
        Assert.AreEqual('proposalFor', TextValue(Warning, 'parameter'), LastResponse);
        Message := TextValue(Warning, 'message');
        NextStep := TextValue(Warning, 'nextStep');
        if LanguageId = 1039 then begin
            MessageStart := 'Heimildasamstæður sem ekki eru teknar með í proposal: ';
            Assert.IsTrue(Message.Contains('2 klukkustundum') and Message.Contains('8 klukkustundum'), LastResponse);
            Assert.IsTrue(NextStep.StartsWith('Fáðu ástæðuna hjá þeim sem þarf aðganginn.'), LastResponse);
        end else begin
            MessageStart := 'Permission sets left out of proposal: ';
            Assert.IsTrue(Message.Contains('2 hours') and Message.Contains('8 hours'), LastResponse);
            Assert.IsTrue(NextStep.StartsWith('Ask the person who needs the access for the reason.'), LastResponse);
        end;
        Assert.IsTrue(Message.StartsWith(MessageStart), LastResponse);
        Assert.IsTrue(Message.Contains('CSP.AccessControl.Prepare') and Message.Contains('reason') and Message.Contains('approveAutoRevoke'), LastResponse);
        Assert.IsTrue(NextStep.Contains('CSP.AccessControl.Prepare') and NextStep.Contains('approveAutoRevoke'), LastResponse);
        // The list of sets ends at the first full stop after the start of the message.
        Message := CopyStr(Message, StrLen(MessageStart) + 1);
        Message := CopyStr(Message, 1, StrPos(Message, '.') - 1);
        Assert.AreEqual(StrLen(ExpectedRoleIds), StrLen(Message), 'The warning names other sets: ' + LastResponse);
        foreach RoleId in ExpectedRoleIds.Split(', ') do
            Assert.IsTrue(Message.Split(', ').Contains(RoleId), LastResponse);
    end;

    // The response names a pending change request; the request is removed again.
    local procedure AssertPrepared(Response: JsonObject)
    var
        ChangeRequest: Record "CSP Change Request ori";
        Token: JsonToken;
        RequestId: Guid;
    begin
        AssertSuccess(Response);
        Response.Get('data', Token);
        Evaluate(RequestId, TextValue(Token.AsObject(), 'requestId'));
        Assert.IsTrue(ChangeRequest.Get(RequestId), LastResponse);
        Assert.AreEqual(ChangeRequest.Status::Pending, ChangeRequest.Status, 'Request status');
        ChangeRequest.Delete();
    end;

    // SUPER and SECURITY are system sets without an app.
    local procedure AssignSystemSet(SecurityId: Guid; RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := SecurityId;
        AccessControl."Role ID" := RoleId;
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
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
        CreateUser(UserC);
        AssignRole(UserC."User Security ID", RoleWide, true);
        AssignRole(UserC."User Security ID", RoleBase, true);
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

    // X, X|Y and X|Y|Z with a prefix of this run. Each names one table data object of its own.
    local procedure CreatePipedSets(var RoleIds: List of [Code[20]])
    var
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSet: Record "Tenant Permission Set";
        RolePrefix: Text;
        PipedRoleId: Code[20];
        Index: Integer;
    begin
        RolePrefix := 'P' + CopyStr(DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, 12);
        RoleIds.Add(CopyStr(RolePrefix, 1, 20));
        RoleIds.Add(CopyStr(RolePrefix + '|Y', 1, 20));
        RoleIds.Add(CopyStr(RolePrefix + '|Y|Z', 1, 20));
        foreach PipedRoleId in RoleIds do begin
            Index += 1;
            TenantPermissionSet.Init();
            TenantPermissionSet."Role ID" := PipedRoleId;
            TenantPermissionSet.Insert();
            TenantPermission.Init();
            TenantPermission."Role ID" := PipedRoleId;
            TenantPermission."Object Type" := TenantPermission."Object Type"::"Table Data";
            TenantPermission."Object ID" := PipedObjectId(Index);
            TenantPermission."Read Permission" := TenantPermission."Read Permission"::Yes;
            TenantPermission.Insert();
        end;
    end;

    local procedure PipedObjectId(Index: Integer): Integer
    begin
        case Index of
            1:
                exit(291);
            2:
                exit(292);
        end;
        exit(294);
    end;

    local procedure HasRole(SecurityId: Guid; RoleId: Code[20]): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", SecurityId);
        AccessControl.SetRange("Role ID", RoleId);
        exit(not AccessControl.IsEmpty());
    end;

    local procedure AssertTenantSet(Entry: JsonObject)
    var
        NullGuid: Guid;
    begin
        Assert.AreEqual('Tenant', TextValue(Entry, 'scope'), LastResponse);
        Assert.AreEqual(Format(NullGuid, 0, 4), TextValue(Entry, 'appId'), LastResponse);
    end;

    local procedure GetProposalRequest(Response: JsonObject; RoleId: Text; var PrepareRequest: JsonObject)
    var
        Token: JsonToken;
        ItemToken: JsonToken;
        Found: Integer;
    begin
        Response.Get('proposal', Token);
        foreach ItemToken in Token.AsArray() do begin
            Assert.AreEqual('CSP.AccessControl.Prepare', TextValue(ItemToken.AsObject(), 'messageType'), LastResponse);
            ItemToken.AsObject().Get('request', Token);
            if TextValue(Token.AsObject(), 'roleId') = RoleId then begin
                Found += 1;
                PrepareRequest := Token.AsObject();
            end;
        end;
        Assert.AreEqual(1, Found, 'The proposal must name ' + RoleId + ' once. ' + LastResponse);
    end;

    local procedure ArrayCount(Value: JsonObject; ArrayName: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(ArrayName, Token), 'Missing ' + ArrayName + '. ' + LastResponse);
        exit(Token.AsArray().Count());
    end;

    local procedure CountRole(Value: JsonObject; ArrayName: Text; RoleId: Text; var Entry: JsonObject) Found: Integer
    var
        Token: JsonToken;
        ItemToken: JsonToken;
    begin
        Assert.IsTrue(Value.Get(ArrayName, Token), 'Missing ' + ArrayName + '. ' + LastResponse);
        foreach ItemToken in Token.AsArray() do
            if TextValue(ItemToken.AsObject(), 'roleId') = RoleId then begin
                Found += 1;
                Entry := ItemToken.AsObject();
            end;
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

    local procedure VerifyDiffHelp(LanguageId: Integer)
    var
        HelpCompare: Codeunit "CSP Help Compare ori";
        Request: JsonObject;
        ObjectRef: JsonObject;
        Objects: JsonArray;
        Response: JsonObject;
    begin
        // [GIVEN] User A holds SUPER, RoleA and RoleBase; user B holds RoleBase and a set of its own.
        HelpCompare.Load("Message Type ori"::"CSP.PermissionDiff.Get", LanguageId);
        AssignSystemSet(UserA."User Security ID", 'SUPER');
        AssignRole(UserB."User Security ID", CreateSet(true), true);

        // [WHEN] The sets are compared only [THEN] effective rights, proposal and warnings are not returned.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest(''), '', LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsFalse(BoolValue(Response, 'effectiveCompared') or Response.Contains('proposal') or Response.Contains('warnings'), LastResponse);
        Assert.AreEqual(0, ArrayCount(Response, 'effectiveDifferences'), LastResponse);

        // [WHEN] A proposal for B is requested [THEN] the proposal and the warning about SUPER are returned.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest('B'), '', LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsTrue((ArrayCount(Response, 'proposal') > 0) and Response.Contains('warnings'), LastResponse);

        // [WHEN] A proposal for A is requested [THEN] nothing was left out and warnings is absent.
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", DiffRequest('A'), '', LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsTrue(Response.Contains('proposal') and not Response.Contains('warnings'), LastResponse);

        // [WHEN] The signed-in administrator is compared with B on one object [THEN] the different rights are returned.
        Request.Add('userSecurityIdA', Format(UserSecurityId(), 0, 4));
        Request.Add('userSecurityIdB', Format(UserB."User Security ID", 0, 4));
        ObjectRef.Add('objectType', 0);
        ObjectRef.Add('objectId', 293);
        Objects.Add(ObjectRef);
        Request.Add('objects', Objects);
        Response := Call("Message Type ori"::"CSP.PermissionDiff.Get", Request, '', LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsTrue(BoolValue(Response, 'effectiveCompared'), LastResponse);
        Assert.AreEqual(1, ArrayCount(Response, 'effectiveDifferences'), LastResponse);
        HelpCompare.AssertEveryFieldSeen('');
    end;
}

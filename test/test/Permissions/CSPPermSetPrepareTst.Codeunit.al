namespace Origo.Bifrost.CSP.Test;

using Microsoft.Sales.Customer;
using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Tests of the tenant permission set change type and the CSP.PermissionSets.Prepare message type (CSP#20 AC2).</summary>
codeunit 98450 "CSP PermSet Prepare Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        CspFullRoleTok: Label 'BIFROST CSPFull ori', Locked = true;
        LastResponse: Text;

    /// <summary>Create makes a new tenant set with the requested lines, only after the confirmation.</summary>
    [Test]
    procedure Scenario_AC02_Create_Applies()
    var
        Payload: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        Payload := SetPayload('Create', 'XCSP20-CREATE');
        Payload.Add('name', 'CSP20 create test');
        Payload.Add('addPermissions', PermissionArray('Table Data', 18, 'Yes', '', '', '', ''));
        RequestId := Prepare(Payload);
        Assert.IsFalse(TenantSetExists('XCSP20-CREATE'), 'Nothing applies before the confirmation.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsTrue(TenantSetExists('XCSP20-CREATE'), 'The tenant set must exist.');
        Assert.AreEqual(1, CountLines('XCSP20-CREATE'), 'The set must have the one requested line.');
    end;

    /// <summary>Clone copies the expanded permissions of a system set into a new tenant set.</summary>
    [Test]
    procedure Scenario_AC02_Clone_SystemSet_Applies()
    var
        ExpandedPermission: Record "Expanded Permission";
        Payload: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        Payload := SetPayload('Clone', 'XCSP20-CLONE');
        Payload.Add('sourceRoleId', CspFullRoleTok);
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        ExpandedPermission.SetRange("Role ID", CspFullRoleTok);
        ExpandedPermission.SetRange(Scope, ExpandedPermission.Scope::System);
        Assert.IsTrue(CountLines('XCSP20-CLONE') > 0, 'The clone must have permission lines.');
        Assert.AreEqual(ExpandedPermission.Count(), CountLines('XCSP20-CLONE'), 'The clone must copy every expanded permission.');
    end;

    /// <summary>Edit adds and removes permission lines and included sets of a tenant set.</summary>
    [Test]
    procedure Scenario_AC02_Edit_AddRemove_Applies()
    var
        Payload: JsonObject;
        Included: JsonObject;
        Includes: JsonArray;
        Removals: JsonArray;
        Removal: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        CreateTenantSet('XCSP20-EDIT', 18);
        Payload := SetPayload('Edit', 'XCSP20-EDIT');
        Payload.Add('addPermissions', PermissionArray('Table Data', 27, 'Yes', 'Indirect', '', '', ''));
        Removal.Add('objectType', 'Table Data');
        Removal.Add('objectId', 18);
        Removals.Add(Removal);
        Payload.Add('removePermissions', Removals);
        Included.Add('roleId', CspRoleTok);
        Includes.Add(Included);
        Payload.Add('addIncludedSets', Includes);
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasLine('XCSP20-EDIT', 18), 'Table data 18 must be removed.');
        Assert.IsTrue(HasLine('XCSP20-EDIT', 27), 'Table data 27 must be added.');
        Assert.IsTrue(IsIncluded('XCSP20-EDIT', CspRoleTok), 'BIFROST CSP ori must be included.');
    end;

    /// <summary>The preview shows the set and each changed line before and after.</summary>
    [Test]
    procedure Scenario_AC02_Edit_Describe_ShowsBeforeAfter()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        TenantPermission: Record "Tenant Permission";
        Payload: JsonObject;
        Found: Integer;
        YesText: Text;
        Seen: Text;
    begin
        Initialize();
        YesText := Format(TenantPermission."Read Permission"::Yes);
        CreateTenantSet('XCSP20-DESC', 18);
        Payload := SetPayload('Edit', 'XCSP20-DESC');
        Payload.Add('addPermissions', PermissionArray('Table Data', 18, 'Yes', 'Yes', '', '', ''));
        Request.Get(Prepare(Payload));
        Mgt.Describe(Request, TempLines);
        TempLines.FindSet();
        repeat
            if TempLines.Before.Contains(StrSubstNo('R=%1 I= ', YesText)) and TempLines.After.Contains(StrSubstNo('R=%1 I=%1', YesText)) then
                Found += 1;
            Seen += TempLines.Before + '>' + TempLines.After + '|';
        until TempLines.Next() = 0;
        Assert.AreEqual(1, Found, 'The preview must show the line before and after: ' + Seen);
    end;

    /// <summary>Editing a system or extension permission set is refused with a clear message.</summary>
    [Test]
    procedure Scenario_AC02_Edit_SystemSet_Refused()
    var
        Payload: JsonObject;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        Payload := SetPayload('Edit', CspRoleTok);
        Payload.Add('addPermissions', PermissionArray('Table Data', 18, 'Yes', '', '', '', ''));
        asserterror Prepare(Payload);
        Assert.ExpectedError('is a system or extension permission set and cannot be edited');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Create with an id that is taken by any permission set is refused.</summary>
    [Test]
    procedure Scenario_AC02_Create_ExistingId_Refused()
    var
        Payload: JsonObject;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        asserterror Prepare(SetPayload('Create', 'SUPER'));
        Assert.ExpectedError('already exists');
        Payload := SetPayload('Create', 'XCSP20-BAD');
        Payload.Add('addPermissions', PermissionArray('Table Data', 18, 'Always', '', '', '', ''));
        asserterror Prepare(Payload);
        Assert.ExpectedError('read');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Edit of a tenant set that changed after the request was prepared is refused.</summary>
    [Test]
    procedure Scenario_AC02_Edit_StaleFingerprint_Refused()
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        CreateTenantSet('XCSP20-STALE', 18);
        Payload := SetPayload('Edit', 'XCSP20-STALE');
        Payload.Add('addPermissions', PermissionArray('Table Data', 27, 'Yes', '', '', '', ''));
        RequestId := Prepare(Payload);
        AddLine('XCSP20-STALE', 36);
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A stale request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a stale request.');
        Assert.IsFalse(HasLine('XCSP20-STALE', 27), 'Nothing may be applied.');
    end;

    /// <summary>A same-count source Rights change invalidates a staged clone.</summary>
    [Test]
    procedure Scenario_AC02_Clone_StaleRights_Refused()
    var
        TenantPermission: Record "Tenant Permission";
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        RequestId: Guid;
        EmptyGuid: Guid;
        ResultText: Text;
    begin
        // Story #20, AC02 | Time: immediate confirmation, WorkDate ignored | Risk: own fixture only.
        Initialize();
        // [GIVEN] A staged clone with one source permission.
        CreateTenantSet('XCSP20-SRC-RIGHTS', 18);
        Payload := SetPayload('Clone', 'XCSP20-CL-RIGHTS');
        Payload.Add('sourceRoleId', 'XCSP20-SRC-RIGHTS');
        Payload.Add('sourceScope', 'Tenant');
        RequestId := Prepare(Payload);
        // [WHEN] The source changes without adding or removing a row.
        TenantPermission.Get(EmptyGuid, 'XCSP20-SRC-RIGHTS', TenantPermission."Object Type"::"Table Data", 18);
        TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::Yes;
        TenantPermission.Modify();
        Assert.AreEqual(1, CountLines('XCSP20-SRC-RIGHTS'), 'The source row count must remain unchanged.');
        // [THEN] Confirmation refuses and creates no target set.
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A changed clone source must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'The stale request must fail.');
        Assert.IsFalse(TenantSetExists('XCSP20-CL-RIGHTS'), 'No target permissions may be created.');
    end;

    /// <summary>A same-count source Filter change invalidates a staged clone.</summary>
    [Test]
    procedure Scenario_AC02_Clone_StaleFilter_Refused()
    var
        TenantPermission: Record "Tenant Permission";
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        RequestId: Guid;
        EmptyGuid: Guid;
        ResultText: Text;
    begin
        // Story #20, AC02 | Time: immediate confirmation, WorkDate ignored | Risk: own fixture only.
        Initialize();
        // [GIVEN] A staged clone with one source permission.
        CreateTenantSet('XCSP20-SRC-FILTER', 18);
        Payload := SetPayload('Clone', 'XCSP20-CL-FILTER');
        Payload.Add('sourceRoleId', 'XCSP20-SRC-FILTER');
        Payload.Add('sourceScope', 'Tenant');
        RequestId := Prepare(Payload);
        // [WHEN] The source changes without adding or removing a row.
        TenantPermission.Get(EmptyGuid, 'XCSP20-SRC-FILTER', TenantPermission."Object Type"::"Table Data", 18);
        Evaluate(TenantPermission."Security Filter", 'Customer: No.=10000');
        TenantPermission.Modify();
        Assert.AreEqual(1, CountLines('XCSP20-SRC-FILTER'), 'The source row count must remain unchanged.');
        // [THEN] Confirmation refuses and creates no target set.
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A changed clone source must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'The stale request must fail.');
        Assert.IsFalse(TenantSetExists('XCSP20-CL-FILTER'), 'No target permissions may be created.');
    end;

    /// <summary>A same-count source Identity change invalidates a staged clone.</summary>
    [Test]
    procedure Scenario_AC02_Clone_StaleIdentity_Refused()
    var
        TenantPermission: Record "Tenant Permission";
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        RequestId: Guid;
        EmptyGuid: Guid;
        ResultText: Text;
    begin
        // Story #20, AC02 | Time: immediate confirmation, WorkDate ignored | Risk: own fixture only.
        Initialize();
        // [GIVEN] A staged clone with one source permission.
        CreateTenantSet('XCSP20-SRC-IDENTITY', 18);
        Payload := SetPayload('Clone', 'XCSP20-CL-IDENTITY');
        Payload.Add('sourceRoleId', 'XCSP20-SRC-IDENTITY');
        Payload.Add('sourceScope', 'Tenant');
        RequestId := Prepare(Payload);
        // [WHEN] The source changes without adding or removing a row.
        TenantPermission.Get(EmptyGuid, 'XCSP20-SRC-IDENTITY', TenantPermission."Object Type"::"Table Data", 18);
        TenantPermission.Rename(EmptyGuid, 'XCSP20-SRC-IDENTITY', TenantPermission."Object Type", 27);
        Assert.AreEqual(1, CountLines('XCSP20-SRC-IDENTITY'), 'The source row count must remain unchanged.');
        // [THEN] Confirmation refuses and creates no target set.
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A changed clone source must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'The stale request must fail.');
        Assert.IsFalse(TenantSetExists('XCSP20-CL-IDENTITY'), 'No target permissions may be created.');
    end;

    /// <summary>A same-count change in an included tenant set invalidates a staged clone.</summary>
    [Test]
    procedure Scenario_AC02_Clone_IncludedChange_Refused()
    var
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        RequestId: Guid;
        EmptyGuid: Guid;
        ResultText: Text;
    begin
        // Story #20, AC02 | Time: immediate confirmation | Risk: own rolled-back fixtures only.
        Initialize();
        // [GIVEN] A staged clone whose source includes another tenant set.
        CreateTenantSet('XCSP20-SRC-GRAPH', 18);
        CreateTenantSet('XCSP20-SRC-CHILD', 27);
        AddRelationship('XCSP20-SRC-GRAPH', 'XCSP20-SRC-CHILD', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include);
        Payload := SetPayload('Clone', 'XCSP20-CL-GRAPH');
        Payload.Add('sourceRoleId', 'XCSP20-SRC-GRAPH');
        Payload.Add('sourceScope', 'Tenant');
        RequestId := Prepare(Payload);
        // [WHEN] Only the included set changes, with the same row count.
        TenantPermission.Get(EmptyGuid, 'XCSP20-SRC-CHILD', TenantPermission."Object Type"::"Table Data", 27);
        TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::Yes;
        TenantPermission.Modify();
        Assert.AreEqual(1, CountLines('XCSP20-SRC-CHILD'), 'The included source row count must remain unchanged.');
        // [THEN] The indirect source mutation refuses confirmation.
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A changed included clone source must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'The stale request must fail.');
        Assert.IsFalse(TenantSetExists('XCSP20-CL-GRAPH'), 'No target set may be created.');
    end;

    /// <summary>A self-included tenant source fingerprints deterministically without recursion loops.</summary>
    [Test]
    procedure Scenario_AC02_Clone_SelfCycle_Stable()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        TempRequest: Record "CSP Change Request ori" temporary;
        Applier: Codeunit "CSP PermSet Applier ori";
        Payload: JsonObject;
        Fingerprint: Text;
    begin
        // Story #20, AC02 | Time: no date dependence | Risk: own rolled-back fixtures only.
        Initialize();
        // [GIVEN] A tenant source that includes itself.
        CreateTenantSet('XCSP20-SRC-CYCLE', 18);
        AddRelationship('XCSP20-SRC-CYCLE', 'XCSP20-SRC-CYCLE', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include);
        Payload := SetPayload('Clone', 'XCSP20-CL-CYCLE');
        Payload.Add('sourceRoleId', 'XCSP20-SRC-CYCLE');
        Payload.Add('sourceScope', 'Tenant');
        TempRequest.Id := CreateGuid();
        TempRequest.SetPayload(Payload);
        TempRequest.Insert();
        // [WHEN] The graph is fingerprinted repeatedly.
        Fingerprint := Applier.Fingerprint(TempRequest);
        // [THEN] Both traversals terminate and produce the same nonempty raw hash.
        Assert.IsTrue(StrPos(Fingerprint, ';Raw=') > 0, 'The cycle must include a raw tenant graph hash.');
        Assert.AreEqual(Fingerprint, Applier.Fingerprint(TempRequest), 'The unchanged cyclic source must have a stable fingerprint.');
    end;

    /// <summary>Adding an explicitly excluded set fails instead of silently reporting an include.</summary>
    [Test]
    procedure Scenario_AC02_Include_Excluded_Refused()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        // Story #20, AC02 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        // [GIVEN] An existing exclusion.
        CreateTenantSet('XCSP20-EXCLADD', 18);
        AddRelationship('XCSP20-EXCLADD', 'D365 READ', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Exclude);
        Payload := SetPayload('Edit', 'XCSP20-EXCLADD');
        Payload.Add('addIncludedSets', RelationshipArray('D365 READ', 'System', true));
        // [WHEN] Preparing an include of the same relationship.
        asserterror Prepare(Payload);
        // [THEN] The conflict is explicit, and the exclusion remains intact.
        Assert.ExpectedError('excludes');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Removing an include never removes an exclusion.</summary>
    [Test]
    procedure Scenario_AC02_RemoveInclude_Excluded_Refused()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        // Story #20, AC02 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        CreateTenantSet('XCSP20-EXCLREM', 18);
        AddRelationship('XCSP20-EXCLREM', 'D365 READ', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Exclude);
        Payload := SetPayload('Edit', 'XCSP20-EXCLREM');
        Payload.Add('removeIncludedSets', RelationshipArray('D365 READ', 'System', true));
        asserterror Prepare(Payload);
        Assert.ExpectedError('does not include');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>The same role and app in two scopes remain separate when adding and removing includes.</summary>
    [Test]
    procedure Scenario_AC02_Include_Scopes_KeptSeparate()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        // Story #20, AC02 | Time: immediate confirmation, WorkDate ignored | Risk: own fixture only.
        Initialize();
        // [GIVEN] A tenant role with the same identity as a system role, included only in tenant scope.
        CreateTenantSet('XCSP20-SCOPES', 18);
        EnsureTenantSet('D365 READ', 18);
        AddRelationship('XCSP20-SCOPES', 'D365 READ', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include);
        Payload := SetPayload('Edit', 'XCSP20-SCOPES');
        Payload.Add('addIncludedSets', RelationshipArray('D365 READ', 'System', true));
        RequestId := Prepare(Payload);
        // [WHEN] Adding the system include, both scopes must exist.
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The system include must be applied: ' + ResultText);
        AssertRelationshipCount('XCSP20-SCOPES', 'D365 READ', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include, 1);
        AssertRelationshipCount('XCSP20-SCOPES', 'D365 READ', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include, 1);
        // [WHEN] Removing only the tenant include.
        Payload := SetPayload('Edit', 'XCSP20-SCOPES');
        Payload.Add('removeIncludedSets', RelationshipArray('D365 READ', 'Tenant', true));
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The tenant include must be removed: ' + ResultText);
        // [THEN] The system include survives.
        AssertRelationshipCount('XCSP20-SCOPES', 'D365 READ', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include, 1);
        AssertRelationshipCount('XCSP20-SCOPES', 'D365 READ', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include, 0);
    end;

    /// <summary>A remove with default system scope cannot select a tenant-scope relationship.</summary>
    [Test]
    procedure Scenario_AC02_RemoveInclude_WrongScope_Refused()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        // Story #20, AC02 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        CreateTenantSet('XCSP20-SCOPEMISS', 18);
        EnsureTenantSet('D365 BASIC', 18);
        AddRelationship('XCSP20-SCOPEMISS', 'D365 BASIC', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include);
        Payload := SetPayload('Edit', 'XCSP20-SCOPEMISS');
        Payload.Add('removeIncludedSets', RelationshipArray('D365 BASIC', 'System', false));
        asserterror Prepare(Payload);
        Assert.ExpectedError('does not include');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>EnsureTenantSet leaves an existing empty-App-ID row alone and raises no error (CSP#112 AC01).</summary>
    [Test]
    procedure Scenario_AC01_EnsureTenantSet_ExistingRow_NoError()
    begin
        // Story #112, AC01 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        SeedTenantRow('XCSP112-EXIST', 'XCSP112-EXIST');
        Assert.IsTrue(TenantSetExists('XCSP112-EXIST'), 'The fixture row must exist before the helper call.');
        EnsureTenantSet('XCSP112-EXIST', 18);
        Assert.IsTrue(TenantSetExists('XCSP112-EXIST'), 'The row must still exist.');
    end;

    /// <summary>EnsureTenantSet leaves exactly one row for an existing role (CSP#112 AC02).</summary>
    [Test]
    procedure Scenario_AC02_EnsureTenantSet_ExistingRow_SingleRow()
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        EmptyGuid: Guid;
    begin
        // Story #112, AC02 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        SeedTenantRow('XCSP112-EXIST', 'XCSP112-EXIST');
        TenantPermissionSet.SetRange("App ID", EmptyGuid);
        TenantPermissionSet.SetRange("Role ID", 'XCSP112-EXIST');
        Assert.AreEqual(1, TenantPermissionSet.Count(), 'The fixture must start with exactly one empty-App-ID row for the role.');
        EnsureTenantSet('XCSP112-EXIST', 18);
        Assert.AreEqual(1, TenantPermissionSet.Count(), 'Exactly one empty-App-ID tenant row must exist for the role.');
    end;

    /// <summary>EnsureTenantSet keeps the Name of an existing role (CSP#112 AC03).</summary>
    [Test]
    procedure Scenario_AC03_EnsureTenantSet_ExistingName_Kept()
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        EmptyGuid: Guid;
    begin
        // Story #112, AC03 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        SeedTenantRow('XCSP112-NAME', 'XCSP112 other name');
        TenantPermissionSet.Get(EmptyGuid, 'XCSP112-NAME');
        Assert.AreEqual('XCSP112 other name', TenantPermissionSet.Name, 'The fixture must start with a Name different from its Role ID.');
        EnsureTenantSet('XCSP112-NAME', 18);
        TenantPermissionSet.Get(EmptyGuid, 'XCSP112-NAME');
        Assert.AreEqual('XCSP112 other name', TenantPermissionSet.Name, 'The Name of the existing role must be unchanged.');
    end;

    /// <summary>EnsureTenantSet adds no line to an existing role (CSP#112 AC04).</summary>
    [Test]
    procedure Scenario_AC04_EnsureTenantSet_ExistingLines_Untouched()
    begin
        // Story #112, AC04 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        SeedTenantRow('XCSP112-LINES', 'XCSP112-LINES');
        SeedLine('XCSP112-LINES', 27);
        Assert.AreEqual(1, CountLines('XCSP112-LINES'), 'The fixture must start with exactly one line.');
        Assert.IsTrue(HasLine('XCSP112-LINES', 27), 'The fixture line must be Table Data 27.');
        EnsureTenantSet('XCSP112-LINES', 18);
        Assert.AreEqual(1, CountLines('XCSP112-LINES'), 'The line count must be unchanged.');
        Assert.IsFalse(HasLine('XCSP112-LINES', 18), 'No table 18 line may be added.');
        Assert.IsTrue(HasLine('XCSP112-LINES', 27), 'The table 27 line must remain.');
    end;

    /// <summary>EnsureTenantSet creates the row of a missing role (CSP#112 AC05).</summary>
    [Test]
    procedure Scenario_AC05_EnsureTenantSet_Missing_RowCreated()
    begin
        // Story #112, AC05 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        Assert.IsFalse(TenantSetExists('XCSP112-NEW1'), 'The role must be absent before the helper call.');
        Assert.AreEqual(0, CountLines('XCSP112-NEW1'), 'No lines may exist before the helper call.');
        EnsureTenantSet('XCSP112-NEW1', 18);
        Assert.IsTrue(TenantSetExists('XCSP112-NEW1'), 'The empty-App-ID tenant row must be created.');
    end;

    /// <summary>EnsureTenantSet creates one Read line for a missing role (CSP#112 AC06).</summary>
    [Test]
    procedure Scenario_AC06_EnsureTenantSet_Missing_ReadLineCreated()
    var
        TenantPermission: Record "Tenant Permission";
        EmptyGuid: Guid;
    begin
        // Story #112, AC06 | Time: no date dependence | Risk: own fixture only.
        Initialize();
        Assert.IsFalse(TenantSetExists('XCSP112-NEW2'), 'The role must be absent before the helper call.');
        Assert.AreEqual(0, CountLines('XCSP112-NEW2'), 'No lines may exist before the helper call.');
        EnsureTenantSet('XCSP112-NEW2', 18);
        Assert.AreEqual(1, CountLines('XCSP112-NEW2'), 'Exactly one line must be created.');
        TenantPermission.Get(EmptyGuid, 'XCSP112-NEW2', TenantPermission."Object Type"::"Table Data", 18);
        Assert.AreEqual(TenantPermission."Read Permission"::Yes, TenantPermission."Read Permission", 'Read must be Yes.');
    end;

    /// <summary>With a pre-existing tenant D365 READ row the System include is kept (CSP#112 AC07).</summary>
    [Test]
    procedure Scenario_AC07_Scopes_Preexisting_SystemIncludeKept()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        // Story #112, AC07 | Time: immediate confirmation, WorkDate ignored | Risk: own fixture only.
        Initialize();
        CreateTenantSet('XCSP112-SCOPESYS', 18);
        SeedTenantRow('D365 READ', 'D365 READ');
        AddRelationship('XCSP112-SCOPESYS', 'D365 READ', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include);
        Payload := SetPayload('Edit', 'XCSP112-SCOPESYS');
        Payload.Add('addIncludedSets', RelationshipArray('D365 READ', 'System', true));
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The system include must be applied: ' + ResultText);
        Payload := SetPayload('Edit', 'XCSP112-SCOPESYS');
        Payload.Add('removeIncludedSets', RelationshipArray('D365 READ', 'Tenant', true));
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The tenant include must be removed: ' + ResultText);
        AssertRelationshipCount('XCSP112-SCOPESYS', 'D365 READ', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include, 1);
    end;

    /// <summary>With a pre-existing tenant D365 READ row the Tenant include is removed (CSP#112 AC08).</summary>
    [Test]
    procedure Scenario_AC08_Scopes_Preexisting_TenantIncludeRemoved()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        RequestId: Guid;
        ResultText: Text;
    begin
        // Story #112, AC08 | Time: immediate confirmation, WorkDate ignored | Risk: own fixture only.
        Initialize();
        CreateTenantSet('XCSP112-SCOPETEN', 18);
        SeedTenantRow('D365 READ', 'D365 READ');
        AddRelationship('XCSP112-SCOPETEN', 'D365 READ', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include);
        Payload := SetPayload('Edit', 'XCSP112-SCOPETEN');
        Payload.Add('addIncludedSets', RelationshipArray('D365 READ', 'System', true));
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The system include must be applied: ' + ResultText);
        Payload := SetPayload('Edit', 'XCSP112-SCOPETEN');
        Payload.Add('removeIncludedSets', RelationshipArray('D365 READ', 'Tenant', true));
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The tenant include must be removed: ' + ResultText);
        AssertRelationshipCount('XCSP112-SCOPETEN', 'D365 READ', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include, 0);
    end;

    /// <summary>With a pre-existing tenant D365 BASIC row a wrong-scope remove is refused before any write (CSP#112 AC09).</summary>
    [Test]
    procedure Scenario_AC09_RemoveInclude_WrongScope_Preexisting()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        SavedLanguage: Integer;
        SeededBasic: Boolean;
    begin
        // Story #112, AC09 | Time: no date dependence | Risk: own fixture only.
        // Code inspection: Prepare calls Applier.Validate before Mgt.Create; Validate calls CheckRemovals, which raises
        // NotIncludedErr on the missing System relationship before the persistent create/apply path.
        Initialize();
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        AssertScopeMissFixtureAbsent();
        CreateTenantSet('XCSP112-SCOPEMISS', 18);
        SeededBasic := not TenantSetExists('D365 BASIC');
        SeedTenantRow('D365 BASIC', 'D365 BASIC');
        AddRelationship('XCSP112-SCOPEMISS', 'D365 BASIC', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include);
        AssertRelationshipCount('XCSP112-SCOPEMISS', 'D365 BASIC', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include, 1);
        AssertRelationshipCount('XCSP112-SCOPEMISS', 'D365 BASIC', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include, 0);
        Payload := SetPayload('Edit', 'XCSP112-SCOPEMISS');
        Payload.Add('removeIncludedSets', RelationshipArray('D365 BASIC', 'System', false));
        // asserterror rolls back every uncommitted write of the test, so the starting fixture is committed first and removed again below.
        Commit();
        asserterror Prepare(Payload);
        Assert.ExpectedError('does not include');
        GlobalLanguage(SavedLanguage);
        // The refusal leaves the test-owned source relationships as seeded (Tenant include kept, no System include added).
        AssertRelationshipCount('XCSP112-SCOPEMISS', 'D365 BASIC', TenantPermissionSetRel."Related Scope"::Tenant, TenantPermissionSetRel.Type::Include, 1);
        AssertRelationshipCount('XCSP112-SCOPEMISS', 'D365 BASIC', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include, 0);
        CleanupScopeMissFixture(SeededBasic);
    end;

    /// <summary>A previous explicit app filter cannot leak into a later include with an omitted app.</summary>
    [Test]
    procedure Scenario_AC02_Include_AppFilter_Reset()
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        Payload: JsonObject;
        Items: JsonArray;
        Extra: JsonArray;
        Token: JsonToken;
        RequestId: Guid;
        ResultText: Text;
    begin
        // Story #20, AC02 | Time: immediate confirmation, WorkDate ignored | Risk: own fixture only.
        Initialize();
        CreateTenantSet('XCSP20-APPRESET', 18);
        AddRelationship('XCSP20-APPRESET', 'D365 READ', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include);
        Items := RelationshipArray(CspRoleTok, 'System', true);
        Extra := RelationshipArray('D365 READ', 'System', false);
        Extra.Get(0, Token);
        Items.Add(Token);
        Payload := SetPayload('Edit', 'XCSP20-APPRESET');
        Payload.Add('addIncludedSets', Items);
        RequestId := Prepare(Payload);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The existing include must be recognized after the explicit app: ' + ResultText);
        AssertRelationshipCount('XCSP20-APPRESET', CspRoleTok, TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include, 1);
        AssertRelationshipCount('XCSP20-APPRESET', 'D365 READ', TenantPermissionSetRel."Related Scope"::System, TenantPermissionSetRel.Type::Include, 1);
    end;

    /// <summary>A confirmer without permission to change tenant permission sets is refused.</summary>
    [Test]
    procedure Scenario_AC02_ConfirmerWithoutPermission_Refused()
    var
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        RequestId := Prepare(SetPayload('Create', 'XCSP20-NOPERM'));
        LowerPermissions.SetExactPermissionSet(CspFullRoleTok);
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A confirmer without permission must be refused.');
        PermissionsMock.Set('SUPER');
        Assert.IsFalse(TenantSetExists('XCSP20-NOPERM'), 'Nothing may be applied.');
    end;

    /// <summary>Through the Dispatcher in English: prepare succeeds and a system-set edit is refused in English.</summary>
    [Test]
    procedure Scenario_AC05_PermSets_Dispatcher_1033()
    begin
        Initialize();
        VerifyPrepare(1033, 'cannot be edited');
    end;

    /// <summary>Through the Dispatcher in Icelandic: the refusal text is in Icelandic.</summary>
    [Test]
    procedure Scenario_AC05_PermSets_Dispatcher_1039()
    begin
        Initialize();
        VerifyPrepare(1039, 'ekki hægt að breyta');
    end;

    /// <summary>The contract declares parameters, response, errors, a write effect and one example per bulk action.</summary>
    [Test]
    procedure Scenario_AC05_Contract_ChaptersDeclared()
    var
        Contract: Interface "Msg Contract ori";
        Chapter: JsonObject;
        Items: JsonArray;
        Token: JsonToken;
        Notes: Text;
    begin
        Initialize();
        Contract := Enum::"Message Type ori"::"CSP.PermissionSets.Prepare";
        Assert.IsTrue(Contract.GetParameters(Items), 'Parameters chapter must exist.');
        Assert.AreEqual(1, Items.Count(), 'payload is the only parameter.');
        Assert.IsTrue(Contract.GetResponse(Chapter), 'Response chapter must exist.');
        Chapter.Get('fields', Token);
        Assert.AreEqual(5, Token.AsArray().Count(), 'requestId, requestStatus, confirmUrl, expiresAt and fourEyes are declared.');
        Clear(Chapter);
        Assert.IsTrue(Contract.GetEffect(Chapter), 'Effect chapter must exist.');
        Chapter.Get('effect', Token);
        Assert.AreEqual('write', Token.AsValue().AsText(), 'Preparing a request writes a pending change request.');
        Clear(Items);
        Assert.IsTrue(Contract.GetErrors(Items), 'Errors chapter must exist.');
        Assert.AreEqual(3, Items.Count(), 'PermissionDenied, InvalidParameter and UnknownParameter are declared.');
        Clear(Items);
        Assert.IsTrue(Contract.GetExamples(Items), 'Examples chapter must exist.');
        Assert.AreEqual(5, Items.Count(), 'Clone, Edit, ApplyTemplate, Cleanup and Compare have an example.');
        Assert.IsTrue(Contract.GetNotes(Notes), 'Notes chapter must exist.');
        Assert.IsTrue(Notes.Contains('| Compare |'), 'The notes document every action.');
    end;

    /// <summary>Cloning SUPER turns four eyes on in the response.</summary>
    [Test]
    procedure Scenario_AC02_CloneSuper_RequiresFourEyes()
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
    begin
        Initialize();
        AssignCspRole();
        Inner := SetPayload('Clone', 'XCSP20-SUPER');
        Inner.Add('sourceRoleId', 'SUPER');
        Payload.Add('payload', Inner);
        Response := Call(1033, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('fourEyes', Token);
        Assert.IsTrue(Token.AsValue().AsBoolean(), 'Cloning SUPER requires four eyes.');
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.IsTrue(Request."Require Different Confirmer", 'The request must require a different confirmer.');
    end;

    /// <summary>AC3: a role template applied to three users through the Dispatcher; one step fails, the others apply and each step is recorded.</summary>
    [Test]
    procedure Scenario_AC03_Template_ThreeUsers_OneFails()
    var
        Step: Record "CSP Change Step ori";
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        Token: JsonToken;
        User1: Guid;
        User2: Guid;
        User3: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        AssignCspRole();
        CreateTemplate('XT20-SALES', 'D365 BASIC');
        User1 := NewUser();
        User2 := NewUser();
        User3 := NewUser();
        Response := Call(1033, TemplateRequest('XT20-SALES', User1, User2, User3));
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('requestId', Token);
        Evaluate(RequestId, Token.AsValue().AsText());
        Assert.IsFalse(HasRole(User1, 'D365 BASIC'), 'Nothing applies before the confirmation.');
        // User 3 gets the set after the preparation, so its step must fail alone.
        AssignRole(User3, 'D365 BASIC');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The request applies the valid steps: ' + ResultText);
        Assert.IsTrue(HasRole(User1, 'D365 BASIC'), 'User 1 must get the set.');
        Assert.IsTrue(HasRole(User2, 'D365 BASIC'), 'User 2 must get the set.');
        Step.SetRange("Request Id", RequestId);
        Assert.AreEqual(3, Step.Count(), 'One record per step.');
        Step.SetRange(Status, Step.Status::Applied);
        Assert.AreEqual(2, Step.Count(), 'Two steps applied.');
        Step.SetRange(Status, Step.Status::Failed);
        Assert.AreEqual(1, Step.Count(), 'One step failed.');
        Step.FindFirst();
        Assert.AreEqual(3, Step."Step No.", 'Step 3 is the failed one.');
        Request.Get(RequestId);
        Assert.IsTrue(Request.GetPayload().Contains('roleTemplateVersion'), 'The request records the template version.');
    end;

    /// <summary>AC3: an unknown role template is refused in the call language (1039).</summary>
    [Test]
    procedure Scenario_AC03_Template_Unknown_Refused_1039()
    var
        Response: JsonObject;
        Token: JsonToken;
    begin
        Initialize();
        AssignCspRole();
        Response := Call(1039, TemplateRequest('XT20-NONE', NewUser(), NewUser(), NewUser()));
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'An unknown template must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('er ekki til'), 'The error must be in Icelandic. ' + LastResponse);
    end;

    /// <summary>AC3: a template that assigns SUPER needs a second person; changing its lines raises its version.</summary>
    [Test]
    procedure Scenario_AC03_Template_Super_FourEyes_AndVersion()
    var
        RoleTemplate: Record "CSP Role Template ori";
        Response: JsonObject;
        Token: JsonToken;
    begin
        Initialize();
        AssignCspRole();
        CreateTemplate('XT20-ADMIN', 'D365 BASIC');
        RoleTemplate.Get('XT20-ADMIN');
        Assert.AreEqual(2, RoleTemplate.Version, 'Adding a line raises the version from 1 to 2.');
        AddTemplateLine('XT20-ADMIN', 'SUPER');
        RoleTemplate.Get('XT20-ADMIN');
        Assert.AreEqual(3, RoleTemplate.Version, 'Each line change raises the version.');
        Response := Call(1033, ElevatedTemplateRequest('XT20-ADMIN'));
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('fourEyes', Token);
        Assert.IsTrue(Token.AsValue().AsBoolean(), 'A template with SUPER requires four eyes.');
    end;

    /// <summary>AC4: a clean-up from a read report removes exactly the listed assignments; the preview has one step per report row and nothing else changes.</summary>
    [Test]
    procedure Scenario_AC04_Cleanup_OnlyListedRemoved()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Payload: JsonObject;
        Inner: JsonObject;
        Assignments: JsonArray;
        Response: JsonObject;
        Token: JsonToken;
        User1: Guid;
        User2: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        AssignCspRole();
        User1 := NewUser();
        User2 := NewUser();
        AssignRole(User1, 'D365 BASIC');
        AssignRole(User1, 'D365 READ');
        AssignRole(User2, 'D365 BASIC');
        Assignments.Add(AssignmentRow(User1, 'D365 BASIC'));
        Assignments.Add(AssignmentRow(User2, 'D365 BASIC'));
        Inner.Add('action', 'Cleanup');
        Inner.Add('assignments', Assignments);
        Payload.Add('payload', Inner);
        Response := Call(1033, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('fourEyes', Token);
        Assert.IsFalse(Token.AsValue().AsBoolean(), 'A clean-up without SUPER or SECURITY needs no second person.');
        Response.Get('requestId', Token);
        Evaluate(RequestId, Token.AsValue().AsText());
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        TempLines.SetFilter(Description, '*D365 BASIC*');
        Assert.AreEqual(2, TempLines.Count(), 'The preview must show one removal per report row.');
        Assert.IsTrue(HasRole(User1, 'D365 BASIC'), 'Nothing applies before the confirmation.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasRole(User1, 'D365 BASIC'), 'User 1 D365 BASIC must be removed.');
        Assert.IsFalse(HasRole(User2, 'D365 BASIC'), 'User 2 D365 BASIC must be removed.');
        Assert.IsTrue(HasRole(User1, 'D365 READ'), 'An assignment outside the request must stay.');
    end;

    /// <summary>AC4: a clean-up that removes SUPER needs a second person; an empty clean-up is refused in Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_Cleanup_SuperFourEyes_EmptyRefused_1039()
    var
        Payload: JsonObject;
        Inner: JsonObject;
        Assignments: JsonArray;
        Response: JsonObject;
        Token: JsonToken;
        User1: Guid;
    begin
        Initialize();
        AssignCspRole();
        User1 := NewUser();
        AssignRole(User1, 'SUPER');
        Assignments.Add(AssignmentRow(User1, 'SUPER'));
        Inner.Add('action', 'Cleanup');
        Inner.Add('assignments', Assignments);
        Payload.Add('payload', Inner);
        Response := Call(1039, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('fourEyes', Token);
        Assert.IsTrue(Token.AsValue().AsBoolean(), 'Removing SUPER requires four eyes.');
        Clear(Assignments);
        Inner.Replace('assignments', Assignments);
        Payload.Replace('payload', Inner);
        Response := Call(1039, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'An empty clean-up must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('verða að innihalda assignments'), 'The error must be in Icelandic. ' + LastResponse);
    end;

    /// <summary>Compare: add-only brings the missing sets of the source user and keeps the extra ones; with removeExtra the extra sets are removed too.</summary>
    [Test]
    procedure Scenario_AC05_Compare_AddOnly_And_AddRemove()
    var
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Source: Guid;
        Target: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        AssignCspRole();
        Source := NewUser();
        Target := NewUser();
        AssignRole(Source, 'D365 BASIC');
        AssignRole(Target, 'D365 READ');
        Inner.Add('action', 'Compare');
        Inner.Add('userSecurityId', Format(Target, 0, 4));
        Inner.Add('sourceUserSecurityId', Format(Source, 0, 4));
        Payload.Add('payload', Inner);
        Response := Call(1033, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('requestId', Token);
        Evaluate(RequestId, Token.AsValue().AsText());
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsTrue(HasRole(Target, 'D365 BASIC'), 'The missing set must be added.');
        Assert.IsTrue(HasRole(Target, 'D365 READ'), 'Add-only keeps the extra set.');
        Inner.Add('removeExtra', true);
        Payload.Replace('payload', Inner);
        Response := Call(1033, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('requestId', Token);
        Evaluate(RequestId, Token.AsValue().AsText());
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
        Assert.IsFalse(HasRole(Target, 'D365 READ'), 'removeExtra removes the extra set.');
        Assert.IsTrue(HasRole(Target, 'D365 BASIC'), 'The shared set stays.');
    end;

    /// <summary>Compare of users with the same sets is refused in Icelandic.</summary>
    [Test]
    procedure Scenario_AC05_Compare_NoDifference_Refused_1039()
    var
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Source: Guid;
        Target: Guid;
    begin
        Initialize();
        AssignCspRole();
        Source := NewUser();
        Target := NewUser();
        AssignRole(Source, 'D365 BASIC');
        AssignRole(Target, 'D365 BASIC');
        Inner.Add('action', 'Compare');
        Inner.Add('userSecurityId', Format(Target, 0, 4));
        Inner.Add('sourceUserSecurityId', Format(Source, 0, 4));
        Payload.Add('payload', Inner);
        Response := Call(1039, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'No difference must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains('sömu heimildasamstæður'), 'The error must be in Icelandic. ' + LastResponse);
    end;

    local procedure RelationshipArray(RoleId: Code[20]; Scope: Text; ExplicitApp: Boolean) Result: JsonArray
    var
        AggregatePermissionSet: Record "Aggregate Permission Set";
        Item: JsonObject;
    begin
        AggregatePermissionSet.SetRange("Role ID", RoleId);
        if Scope = 'Tenant' then
            AggregatePermissionSet.SetRange(Scope, AggregatePermissionSet.Scope::Tenant)
        else
            AggregatePermissionSet.SetRange(Scope, AggregatePermissionSet.Scope::System);
        AggregatePermissionSet.FindFirst();
        Item.Add('roleId', RoleId);
        Item.Add('scope', Scope);
        if ExplicitApp then
            Item.Add('appId', Format(AggregatePermissionSet."App ID", 0, 4));
        Result.Add(Item);
    end;

    local procedure AddRelationship(RoleId: Code[20]; RelatedRoleId: Code[20]; RelatedScope: Option System,Tenant; RelationType: Option Include,Exclude)
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        AggregatePermissionSet: Record "Aggregate Permission Set";
    begin
        AggregatePermissionSet.SetRange("Role ID", RelatedRoleId);
        AggregatePermissionSet.SetRange(Scope, RelatedScope);
        AggregatePermissionSet.FindFirst();
        TenantPermissionSetRel."Role ID" := RoleId;
        TenantPermissionSetRel."Related Role ID" := RelatedRoleId;
        TenantPermissionSetRel."Related App ID" := AggregatePermissionSet."App ID";
        TenantPermissionSetRel."Related Scope" := RelatedScope;
        TenantPermissionSetRel.Type := RelationType;
        TenantPermissionSetRel.Insert();
    end;

    local procedure AssertRelationshipCount(RoleId: Code[20]; RelatedRoleId: Code[20]; RelatedScope: Option System,Tenant; RelationType: Option Include,Exclude; Expected: Integer)
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        EmptyGuid: Guid;
    begin
        TenantPermissionSetRel.SetRange("App ID", EmptyGuid);
        TenantPermissionSetRel.SetRange("Role ID", RoleId);
        TenantPermissionSetRel.SetRange("Related Role ID", RelatedRoleId);
        TenantPermissionSetRel.SetRange("Related Scope", RelatedScope);
        TenantPermissionSetRel.SetRange(Type, RelationType);
        Assert.AreEqual(Expected, TenantPermissionSetRel.Count(), 'Only the requested relationship type and scope may change.');
    end;

    local procedure AssignmentRow(UserSid: Guid; RoleId: Code[20]) Result: JsonObject
    begin
        Result.Add('userSecurityId', Format(UserSid, 0, 4));
        Result.Add('roleId', RoleId);
    end;

    local procedure TemplateRequest(TemplateCode: Text; User1: Guid; User2: Guid; User3: Guid) Result: JsonObject
    var
        Inner: JsonObject;
        Users: JsonArray;
    begin
        Users.Add(Format(User1, 0, 4));
        Users.Add(Format(User2, 0, 4));
        Users.Add(Format(User3, 0, 4));
        Inner.Add('action', 'ApplyTemplate');
        Inner.Add('template', TemplateCode);
        Inner.Add('userSecurityIds', Users);
        Result.Add('payload', Inner);
    end;

    /// <summary>CSP#76 AC05: ApplyTemplate with a SUPER line and the elevation fields, applied at T, gives elevated records ending at T + 2 h.</summary>
    [Test]
    procedure Scenario_AC05_Template_Super_TimeBound()
    var
        Elevated: Record "CSP Elevated Access ori";
        Request: JsonObject;
        UserSid: Guid;
    begin
        Initialize();
        AssignCspRole();
        ResetTemplate('XT76-A', 'D365 BASIC');
        AddTemplateLine('XT76-A', 'SUPER');
        UserSid := NewUser();
        Request := TemplateRequest('XT76-A', UserSid, NewUser(), NewUser());
        AddElevationFields(Request);
        ElevationMgt.SetClock(Clock());
        ConfirmStaged(Call(1033, Request));
        ElevationMgt.SetClock(0DT);
        Assert.IsTrue(HasRole(UserSid, 'SUPER'), 'SUPER is granted.');
        Assert.IsTrue(HasRole(UserSid, 'D365 BASIC'), 'The ordinary set is granted.');
        Elevated.SetRange("User Security ID", UserSid);
        Assert.AreEqual(1, Elevated.Count(), 'One elevated record, for SUPER only.');
        Elevated.FindFirst();
        Assert.AreEqual(Clock() + 7200000, Elevated."Expires At", 'Two hours after Apply.');
    end;

    /// <summary>CSP#76 AC06: a mixed ApplyTemplate (ordinary set and SUPER) without the fields is refused as a whole, 1033 and 1039, and nothing is staged.</summary>
    [Test]
    procedure Scenario_AC06_Template_Mixed_NoConsent_Refused()
    begin
        VerifyTemplateRefused(1033, 'reason is required');
        VerifyTemplateRefused(1039, 'er áskilið');
    end;

    /// <summary>CSP#76 AC07: Compare from a SUPER source with the fields, applied at T, gives an elevated record ending at T + 2 h.</summary>
    [Test]
    procedure Scenario_AC07_Compare_Super_TimeBound()
    var
        Elevated: Record "CSP Elevated Access ori";
        Request: JsonObject;
        Source: Guid;
        Target: Guid;
    begin
        Initialize();
        AssignCspRole();
        Source := NewUser();
        Target := NewUser();
        AssignRole(Source, 'SUPER');
        Request := CompareRequest(Target, Source);
        AddElevationFields(Request);
        ElevationMgt.SetClock(Clock());
        ConfirmStaged(Call(1033, Request));
        ElevationMgt.SetClock(0DT);
        Assert.IsTrue(HasRole(Target, 'SUPER'), 'SUPER is granted.');
        Elevated.SetRange("User Security ID", Target);
        Assert.AreEqual(1, Elevated.Count(), 'One elevated record.');
        Elevated.FindFirst();
        Assert.AreEqual(Clock() + 7200000, Elevated."Expires At", 'Two hours after Apply.');
    end;

    /// <summary>CSP#76 AC08: a mixed Compare (ordinary set and SUPER) without the fields is refused as a whole, 1033 and 1039, and nothing is staged.</summary>
    [Test]
    procedure Scenario_AC08_Compare_Mixed_NoConsent_Refused()
    begin
        VerifyCompareRefused(1033, 'reason is required');
        VerifyCompareRefused(1039, 'er áskilið');
    end;

    /// <summary>CSP#212 AC1, AC2, AC5, AC6: Compare that adds SUPER names an elevation value that cannot be read, English.</summary>
    [Test]
    procedure Scenario_212_Compare_WrongValues1033()
    begin
        VerifyCompareWrongValues(1033);
    end;

    /// <summary>CSP#212 AC1, AC2, AC5, AC6: Compare that adds SUPER names an elevation value that cannot be read, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Compare_WrongValues1039()
    begin
        VerifyCompareWrongValues(1039);
    end;

    /// <summary>CSP#212 AC7: Compare still accepts every elevation value that can be read, and stores it, English.</summary>
    [Test]
    procedure Scenario_212_Compare_AcceptedValues1033()
    begin
        VerifyCompareAcceptedValues(1033);
    end;

    /// <summary>CSP#212 AC7: Compare still accepts every elevation value that can be read, and stores it, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Compare_AcceptedValues1039()
    begin
        VerifyCompareAcceptedValues(1039);
    end;

    /// <summary>CSP#212 AC1, AC2: ApplyTemplate with SUPER names an elevation value that cannot be read, English.</summary>
    [Test]
    procedure Scenario_212_Template_WrongValues1033()
    begin
        VerifyTemplateWrongValues(1033);
    end;

    /// <summary>CSP#212 AC1, AC2: ApplyTemplate with SUPER names an elevation value that cannot be read, Icelandic.</summary>
    [Test]
    procedure Scenario_212_Template_WrongValues1039()
    begin
        VerifyTemplateWrongValues(1039);
    end;

    local procedure VerifyTemplateRefused(LanguageId: Integer; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Before: Integer;
    begin
        Initialize();
        AssignCspRole();
        ResetTemplate('XT76-B', 'D365 BASIC');
        AddTemplateLine('XT76-B', 'SUPER');
        Before := Request.Count();
        VerifyRefused(Call(LanguageId, TemplateRequest('XT76-B', NewUser(), NewUser(), NewUser())), ExpectedText);
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    local procedure VerifyCompareRefused(LanguageId: Integer; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Source: Guid;
        Target: Guid;
        Before: Integer;
    begin
        Initialize();
        AssignCspRole();
        Source := NewUser();
        Target := NewUser();
        AssignRole(Source, 'D365 BASIC');
        AssignRole(Source, 'SUPER');
        Before := Request.Count();
        VerifyRefused(Call(LanguageId, CompareRequest(Target, Source)), ExpectedText);
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    local procedure VerifyRefused(Response: JsonObject; ExpectedText: Text)
    var
        Token: JsonToken;
    begin
        Response.Get('code', Token);
        Assert.AreEqual('InvalidParameter', Token.AsValue().AsText(), LastResponse);
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal names the rule. ' + LastResponse);
    end;

    local procedure VerifyCompareWrongValues(LanguageId: Integer)
    var
        Request: JsonObject;
        Value: Text;
    begin
        Initialize();
        AssignCspRole();
        Request := SuperCompareRequest();
        foreach Value in '""|"x"|false|null|{}|[]|'.Split('|') do begin
            SetElevationValue(Request, 'approveAutoRevoke', Value);
            VerifyExactRefusal(LanguageId, Request, StepText(LanguageId, ConsentText(LanguageId)));
        end;
        SetElevationValue(Request, 'approveAutoRevoke', 'true');
        foreach Value in '""|"x"|"1.5"|"99999999999"|99999999999'.Split('|') do begin
            SetElevationValue(Request, 'reminderMinutes', Value);
            VerifyExactRefusal(LanguageId, Request, StepText(LanguageId, ReminderText(LanguageId)));
        end;
        // A whole number outside the limits keeps its own text.
        foreach Value in '-1|10081|"10081"'.Split('|') do begin
            SetElevationValue(Request, 'reminderMinutes', Value);
            VerifyExactRefusal(LanguageId, Request, StepText(LanguageId, ReminderRangeText(LanguageId)));
        end;
    end;

    local procedure VerifyCompareAcceptedValues(LanguageId: Integer)
    begin
        VerifyStoredReminder(LanguageId, 'true', '', 0);
        VerifyStoredReminder(LanguageId, '"true"', '0', 0);
        VerifyStoredReminder(LanguageId, 'true', '10080', 10080);
        VerifyStoredReminder(LanguageId, 'true', '"30"', 30);
        VerifyStoredReminder(LanguageId, 'true', 'null', 0);
        VerifyStoredReminder(LanguageId, 'true', '{}', 0);
        VerifyStoredReminder(LanguageId, 'true', '[]', 0);
    end;

    local procedure VerifyStoredReminder(LanguageId: Integer; Consent: Text; Reminder: Text; Expected: Integer)
    var
        Elevated: Record "CSP Elevated Access ori";
        Request: JsonObject;
        Payload: JsonToken;
        Target: Guid;
    begin
        Initialize();
        AssignCspRole();
        Request := SuperCompareRequest();
        SetElevationValue(Request, 'approveAutoRevoke', Consent);
        SetElevationValue(Request, 'reminderMinutes', Reminder);
        ConfirmStaged(Call(LanguageId, Request));
        Request.Get('payload', Payload);
        Evaluate(Target, ReadMember(Payload.AsObject(), 'userSecurityId'));
        Elevated.SetRange("User Security ID", Target);
        Elevated.FindFirst();
        Assert.AreEqual(Expected, Elevated."Reminder Minutes", 'The stored value of ' + Reminder);
        Assert.IsTrue(Elevated."Auto Revoke Approved", 'The consent is stored.');
    end;

    local procedure VerifyTemplateWrongValues(LanguageId: Integer)
    var
        Request: JsonObject;
    begin
        Initialize();
        AssignCspRole();
        ResetTemplate('XT212', 'SUPER');
        Request := ElevatedTemplateRequest('XT212');
        SetElevationValue(Request, 'approveAutoRevoke', '""');
        VerifyExactRefusal(LanguageId, Request, StepText(LanguageId, ConsentText(LanguageId)));
        SetElevationValue(Request, 'approveAutoRevoke', 'true');
        SetElevationValue(Request, 'reminderMinutes', '""');
        VerifyExactRefusal(LanguageId, Request, StepText(LanguageId, ReminderText(LanguageId)));
    end;

    local procedure SuperCompareRequest() Request: JsonObject
    var
        Source: Guid;
    begin
        Source := NewUser();
        AssignRole(Source, 'SUPER');
        Request := CompareRequest(NewUser(), Source);
        AddElevationFields(Request);
    end;

    local procedure SetElevationValue(var Request: JsonObject; Name: Text; ValueAsJson: Text)
    var
        Inner: JsonObject;
        Token: JsonToken;
    begin
        Request.Get('payload', Token);
        Inner := Token.AsObject();
        SetValue(Inner, Name, ValueAsJson);
        Request.Replace('payload', Inner);
    end;

    local procedure ConsentText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'approveAutoRevoke must be true: the approver also approves the scheduled revoke.', 'approveAutoRevoke verður að vera true: samþykkjandi samþykkir einnig fyrirhugaða afturköllun.'));
    end;

    local procedure ReminderText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'reminderMinutes must be a whole number from 0 to 10080.', 'reminderMinutes verður að vera heiltala frá 0 til 10080.'));
    end;

    local procedure ReminderRangeText(LanguageId: Integer): Text
    begin
        exit(LanguageText(LanguageId, 'reminderMinutes must be between 0 and 10080.', 'reminderMinutes verður að vera á bilinu 0 til 10080.'));
    end;

    local procedure StepText(LanguageId: Integer; Reason: Text): Text
    begin
        exit(LanguageText(LanguageId, 'Step 1 is not valid: ', 'Skref 1 er ekki gilt: ') + Reason);
    end;

    local procedure LanguageText(LanguageId: Integer; English: Text; Icelandic: Text): Text
    begin
        if LanguageId = 1039 then
            exit(Icelandic);
        exit(English);
    end;

    local procedure SetValue(var Target: JsonObject; Name: Text; ValueAsJson: Text)
    var
        Value: JsonToken;
    begin
        // ValueAsJson is JSON, so a test can send text, numbers, null, objects and arrays; empty leaves the key out.
        if Target.Contains(Name) then
            Target.Remove(Name);
        if ValueAsJson = '' then
            exit;
        Value.ReadFrom(ValueAsJson);
        Target.Add(Name, Value);
    end;

    local procedure VerifyExactRefusal(LanguageId: Integer; Payload: JsonObject; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Response: JsonObject;
        Before: Integer;
    begin
        Before := Request.Count();
        Response := Call(LanguageId, Payload);
        Assert.AreEqual('InvalidParameter', ReadMember(Response, 'code'), LastResponse);
        Assert.AreEqual(ExpectedText, ReadMember(Response, 'error'), LastResponse);
        Assert.AreEqual('', ReadMember(Response, 'parameter'), 'The text names the member, parameter stays empty. ' + LastResponse);
        Assert.AreEqual(
            LanguageText(LanguageId, 'Correct the request and repeat the call. Call this type with help for the payload of each change type.', 'Leiðréttu beiðnina og endurtaktu kallið. Kallaðu í þessa gerð með help til að sjá gögn hverrar breytingartegundar.'),
            ReadMember(Response, 'nextStep'), LastResponse);
        Assert.AreEqual(Before, Request.Count(), 'Nothing may be staged.');
    end;

    local procedure ReadMember(Response: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if Response.Get(Name, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    exit(Token.AsValue().AsText());
        exit('');
    end;

    local procedure ConfirmStaged(Response: JsonObject)
    var
        ChangeRequest: Record "CSP Change Request ori";
        Token: JsonToken;
        RequestId: Guid;
        ResultText: Text;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('requestId', Token);
        Evaluate(RequestId, Token.AsValue().AsText());
        // SUPER needs a second person: another user applies the request.
        ChangeRequest.Get(RequestId);
        ChangeRequest."Requested By" := 'CSP OTHER USER';
        ChangeRequest.Modify();
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm should apply: ' + ResultText);
    end;

    local procedure ElevatedTemplateRequest(TemplateCode: Text) Result: JsonObject
    begin
        Result := TemplateRequest(TemplateCode, NewUser(), NewUser(), NewUser());
        AddElevationFields(Result);
    end;

    local procedure AddElevationFields(var Request: JsonObject)
    var
        Inner: JsonObject;
        Token: JsonToken;
    begin
        Request.Get('payload', Token);
        Inner := Token.AsObject();
        Inner.Add('reason', 'CSP#76 test');
        Inner.Add('approveAutoRevoke', true);
        Request.Replace('payload', Inner);
    end;

    local procedure CompareRequest(Target: Guid; Source: Guid) Result: JsonObject
    var
        Inner: JsonObject;
    begin
        Inner.Add('action', 'Compare');
        Inner.Add('userSecurityId', Format(Target, 0, 4));
        Inner.Add('sourceUserSecurityId', Format(Source, 0, 4));
        Result.Add('payload', Inner);
    end;

    local procedure ResetTemplate(TemplateCode: Code[20]; RoleId: Code[20])
    var
        RoleTemplate: Record "CSP Role Template ori";
    begin
        if RoleTemplate.Get(TemplateCode) then
            RoleTemplate.Delete(true);
        CreateTemplate(TemplateCode, RoleId);
    end;

    local procedure Clock(): DateTime
    begin
        exit(CreateDateTime(20260601D, 120000T));
    end;

    local procedure CreateTemplate(TemplateCode: Code[20]; RoleId: Code[20])
    var
        RoleTemplate: Record "CSP Role Template ori";
    begin
        RoleTemplate.Code := TemplateCode;
        RoleTemplate.Description := 'CSP20 test template';
        RoleTemplate.Insert(true);
        AddTemplateLine(TemplateCode, RoleId);
    end;

    local procedure AddTemplateLine(TemplateCode: Code[20]; RoleId: Code[20])
    var
        RoleTemplateLine: Record "CSP Role Template Line ori";
        NextLineNo: Integer;
    begin
        RoleTemplateLine.SetRange("Template Code", TemplateCode);
        if RoleTemplateLine.FindLast() then
            NextLineNo := RoleTemplateLine."Line No.";
        RoleTemplateLine.Init();
        RoleTemplateLine."Template Code" := TemplateCode;
        RoleTemplateLine."Line No." := NextLineNo + 10000;
        RoleTemplateLine.Validate("Role ID", RoleId);
        RoleTemplateLine.Insert(true);
    end;

    local procedure NewUser(): Guid
    var
        User: Record User;
    begin
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPT20' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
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

    local procedure HasRole(UserSid: Guid; RoleId: Code[20]): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", RoleId);
        exit(not AccessControl.IsEmpty());
    end;

    local procedure VerifyPrepare(LanguageId: Integer; ExpectedText: Text)
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
    begin
        AssignCspRole();
        Inner := SetPayload('Create', 'XCSP20-DISP');
        Inner.Add('addPermissions', PermissionArray('Table Data', 18, 'Yes', '', '', '', ''));
        Payload.Add('payload', Inner);
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'A CSP user must be able to prepare. ' + LastResponse);
        Assert.IsTrue(Response.Get('requestStatus', Token), LastResponse);
        Assert.AreEqual('Pending', Token.AsValue().AsText(), 'The status is the contract name in every language. ' + LastResponse);
        Response.Get('confirmUrl', Token);
        Assert.AreNotEqual('', Token.AsValue().AsText(), 'The response must carry the confirmation link.');
        Response.Get('fourEyes', Token);
        Assert.IsFalse(Token.AsValue().AsBoolean(), 'A plain create needs no second person.');
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request must be pending.');
        Assert.IsFalse(TenantSetExists('XCSP20-DISP'), 'Nothing may be applied by the call.');
        Inner := SetPayload('Edit', CspRoleTok);
        Inner.Add('addPermissions', PermissionArray('Table Data', 18, 'Yes', '', '', '', ''));
        Payload.Replace('payload', Inner);
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'A system set edit must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error must be in the call language. ' + LastResponse);
    end;

    local procedure Call(LanguageId: Integer; Payload: JsonObject) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseInStream: InStream;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        RequestText: Text;
        ResponseText: Text;
    begin
        Payload.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.PermissionSets.Prepare", "Message Version ori"::"1.0", 'csp-permsets-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseInStream.ReadText(ResponseText);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    /// <summary>CSP#109: A populated tenant permission set has the same Edit fingerprint in both languages.</summary>
    [Test]
    procedure Scenario_AC09_PermSet_Fingerprint_LanguageStable()
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        TenantPermissionSet: Record "Tenant Permission Set";
        TenantPermission: Record "Tenant Permission";
        Relation: Record "Tenant Permission Set Rel.";
        Applier: Codeunit "CSP PermSet Applier ori";
        RoleId: Code[20];
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
        Sum: BigInteger;
        EmptyGuid: Guid;
    begin
        // Story #109, AC09 | Time: None | Risk: None
        // [GIVEN] An existing target with permission rows and an included-set relationship.
        Initialize();
        RoleId := CopyStr('X' + Format(CreateGuid(), 0, 4), 1, MaxStrLen(RoleId));
        CreateTenantSet(RoleId, Database::Customer);
        AddRelationship(RoleId, 'D365 READ', Relation."Related Scope"::System, Relation.Type::Include);
        Assert.IsTrue(TenantSetExists(RoleId), 'The target set must exist.');
        Assert.AreEqual(1, CountLines(RoleId), 'The target permission count must be nonzero.');
        AssertRelationshipCount(RoleId, 'D365 READ', Relation."Related Scope"::System, Relation.Type::Include, 1);
        TenantPermission.SetRange("App ID", EmptyGuid);
        TenantPermission.SetRange("Role ID", RoleId);
        TenantPermission.FindFirst();
        Sum := TenantPermission."Object ID" + TenantPermission."Object Type" * 7 + TenantPermission."Read Permission" * 11;
        Assert.IsTrue(Sum > 0, 'The seeded permission must produce a nonzero BigInteger sum.');
        TempRequest.SetPayload(SetPayload('Edit', RoleId));
        TempRequest.Insert();
        // [WHEN] Fingerprinting the same populated Edit target in both languages.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        English := Applier.Fingerprint(TempRequest);
        GlobalLanguage(1039);
        Icelandic := Applier.Fingerprint(TempRequest);
        GlobalLanguage(SavedLanguage);
        // [THEN] Existing state, counts and nonzero sum all contribute invariant text.
        Assert.IsTrue(English.Contains('Exists=1;Lines=1;Included=1;'), 'Populated target counts must contribute.');
        Assert.IsTrue(English.Contains('Sum=' + Format(Sum, 0, 9) + ';'), 'The nonzero sum must contribute.');
        Assert.AreEqual(English, Icelandic, 'PermSet fingerprints must be language invariant.');
        Relation.SetRange("App ID", EmptyGuid);
        Relation.SetRange("Role ID", RoleId);
        Relation.DeleteAll();
        TenantPermission.DeleteAll();
        TenantPermissionSet.Get(EmptyGuid, RoleId);
        TenantPermissionSet.Delete();
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        ElevationMgt.SetClock(0DT);
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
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

    local procedure Prepare(Payload: JsonObject): Guid
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        ConfirmUrl: Text;
    begin
        TempRequest.Id := CreateGuid();
        TempRequest.Type := "CSP Change Type ori"::TenantPermissionSet;
        TempRequest.SetPayload(Payload);
        TempRequest.Insert();
        Applier := TempRequest.Type;
        Applier.Validate(TempRequest);
        exit(Mgt.Create("CSP Change Type ori"::TenantPermissionSet, Payload, 'x', ConfirmUrl));
    end;

    local procedure SetPayload(Action: Text; RoleId: Text) Result: JsonObject
    begin
        Result.Add('action', Action);
        Result.Add('roleId', RoleId);
    end;

    local procedure PermissionArray(ObjectType: Text; ObjectId: Integer; ReadValue: Text; InsertValue: Text; ModifyValue: Text; DeleteValue: Text; ExecuteValue: Text) Result: JsonArray
    var
        Item: JsonObject;
    begin
        Item.Add('objectType', ObjectType);
        Item.Add('objectId', ObjectId);
        Item.Add('read', ReadValue);
        Item.Add('insert', InsertValue);
        Item.Add('modify', ModifyValue);
        Item.Add('delete', DeleteValue);
        Item.Add('execute', ExecuteValue);
        Result.Add(Item);
    end;

    local procedure CreateTenantSet(RoleId: Code[20]; TableNo: Integer)
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        EmptyGuid: Guid;
    begin
        TenantPermissionSet."App ID" := EmptyGuid;
        TenantPermissionSet."Role ID" := RoleId;
        TenantPermissionSet.Name := RoleId;
        TenantPermissionSet.Insert();
        AddLine(RoleId, TableNo);
    end;

    /// <summary>Refuses to start when any row of the AC09 role exists (any App ID): unexpected starting data is reported, never deleted.</summary>
    local procedure AssertScopeMissFixtureAbsent()
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
    begin
        TenantPermissionSet.SetRange("Role ID", 'XCSP112-SCOPEMISS');
        Assert.IsTrue(TenantPermissionSet.IsEmpty(), 'Unexpected pre-existing XCSP112-SCOPEMISS tenant permission set; the test does not delete data it did not create.');
        TenantPermission.SetRange("Role ID", 'XCSP112-SCOPEMISS');
        Assert.IsTrue(TenantPermission.IsEmpty(), 'Unexpected pre-existing XCSP112-SCOPEMISS tenant permission lines.');
        TenantPermissionSetRel.SetRange("Role ID", 'XCSP112-SCOPEMISS');
        Assert.IsTrue(TenantPermissionSetRel.IsEmpty(), 'Unexpected pre-existing XCSP112-SCOPEMISS relationships.');
    end;

    /// <summary>Removes the committed AC09 fixture: the test-owned role and, only when this test created it, the D365 BASIC tenant row.</summary>
    local procedure CleanupScopeMissFixture(RemoveBasicRow: Boolean)
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        TenantPermission: Record "Tenant Permission";
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
        EmptyGuid: Guid;
    begin
        TenantPermissionSetRel.SetRange("App ID", EmptyGuid);
        TenantPermissionSetRel.SetRange("Role ID", 'XCSP112-SCOPEMISS');
        TenantPermissionSetRel.DeleteAll();
        TenantPermission.SetRange("App ID", EmptyGuid);
        TenantPermission.SetRange("Role ID", 'XCSP112-SCOPEMISS');
        TenantPermission.DeleteAll();
        TenantPermissionSet.SetRange("App ID", EmptyGuid);
        TenantPermissionSet.SetRange("Role ID", 'XCSP112-SCOPEMISS');
        TenantPermissionSet.DeleteAll();
        if RemoveBasicRow then begin
            TenantPermission.Reset();
            TenantPermission.SetRange("Role ID", 'D365 BASIC');
            TenantPermission.SetRange("App ID", EmptyGuid);
            TenantPermission.DeleteAll();
            TenantPermissionSet.Reset();
            TenantPermissionSet.SetRange("Role ID", 'D365 BASIC');
            TenantPermissionSet.SetRange("App ID", EmptyGuid);
            TenantPermissionSet.DeleteAll();
        end;
        Commit();
    end;

    /// <summary>Test-only guard for fixtures that use a system role ID: never writes to an existing row.</summary>
    local procedure EnsureTenantSet(RoleId: Code[20]; TableNo: Integer)
    begin
        if TenantSetExists(RoleId) then
            exit;
        CreateTenantSet(RoleId, TableNo);
    end;

    local procedure SeedTenantRow(RoleId: Code[20]; RoleName: Text[30])
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        EmptyGuid: Guid;
    begin
        if not TenantPermissionSet.Get(EmptyGuid, RoleId) then begin
            TenantPermissionSet."App ID" := EmptyGuid;
            TenantPermissionSet."Role ID" := RoleId;
            TenantPermissionSet.Name := RoleName;
            TenantPermissionSet.Insert();
        end;
    end;

    local procedure SeedLine(RoleId: Code[20]; TableNo: Integer)
    begin
        if not HasLine(RoleId, TableNo) then
            AddLine(RoleId, TableNo);
    end;

    local procedure AddLine(RoleId: Code[20]; TableNo: Integer)
    var
        TenantPermission: Record "Tenant Permission";
        EmptyGuid: Guid;
    begin
        TenantPermission."App ID" := EmptyGuid;
        TenantPermission."Role ID" := RoleId;
        TenantPermission."Object Type" := TenantPermission."Object Type"::"Table Data";
        TenantPermission."Object ID" := TableNo;
        TenantPermission."Read Permission" := TenantPermission."Read Permission"::Yes;
        TenantPermission."Insert Permission" := TenantPermission."Insert Permission"::" ";
        TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::" ";
        TenantPermission."Delete Permission" := TenantPermission."Delete Permission"::" ";
        TenantPermission."Execute Permission" := TenantPermission."Execute Permission"::" ";
        TenantPermission.Insert();
    end;

    local procedure TenantSetExists(RoleId: Code[20]): Boolean
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        EmptyGuid: Guid;
    begin
        exit(TenantPermissionSet.Get(EmptyGuid, RoleId));
    end;

    local procedure CountLines(RoleId: Code[20]): Integer
    var
        TenantPermission: Record "Tenant Permission";
        EmptyGuid: Guid;
    begin
        TenantPermission.SetRange("App ID", EmptyGuid);
        TenantPermission.SetRange("Role ID", RoleId);
        exit(TenantPermission.Count());
    end;

    local procedure HasLine(RoleId: Code[20]; TableNo: Integer): Boolean
    var
        TenantPermission: Record "Tenant Permission";
        EmptyGuid: Guid;
    begin
        exit(TenantPermission.Get(EmptyGuid, RoleId, TenantPermission."Object Type"::"Table Data", TableNo));
    end;

    local procedure IsIncluded(RoleId: Code[20]; IncludedRoleId: Code[20]): Boolean
    var
        TenantPermissionSetRel: Record "Tenant Permission Set Rel.";
    begin
        TenantPermissionSetRel.SetRange("Role ID", RoleId);
        TenantPermissionSetRel.SetRange("Related Role ID", IncludedRoleId);
        exit(not TenantPermissionSetRel.IsEmpty());
    end;
}

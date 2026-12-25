namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Reflection;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Exercises CSP.EffectivePermissions.Check (CSP#19) through Dispatcher with isolated demo users and tenant permission sets.</summary>
codeunit 98443 "CSP Eff Perm Check Tst ori"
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

    /// <summary>A user without a granting set gets MissingPermission and a CSP.AccessControl.Prepare template. Language 1033.</summary>
    [Test]
    procedure Scenario_AC02_MissingSet_ExplainedWithStagedFix1033()
    begin
        // [SCENARIO] A user without a granting set gets MissingPermission and a CSP.AccessControl.Prepare template.
        Initialize();
        VerifyMissingSet(1033);
    end;

    /// <summary>A user without a granting set gets MissingPermission and a CSP.AccessControl.Prepare template. Language 1039.</summary>
    [Test]
    procedure Scenario_AC02_MissingSet_ExplainedWithStagedFix1039()
    begin
        // [SCENARIO] A user without a granting set gets MissingPermission and a CSP.AccessControl.Prepare template.
        Initialize();
        VerifyMissingSet(1039);
    end;

    /// <summary>An Exclude entry in an assigned set is named as the blocking entry. Language 1033.</summary>
    [Test]
    procedure Scenario_AC02_ExcludeEntry_Named1033()
    begin
        // [SCENARIO] An Exclude entry in an assigned set is named as the blocking entry.
        Initialize();
        VerifyExclude(1033);
    end;

    /// <summary>An Exclude entry in an assigned set is named as the blocking entry. Language 1039.</summary>
    [Test]
    procedure Scenario_AC02_ExcludeEntry_Named1039()
    begin
        // [SCENARIO] An Exclude entry in an assigned set is named as the blocking entry.
        Initialize();
        VerifyExclude(1039);
    end;

    /// <summary>A granting set with a security filter is reported without the filter value. Language 1033.</summary>
    [Test]
    procedure Scenario_AC02_SecurityFilter_ReportedWithoutValue1033()
    begin
        // [SCENARIO] A granting set with a security filter is reported without the filter value.
        Initialize();
        VerifySecurityFilter(1033);
    end;

    /// <summary>A granting set with a security filter is reported without the filter value. Language 1039.</summary>
    [Test]
    procedure Scenario_AC02_SecurityFilter_ReportedWithoutValue1039()
    begin
        // [SCENARIO] A granting set with a security filter is reported without the filter value.
        Initialize();
        VerifySecurityFilter(1039);
    end;

    /// <summary>A granted right is allowed and names its source set. Language 1033.</summary>
    [Test]
    procedure Scenario_AC02_Granted_ReturnsSources1033()
    begin
        // [SCENARIO] A granted right is allowed and names its source set.
        Initialize();
        VerifyGranted(1033);
    end;

    /// <summary>A granted right is allowed and names its source set. Language 1039.</summary>
    [Test]
    procedure Scenario_AC02_Granted_ReturnsSources1039()
    begin
        // [SCENARIO] A granted right is allowed and names its source set.
        Initialize();
        VerifyGranted(1039);
    end;

    /// <summary>A Support/CSP caller with only BIFROST CSP ori gets the Exclude explanation, not a permission error. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_CspOnlyCaller_ExcludeExplained1033()
    begin
        // [SCENARIO] A caller holding BIFROST CSP ori and not SUPER reads the user and the Exclude sources.
        Initialize();
        VerifyCspOnlyCaller(1033);
    end;

    /// <summary>A Support/CSP caller with only BIFROST CSP ori gets the Exclude explanation, not a permission error. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_CspOnlyCaller_ExcludeExplained1039()
    begin
        // [SCENARIO] A caller holding BIFROST CSP ori and not SUPER reads the user and the Exclude sources.
        Initialize();
        VerifyCspOnlyCaller(1039);
    end;

    /// <summary>A SUPER caller without a CSP set passes the gate. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_SuperCaller_Allowed1033()
    begin
        // [SCENARIO] A SUPER caller without a CSP set passes the gate.
        Initialize();
        VerifySuperCaller(1033);
    end;

    /// <summary>A SUPER caller without a CSP set passes the gate. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_SuperCaller_Allowed1039()
    begin
        // [SCENARIO] A SUPER caller without a CSP set passes the gate.
        Initialize();
        VerifySuperCaller(1039);
    end;

    /// <summary>Invalid or missing input is refused with a contract error. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_InvalidInput_Refused1033()
    begin
        // [SCENARIO] Invalid or missing input is refused with a contract error.
        Initialize();
        VerifyInvalid(1033);
    end;

    /// <summary>Invalid or missing input is refused with a contract error. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_InvalidInput_Refused1039()
    begin
        // [SCENARIO] Invalid or missing input is refused with a contract error.
        Initialize();
        VerifyInvalid(1039);
    end;

    /// <summary>A plain user is not shown the type and is refused. Language 1033.</summary>
    [Test]
    procedure Scenario_AC05_NonCsp_HiddenAndRefused1033()
    begin
        // [SCENARIO] A plain user is not shown the type and is refused.
        Initialize();
        VerifyGate(1033);
    end;

    /// <summary>A plain user is not shown the type and is refused. Language 1039.</summary>
    [Test]
    procedure Scenario_AC05_NonCsp_HiddenAndRefused1039()
    begin
        // [SCENARIO] A plain user is not shown the type and is refused.
        Initialize();
        VerifyGate(1039);
    end;

    /// <summary>The contract chapter is published through Help.Implementation.Get. Language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Contract_Published1033()
    begin
        // [SCENARIO] The contract chapter is published through Help.Implementation.Get.
        Initialize();
        VerifyContract(1033);
    end;

    /// <summary>The contract chapter is published through Help.Implementation.Get. Language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Contract_Published1039()
    begin
        // [SCENARIO] The contract chapter is published through Help.Implementation.Get.
        Initialize();
        VerifyContract(1039);
    end;

    /// <summary>CSP#104 AC06. The published data object, with the documented user substitution and no subject, returns Success. Language 1033.</summary>
    [Test]
    procedure Scenario_AC06_EffectivePermissions1033()
    begin
        Initialize();
        VerifyPublishedCheck(1033);
    end;

    /// <summary>CSP#104 AC06. The published data object, with the documented user substitution and no subject, returns Success. Language 1039.</summary>
    [Test]
    procedure Scenario_AC06_EffectivePermissions1039()
    begin
        Initialize();
        VerifyPublishedCheck(1039);
    end;

    /// <summary>CSP#134. The Entitlement reason and ReviewEntitlement fix are explained in English; tokens are invariant.</summary>
    [Test]
    procedure Scenario_CSP134_Entitlement_Explained1033()
    begin
        // [SCENARIO] An entitlement-limited right is explained in the call language.
        Initialize();
        VerifyEntitlement(1033);
    end;

    /// <summary>CSP#134. The Entitlement reason and ReviewEntitlement fix are explained in Icelandic; tokens are invariant.</summary>
    [Test]
    procedure Scenario_CSP134_Entitlement_Explained1039()
    begin
        // [SCENARIO] An entitlement-limited right is explained in the call language.
        Initialize();
        VerifyEntitlement(1039);
    end;

    local procedure VerifyEntitlement(LanguageId: Integer)
    var
        Check: Codeunit "CSP Eff Perm Check ori";
        Response: JsonObject;
        Reasons: JsonArray;
        Fix: JsonObject;
        PreviousLanguage: Integer;
    begin
        // [GIVEN] Synthetic rights: effective None while a source assigns Yes. No entitlement-limited user exists locally.
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        // [WHEN] The production text assembly explains them.
        Check.AddAccessReasons(Reasons, 0, 1, false, false);
        Fix := Check.SuggestedFix(TargetUser, CompanyName(), false, true);
        GlobalLanguage(PreviousLanguage);
        Response.Add('reasons', Reasons);
        Response.WriteTo(LastResponse);
        // [THEN] One Entitlement reason and the ReviewEntitlement fix, each with the exact localized detail.
        Assert.AreEqual(1, Reasons.Count(), LastResponse);
        Assert.IsTrue(HasReason(Response, 'Entitlement', ''), LastResponse);
        AssertReasonDetail(Response, 'Entitlement', Localized(LanguageId,
            'A permission set grants more than the effective right; the licence or entitlement of the user limits it.',
            'Heimildasamstæða veitir meira en virka heimildin; leyfi eða réttindi notandans takmarka hana.'));
        Fix.WriteTo(LastResponse);
        Assert.AreEqual('ReviewEntitlement', TextValue(Fix, 'action'), LastResponse);
        Assert.AreEqual(Localized(LanguageId,
            'Check the licence of the user; a permission set cannot grant more than the entitlement allows.',
            'Athugaðu leyfi notandans; heimildasamstæða getur ekki veitt meira en réttindin leyfa.'), TextValue(Fix, 'detail'), LastResponse);
    end;

    local procedure Localized(LanguageId: Integer; English: Text; Icelandic: Text): Text
    begin
        if LanguageId = 1039 then
            exit(Icelandic);
        exit(English);
    end;

    local procedure AssertReasonDetail(Response: JsonObject; Reason: Text; Expected: Text)
    var
        Token: JsonToken;
        Entry: JsonToken;
    begin
        Response.Get('reasons', Token);
        foreach Entry in Token.AsArray() do
            if TextValue(Entry.AsObject(), 'reason') = Reason then begin
                Assert.AreEqual(Expected, TextValue(Entry.AsObject(), 'detail'), LastResponse);
                exit;
            end;
        Assert.Fail('Missing reason ' + Reason + '. ' + LastResponse);
    end;

    /// <summary>CSP#133: every shared name and alias matches the numeric check in English.</summary>
    [Test]
    procedure Scenario_133_NamesMatchNumbers1033()
    begin
        Initialize();
        VerifyObjectTypeNames(1033);
    end;

    /// <summary>CSP#133: every shared name and alias matches the numeric check in Icelandic.</summary>
    [Test]
    procedure Scenario_133_NamesMatchNumbers1039()
    begin
        Initialize();
        VerifyObjectTypeNames(1039);
    end;

    /// <summary>CSP#133: bad names, numbers and JSON shapes have objectType guidance in English.</summary>
    [Test]
    procedure Scenario_133_InvalidObjectTypes1033()
    begin
        Initialize();
        VerifyInvalidObjectTypes(1033);
    end;

    /// <summary>CSP#133: bad names, numbers and JSON shapes have objectType guidance in Icelandic.</summary>
    [Test]
    procedure Scenario_133_InvalidObjectTypes1039()
    begin
        Initialize();
        VerifyInvalidObjectTypes(1039);
    end;

    local procedure VerifyObjectTypeNames(LanguageId: Integer)
    var
        Names: List of [Text];
        Name: Text;
        ObjectType: Integer;
    begin
        // [GIVEN] The same demo user and object are checked through the public dispatcher.
        Names := 'TableData,Table,Report,Codeunit,XMLport,Page,Query,System,table data,töflugögn,tafla,skýrsla,kóðaeining,síða,fyrirspurn,kerfi'.Split(',');
        foreach Name in Names do begin
            case Name of
                'TableData', 'table data', 'töflugögn': ObjectType := 0;
                'Table', 'tafla': ObjectType := 1;
                'Report', 'skýrsla': ObjectType := 3;
                'Codeunit', 'kóðaeining': ObjectType := 5;
                'XMLport': ObjectType := 6;
                'Page', 'síða': ObjectType := 8;
                'Query', 'fyrirspurn': ObjectType := 9;
                'System', 'kerfi': ObjectType := 10;
            end;
            VerifyObjectTypePair(ObjectType, Name, LanguageId);
        end;
        VerifyObjectTypePair(0, '  tAbLeDaTa  ', LanguageId);
        VerifyObjectTypePair(8, 'pAgE', LanguageId);
        VerifyObjectTypePair(8, ' SÍÐA ', LanguageId);
    end;

    local procedure VerifyObjectTypePair(ObjectType: Integer; Name: Text; LanguageId: Integer)
    var
        Object: Record AllObj;
        Request: JsonObject;
        NumericResponse: JsonObject;
        NamedResponse: JsonObject;
        NumericValue: JsonToken;
        NamedValue: JsonToken;
        NumericText: Text;
        NamedText: Text;
        FieldName: Text;
        Fields: List of [Text];
        ObjectId: Integer;
    begin
        Object.SetRange("Object Type", ObjectType);
        Object.SetFilter("Object ID", '>0');
        if Object.FindFirst() then
            ObjectId := Object."Object ID"
        else
            ObjectId := 2147483647;
        Request := CheckRequest(ObjectId, 'execute');
        Request.Replace('objectType', ObjectType);
        NumericResponse := Call(Request, LanguageId);
        // [WHEN] Only objectType is changed from its number to its shared name.
        Request.Replace('objectType', Name);
        NamedResponse := Call(Request, LanguageId);
        // [THEN] Both calls reach the same object lookup or return the same numeric verdict and diagnosis.
        if Object.IsEmpty() then begin
            AssertFailure(NumericResponse, 'RecordNotFound');
            AssertFailure(NamedResponse, 'RecordNotFound');
            Assert.AreEqual('objectId', TextValue(NamedResponse, 'parameter'), LastResponse);
            exit;
        end;
        AssertSuccess(NumericResponse);
        AssertSuccess(NamedResponse);
        Assert.AreEqual(ObjectType, NumberValue(NamedResponse, 'objectType'), LastResponse);
        NamedResponse.Get('objectType', NamedValue);
        NamedValue.WriteTo(NamedText);
        Assert.AreEqual(Format(ObjectType, 0, 9), NamedText, 'The response must contain a JSON number.');
        Fields := 'objectId,objectName,permission,effectiveRight,allowed,indirectOnly,grantingSources,reasons,partial'.Split(',');
        foreach FieldName in Fields do begin
            Assert.IsTrue(NumericResponse.Get(FieldName, NumericValue), FieldName);
            Assert.IsTrue(NamedResponse.Get(FieldName, NamedValue), FieldName);
            NumericValue.WriteTo(NumericText);
            NamedValue.WriteTo(NamedText);
            Assert.AreEqual(NumericText, NamedText, Name + ': ' + FieldName);
        end;
    end;

    local procedure VerifyInvalidObjectTypes(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Values: JsonArray;
        Value: JsonToken;
        Expected: Text;
        CanonicalName: Text;
        Names: List of [Text];
    begin
        // [GIVEN] A valid request except for objectType.
        Values.ReadFrom('["Unknown","MenuSuite","","   ","0",2,-2,11,2147483647,1.5,true,null,{},[]]');
        foreach Value in Values do begin
            Request := CheckRequest(18, 'read');
            Request.Replace('objectType', Value);
            // [WHEN] An unsupported value is sent through the public dispatcher.
            Response := Call(Request, LanguageId);
            // [THEN] Every refusal keeps the code/parameter and lists all canonical names and numbers.
            AssertFailure(Response, 'InvalidParameterFormat');
            Assert.AreEqual('objectType', TextValue(Response, 'parameter'), LastResponse);
            Expected := TextValue(Response, 'expected');
            Assert.IsTrue(Expected.Contains('0, 1, 3, 5, 6, 7, 8, 9, 10'), LastResponse);
            Names := 'TableData,Table,Report,Codeunit,XMLport,Page,Query,System'.Split(',');
            foreach CanonicalName in Names do
                Assert.IsTrue(Expected.Contains(CanonicalName), LastResponse);
            if LanguageId = 1039 then
                Assert.IsTrue(Expected.StartsWith('Númer hlutategundar'), LastResponse)
            else
                Assert.IsTrue(Expected.StartsWith('An object type number'), LastResponse);
        end;
        // Other parameters retain their original guidance, including combined named-type/invalid-permission input.
        Request := CheckRequest(18, 'approve');
        Request.Replace('objectType', 'TableData');
        Response := Call(Request, LanguageId);
        AssertFailure(Response, 'InvalidParameterFormat');
        Assert.AreEqual('permission', TextValue(Response, 'parameter'), LastResponse);
        Assert.IsFalse(TextValue(Response, 'expected').Contains('TableData'), LastResponse);
        // The existing missing-input behavior and number-only MenuSuite route remain unchanged.
        Request := CheckRequest(18, 'read');
        Request.Remove('objectType');
        AssertFailure(Call(Request, LanguageId), 'MissingParameter');
        Request.Add('objectType', 7);
        Request.Replace('objectId', 2147483647);
        Response := Call(Request, LanguageId);
        AssertFailure(Response, 'RecordNotFound');
        Assert.AreEqual('objectId', TextValue(Response, 'parameter'), LastResponse);
    end;

    local procedure VerifyMissingSet(LanguageId: Integer)
    var
        Changes: Record "CSP Change Request ori";
        Response: JsonObject;
        Fix: JsonObject;
        Token: JsonToken;
        BeforeChanges: Integer;
    begin
        // [GIVEN] The demo user has no set granting Reminder Level (293); the tenant Inherent set grants Customer insert on some tenants.
        BeforeChanges := Changes.Count();
        // [WHEN] Insert on Reminder Level table data is checked.
        Response := Call(CheckRequest(293, 'insert'), LanguageId);
        // [THEN] Not allowed, MissingPermission, and a Prepare template; nothing staged.
        AssertSuccess(Response);
        Assert.IsFalse(BoolValue(Response, 'allowed'), LastResponse);
        Assert.AreEqual('None', TextValue(Response, 'effectiveRight'), LastResponse);
        Assert.IsTrue(HasReason(Response, 'MissingPermission', ''), LastResponse);
        Response.Get('suggestedFix', Token);
        Fix := Token.AsObject();
        Assert.AreEqual('AssignPermissionSet', TextValue(Fix, 'action'), LastResponse);
        Assert.AreEqual('CSP.AccessControl.Prepare', TextValue(Fix, 'messageType'), LastResponse);
        AssertReasonDetail(Response, 'MissingPermission', Localized(LanguageId,
            'No permission set, security group or entitlement assigned to the user in this company grants this right.',
            'Engin heimildasamstæða, öryggishópur eða réttindi sem notandanum er úthlutað í þessu fyrirtæki veitir þessa heimild.'));
        Assert.AreEqual(Localized(LanguageId,
            'Fill roleId with a permission set that grants this right, then send the request; the change is staged and applied on the CSP Change Confirmation page.',
            'Settu í roleId heimildasamstæðu sem veitir þessa heimild og sendu svo beiðnina; breytingin er undirbúin og tekur gildi á síðunni CSP-breytingarstaðfesting.'), TextValue(Fix, 'detail'), LastResponse);
        Assert.AreEqual(BeforeChanges, Changes.Count(), 'The check must not stage a change.');
    end;

    local procedure VerifyExclude(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        PermissionSetRelation: Codeunit "Permission Set Relation";
        NullGuid: Guid;
        ExcludeRoleId: Code[20];
        Response: JsonObject;
    begin
        // [GIVEN] The user's only set includes the demo set (indirect Customer modify) and excludes Customer modify.
        ExcludeRoleId := CreateSet(true, '');
        // Through the System Application API, as the Permission Set page does.
        PermissionSetRelation.AddNewPermissionSetRelation(NullGuid, ExcludeRoleId, 1, NullGuid, RoleId, 1, 0);
        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        AccessControl.DeleteAll();
        AssignRole(TargetUser."User Security ID", ExcludeRoleId, true);
        // [WHEN] Modify on Customer is checked.
        Response := Call(CheckRequest(18, 'modify'), LanguageId);
        // [THEN] The Exclude entry and its set are named as the blocking entry.
        AssertSuccess(Response);
        // Customer modify stays Indirect through an Inherent platform source; the set's grant is removed.
        Assert.IsFalse(BoolValue(Response, 'allowed'), 'The Exclude entry must remove the direct right. ' + CopyStr(LastResponse, StrPos(LastResponse, 'grantingSources'), 400));
        Assert.IsFalse(LastResponse.Contains('"permissionSet":"' + RoleId + '"'), 'The excluded set must not be a granting source. ' + LastResponse);
        Assert.IsTrue(HasReason(Response, 'ExcludeEntry', ExcludeRoleId), LastResponse);
        Assert.IsFalse(HasReason(Response, 'MissingPermission', ''), LastResponse);
        Assert.AreEqual('EditPermissionSet', TextValue(SuggestedFix(Response), 'action'), LastResponse);
        AssertReasonDetail(Response, 'ExcludeEntry', Localized(LanguageId,
            'The permission set has an Exclude entry for this object that removes the right (Yes).',
            'Heimildasamstæðan er með útilokunarfærslu fyrir þennan hlut sem fjarlægir heimildina (Yes).'));
        Assert.AreEqual(Localized(LanguageId,
            'Remove or narrow the Exclude entry in the named permission set on the Permission Set page. Removing the whole set also removes its other rights.',
            'Fjarlægðu eða þrengdu útilokunarfærsluna í tilgreindu heimildasamstæðunni á síðu heimildasamstæðunnar. Ef öll samstæðan er fjarlægð falla aðrar heimildir hennar líka niður.'), TextValue(SuggestedFix(Response), 'detail'), LastResponse);
    end;

    local procedure SuggestedFix(Response: JsonObject): JsonObject
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get('suggestedFix', Token), 'Missing suggestedFix. ' + LastResponse);
        exit(Token.AsObject());
    end;

    local procedure VerifySecurityFilter(LanguageId: Integer)
    var
        FilterRoleId: Code[20];
        Response: JsonObject;
    begin
        // [GIVEN] A second assigned set grants Customer insert with a security filter.
        FilterRoleId := CreateSet(false, 'Customer: No.=CSPT-FILTER');
        AssignRole(TargetUser."User Security ID", FilterRoleId, true);
        // [WHEN] Insert on Customer is checked.
        Response := Call(CheckRequest(18, 'insert'), LanguageId);
        // [THEN] The filter is reported but its value is not returned.
        AssertSuccess(Response);
        Assert.IsTrue(HasReason(Response, 'SecurityFilter', ''), LastResponse);
        AssertReasonDetail(Response, 'SecurityFilter', Localized(LanguageId,
            'A granting permission set limits the records with a security filter. The filter value is not returned; open the permission set to read it.',
            'Heimildasamstæða sem veitir heimildina takmarkar færslurnar með öryggissíu. Gildi síunnar er ekki skilað; opnaðu heimildasamstæðuna til að lesa það.'));
        Assert.IsTrue(LastResponse.Contains('"hasSecurityFilter":true'), LastResponse);
        Assert.IsFalse(LastResponse.Contains('CSPT-FILTER'), 'The filter value must not be returned. ' + LastResponse);
    end;

    local procedure VerifyGranted(LanguageId: Integer)
    var
        Response: JsonObject;
    begin
        // [WHEN] Read on Customer, granted by the demo set, is checked.
        Response := Call(CheckRequest(18, 'read'), LanguageId);
        // [THEN] Allowed, no fix, the demo set is the granting source.
        AssertSuccess(Response);
        Assert.IsTrue(BoolValue(Response, 'allowed'), LastResponse);
        Assert.AreEqual('Yes', TextValue(Response, 'effectiveRight'), LastResponse);
        Assert.IsFalse(Response.Contains('suggestedFix'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('"permissionSet":"' + RoleId + '"'), LastResponse);
    end;

    local procedure VerifySuperCaller(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        Response: JsonObject;
    begin
        // [GIVEN] The caller has no CSP set, only SUPER for all companies.
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'BIFROST CSP ori', 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        // [WHEN] Modify on Customer is checked.
        Response := Call(CheckRequest(18, 'modify'), LanguageId);
        // [THEN] The gate passes and the indirect right is reported.
        AssertSuccess(Response);
        Assert.AreEqual('Indirect', TextValue(Response, 'effectiveRight'), LastResponse);
        Assert.IsTrue(BoolValue(Response, 'indirectOnly'), LastResponse);
        // An Indirect grant that stays Indirect is not an entitlement limit.
        Assert.IsFalse(HasReason(Response, 'Entitlement', ''), LastResponse);
        Assert.AreEqual('AssignPermissionSet', TextValue(SuggestedFix(Response), 'action'), LastResponse);
    end;

    local procedure VerifyCspOnlyCaller(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        PermissionSetRelation: Codeunit "Permission Set Relation";
        NullGuid: Guid;
        ExcludeRoleId: Code[20];
        Request: JsonObject;
        Response: JsonObject;
    begin
        // [GIVEN] The demo user's only set excludes Customer modify.
        ExcludeRoleId := CreateSet(true, '');
        PermissionSetRelation.AddNewPermissionSetRelation(NullGuid, ExcludeRoleId, 1, NullGuid, RoleId, 1, 0);
        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        AccessControl.DeleteAll();
        AssignRole(TargetUser."User Security ID", ExcludeRoleId, true);
        // Native effective rights read committed fixture users, as in the committed Dispatcher path.
        Commit();
        // [GIVEN] The caller holds BIFROST CSP ori and SECURITY (a Support/CSP administrator), not SUPER.
        PermissionsMock.Set('BIFROST CSP ori');
        PermissionsMock.Assign('BIFROST Full ori');
        PermissionsMock.Assign('CSP Setup Test ori');
        PermissionsMock.Assign('CSP User Exec ori');
        // Microsoft's other-user admin check (kept by this type) and its effective-permission reads need SECURITY.
        PermissionsMock.Assign('SECURITY');
        // [WHEN] Modify on Customer is checked in the caller's session (no commit).
        Request := CheckRequest(18, 'modify');
        Request.Replace('objectType', 'TableData');
        Response := Dispatch("Message Type ori"::"CSP.EffectivePermissions.Check", Request, '', LanguageId, true);
        // [THEN] The check completes with the Exclude entry named and every source read.
        AssertSuccess(Response);
        Assert.IsTrue(HasReason(Response, 'ExcludeEntry', ExcludeRoleId), LastResponse);
        Assert.IsFalse(BoolValue(Response, 'partial'), LastResponse);
        Assert.AreEqual('EditPermissionSet', TextValue(SuggestedFix(Response), 'action'), LastResponse);
    end;

    local procedure VerifyInvalid(LanguageId: Integer)
    var
        Request: JsonObject;
        BadType: JsonObject;
    begin
        AssertFailure(Call(CheckRequest(18, 'approve'), LanguageId), 'InvalidParameterFormat');
        BadType := CheckRequest(18, 'read');
        BadType.Replace('objectType', 2);
        AssertFailure(Call(BadType, LanguageId), 'InvalidParameterFormat');
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        AssertFailure(Call(Request, LanguageId), 'MissingParameter');
        AssertFailure(Call(CheckRequest(2000000999, 'read'), LanguageId), 'RecordNotFound');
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
        MessageType := "Message Type ori"::"CSP.EffectivePermissions.Check";
        Assert.IsFalse(MessageType.IsEnabled(), 'Non-CSP user must not see the type.');
        Response := Dispatch("Message Type ori"::"CSP.EffectivePermissions.Check", CheckRequest(18, 'read'), '', LanguageId, true);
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
        Request.Add('messageType', 'CSP.EffectivePermissions.Check');
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, 'CSP.EffectivePermissions.Check', LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(LastResponse.Contains('permission'), 'Help must publish the permission parameter.');
        Assert.IsTrue(LastResponse.Contains('ExcludeEntry'), 'Help must publish the reasons.');
        Assert.IsTrue(LastResponse.Contains('BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)'), 'Help must name every accepted gate assignment.');
        Assert.IsTrue(LastResponse.Contains('MenuSuite (7) is number-only'), 'Help must explain numeric-only MenuSuite.');
        Assert.IsTrue(LastResponse.Contains('TableData, Table, Report, Codeunit, XMLport, Page, Query, System'), 'Help must list canonical names in English in both languages.');
    end;

    local procedure Initialize()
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
        RoleId := CreateSet(false, '');
        AssignRole(TargetUser."User Security ID", RoleId, true);
    end;

    local procedure CreateSet(IsExclude: Boolean; SecurityFilter: Text) NewRoleId: Code[20]
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        TenantPermission: Record "Tenant Permission";
    begin
        NewRoleId := CopyStr('CSPT-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(NewRoleId));
        TenantPermissionSet.Init();
        TenantPermissionSet."Role ID" := NewRoleId;
        TenantPermissionSet.Insert();
        TenantPermission.Init();
        TenantPermission."Role ID" := NewRoleId;
        TenantPermission."Object Type" := TenantPermission."Object Type"::"Table Data";
        TenantPermission."Object ID" := 18;
        TenantPermission."Read Permission" := TenantPermission."Read Permission"::Yes;
        TenantPermission."Insert Permission" := TenantPermission."Insert Permission"::" ";
        TenantPermission."Delete Permission" := TenantPermission."Delete Permission"::" ";
        TenantPermission."Execute Permission" := TenantPermission."Execute Permission"::" ";
        TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::Indirect;
        if IsExclude then begin
            // Customer read is also inherent, so the excluded right is modify.
            TenantPermission.Type := TenantPermission.Type::Exclude;
            TenantPermission."Read Permission" := TenantPermission."Read Permission"::" ";
            TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::Yes;
        end;
        if SecurityFilter <> '' then begin
            TenantPermission."Read Permission" := TenantPermission."Read Permission"::" ";
            TenantPermission."Modify Permission" := TenantPermission."Modify Permission"::" ";
            TenantPermission."Insert Permission" := TenantPermission."Insert Permission"::Yes;
            Evaluate(TenantPermission."Security Filter", SecurityFilter);
        end;
        TenantPermission.Insert();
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

    local procedure CheckRequest(ObjectId: Integer; Permission: Text) Request: JsonObject
    begin
        Request.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Request.Add('objectType', 0);
        Request.Add('objectId', ObjectId);
        Request.Add('permission', Permission);
    end;

    local procedure Call(Request: JsonObject; LanguageId: Integer): JsonObject
    begin
        exit(Dispatch("Message Type ori"::"CSP.EffectivePermissions.Check", Request, '', LanguageId));
    end;

    local procedure HasReason(Response: JsonObject; Reason: Text; PermissionSet: Text): Boolean
    var
        Token: JsonToken;
        Reasons: JsonArray;
        Entry: JsonObject;
        Index: Integer;
    begin
        Response.Get('reasons', Token);
        Reasons := Token.AsArray();
        for Index := 0 to Reasons.Count() - 1 do begin
            Reasons.Get(Index, Token);
            Entry := Token.AsObject();
            if TextValue(Entry, 'reason') = Reason then
                if (PermissionSet = '') or (TextValue(Entry, 'permissionSet') = PermissionSet) then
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

    local procedure VerifyPublishedCheck(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Allowed: JsonToken;
    begin
        Request := PublishedExampleRequest(LanguageId, 0);
        Assert.AreEqual(0, NumberValue(Request, 'objectType'), 'Keep the original numeric example first.');
        Assert.IsTrue(Request.Contains('userName'), LastResponse);
        Assert.AreEqual(18, NumberValue(Request, 'objectId'), LastResponse);
        Assert.AreEqual('insert', TextValue(Request, 'permission'), LastResponse);
        Assert.IsFalse(Request.Contains('subject'), 'The example must not hide the user in subject.');
        Substitute(Request, 'CSP-DEMO', TargetUser."User Name");
        Response := Call(Request, LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(Response.Get('allowed', Allowed), 'Success may report allowed false. ' + LastResponse);
        Assert.IsTrue(Allowed.IsValue(), LastResponse);
        Request := PublishedExampleRequest(LanguageId, 1);
        Assert.AreEqual('TableData', TextValue(Request, 'objectType'), 'The second example must use the shared name.');
        Substitute(Request, 'CSP-DEMO', TargetUser."User Name");
        Response := Call(Request, LanguageId);
        AssertSuccess(Response);
        Assert.AreEqual(0, NumberValue(Response, 'objectType'), LastResponse);
    end;

    local procedure NumberValue(Value: JsonObject; Property: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Property, Token), LastResponse);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure PublishedExampleRequest(LanguageId: Integer; ExampleIndex: Integer) Request: JsonObject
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
        Types.Add('CSP.EffectivePermissions.Check');
        Chapters.Add('examples');
        HelpRequest.Add('messageTypes', Types);
        HelpRequest.Add('chapters', Chapters);
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", HelpRequest, '', LanguageId);
        AssertSuccess(Response);
        Assert.IsTrue(Response.Get('result', ResultToken), LastResponse);
        Assert.IsTrue(ResultToken.AsArray().Get(0, RowToken), LastResponse);
        Assert.IsTrue(RowToken.AsObject().Get('examples', ExamplesToken), LastResponse);
        Assert.IsTrue(ExamplesToken.AsArray().Get(ExampleIndex, ExampleToken), LastResponse);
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
}

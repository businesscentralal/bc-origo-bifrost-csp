namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using Microsoft.Sales.Customer;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>Exercises permission-set reverse lookup through Dispatcher with isolated tenant metadata.</summary>
codeunit 98413 "CSP Permission Find Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        TargetUser: Record User;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        GateSession: Codeunit "CSP Gate Session ori";
        FixtureRoles: List of [Code[20]];
        LastResponse: Text;

    /// <summary>Ranking in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Ranking1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyRanking(1033);
        Cleanup();
    end;

    /// <summary>Ranking in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Ranking1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyRanking(1039);
        Cleanup();
    end;

    /// <summary>IncludePath in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_IncludePath1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyIncludePath(1033);
        Cleanup();
    end;

    /// <summary>IncludePath in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_IncludePath1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyIncludePath(1039);
        Cleanup();
    end;

    /// <summary>Wildcard in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Wildcard1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyWildcard(1033);
        Cleanup();
    end;

    /// <summary>Wildcard in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Wildcard1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyWildcard(1039);
        Cleanup();
    end;

    /// <summary>Exclusion in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Exclusion1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyExclusion(1033);
        Cleanup();
    end;

    /// <summary>Exclusion in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Exclusion1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyExclusion(1039);
        Cleanup();
    end;

    /// <summary>MultiplePermissions in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_MultiplePermissions1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyMultiplePermissions(1033);
        Cleanup();
    end;

    /// <summary>MultiplePermissions in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_MultiplePermissions1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyMultiplePermissions(1039);
        Cleanup();
    end;

    /// <summary>Paging in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Paging1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyPaging(1033);
        Cleanup();
    end;

    /// <summary>Paging in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Paging1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyPaging(1039);
        Cleanup();
    end;

    /// <summary>ObjectName in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_ObjectName1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyObjectName(1033);
        Cleanup();
    end;

    /// <summary>ObjectName in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_ObjectName1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyObjectName(1039);
        Cleanup();
    end;

    /// <summary>ErrorParsing in language 1033.</summary>
    [Test]
    procedure Scenario_AC02_ErrorParsing1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyErrorParsing(1033);
        Cleanup();
    end;

    /// <summary>ErrorParsing in language 1039.</summary>
    [Test]
    procedure Scenario_AC02_ErrorParsing1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyErrorParsing(1039);
        Cleanup();
    end;

    /// <summary>The Icelandic insert right gives the same answer as the English one, in language 1033.</summary>
    [Test]
    procedure Scenario_127_InsertRight1033()
    begin
        // [SCENARIO CSP#127] The Icelandic insert right gives the same answer as the English one.
        Initialize();
        VerifyInsertRight(1033);
        Cleanup();
    end;

    /// <summary>The Icelandic insert right gives the same answer as the English one, in language 1039.</summary>
    [Test]
    procedure Scenario_127_InsertRight1039()
    begin
        // [SCENARIO CSP#127] The Icelandic insert right gives the same answer as the English one.
        Initialize();
        VerifyInsertRight(1039);
        Cleanup();
    end;

    /// <summary>Every right, a list of rights, letter case and a final full stop are read, in language 1033.</summary>
    [Test]
    procedure Scenario_127_RightWords1033()
    begin
        // [SCENARIO CSP#127] Every right, a list of rights, letter case and a final full stop are read.
        Initialize();
        VerifyRightWords(1033);
        Cleanup();
    end;

    /// <summary>Every right, a list of rights, letter case and a final full stop are read, in language 1039.</summary>
    [Test]
    procedure Scenario_127_RightWords1039()
    begin
        // [SCENARIO CSP#127] Every right, a list of rights, letter case and a final full stop are read.
        Initialize();
        VerifyRightWords(1039);
        Cleanup();
    end;

    /// <summary>A text with an unknown right is refused, in language 1033.</summary>
    [Test]
    procedure Scenario_127_UnknownRight1033()
    begin
        // [SCENARIO CSP#127] A text with an unknown right is refused.
        Initialize();
        VerifyUnknownRight(1033);
        Cleanup();
    end;

    /// <summary>A text with an unknown right is refused, in language 1039.</summary>
    [Test]
    procedure Scenario_127_UnknownRight1039()
    begin
        // [SCENARIO CSP#127] A text with an unknown right is refused.
        Initialize();
        VerifyUnknownRight(1039);
        Cleanup();
    end;

    /// <summary>InvalidInput in language 1033.</summary>
    [Test]
    procedure Scenario_AC02_InvalidInput1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyInvalidInput(1033);
        Cleanup();
    end;

    /// <summary>InvalidInput in language 1039.</summary>
    [Test]
    procedure Scenario_AC02_InvalidInput1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyInvalidInput(1039);
        Cleanup();
    end;

    /// <summary>A missing selector or permission is reported as missing in language 1033.</summary>
    [Test]
    procedure Scenario_165_MissingInput1033()
    begin
        // [SCENARIO CSP#165] A parameter that is not sent is reported as missing, not as invalid.
        Initialize();
        VerifyMissingInput(1033);
        Cleanup();
    end;

    /// <summary>A missing selector or permission is reported as missing in language 1039.</summary>
    [Test]
    procedure Scenario_165_MissingInput1039()
    begin
        // [SCENARIO CSP#165] A parameter that is not sent is reported as missing, not as invalid.
        Initialize();
        VerifyMissingInput(1039);
        Cleanup();
    end;

    /// <summary>Indirect in language 1033.</summary>
    [Test]
    procedure Scenario_AC04_Indirect1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyIndirect(1033);
        Cleanup();
    end;

    /// <summary>Indirect in language 1039.</summary>
    [Test]
    procedure Scenario_AC04_Indirect1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyIndirect(1039);
        Cleanup();
    end;

    /// <summary>Gate in language 1033.</summary>
    [Test]
    procedure Scenario_AC05_Gate1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyGate(1033);
        Cleanup();
    end;

    /// <summary>Gate in language 1039.</summary>
    [Test]
    procedure Scenario_AC05_Gate1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyGate(1039);
        Cleanup();
    end;

    /// <summary>Contract in language 1033.</summary>
    [Test]
    procedure Scenario_AC05_Contract1033()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyContract(1033);
        Cleanup();
    end;

    /// <summary>Contract in language 1039.</summary>
    [Test]
    procedure Scenario_AC05_Contract1039()
    begin
        // [SCENARIO] Isolated permission metadata is read through the production Dispatcher route.
        Initialize();
        VerifyContract(1039);
        Cleanup();
    end;

    /// <summary>Unfiltered lookup retains narrow grants and places SUPER last in language 1033.</summary>
    [Test]
    procedure Scenario_AC01_Unfiltered1033()
    begin
        // [SCENARIO] The default lookup scans only relevant permission trees and returns the broad-set warning.
        Initialize();
        VerifyUnfiltered(1033);
        Cleanup();
    end;

    /// <summary>Unfiltered lookup retains narrow grants and places SUPER last in language 1039.</summary>
    [Test]
    procedure Scenario_AC01_Unfiltered1039()
    begin
        // [SCENARIO] The default lookup scans only relevant permission trees and returns the broad-set warning.
        Initialize();
        VerifyUnfiltered(1039);
        Cleanup();
    end;

    /// <summary>Per-user diagnosis, assigned marking and proposal in language 1033.</summary>
    [Test]
    procedure Scenario_AC03_UserDiagnosis1033()
    begin
        // [SCENARIO] AC3 runs through Dispatcher and reuses the shared CSP.EffectivePermissions.Check diagnosis.
        Initialize();
        VerifyUserDiagnosis(1033);
        Cleanup();
    end;

    /// <summary>Per-user diagnosis, assigned marking and proposal in language 1039.</summary>
    [Test]
    procedure Scenario_AC03_UserDiagnosis1039()
    begin
        // [SCENARIO] AC3 runs through Dispatcher and reuses the shared CSP.EffectivePermissions.Check diagnosis.
        Initialize();
        VerifyUserDiagnosis(1039);
        Cleanup();
    end;

    /// <summary>Unknown user or company and company without user are refused in language 1033.</summary>
    [Test]
    procedure Scenario_AC03_UserInvalid1033()
    begin
        // [SCENARIO] AC3 runs through Dispatcher and reuses the shared CSP.EffectivePermissions.Check diagnosis.
        Initialize();
        VerifyUserInvalid(1033);
        Cleanup();
    end;

    /// <summary>Unknown user or company and company without user are refused in language 1039.</summary>
    [Test]
    procedure Scenario_AC03_UserInvalid1039()
    begin
        // [SCENARIO] AC3 runs through Dispatcher and reuses the shared CSP.EffectivePermissions.Check diagnosis.
        Initialize();
        VerifyUserInvalid(1039);
        Cleanup();
    end;

    /// <summary>Issue 206: the help names each answered field at its path, without a user and with granted and missing access. Language 1033.</summary>
    [Test]
    procedure Scenario_206_HelpMatches1033()
    begin
        // [SCENARIO] The help chapter and the answers are compared through the production Dispatcher route.
        Initialize();
        VerifyHelpMatches(1033);
        Cleanup();
    end;

    /// <summary>Issue 206: the help names each answered field at its path, without a user and with granted and missing access. Language 1039.</summary>
    [Test]
    procedure Scenario_206_HelpMatches1039()
    begin
        // [SCENARIO] The help chapter and the answers are compared through the production Dispatcher route.
        Initialize();
        VerifyHelpMatches(1039);
        Cleanup();
    end;

    local procedure VerifyUnfiltered(LanguageId: Integer)
    var
        RoleId: Code[20];
        Request: JsonObject;
        Response: JsonObject;
        Entries: JsonArray;
        SuperCandidate: JsonObject;
        Total: Integer;
    begin
        RoleId := NewRole('N');
        Grant(RoleId, 98408, 1, 0, 0, false);
        Request := RequestFor('read');
        Request.Remove('scope');
        Response := Call(Request, LanguageId);
        Entries := ArrayValue(Response, 'permissionSets');
        Assert.IsTrue(IndexOfRole(Entries, RoleId) >= 0, 'Narrow fixture occurs on the first default page.');
        Total := IntegerValue(Response, 'totalCount');
        if Total > 100 then begin
            Request.Add('skip', Total - 100);
            Response := Call(Request, LanguageId);
            Entries := ArrayValue(Response, 'permissionSets');
        end;
        SuperCandidate := FindRole(Entries, 'SUPER');
        Assert.IsTrue(BooleanValue(SuperCandidate, 'broad'), 'SUPER is explicitly flagged.');
        Assert.AreEqual(Entries.Count() - 1, IndexOfRole(Entries, 'SUPER'), 'SUPER is the final broad candidate.');
    end;

    local procedure VerifyRanking(LanguageId: Integer)
    var
        Narrow: Code[20];
        Wide: Code[20];
        Extra: Code[20];
        Response: JsonObject;
        Entries: JsonArray;
    begin
        Narrow := NewRole('N');
        Wide := NewRole('W');
        Extra := NewRole('E');
        Grant(Narrow, 98408, 1, 0, 0, false);
        Grant(Wide, 98408, 1, 0, 0, false);
        Grant(Wide, 18, 1, 0, 0, false);
        Grant(Extra, 98408, 1, 1, 0, false);
        Response := Call(RequestFor('read'), LanguageId);
        Entries := ArrayValue(Response, 'permissionSets');
        Assert.IsTrue(IndexOfRole(Entries, Narrow) < IndexOfRole(Entries, Wide), 'Narrower object set must precede broader set.');
        Assert.IsTrue(IndexOfRole(Entries, Wide) < IndexOfRole(Entries, Extra), 'Exact requested rights precede excess rights.');
        Assert.AreEqual(1, IntegerValue(FindRole(Entries, Narrow), 'objectCount'), 'One explicitly granted object.');
    end;

    local procedure VerifyIncludePath(LanguageId: Integer)
    var
        Root: Code[20];
        Leaf: Code[20];
        Response: JsonObject;
        Candidate: JsonObject;
        Entry: JsonObject;
        Entries: JsonArray;
        Path: JsonArray;
        Token: JsonToken;
    begin
        Root := NewRole('R');
        Leaf := NewRole('L');
        Grant(Leaf, 98408, 1, 0, 0, false);
        Relate(Root, Leaf, false);
        Response := Call(RequestFor('read'), LanguageId);
        Candidate := FindRole(ArrayValue(Response, 'permissionSets'), Root);
        Entries := ArrayValue(Candidate, 'grantingEntries');
        Entries.Get(0, Token);
        Entry := Token.AsObject();
        Path := ArrayValue(Entry, 'path');
        Assert.AreEqual(2, Path.Count(), 'Include path has root and granting leaf.');
        Path.Get(0, Token);
        Assert.AreEqual(Root, TextValue(Token.AsObject(), 'roleId'), 'Root is first.');
        Path.Get(1, Token);
        Assert.AreEqual(Leaf, TextValue(Token.AsObject(), 'roleId'), 'Leaf is last.');
    end;

    local procedure VerifyWildcard(LanguageId: Integer)
    var
        RoleId: Code[20];
        Response: JsonObject;
        Candidate: JsonObject;
        Entries: JsonArray;
        Token: JsonToken;
    begin
        RoleId := NewRole('A');
        Grant(RoleId, 0, 1, 0, 0, false);
        Response := Call(RequestFor('read'), LanguageId);
        Candidate := FindRole(ArrayValue(Response, 'permissionSets'), RoleId);
        Assert.IsTrue(IntegerValue(Candidate, 'objectCount') > 1, 'Wildcard counts more than a single object.');
        Entries := ArrayValue(Candidate, 'grantingEntries');
        Entries.Get(0, Token);
        Assert.IsTrue(BooleanValue(Token.AsObject(), 'wildcard'), 'Wildcard source is identified.');
    end;

    local procedure VerifyExclusion(LanguageId: Integer)
    var
        Root: Code[20];
        Leaf: Code[20];
        Response: JsonObject;
        Candidate: JsonObject;
    begin
        Root := NewRole('X');
        Leaf := NewRole('L');
        Grant(Leaf, 98408, 1, 0, 0, false);
        Relate(Root, Leaf, false);
        Grant(Root, 98408, 1, 0, 0, true);
        Response := Call(RequestFor('read'), LanguageId);
        Candidate := FindRole(ArrayValue(Response, 'permissionSets'), Root);
        Assert.IsTrue(BooleanValue(Candidate, 'excluded'), 'Native expanded exclusion blocks the raw include grant.');
    end;

    local procedure VerifyMultiplePermissions(LanguageId: Integer)
    var
        ReadOnly: Code[20];
        Both: Code[20];
        Response: JsonObject;
        Entries: JsonArray;
    begin
        ReadOnly := NewRole('R');
        Both := NewRole('B');
        Grant(ReadOnly, 98408, 1, 0, 0, false);
        Grant(Both, 98408, 1, 1, 0, false);
        Response := Call(RequestFor('read,insert'), LanguageId);
        Entries := ArrayValue(Response, 'permissionSets');
        Assert.IsTrue(IndexOfRole(Entries, Both) >= 0, 'All requested operations are covered.');
        Assert.AreEqual(-1, IndexOfRole(Entries, ReadOnly), 'Missing insert is not mislabeled as an exclusion.');
    end;

    local procedure VerifyIndirect(LanguageId: Integer)
    var
        RoleId: Code[20];
        Response: JsonObject;
        Candidate: JsonObject;
    begin
        RoleId := NewRole('I');
        Grant(RoleId, 98408, 0, 0, 2, false);
        Response := Call(RequestFor('modify'), LanguageId);
        Assert.AreEqual(-1, IndexOfRole(ArrayValue(Response, 'permissionSets'), RoleId), 'Indirect is not a direct grant.');
        Candidate := FindRole(ArrayValue(Response, 'indirectPermissionSets'), RoleId);
        Assert.IsTrue(BooleanValue(Candidate, 'indirectOnly'), 'Indirect-only is explicit.');
    end;

    local procedure VerifyPaging(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        FirstRole: Text;
        Entries: JsonArray;
        Token: JsonToken;
    begin
        Grant(NewRole('A'), 98408, 1, 0, 0, false);
        Grant(NewRole('B'), 98408, 1, 0, 0, false);
        Request := RequestFor('read');
        Request.Replace('take', 1);
        Response := Call(Request, LanguageId);
        Assert.AreEqual(1, IntegerValue(Response, 'count'), 'One candidate per page.');
        Assert.IsTrue(BooleanValue(Response, 'hasMore'), 'A continuation exists.');
        Entries := ArrayValue(Response, 'permissionSets');
        Entries.Get(0, Token);
        FirstRole := TextValue(Token.AsObject(), 'roleId');
        Request.Add('skip', 1);
        Response := Call(Request, LanguageId);
        Entries := ArrayValue(Response, 'permissionSets');
        Entries.Get(0, Token);
        Assert.AreNotEqual(FirstRole, TextValue(Token.AsObject(), 'roleId'), 'Second page advances.');
        Request.Replace('skip', 1000000);
        Response := Call(Request, LanguageId);
        Assert.AreEqual(0, IntegerValue(Response, 'count'), 'Final page is empty.');
        Assert.IsFalse(BooleanValue(Response, 'hasMore'), 'Final page has no continuation.');
    end;

    local procedure VerifyObjectName(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
    begin
        Grant(NewRole('N'), 98408, 1, 0, 0, false);
        Request := RequestFor('read');
        Request.Remove('objectId');
        Request.Add('objectName', 'CSP Test Target Tst ori');
        Response := Call(Request, LanguageId);
        Response.Get('parsed', Token);
        Assert.AreEqual(98408, IntegerValue(Token.AsObject(), 'objectId'), 'Exact name resolves to the test table.');
    end;

    local procedure VerifyErrorParsing(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        TypeName: Text;
        Types: List of [Text];
        Ids: List of [Integer];
        Index: Integer;
        ErrorText: Text;
    begin
        Types.Add('TableData');
        Types.Add('Table');
        Types.Add('Page');
        Types.Add('Report');
        Types.Add('Codeunit');
        Ids.Add(18);
        Ids.Add(18);
        Ids.Add(22);
        Ids.Add(101);
        Ids.Add(Codeunit::"CSP Permission Find Impl ori");
        for Index := 1 to Types.Count() do begin
            TypeName := Types.Get(Index);
            if LanguageId = 1033 then
                ErrorText := 'You do not have the following permissions on ' + TypeName + ' ' + Format(Ids.Get(Index), 0, 9) + ' Demo: Execute'
            else
                ErrorText := 'Þú hefur ekki eftirfarandi heimildir fyrir ' + TypeName + ' ' + Format(Ids.Get(Index), 0, 9) + ' Sýnigögn: Keyra';
            if Index = 1 then
                if LanguageId = 1033 then
                    ErrorText := ErrorText.Replace('Execute', 'Read')
                else
                    ErrorText := ErrorText.Replace('Keyra', 'Lesa');
            Clear(Request);
            Request.Add('errorText', ErrorText);
            Request.Add('scope', 'tenant');
            Response := Call(Request, LanguageId);
            Response.Get('parsed', Token);
            Assert.AreEqual(TypeName, TextValue(Token.AsObject(), 'objectType'), 'Error type is canonical.');
            Assert.AreEqual(Ids.Get(Index), IntegerValue(Token.AsObject(), 'objectId'), 'Error object ID is preserved.');
        end;
    end;

    local procedure VerifyInsertRight(LanguageId: Integer)
    var
        Expected: JsonObject;
        RoleId: Code[20];
        ErrorText: Text;
        IcelandicTexts: List of [Text];
    begin
        // [GIVEN] A tenant permission set that grants insert on Customer
        RoleId := NewRole('INS');
        Grant(RoleId, Database::Customer, 0, 1, 0, false);
        // [WHEN] The English error text is parsed
        Expected := ParseText('You do not have the following permissions on TableData 18 Customer: Insert', LanguageId);
        AssertRights(Expected, '["insert"]', 'Insert');
        Assert.IsTrue(IndexOfRole(ArrayValue(Expected, 'permissionSets'), RoleId) >= 0, 'The seeded permission set is a candidate.');
        // [THEN] The Icelandic texts give the same object, rights and candidates
        IcelandicTexts.Add('Þú hefur ekki eftirfarandi heimildir fyrir TableData 18 Viðskiptamaður: Setja inn');
        IcelandicTexts.Add('Þú hefur ekki eftirfarandi heimildir fyrir Töflugögn 18 Viðskiptamaður: Setja inn');
        foreach ErrorText in IcelandicTexts do
            AssertSameAnswer(Expected, ParseText(ErrorText, LanguageId), ErrorText);
    end;

    local procedure VerifyRightWords(LanguageId: Integer)
    begin
        // [THEN] Each Icelandic word maps to its own right
        AssertRightWords('TableData 18 Viðskiptamaður: Lesa', '["read"]', LanguageId);
        AssertRightWords('TableData 18 Viðskiptamaður: Breyta', '["modify"]', LanguageId);
        AssertRightWords('TableData 18 Viðskiptamaður: Eyða', '["delete"]', LanguageId);
        AssertRightWords('TableData 18 Viðskiptamaður: Keyra', '["execute"]', LanguageId);
        AssertRightWords('TableData 18 Viðskiptamaður: Bæta við', '["insert"]', LanguageId);
        AssertRightWords('TableData 18 Viðskiptamaður: Innsetning', '["insert"]', LanguageId);
        // [THEN] A list gives every right
        AssertRightWords('TableData 18 Viðskiptamaður: Lesa, Setja inn', '["read","insert"]', LanguageId);
        AssertRightWords('Töflugögn 18 Viðskiptamaður: Setja inn, Breyta, Eyða.', '["insert","modify","delete"]', LanguageId);
        // [THEN] Letter case and a final full stop do not matter
        AssertRightWords('TableData 18 Viðskiptamaður: Setja inn.', '["insert"]', LanguageId);
        AssertRightWords('TABLEDATA 18 VIÐSKIPTAMAÐUR: SETJA INN', '["insert"]', LanguageId);
        AssertRightWords('töflugögn 18 viðskiptamaður: setja inn.', '["insert"]', LanguageId);
        AssertRightWords('TÖFLUGÖGN 18 VIÐSKIPTAMAÐUR: LESA, SETJA INN.', '["read","insert"]', LanguageId);
        AssertRightWords('TableData 18 Customer: INSERT.', '["insert"]', LanguageId);
    end;

    local procedure VerifyUnknownRight(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        ErrorText: Text;
        UnknownTexts: List of [Text];
    begin
        UnknownTexts.Add('TableData 18 Viðskiptamaður: Dansa');
        UnknownTexts.Add('TableData 18 Viðskiptamaður: Setja');
        UnknownTexts.Add('TableData 18 Viðskiptamaður: Setja inn, Dansa');
        UnknownTexts.Add('TableData 18 Viðskiptamaður: Setja inn,');
        UnknownTexts.Add('TableData 18 Viðskiptamaður:');
        foreach ErrorText in UnknownTexts do begin
            Clear(Request);
            Request.Add('errorText', ErrorText);
            Response := Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId);
            Assert.AreEqual('InvalidParameter', TextValue(Response, 'code'), 'An unknown right is refused: ' + ErrorText);
            Assert.AreEqual('errorText', TextValue(Response, 'parameter'), 'The refusal names errorText: ' + ErrorText);
        end;
    end;

    local procedure ParseText(ErrorText: Text; LanguageId: Integer): JsonObject
    var
        Request: JsonObject;
    begin
        Request.Add('errorText', ErrorText);
        Request.Add('scope', 'tenant');
        Request.Add('take', 100);
        exit(Call(Request, LanguageId));
    end;

    local procedure AssertRightWords(ErrorText: Text; ExpectedRights: Text; LanguageId: Integer)
    begin
        AssertRights(ParseText(ErrorText, LanguageId), ExpectedRights, ErrorText);
    end;

    local procedure AssertRights(Response: JsonObject; ExpectedRights: Text; ErrorText: Text)
    var
        Parsed: JsonToken;
        ActualRights: Text;
    begin
        Response.Get('parsed', Parsed);
        Assert.AreEqual('TableData', TextValue(Parsed.AsObject(), 'objectType'), 'Object type: ' + ErrorText);
        Assert.AreEqual(18, IntegerValue(Parsed.AsObject(), 'objectId'), 'Object ID: ' + ErrorText);
        Assert.AreEqual('Customer', TextValue(Parsed.AsObject(), 'objectName'), 'Object name: ' + ErrorText);
        ArrayValue(Parsed.AsObject(), 'permissions').WriteTo(ActualRights);
        Assert.AreEqual(ExpectedRights, ActualRights, 'Rights: ' + ErrorText);
    end;

    local procedure AssertSameAnswer(Expected: JsonObject; Actual: JsonObject; ErrorText: Text)
    var
        ActualPart: JsonToken;
        ExpectedPart: JsonToken;
        ActualText: Text;
        ExpectedText: Text;
        Name: Text;
        Names: List of [Text];
    begin
        Names.Add('parsed');
        Names.Add('permissionSets');
        Names.Add('indirectPermissionSets');
        foreach Name in Names do begin
            Assert.IsTrue(Expected.Get(Name, ExpectedPart) and Actual.Get(Name, ActualPart), 'Missing ' + Name + ': ' + ErrorText);
            ExpectedPart.WriteTo(ExpectedText);
            ActualPart.WriteTo(ActualText);
            Assert.AreEqual(ExpectedText, ActualText, 'Same ' + Name + ' as the English text: ' + ErrorText);
        end;
    end;

    local procedure VerifyInvalidInput(LanguageId: Integer)
    var
        Request: JsonObject;
        InvalidRequests: List of [Text];
        Serialized: Text;
    begin
        InvalidRequests.Add('{"objectType":"TableData","objectName":"XPF No Such Object","permission":"read"}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"objectName":"Customer","permission":"read"}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":[["read"]]}');
        InvalidRequests.Add('{"errorText":"garbage"}');
        InvalidRequests.Add('{"errorText":"TableData 18 Customer: Read","objectId":18}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":0,"permission":"read"}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":"dance"}');
        InvalidRequests.Add('{"objectType":"Page","objectId":22,"permission":"read"}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":[]}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":null}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":""}');
        InvalidRequests.Add('{"objectType":null,"objectId":18,"permission":"read"}');
        InvalidRequests.Add('{"objectType":"","objectId":18,"permission":"read"}');
        InvalidRequests.Add('{"errorText":"TableData 18 Customer: Read","permission":"read"}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":"18","permission":"read"}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":"read","take":0}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":"read","take":101}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":"read","skip":-1}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":"read","skip":1000001}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":"read","scope":"unknown"}');
        InvalidRequests.Add('{"objectType":"TableData","objectId":18,"permission":"read","appId":"invalid"}');
        foreach Serialized in InvalidRequests do begin
            Request.ReadFrom(Serialized);
            Assert.AreEqual('InvalidParameter', TextValue(Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId), 'code'), 'Invalid request must be refused: ' + Serialized);
        end;
    end;

    local procedure VerifyMissingInput(LanguageId: Integer)
    begin
        // [WHEN] objectType, the object or permission is not sent [THEN] The first missing one is named.
        AssertMissing('{}', 'objectType', 'TableData', LanguageId);
        AssertMissing('{"objectId":18,"permission":"read"}', 'objectType', 'TableData', LanguageId);
        AssertMissing('{"objectType":"TableData"}', 'objectId/objectName', 'objectName', LanguageId);
        AssertMissing('{"objectType":"TableData","permission":"read"}', 'objectId/objectName', 'objectName', LanguageId);
        AssertMissing('{"objectType":"TableData","objectId":18}', 'permission', 'execute', LanguageId);
        AssertMissing('{"objectType":"TableData","objectName":"Customer"}', 'permission', 'execute', LanguageId);
        AssertMissing('{"objectType":"Page","objectId":22}', 'permission', 'execute', LanguageId);
    end;

    local procedure AssertMissing(Serialized: Text; ParameterName: Text; ExpectedToken: Text; LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        ErrorText: Text;
    begin
        Request.ReadFrom(Serialized);
        Response := Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId);
        Assert.AreEqual('MissingParameter', TextValue(Response, 'code'), 'A value that is not sent is missing: ' + Serialized);
        Assert.AreEqual(ParameterName, TextValue(Response, 'parameter'), 'The missing parameter is named: ' + Serialized);
        ErrorText := TextValue(Response, 'error');
        if LanguageId = 1039 then
            Assert.AreEqual('Færibreytuna ' + ParameterName + ' vantar. Hún er áskilin án errorText.', ErrorText, 'The error is Icelandic.')
        else
            Assert.AreEqual('The parameter ' + ParameterName + ' is missing. It is required without errorText.', ErrorText, 'The error is English.');
        Assert.IsTrue(TextValue(Response, 'expected').Contains(ExpectedToken), 'expected lists the accepted values: ' + LastResponse);
        Assert.IsTrue(TextValue(Response, 'nextStep').Contains(ParameterName), 'nextStep names the parameter to send: ' + LastResponse);
    end;

    local procedure VerifyGate(LanguageId: Integer)
    var
        TestUser: Record User;
        AccessControl: Record "Access Control";
        Response: JsonObject;
        TypeImpl: Interface "Msg Interface ori";
        AppId: Guid;
    begin
        TestUser."User Security ID" := CreateGuid();
        TestUser."User Name" := CopyStr('XPF' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(TestUser."User Name"));
        TestUser.State := TestUser.State::Disabled;
        TestUser.Insert();
        GateSession.Set(TestUser."User Security ID");
        TypeImpl := "Message Type ori"::"CSP.PermissionSets.Find";
        Assert.IsFalse(TypeImpl.IsEnabled(), 'Plain user cannot discover the type.');
        Response := Dispatch("Message Type ori"::"CSP.PermissionSets.Find", RequestFor('read'), LanguageId);
        Assert.AreEqual('PermissionDenied', TextValue(Response, 'code'), 'Plain user must be refused.');
        AccessControl."User Security ID" := TestUser."User Security ID";
        AccessControl."Role ID" := 'BIFROST CSP ori';
        Evaluate(AppId, '8f42bceb-ae75-4611-b786-3775d870a86c');
        AccessControl."App ID" := AppId;
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
        Response := Call(RequestFor('read'), LanguageId);
        Assert.IsTrue(TypeImpl.IsEnabled(), 'CSP user discovers the type.');
        AccessControl.Delete();
        AccessControl."Role ID" := 'SUPER';
        Clear(AccessControl."App ID");
        AccessControl.Insert();
        Response := Call(RequestFor('read'), LanguageId);
        Assert.IsTrue(TypeImpl.IsEnabled(), 'All-companies SUPER discovers the type.');
        GateSession.UseSignedInUser();
        AccessControl.Delete();
        TestUser.Delete();
    end;

    local procedure VerifyContract(LanguageId: Integer)
    var
        Help: Codeunit "CSP Permission Find Help ori";
        Parameters: JsonArray;
        Parameter: JsonToken;
        Names: List of [Text];
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.ReadFrom('{"messageTypes":["CSP.PermissionSets.Find"]}');
        Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, LanguageId);
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('indirectPermissionSets'), 'Response contract covers indirect grants.');
        Assert.IsTrue(Help.GetParameters("Message Type ori"::"CSP.PermissionSets.Find", Parameters), 'Parameters are available.');
        foreach Parameter in Parameters do begin
            Names.Add(TextValue(Parameter.AsObject(), 'name'));
            Assert.IsTrue(Parameter.AsObject().Contains('required'), 'Each parameter uses the canonical required flag.');
            if TextValue(Parameter.AsObject(), 'name') = 'permission' then
                Assert.IsTrue(TextValue(Parameter.AsObject(), 'description').Contains('Required without errorText.'), 'The help says when permission is required.');
        end;
        Assert.IsTrue(LastResponse.Contains('"MissingParameter"'), 'The errors chapter lists MissingParameter.');
        VerifyErrorRow(Response, 'code', 'RecordNotFound', 'The user in user or the company in company does not exist. For a company, parameter in the answer is companyName.');
        VerifyErrorRow(Response, 'error', 'Microsoft admin permission error', 'Caller cannot manage users and requests another user.');
        Assert.AreEqual(11, Names.Count(), 'Every read key has an explicit contract entry.');
        Assert.IsTrue(Names.Contains('objectName'), 'Exact object names are documented.');
        Assert.IsTrue(Names.Contains('user'), 'The user input is documented.');
        Assert.IsTrue(Names.Contains('company'), 'The company input is documented.');

        if LanguageId = 1039 then
            Assert.IsTrue(LastResponse.Contains('heimildasamstæður'), 'Contract is translated into Icelandic.')
        else
            Assert.IsTrue(LastResponse.Contains('permission sets'), 'Contract is in English.');
    end;

    // One row of the published errors chapter has the name and the English text in every call language.
    local procedure VerifyErrorRow(Response: JsonObject; NameKey: Text; ExpectedName: Text; ExpectedWhen: Text)
    var
        Errors: JsonToken;
        Entry: JsonToken;
        Found: Integer;
    begin
        Assert.IsTrue(Response.SelectToken('$..errors', Errors), 'The help has no errors chapter. ' + LastResponse);
        foreach Entry in Errors.AsArray() do
            if Entry.AsObject().Contains(NameKey) then
                if TextValue(Entry.AsObject(), NameKey) = ExpectedName then begin
                    Found += 1;
                    Assert.AreEqual(ExpectedWhen, TextValue(Entry.AsObject(), 'when'), ExpectedName);
                    Assert.AreNotEqual('', TextValue(Entry.AsObject(), 'fix'), ExpectedName);
                end;
        Assert.AreEqual(1, Found, 'One row is expected: ' + ExpectedName);
    end;

    local procedure VerifyUserDiagnosis(LanguageId: Integer)
    var
        Changes: Record "CSP Change Request ori";
        Assigned: Code[20];
        Narrow: Code[20];
        Request: JsonObject;
        Response: JsonObject;
        Proposal: JsonObject;
        PrepareRequest: JsonObject;
        Diagnosis: JsonObject;
        Entries: JsonArray;
        Token: JsonToken;
        BeforeChanges: Integer;
    begin
        // [GIVEN] The target has Customer read only. An installed, unassigned fixture grants Reminder Level insert.
        // Inserting a new tenant grant for the tested right changes the platform's inherent result in the test session.
        Assigned := NewRole('A');
        Grant(Assigned, 18, 1, 0, 0, false);
        Narrow := 'XPF Narrow ori';
        NewTargetUser();
        AssignTenantRole(Assigned);
        BeforeChanges := Changes.Count();
        // [WHEN] Insert is looked up for that user.
        Request := UserRequest(293, 'insert');
        Request.Replace('scope', 'extension');
        Request.Add('appId', '70caae4d-a6b2-4d94-9145-1440168ae2c0');
        Response := Call(Request, LanguageId);
        // [THEN] Check's diagnosis says missing, the unassigned narrow set is a candidate and a Prepare proposal is returned.
        Assert.IsFalse(BooleanValue(Response, 'allowed'), CopyStr(LastResponse, StrPos(LastResponse, '"diagnosis"'), 900));
        Response.Get('user', Token);
        Assert.AreEqual(TargetUser."User Name", TextValue(Token.AsObject(), 'userName'), LastResponse);
        ArrayValue(Response, 'diagnosis').Get(0, Token);
        Diagnosis := Token.AsObject();
        Assert.AreEqual('insert', TextValue(Diagnosis, 'permission'), LastResponse);
        Assert.AreEqual('None', TextValue(Diagnosis, 'effectiveRight'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('"reason":"MissingPermission"'), 'Missing reason comes from Check: ' + LastResponse);
        // CSP#134: the shared diagnosis explains in the call language.
        if LanguageId = 1039 then
            Assert.IsTrue(LastResponse.Contains('"detail":"Engin heimildasamstæða, öryggishópur eða réttindi sem notandanum er úthlutað í þessu fyrirtæki veitir þessa heimild."'), LastResponse)
        else
            Assert.IsTrue(LastResponse.Contains('"detail":"No permission set, security group or entitlement assigned to the user in this company grants this right."'), LastResponse);
        Assert.IsTrue(ArrayValue(Response, 'missingReasons').Count() > 0, LastResponse);
        Entries := ArrayValue(Response, 'permissionSets');
        Assert.IsFalse(BooleanValue(FindRole(Entries, Narrow), 'alreadyAssigned'), LastResponse);
        Assert.AreEqual(-1, IndexOfRole(Entries, Assigned), 'A Customer-only set does not grant Reminder Level insert.');
        Assert.IsTrue(Response.Get('proposal', Token), 'Missing candidate proposal: ' + LastResponse);
        Proposal := Token.AsObject();
        Assert.AreEqual('CSP.AccessControl.Prepare', TextValue(Proposal, 'messageType'), LastResponse);
        Proposal.Get('request', Token);
        PrepareRequest := Token.AsObject();
        Assert.AreEqual('Add', TextValue(PrepareRequest, 'action'), LastResponse);
        Assert.AreEqual(Format(TargetUser."User Security ID", 0, 4), TextValue(PrepareRequest, 'userSecurityId'), LastResponse);
        Assert.AreEqual(CompanyName(), TextValue(PrepareRequest, 'companyName'), LastResponse);
        Assert.IsFalse(BooleanValue(FindRole(Entries, CopyStr(TextValue(PrepareRequest, 'roleId'), 1, 20)), 'alreadyAssigned'), 'Proposal never repeats an assigned set.');
        Assert.IsFalse(BooleanValue(FindRole(Entries, CopyStr(TextValue(PrepareRequest, 'roleId'), 1, 20)), 'broad'), 'Proposal never offers SUPER or SECURITY.');
        Assert.AreEqual(BeforeChanges, Changes.Count(), 'Find must not stage a change.');
        // [WHEN] Customer read is looked up for the same user.
        Response := Call(UserRequest(18, 'read'), LanguageId);
        // [THEN] Allowed, the assigned set is marked and no proposal is made.
        Assert.IsTrue(BooleanValue(Response, 'allowed'), LastResponse);
        Assert.IsTrue(BooleanValue(FindRole(ArrayValue(Response, 'permissionSets'), Assigned), 'alreadyAssigned'), LastResponse);
        Assert.IsFalse(Response.Contains('proposal'), LastResponse);
    end;

    local procedure VerifyUserInvalid(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        NewTargetUser();
        // [WHEN] company is sent without user [THEN] InvalidParameter.
        Request := RequestFor('read');
        Request.Add('company', CompanyName());
        Assert.AreEqual('InvalidParameter', TextValue(Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId), 'code'), LastResponse);
        // [WHEN] an unknown user is sent [THEN] RecordNotFound.
        Request := RequestFor('read');
        Request.Add('user', 'CSP-NO-SUCH-USER-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'));
        Assert.AreEqual('RecordNotFound', TextValue(Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId), 'code'), LastResponse);
        // [WHEN] an empty user is sent [THEN] InvalidParameter.
        Request := RequestFor('read');
        Request.Add('user', '');
        Assert.AreEqual('InvalidParameter', TextValue(Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId), 'code'), LastResponse);
        // [WHEN] an unknown company is sent for a real user [THEN] RecordNotFound.
        Request := RequestFor('read');
        Request.Add('user', Format(TargetUser."User Security ID", 0, 4));
        Request.Add('company', 'CSP No Such Company');
        Response := Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId);
        Assert.AreEqual('RecordNotFound', TextValue(Response, 'code'), LastResponse);
        // [THEN] the answer names companyName, as the help says.
        Assert.AreEqual('companyName', TextValue(Response, 'parameter'), LastResponse);
    end;

    local procedure NewTargetUser()
    begin
        Clear(TargetUser);
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('CSP-XPF-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(TargetUser."User Name"));
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert(true);
    end;

    local procedure AssignTenantRole(RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := TargetUser."User Security ID";
        AccessControl."Role ID" := RoleId;
        AccessControl.Scope := AccessControl.Scope::Tenant;
        AccessControl.Insert();
    end;

    local procedure UserRequest(ObjectId: Integer; Permission: Text) Request: JsonObject
    begin
        Request.Add('objectType', 'TableData');
        Request.Add('objectId', ObjectId);
        Request.Add('permission', Permission);
        Request.Add('scope', 'tenant');
        Request.Add('take', 100);
        Request.Add('user', TargetUser."User Name");
    end;

    local procedure Initialize()
    begin
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        GateSession.UseSignedInUser();
        Cleanup();
    end;

    local procedure Cleanup()
    var
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
        Relation: Record "Tenant Permission Set Rel.";
        AccessControl: Record "Access Control";
        RoleId: Code[20];
    begin
        GateSession.UseSignedInUser();
        if not IsNullGuid(TargetUser."User Security ID") then begin
            AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
            AccessControl.DeleteAll();
            if TargetUser.Find() then
                TargetUser.Delete();
            Clear(TargetUser);
        end;
        foreach RoleId in FixtureRoles do begin
            Permission.SetRange("Role ID", RoleId);
            Permission.DeleteAll();
            Relation.SetRange("Role ID", RoleId);
            Relation.DeleteAll();
            TenantSet.SetRange("Role ID", RoleId);
            TenantSet.DeleteAll();
        end;
        Clear(FixtureRoles);
    end;

    local procedure NewRole(Tag: Text): Code[20]
    var
        TenantSet: Record "Tenant Permission Set";
    begin
        TenantSet."Role ID" := CopyStr('XPF' + Tag + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, 20);
        TenantSet.Name := TenantSet."Role ID";
        TenantSet.Insert();
        FixtureRoles.Add(TenantSet."Role ID");
        exit(TenantSet."Role ID");
    end;

    local procedure Grant(RoleId: Code[20]; ObjectId: Integer; ReadRight: Integer; InsertRight: Integer; ModifyRight: Integer; Excluded: Boolean)
    var
        Permission: Record "Tenant Permission";
    begin
        Permission."Role ID" := RoleId;
        Permission."Object Type" := Permission."Object Type"::"Table Data";
        Permission."Object ID" := ObjectId;
        Permission."Read Permission" := ReadRight;
        Permission."Insert Permission" := InsertRight;
        Permission."Modify Permission" := ModifyRight;
        Permission."Delete Permission" := 0;
        Permission."Execute Permission" := 0;
        if Excluded then
            Permission.Type := Permission.Type::Exclude;
        Permission.Insert();
    end;

    local procedure Relate(Parent: Code[20]; Child: Code[20]; Excluded: Boolean)
    var
        Relation: Record "Tenant Permission Set Rel.";
    begin
        Relation."Role ID" := Parent;
        Relation."Related Role ID" := Child;
        Relation."Related Scope" := Relation."Related Scope"::Tenant;
        if Excluded then
            Relation.Type := Relation.Type::Exclude;
        Relation.Insert();
    end;

    local procedure RequestFor(Permission: Text) Request: JsonObject
    begin
        Request.Add('objectType', 'TableData');
        Request.Add('objectId', 98408);
        Request.Add('permission', Permission);
        Request.Add('scope', 'tenant');
        Request.Add('take', 100);
    end;

    local procedure Call(Request: JsonObject; LanguageId: Integer) Response: JsonObject
    begin
        Response := Dispatch("Message Type ori"::"CSP.PermissionSets.Find", Request, LanguageId);
        Assert.AreEqual('Success', TextValue(Response, 'status'), LastResponse);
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
        // Native permission expansion must see committed metadata and the real caller's source permissions.
        PermissionsMock.Stop();
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', '', RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        PermissionsMock.Start();
        PermissionsMock.Set('SUPER');
        Clear(LastResponse);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'Dispatcher returns JSON.');
    end;

    local procedure TextValue(Value: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing response property ' + Name + ': ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure IntegerValue(Value: JsonObject; Name: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing response property ' + Name);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure BooleanValue(Value: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing response property ' + Name);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure ArrayValue(Value: JsonObject; Name: Text): JsonArray
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing response collection ' + Name);
        exit(Token.AsArray());
    end;

    local procedure IndexOfRole(Entries: JsonArray; RoleId: Code[20]): Integer
    var
        Token: JsonToken;
        Index: Integer;
    begin
        for Index := 0 to Entries.Count() - 1 do begin
            Entries.Get(Index, Token);
            if TextValue(Token.AsObject(), 'roleId') = RoleId then
                exit(Index);
        end;
        exit(-1);
    end;

    local procedure FindRole(Entries: JsonArray; RoleId: Code[20]): JsonObject
    var
        Token: JsonToken;
        Index: Integer;
    begin
        Index := IndexOfRole(Entries, RoleId);
        Assert.IsTrue(Index >= 0, 'Expected candidate ' + RoleId + ': ' + LastResponse);
        Entries.Get(Index, Token);
        exit(Token.AsObject());
    end;

    local procedure VerifyHelpMatches(LanguageId: Integer)
    var
        HelpCompare: Codeunit "CSP Help Compare ori";
        Assigned: Code[20];
        Request: JsonObject;
        Response: JsonObject;
        FieldName: Text;
    begin
        // [GIVEN] A user who holds only Customer read. The missing access is read first: later grants change what the platform finds.
        HelpCompare.Load("Message Type ori"::"CSP.PermissionSets.Find", LanguageId);
        Assigned := NewRole('C');
        Grant(Assigned, 18, 1, 0, 0, false);
        NewTargetUser();
        AssignTenantRole(Assigned);

        // [WHEN] The user misses the right and a set can be proposed [THEN] the reasons, the fix and the proposal are returned.
        Request := UserRequest(293, 'insert');
        Request.Replace('scope', 'extension');
        Request.Add('appId', '70caae4d-a6b2-4d94-9145-1440168ae2c0');
        Response := Call(Request, LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsFalse(BooleanValue(Response, 'allowed'), LastResponse);
        Assert.IsTrue(Response.Contains('proposal'), LastResponse);
        Assert.IsTrue(Response.GetArray('diagnosis').GetObject(0).Contains('suggestedFix'), LastResponse);

        // [WHEN] The right is missing but no set can be proposed [THEN] there is no proposal.
        Request.Replace('appId', Format(CreateGuid(), 0, 4));
        Response := Call(Request, LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsFalse(BooleanValue(Response, 'allowed') or Response.Contains('proposal'), LastResponse);

        // [GIVEN] Two direct sets, an indirect set and a set of an app that is not installed.
        Grant(NewRole('A'), 98408, 1, 0, 0, false);
        Grant(NewRole('B'), 98408, 1, 0, 0, false);
        Grant(NewRole('I'), 98408, 0, 0, 2, false);
        GrantFromUnknownApp();

        // [WHEN] One set per page is read without a user [THEN] the page names the next one and has no user fields.
        Request := RequestFor('read');
        Request.Replace('take', 1);
        Response := Call(Request, LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsTrue(BooleanValue(Response, 'hasMore') and Response.Contains('nextSkip'), LastResponse);
        foreach FieldName in 'user,allowed,diagnosis,missingReasons,proposal'.Split(',') do
            Assert.IsFalse(Response.Contains(FieldName), FieldName + ' needs a user.');
        Assert.IsFalse(Response.GetArray('permissionSets').GetObject(0).Contains('alreadyAssigned'), 'alreadyAssigned needs a user.');

        // [WHEN] All sets are read [THEN] there is no next page, and the publisher of an app that is not installed is absent and named.
        Response := Call(RequestFor('read'), LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsFalse(BooleanValue(Response, 'hasMore') or Response.Contains('nextSkip'), LastResponse);
        Assert.IsTrue(BooleanValue(Response, 'partial'), LastResponse);
        Assert.IsTrue(LastResponse.Contains('{"path":"app.publisher","reason":"NotAvailable"}'), LastResponse);

        // [WHEN] An indirect right is read for the user.
        Response := Call(UserRequest(98408, 'modify'), LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsTrue(ArrayValue(Response, 'indirectPermissionSets').Count() > 0, LastResponse);

        // [WHEN] The user has the right [THEN] the sources are returned, without a fix, missing reasons or a proposal.
        Response := Call(UserRequest(18, 'read'), LanguageId);
        HelpCompare.CompareAnswer(Response);
        Assert.IsTrue(BooleanValue(Response, 'allowed'), LastResponse);
        Assert.AreEqual(0, ArrayValue(Response, 'missingReasons').Count(), LastResponse);
        Assert.IsFalse(Response.Contains('proposal') or Response.GetArray('diagnosis').GetObject(0).Contains('suggestedFix'), LastResponse);
        HelpCompare.AssertEveryFieldSeen('');
    end;

    local procedure GrantFromUnknownApp()
    var
        TenantSet: Record "Tenant Permission Set";
        Permission: Record "Tenant Permission";
    begin
        TenantSet."App ID" := CreateGuid();
        TenantSet."Role ID" := CopyStr('XPFU' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, 20);
        TenantSet.Name := TenantSet."Role ID";
        TenantSet.Insert();
        FixtureRoles.Add(TenantSet."Role ID");
        Permission."App ID" := TenantSet."App ID";
        Permission."Role ID" := TenantSet."Role ID";
        Permission."Object Type" := Permission."Object Type"::"Table Data";
        Permission."Object ID" := 98408;
        Permission."Read Permission" := Permission."Read Permission"::Yes;
        Permission.Insert();
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.Diagnostics;
using System.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests CSP.MissingIndexes.Get through Foundation's Dispatcher, in 1033 and 1039.</summary>
codeunit 98438 "CSP Missing Indexes Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        CspFullRoleTok: Label 'BIFROST CSPFull ori', Locked = true;
        LastResponse: Text;

    /// <summary>A user without a CSP set does not see the type in Discovery.</summary>
    [Test]
    procedure Scenario_Gate_NonCspUser_TypeIsHidden()
    var
        MessageType: Interface "Msg Interface ori";
    begin
        Initialize();
        MessageType := "Message Type ori"::"CSP.MissingIndexes.Get";
        Assert.IsFalse(MessageType.IsEnabled(), 'CSP.MissingIndexes.Get must be hidden from a non-CSP user.');
    end;

    /// <summary>A direct call from a non-CSP user is refused with PermissionDenied, English.</summary>
    [Test]
    procedure Scenario_Gate_NonCspUser_Refused1033()
    begin
        Initialize();
        VerifyError(Call('{}', 1033), 'PermissionDenied', 'Support/CSP users');
    end;

    /// <summary>A direct call from a non-CSP user is refused with PermissionDenied, Icelandic.</summary>
    [Test]
    procedure Scenario_Gate_NonCspUser_Refused1039()
    begin
        Initialize();
        VerifyError(Call('{}', 1039), 'PermissionDenied', 'CSP-notendur');
    end;

    /// <summary>A CSP user sees the type and reads every suggestion, sorted by benefit, in English.</summary>
    [Test]
    procedure Scenario_HappyPath_CspUser_ReadsAll1033()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyReadsAll(1033);
    end;

    /// <summary>A CSP Full user reads the same list in Icelandic.</summary>
    [Test]
    procedure Scenario_HappyPath_CspFullUser_ReadsAll1039()
    begin
        Initialize();
        AssignRole(CspFullRoleTok);
        VerifyReadsAll(1039);
    end;

    /// <summary>top = 1 returns at most one row and flags truncation when there are more.</summary>
    [Test]
    procedure Scenario_Edge_TopOne_Truncates()
    var
        Response: JsonObject;
        TotalCount: Integer;
    begin
        Initialize();
        AssignRole(CspRoleTok);
        Response := Call('{"top":1}', 1033);
        VerifySuccess(Response);
        TotalCount := GetInt(Response, 'totalCount');
        Assert.AreEqual(CountRows(), TotalCount, 'totalCount must not depend on top.');
        if TotalCount = 0 then
            Assert.AreEqual(0, GetInt(Response, 'count'), 'An empty list returns no rows.')
        else
            Assert.AreEqual(1, GetInt(Response, 'count'), 'top = 1 returns one row.');
        Assert.AreEqual(TotalCount > 1, GetBool(Response, 'truncated'), 'truncated must be true only when rows were cut.');
    end;

    /// <summary>A table name that matches nothing gives an empty, successful list.</summary>
    [Test]
    procedure Scenario_Edge_NoMatch_EmptyList()
    var
        Response: JsonObject;
    begin
        Initialize();
        AssignRole(CspRoleTok);
        Response := Call('{"tableName":"zz No Such CSP Table zz","extensionId":"00000000-0000-0000-0000-000000000001"}', 1033);
        VerifySuccess(Response);
        Assert.AreEqual(0, GetInt(Response, 'totalCount'), 'No suggestion can match.');
        Assert.AreEqual(0, GetInt(Response, 'count'), 'No rows are returned.');
        Assert.IsFalse(GetBool(Response, 'truncated'), 'An empty list is not truncated.');
    end;

    /// <summary>An unknown key is refused before anything is read, in both languages.</summary>
    [Test]
    procedure Scenario_Invalid_UnknownKey()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyError(Call('{"table":"Customer"}', 1033), 'UnknownParameter', 'not declared');
        VerifyError(Call('{"table":"Customer"}', 1039), 'UnknownParameter', 'ekki skilgreind');
    end;

    /// <summary>top outside 1..1000 is InvalidParameter; top as text is InvalidParameterFormat.</summary>
    [Test]
    procedure Scenario_Invalid_Top()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyError(Call('{"top":0}', 1033), 'InvalidParameter', 'from 1 to 1000');
        VerifyError(Call('{"top":1001}', 1039), 'InvalidParameter', 'frá 1 til 1000');
        VerifyError(Call('{"top":"5"}', 1033), 'InvalidParameterFormat', 'top');
        VerifyError(Call('{"top":2.5}', 1033), 'InvalidParameterFormat', 'top');
    end;

    /// <summary>A malformed extensionId and a too long tableName are refused.</summary>
    [Test]
    procedure Scenario_Invalid_ExtensionIdAndTableName()
    begin
        Initialize();
        AssignRole(CspRoleTok);
        VerifyError(Call('{"extensionId":"not-a-guid"}', 1033), 'InvalidParameterFormat', 'extensionId');
        VerifyError(Call('{"extensionId":42}', 1039), 'InvalidParameterFormat', 'extensionId');
        VerifyError(Call('{"tableName":"' + PadStr('', 129, 'x') + '"}', 1033), 'InvalidParameter', '128');
    end;

    /// <summary>The contract has every chapter and declares a read effect.</summary>
    [Test]
    procedure Scenario_Contract_ReadEffect()
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Contract: JsonObject;
        Token: JsonToken;
    begin
        Initialize();
        Assert.IsTrue(ContractMgt.GetContract("Message Type ori"::"CSP.MissingIndexes.Get", Contract), 'The type must have a contract.');
        Assert.IsTrue(Contract.SelectToken('$.effect.effect', Token), 'The contract must declare an effect. ' + Format(Contract));
        Assert.AreEqual('read', Token.AsValue().AsText(), 'The type is read-only.');
        Assert.IsTrue(Contract.Contains('parameters'), 'The contract must list parameters.');
        Assert.IsTrue(Contract.Contains('errors'), 'The contract must list errors.');
    end;

    local procedure VerifyReadsAll(LanguageId: Integer)
    var
        MessageType: Interface "Msg Interface ori";
        Response: JsonObject;
        Token: JsonToken;
        Row: JsonToken;
        PreviousBenefit: Decimal;
        Benefit: Decimal;
        First: Boolean;
        ExpectedCount: Integer;
    begin
        MessageType := "Message Type ori"::"CSP.MissingIndexes.Get";
        Assert.IsTrue(MessageType.IsEnabled(), 'The type must be visible to a CSP user.');
        Response := Call('{"top":1000}', LanguageId);
        VerifySuccess(Response);
        ExpectedCount := CountRows();
        Assert.AreEqual(ExpectedCount, GetInt(Response, 'totalCount'), 'totalCount must equal the rows of Database Missing Indexes.');
        if ExpectedCount > 1000 then
            ExpectedCount := 1000;
        Assert.AreEqual(ExpectedCount, GetInt(Response, 'count'), 'count must equal the returned rows.');
        Response.Get('indexes', Token);
        Assert.AreEqual(ExpectedCount, Token.AsArray().Count(), 'indexes must hold count rows.');
        First := true;
        PreviousBenefit := 0;
        foreach Row in Token.AsArray() do begin
            Benefit := GetDecimal(Row.AsObject(), 'estimatedBenefit');
            if not First then
                Assert.IsTrue(Benefit <= PreviousBenefit, 'Rows must be sorted by estimated benefit, highest first.');
            Assert.IsTrue(Row.AsObject().Contains('tableName'), 'Each row names its table.');
            PreviousBenefit := Benefit;
            First := false;
        end;
    end;

    local procedure CountRows(): Integer
    var
        DatabaseMissingIndexes: Record "Database Missing Indexes";
    begin
        exit(DatabaseMissingIndexes.Count());
    end;

    local procedure VerifySuccess(Response: JsonObject)
    var
        Token: JsonToken;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
    end;

    local procedure VerifyError(Response: JsonObject; ExpectedCode: Text; ExpectedText: Text)
    var
        Token: JsonToken;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'The call must be refused. ' + LastResponse);
        Response.Get('code', Token);
        Assert.AreEqual(ExpectedCode, Token.AsValue().AsText(), 'Wrong error code. ' + LastResponse);
        Assert.IsTrue(Response.Contains('nextStep'), 'A refusal must carry a nextStep. ' + LastResponse);
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The refusal text must be in the call language. ' + LastResponse);
    end;

    local procedure GetInt(Response: JsonObject; Name: Text): Integer
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(Name, Token), Name + ' is missing. ' + LastResponse);
        exit(Token.AsValue().AsInteger());
    end;

    local procedure GetDecimal(Response: JsonObject; Name: Text): Decimal
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(Name, Token), Name + ' is missing. ' + LastResponse);
        exit(Token.AsValue().AsDecimal());
    end;

    local procedure GetBool(Response: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(Name, Token), Name + ' is missing. ' + LastResponse);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure Call(RequestText: Text; LanguageId: Integer) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.MissingIndexes.Get", "Message Version ori"::"1.0", 'csp-missing-indexes-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, CspFullRoleTok);
        AccessControl.DeleteAll();
    end;

    local procedure AssignRole(RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := RoleId;
        Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;
}

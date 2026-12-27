namespace Origo.Bifrost.CSP.Test;

using Microsoft.Foundation.AuditCodes;
using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Diagnostics;
using System.Environment;
using System.Reflection;
using System.TestLibraries.Utilities;

/// <summary>
/// CSP#180: Foundation raises the data guard events in the session of the calling user. A user without execute on
/// CSP Staging Write Guard ori must be able to change unrelated tables, and the staging tables must stay closed for that user.
/// </summary>
codeunit 98475 "CSP Guard Rights Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Function;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        CallerRoleTok: Label 'CSP Guard Caller ori', Locked = true;
        ChangedTok: Label 'Changed by CSP180', Locked = true;
        SeedTok: Label 'Seed CSP180', Locked = true;
        WriteClosedTok: Label 'Table %1 must stay closed to generic writes and inserts.', Comment = '%1 = table number', Locked = true;
        MissingPropertyTok: Label '%1 %2: InherentPermissions "%3", InherentEntitlements "%4"', Comment = '%1 = codeunit ID, %2 = codeunit name, %3 = inherent permissions, %4 = inherent entitlements', Locked = true;

    /// <summary>A user without execute on the guard changes an unrelated table, in English.</summary>
    [Test]
    procedure DataRecordsSet_UnrelatedTable_NoGuardRight_1033()
    begin
        VerifyUnrelatedWrite(1033);
    end;

    /// <summary>A user without execute on the guard changes an unrelated table, in Icelandic.</summary>
    [Test]
    procedure DataRecordsSet_UnrelatedTable_NoGuardRight_1039()
    begin
        VerifyUnrelatedWrite(1039);
    end;

    /// <summary>Data.Records.Set refuses to change a staging row for that user, in both languages, and the rows are unchanged.</summary>
    [Test]
    procedure DataRecordsSet_StagingModify_NoGuardRight_Refused()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Step: Record "CSP Change Step ori";
    begin
        LowerPermissions.StopLoggingNAVPermissions();
        SeedStaging(Request, Audit, Step);

        VerifyRefused(Database::"CSP Change Request ori", SetRequest(Database::"CSP Change Request ori", 'Id', IdText(Request.Id), 'TargetSummary'));
        VerifyRefused(Database::"CSP Change Audit ori", SetRequest(Database::"CSP Change Audit ori", 'EntryNo', Format(Audit."Entry No.", 0, 9), 'Detail'));
        VerifyRefused(Database::"CSP Change Step ori", SetStepRequest(Request.Id, 1));

        Request.Get(Request.Id);
        Assert.AreEqual(SeedTok, Request."Target Summary", 'A refused write must not change the request.');
        Audit.Get(Audit."Entry No.");
        Assert.AreEqual(SeedTok, Audit.Detail, 'A refused write must not change the audit row.');
        Step.Get(Request.Id, 1);
        Assert.AreEqual(SeedTok, Step."Result Text", 'A refused write must not change the step.');
    end;

    /// <summary>Data.Records.Set refuses to add a staging row for that user, in both languages, and adds nothing.</summary>
    [Test]
    procedure DataRecordsSet_StagingInsert_NoGuardRight_Refused()
    var
        Request: Record "CSP Change Request ori";
        Step: Record "CSP Change Step ori";
        NewId: Guid;
    begin
        LowerPermissions.StopLoggingNAVPermissions();
        NewId := CreateGuid();

        VerifyRefused(Database::"CSP Change Request ori", SetRequest(Database::"CSP Change Request ori", 'Id', IdText(NewId), 'TargetSummary'));
        VerifyRefused(Database::"CSP Change Step ori", SetStepRequest(NewId, 7));

        Assert.IsFalse(Request.Get(NewId), 'A refused insert must not create a request.');
        Assert.IsFalse(Step.Get(NewId, 7), 'A refused insert must not create a step.');
    end;

    /// <summary>The guard gives that user the same answers as before, with and without force; an unrelated table stays open.</summary>
    [Test]
    procedure Guard_NoGuardRight_SameTables()
    var
        TempArgument: Record "Message Argument ori" temporary;
        ViewRef: RecordRef;
        TableNo: Integer;
    begin
        LowerToCaller();
        foreach TableNo in StagingTables() do begin
            Assert.IsTrue(TempArgument.IsTableWriteRestrictedForDataRecords(TableNo, false), StrSubstNo(WriteClosedTok, TableNo));
            Assert.IsTrue(TempArgument.IsTableWriteRestrictedForDataRecords(TableNo, true), StrSubstNo(WriteClosedTok, TableNo));
            ViewRef.Open(TableNo, true);
            Assert.IsTrue(TempArgument.IsTableInsertRestrictedForDataRecords(TableNo, ViewRef, true, false), StrSubstNo(WriteClosedTok, TableNo));
            ViewRef.Close();
        end;
        Assert.IsFalse(TempArgument.IsTableWriteRestrictedForDataRecords(Database::"Reason Code", false), 'An unrelated table is not closed.');
        LowerPermissions.StopLoggingNAVPermissions();
    end;

    /// <summary>Execute is the only inherent right: that user cannot read or write the staging tables.</summary>
    [Test]
    procedure InherentExecute_GivesNoDataAccess()
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Step: Record "CSP Change Step ori";
    begin
        LowerToCaller();
        Assert.IsFalse(Request.ReadPermission(), 'No read right on change requests.');
        Assert.IsFalse(Request.WritePermission(), 'No write right on change requests.');
        Assert.IsFalse(Audit.ReadPermission(), 'No read right on the audit.');
        Assert.IsFalse(Audit.WritePermission(), 'No write right on the audit.');
        Assert.IsFalse(Step.ReadPermission(), 'No read right on change steps.');
        Assert.IsFalse(Step.WritePermission(), 'No write right on change steps.');
        LowerPermissions.StopLoggingNAVPermissions();
    end;

    /// <summary>
    /// The control for the tests above: a codeunit that the caller role excludes in the same way as the guard, and that has
    /// no inherent execute, cannot run. Without this the write tests could pass because the exclusion is not enforced.
    /// </summary>
    [Test]
    procedure CallerRole_ExcludedCodeunit_CannotRun()
    begin
        LowerToCaller();
        asserterror Codeunit.Run(Codeunit::"CSP No Right Probe ori");
        LowerPermissions.StopLoggingNAVPermissions();
        Assert.IsTrue(GetLastErrorText().Contains(Format(Codeunit::"CSP No Right Probe ori", 0, 9)), 'The missing execute right must stop the call: ' + GetLastErrorText());
    end;

    /// <summary>
    /// Fails when a codeunit of this app with an automatic subscriber on Message Argument ori lacks InherentPermissions = X
    /// or InherentEntitlements = X. A new guard codeunit is covered without a change here.
    /// </summary>
    [Test]
    procedure MessageArgumentSubscribers_HaveInherentExecute()
    var
        CodeUnitMetadata: Record "CodeUnit Metadata";
        EventSubscription: Record "Event Subscription";
        Checked: List of [Integer];
        Missing: TextBuilder;
    begin
        LowerPermissions.StopLoggingNAVPermissions();
        EventSubscription.SetRange("Publisher Object Type", EventSubscription."Publisher Object Type"::Table);
        EventSubscription.SetRange("Publisher Object ID", Database::"Message Argument ori");
        EventSubscription.SetFilter("Subscriber Instance", '<>%1', 'Manual');
        if EventSubscription.FindSet() then
            repeat
                CodeUnitMetadata.Get(EventSubscription."Subscriber Codeunit ID");
                if (CodeUnitMetadata."App ID" = CspAppId()) and not Checked.Contains(CodeUnitMetadata.ID) then begin
                    Checked.Add(CodeUnitMetadata.ID);
                    if (CodeUnitMetadata.InherentPermissions <> 'X') or (CodeUnitMetadata.InherentEntitlements <> 'X') then
                        Missing.AppendLine(StrSubstNo(MissingPropertyTok, CodeUnitMetadata.ID, CodeUnitMetadata.Name, CodeUnitMetadata.InherentPermissions, CodeUnitMetadata.InherentEntitlements));
                end;
            until EventSubscription.Next() = 0;
        Assert.IsTrue(Checked.Contains(Codeunit::"CSP Staging Write Guard ori"), 'The scan must find the staging write guard.');
        Assert.AreEqual('', Missing.ToText(), 'Codeunits with automatic subscribers on Message Argument ori need both properties set to X.');
    end;

    local procedure VerifyUnrelatedWrite(LanguageId: Integer)
    var
        ReasonCode: Record "Reason Code";
        Response: JsonObject;
        ResponseText: Text;
    begin
        // [GIVEN] A reason code of this test, covered by the change log, and a user without execute on the staging guard.
        LowerPermissions.StopLoggingNAVPermissions();
        CoverReasonCodeByChangeLog();
        ReasonCode.Init();
        ReasonCode.Code := CopyStr('X180' + DelChr(Format(CreateGuid(), 0, 4), '=', '{}-'), 1, MaxStrLen(ReasonCode.Code));
        ReasonCode.Description := SeedTok;
        ReasonCode.Insert();
        LowerToCaller();
        // [WHEN] The user changes it with Data.Records.Set.
        Response := Send(SetRequest(Database::"Reason Code", 'Code', ReasonCode.Code, 'Description'), LanguageId);
        LowerPermissions.StopLoggingNAVPermissions();
        // [THEN] The change is saved.
        Response.WriteTo(ResponseText);
        Assert.AreEqual('Success', TextValue(Response, 'status'), 'The write must succeed: ' + CopyStr(ResponseText, 1, 1000));
        ReasonCode.Get(ReasonCode.Code);
        Assert.AreEqual(ChangedTok, ReasonCode.Description, 'The new description must be saved.');
    end;

    local procedure VerifyRefused(TableNo: Integer; Request: JsonObject)
    begin
        Assert.AreNotEqual(RefusalText(TableNo, Request, 1033), RefusalText(TableNo, Request, 1039), 'The refusal follows the requested language.');
    end;

    local procedure RefusalText(TableNo: Integer; Request: JsonObject; LanguageId: Integer): Text
    var
        Response: JsonObject;
        ResponseText: Text;
    begin
        LowerToCaller();
        Response := Send(Request, LanguageId);
        LowerPermissions.StopLoggingNAVPermissions();
        Response.WriteTo(ResponseText);
        Assert.AreEqual('Error', TextValue(Response, 'status'), 'The write must be refused: ' + CopyStr(ResponseText, 1, 1000));
        // The guard refusal names the table. A missing right names the codeunit instead.
        Assert.IsTrue(TextValue(Response, 'error').Contains(Format(TableNo, 0, 9)), 'The refusal must name the table: ' + CopyStr(ResponseText, 1, 1000));
        Assert.IsFalse(ResponseText.Contains(Format(Codeunit::"CSP Staging Write Guard ori", 0, 9)), 'The refusal must not come from a missing right: ' + CopyStr(ResponseText, 1, 1000));
        exit(TextValue(Response, 'error'));
    end;

    local procedure LowerToCaller()
    var
        Request: Record "CSP Change Request ori";
    begin
        LowerPermissions.StartLoggingNAVPermissions();
        LowerPermissions.SetExactPermissionSet(CallerRoleTok);
        Assert.IsFalse(Request.ReadPermission(), 'Restricted permissions must be active.');
    end;

    /// <summary>Data.Records.Set writes a field that the change log covers, also when its write guard is Blocked (the default).</summary>
    local procedure CoverReasonCodeByChangeLog()
    var
        ChangeLogSetup: Record "Change Log Setup";
        ChangeLogSetupTable: Record "Change Log Setup (Table)";
    begin
        if not ChangeLogSetup.Get() then begin
            ChangeLogSetup.Init();
            ChangeLogSetup.Insert();
        end;
        ChangeLogSetup."Change Log Activated" := true;
        ChangeLogSetup.Modify();
        if not ChangeLogSetupTable.Get(Database::"Reason Code") then begin
            ChangeLogSetupTable.Init();
            ChangeLogSetupTable."Table No." := Database::"Reason Code";
            ChangeLogSetupTable.Insert();
        end;
        ChangeLogSetupTable."Log Modification" := ChangeLogSetupTable."Log Modification"::"All Fields";
        ChangeLogSetupTable.Modify();
    end;

    local procedure SeedStaging(var Request: Record "CSP Change Request ori"; var Audit: Record "CSP Change Audit ori"; var Step: Record "CSP Change Step ori")
    begin
        Request.Init();
        Request.Id := CreateGuid();
        Request."Target Summary" := SeedTok;
        Request.Insert();
        Audit.Init();
        Audit."Request Id" := Request.Id;
        Audit.Detail := SeedTok;
        Audit.Insert();
        Step.Init();
        Step."Request Id" := Request.Id;
        Step."Step No." := 1;
        Step."Result Text" := SeedTok;
        Step.Insert();
    end;

    local procedure StagingTables() Tables: List of [Integer]
    begin
        Tables.Add(Database::"CSP Change Request ori");
        Tables.Add(Database::"CSP Change Audit ori");
        Tables.Add(Database::"CSP Change Step ori");
    end;

    local procedure SetRequest(TableNo: Integer; KeyName: Text; KeyValue: Text; FieldName: Text): JsonObject
    var
        PrimaryKey: JsonObject;
    begin
        PrimaryKey.Add(KeyName, KeyValue);
        exit(BuildRequest(TableNo, PrimaryKey, FieldName));
    end;

    local procedure SetStepRequest(RequestId: Guid; StepNo: Integer): JsonObject
    var
        PrimaryKey: JsonObject;
    begin
        PrimaryKey.Add('RequestId', IdText(RequestId));
        PrimaryKey.Add('StepNo', StepNo);
        exit(BuildRequest(Database::"CSP Change Step ori", PrimaryKey, 'ResultText'));
    end;

    local procedure BuildRequest(TableNo: Integer; PrimaryKey: JsonObject; FieldName: Text) Request: JsonObject
    var
        DataArray: JsonArray;
        Fields: JsonObject;
        RecordObject: JsonObject;
    begin
        Fields.Add(FieldName, ChangedTok);
        RecordObject.Add('primaryKey', PrimaryKey);
        RecordObject.Add('fields', Fields);
        DataArray.Add(RecordObject);
        Request.Add('tableId', TableNo);
        Request.Add('data', DataArray);
    end;

    local procedure Send(Request: JsonObject; LanguageId: Integer) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        RequestText: Text;
        ResponseText: Text;
    begin
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Data.Records.Set", "Message Version ori"::"1.0", 'csp-guard-rights-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON. ' + CopyStr(ResponseText, 1, 1000));
    end;

    local procedure TextValue(Response: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if Response.Get(Name, Token) then
            if Token.IsValue() then
                exit(Token.AsValue().AsText());
    end;

    local procedure IdText(Id: Guid): Text
    begin
        exit(LowerCase(Format(Id, 0, 4).TrimStart('{').TrimEnd('}')));
    end;

    local procedure CspAppId(): Guid
    begin
        exit('8f42bceb-ae75-4611-b786-3775d870a86c');
    end;
}

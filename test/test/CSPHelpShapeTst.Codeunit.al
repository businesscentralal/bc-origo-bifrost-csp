namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// CSP#203: the response and examples chapters that Help.Implementation.Get serves are compared with a real answer,
/// field names and JSON types in both directions. The calls do not commit, and each test removes what it made.
/// </summary>
codeunit 98479 "CSP Help Shape Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;
    RequiredTestIsolation = Codeunit;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        HelpRow: JsonObject;
        HelpRowKey: Text;
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        TestSetTok: Label 'CSP Setup Test ori', Locked = true;
        UserReadTok: Label 'CSP User Read ori', Locked = true;
        LastResponse: Text;

    /// <summary>CSP.UsageLimit.Get, without and with a user, in English.</summary>
    [Test]
    procedure Scenario_UsageLimitGet_HelpMatches1033()
    begin
        VerifyUsageLimitGet(1033);
    end;

    /// <summary>CSP.UsageLimit.Get, without and with a user, in Icelandic.</summary>
    [Test]
    procedure Scenario_UsageLimitGet_HelpMatches1039()
    begin
        VerifyUsageLimitGet(1039);
    end;

    /// <summary>CSP.UsageLimit.Prepare in English.</summary>
    [Test]
    procedure Scenario_UsageLimitPrepare_HelpMatches1033()
    begin
        VerifyUsageLimitPrepare(1033);
    end;

    /// <summary>CSP.UsageLimit.Prepare in Icelandic.</summary>
    [Test]
    procedure Scenario_UsageLimitPrepare_HelpMatches1039()
    begin
        VerifyUsageLimitPrepare(1039);
    end;

    /// <summary>CSP.Maintenance.Prepare, without and with validFrom, in English.</summary>
    [Test]
    procedure Scenario_MaintenancePrepare_HelpMatches1033()
    begin
        VerifyMaintenancePrepare(1033);
    end;

    /// <summary>CSP.Maintenance.Prepare, without and with validFrom, in Icelandic.</summary>
    [Test]
    procedure Scenario_MaintenancePrepare_HelpMatches1039()
    begin
        VerifyMaintenancePrepare(1039);
    end;

    /// <summary>CSP.PermissionSets.Prepare in English.</summary>
    [Test]
    procedure Scenario_PermissionSetsPrepare_HelpMatches1033()
    begin
        VerifyPermissionSetsPrepare(1033);
    end;

    /// <summary>CSP.PermissionSets.Prepare in Icelandic.</summary>
    [Test]
    procedure Scenario_PermissionSetsPrepare_HelpMatches1039()
    begin
        VerifyPermissionSetsPrepare(1039);
    end;

    /// <summary>CSP.SuperUsers.Get in English.</summary>
    [Test]
    procedure Scenario_SuperUsersGet_HelpMatches1033()
    begin
        VerifySuperUsersGet(1033);
    end;

    /// <summary>CSP.SuperUsers.Get in Icelandic.</summary>
    [Test]
    procedure Scenario_SuperUsersGet_HelpMatches1039()
    begin
        VerifySuperUsersGet(1039);
    end;

    /// <summary>The two types that do answer inside data still say so.</summary>
    [Test]
    procedure Scenario_DataTypes_KeepPayloadPath()
    begin
        Initialize();
        VerifyPayloadPathData("Message Type ori"::"CSP.AccessControl.Prepare", 1033);
        VerifyPayloadPathData("Message Type ori"::"CSP.AccessControl.Prepare", 1039);
        VerifyPayloadPathData("Message Type ori"::"CSP.ElevatedAccess.List", 1033);
        VerifyPayloadPathData("Message Type ori"::"CSP.ElevatedAccess.List", 1039);
    end;

    local procedure VerifyUsageLimitGet(LanguageId: Integer)
    var
        Fields: JsonArray;
        Examples: JsonArray;
        Request: JsonObject;
        Answer: JsonObject;
    begin
        // [GIVEN] A caller with the CSP permission set and read on User, which counting needs.
        Initialize();
        PermissionsMock.Set(CspRoleTok);
        PermissionsMock.Assign(TestSetTok);
        PermissionsMock.Assign(UserReadTok);
        Fields := ResponseFields("Message Type ori"::"CSP.UsageLimit.Get", LanguageId);
        Examples := HelpChapter("Message Type ori"::"CSP.UsageLimit.Get", 'examples', LanguageId).AsArray();

        // [WHEN] No user is named. [THEN] The documented fields and the example match, without the three user fields.
        Answer := CallSuccess("Message Type ori"::"CSP.UsageLimit.Get", Request, LanguageId);
        CompareFields(Fields, Answer, 'userSecurityId,userQuota,userChargeableThisMonth', 'UsageLimit.Get');
        Assert.AreEqual(1, Examples.Count(), 'Every example is checked.');
        CompareExample(Examples, 0, Answer);

        // [WHEN] A user is named. [THEN] All documented fields are returned.
        Request.Add('userSecurityId', Format(UserSecurityId(), 0, 4));
        Answer := CallSuccess("Message Type ori"::"CSP.UsageLimit.Get", Request, LanguageId);
        CompareFields(Fields, Answer, '', 'UsageLimit.Get with a user');
        PermissionsMock.Set('SUPER');
    end;

    local procedure VerifyUsageLimitPrepare(LanguageId: Integer)
    var
        Examples: JsonArray;
        Answer: JsonObject;
    begin
        Initialize();
        Examples := HelpChapter("Message Type ori"::"CSP.UsageLimit.Prepare", 'examples', LanguageId).AsArray();
        Assert.AreEqual(1, Examples.Count(), 'Every example is checked.');

        // [WHEN] The published example request is sent. [THEN] The documented fields and the example match the answer.
        Answer := CallSuccess("Message Type ori"::"CSP.UsageLimit.Prepare", Examples.GetObject(0).GetObject('request'), LanguageId);
        CompareFields(ResponseFields("Message Type ori"::"CSP.UsageLimit.Prepare", LanguageId), Answer, '', 'UsageLimit.Prepare');
        CompareExample(Examples, 0, Answer);
        RemoveRequest(Answer);
    end;

    local procedure VerifyMaintenancePrepare(LanguageId: Integer)
    var
        FeatureKey: Record "Feature Key";
        Fields: JsonArray;
        Examples: JsonArray;
        Request: JsonObject;
        Payload: JsonObject;
        Answer: JsonObject;
    begin
        Initialize();
        Fields := ResponseFields("Message Type ori"::"CSP.Maintenance.Prepare", LanguageId);
        Examples := HelpChapter("Message Type ori"::"CSP.Maintenance.Prepare", 'examples', LanguageId).AsArray();
        Assert.AreEqual(2, Examples.Count(), 'Every example is checked.');

        // [GIVEN] A feature that can be switched back. Preparing does not switch it.
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        FeatureKey.FindFirst();
        Payload.Add('featureId', FeatureKey.ID);
        Payload.Add('enabled', FeatureKey.Enabled <> FeatureKey.Enabled::"All Users");
        Request.Add('changeType', 'FeatureToggle');
        Request.Add('payload', Payload);

        // [WHEN] No validFrom is given. [THEN] Only validFrom is left out; the first example has none either.
        Answer := CallSuccess("Message Type ori"::"CSP.Maintenance.Prepare", Request, LanguageId);
        CompareFields(Fields, Answer, 'validFrom', 'Maintenance.Prepare');
        CompareExample(Examples, 0, Answer);
        RemoveRequest(Answer);

        // [WHEN] validFrom is given. [THEN] All documented fields are returned, as in the second example.
        Payload.Add('validFrom', Format(CurrentDateTime() + 3600000, 0, 9));
        Request.Replace('payload', Payload);
        Answer := CallSuccess("Message Type ori"::"CSP.Maintenance.Prepare", Request, LanguageId);
        CompareFields(Fields, Answer, '', 'Maintenance.Prepare with validFrom');
        CompareExample(Examples, 1, Answer);
        RemoveRequest(Answer);
    end;

    local procedure VerifyPermissionSetsPrepare(LanguageId: Integer)
    var
        Examples: JsonArray;
        Permissions: JsonArray;
        Permission: JsonObject;
        Request: JsonObject;
        Payload: JsonObject;
        Answer: JsonObject;
        Index: Integer;
    begin
        // [GIVEN] A request to create a tenant set with one line.
        Initialize();
        Permission.Add('objectType', 'Table Data');
        Permission.Add('objectId', 18);
        Permission.Add('read', 'Yes');
        Permissions.Add(Permission);
        Payload.Add('action', 'Create');
        Payload.Add('roleId', 'XCSP203-SHAPE');
        Payload.Add('addPermissions', Permissions);
        Request.Add('payload', Payload);

        // [WHEN] It is prepared. [THEN] The documented fields and all five examples match the answer.
        Answer := CallSuccess("Message Type ori"::"CSP.PermissionSets.Prepare", Request, LanguageId);
        CompareFields(ResponseFields("Message Type ori"::"CSP.PermissionSets.Prepare", LanguageId), Answer, '', 'PermissionSets.Prepare');
        Examples := HelpChapter("Message Type ori"::"CSP.PermissionSets.Prepare", 'examples', LanguageId).AsArray();
        Assert.AreEqual(5, Examples.Count(), 'Every example is checked.');
        for Index := 0 to Examples.Count() - 1 do
            CompareExample(Examples, Index, Answer);
        RemoveRequest(Answer);
    end;

    local procedure VerifySuperUsersGet(LanguageId: Integer)
    var
        TargetUser: Record User;
        AccessControl: Record "Access Control";
        Fields: JsonArray;
        Examples: JsonArray;
        Field: JsonToken;
        Answer: JsonObject;
        ExampleAnswer: JsonObject;
        Users: Integer;
    begin
        // [GIVEN] At least one user holds SUPER.
        Initialize();
        TargetUser."User Security ID" := CreateGuid();
        TargetUser."User Name" := CopyStr('CSP203-' + DelChr(Format(CreateGuid(), 0, 4), '=', '-'), 1, MaxStrLen(TargetUser."User Name"));
        TargetUser.State := TargetUser.State::Disabled;
        TargetUser.Insert(true);
        AssignRole(TargetUser."User Security ID", 'SUPER');
        Fields := ResponseFields("Message Type ori"::"CSP.SuperUsers.Get", LanguageId);
        Examples := HelpChapter("Message Type ori"::"CSP.SuperUsers.Get", 'examples', LanguageId).AsArray();
        Assert.AreEqual(1, Examples.Count(), 'Every example is checked.');

        // [WHEN] The published example request is sent. [THEN] The documented fields and the example match the answer.
        Answer := CallSuccess("Message Type ori"::"CSP.SuperUsers.Get", Examples.GetObject(0).GetObject('request').GetObject('data'), LanguageId);
        CompareFields(Fields, Answer, '', 'SuperUsers.Get');
        CompareExample(Examples, 0, Answer);

        // [THEN] The user in the example has every field documented for a user.
        ExampleAnswer := Examples.GetObject(0).GetObject('response');
        foreach Field in Fields do
            if Field.AsObject().GetText('name') = 'users' then begin
                Users += 1;
                CompareFields(Field.AsObject().GetArray('children'), ExampleAnswer.GetArray('users').GetObject(0), '', 'SuperUsers.Get example user');
            end;
        Assert.AreEqual(1, Users, 'The users field is documented once.');

        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        AccessControl.DeleteAll();
        TargetUser.Delete();
    end;

    local procedure VerifyPayloadPathData(MessageType: Enum "Message Type ori"; LanguageId: Integer)
    begin
        Assert.AreEqual('data', HelpChapter(MessageType, 'response', LanguageId).AsObject().GetText('payloadPath'), TypeName(MessageType));
    end;

    /// <summary>
    /// Returns the documented fields, after checking that the help does not place them below the top level. Foundation can
    /// add "status", "code" and "warnings" to the served chapter of any type; they are left out unless the type declares them.
    /// </summary>
    local procedure ResponseFields(MessageType: Enum "Message Type ori"; LanguageId: Integer) Result: JsonArray
    var
        Contract: Interface "Msg Contract ori";
        Declared: JsonObject;
        Chapter: JsonObject;
        Field: JsonToken;
        DeclaredNames: List of [Text];
        FieldName: Text;
    begin
        Contract := MessageType;
        Assert.IsTrue(Contract.GetResponse(Declared), TypeName(MessageType));
        foreach Field in Declared.GetArray('fields') do
            DeclaredNames.Add(Field.AsObject().GetText('name'));

        Chapter := HelpChapter(MessageType, 'response', LanguageId).AsObject();
        Assert.IsFalse(Chapter.Contains('payloadPath'), TypeName(MessageType) + ' answers at the top level, so the help has no payloadPath.');
        foreach Field in Chapter.GetArray('fields') do begin
            FieldName := Field.AsObject().GetText('name');
            if DeclaredNames.Contains(FieldName) or not (FieldName in ['status', 'code', 'warnings']) then
                Result.Add(Field.Clone());
        end;
        Assert.AreEqual(DeclaredNames.Count(), Result.Count(), TypeName(MessageType) + ' serves every declared field.');
    end;

    local procedure TypeName(MessageType: Enum "Message Type ori"): Text
    begin
        exit(MessageType.Names().Get(MessageType.Ordinals().IndexOf(MessageType.AsInteger())));
    end;

    /// <summary>Returns a served help chapter. Both chapters of a type come from one call, which is kept for the next chapter.</summary>
    local procedure HelpChapter(MessageType: Enum "Message Type ori"; ChapterName: Text; LanguageId: Integer) Chapter: JsonToken
    var
        Request: JsonObject;
        Response: JsonObject;
        MessageTypes: JsonArray;
        Chapters: JsonArray;
        RowKey: Text;
    begin
        RowKey := TypeName(MessageType) + '|' + Format(LanguageId);
        if HelpRowKey <> RowKey then begin
            MessageTypes.Add(TypeName(MessageType));
            Chapters.Add('response');
            Chapters.Add('examples');
            Request.Add('messageTypes', MessageTypes);
            Request.Add('chapters', Chapters);
            Response := Dispatch("Message Type ori"::"Help.Implementation.Get", Request, LanguageId);
            Assert.IsFalse(Response.Contains('code'), LastResponse);
            HelpRow := Response.GetArray('result').GetObject(0);
            HelpRowKey := RowKey;
        end;
        Assert.IsTrue(HelpRow.Get(ChapterName, Chapter), RowKey + ' serves the chapter ' + ChapterName);
    end;

    /// <summary>Compares documented and returned fields in both directions. NotReturned lists the conditional fields that must be absent.</summary>
    local procedure CompareFields(Fields: JsonArray; Answer: JsonObject; NotReturned: Text; Path: Text)
    var
        Field: JsonToken;
        Value: JsonToken;
        Documented: List of [Text];
        Absent: List of [Text];
        FieldName: Text;
    begin
        if NotReturned <> '' then
            Absent := NotReturned.Split(',');
        foreach Field in Fields do begin
            FieldName := Field.AsObject().GetText('name');
            Assert.IsFalse(Documented.Contains(FieldName), Path + ' documents a field twice: ' + FieldName);
            Documented.Add(FieldName);
            if Absent.Contains(FieldName) then
                Assert.IsFalse(Answer.Contains(FieldName), Path + ' returns a conditional field: ' + FieldName)
            else begin
                Assert.IsTrue(Answer.Get(FieldName, Value), Path + ' documents a field that is not returned: ' + FieldName);
                Assert.AreEqual(JsonTypeOf(Value), Field.AsObject().GetText('type'), Path + ' type of ' + FieldName);
            end;
        end;
        foreach FieldName in Absent do
            Assert.IsTrue(Documented.Contains(FieldName), Path + ' does not document the conditional field ' + FieldName);
        foreach FieldName in Answer.Keys() do
            if FieldName <> 'status' then
                Assert.IsTrue(Documented.Contains(FieldName), Path + ' returns a field that is not documented: ' + FieldName);
    end;

    /// <summary>Compares the example answer with a real one in both directions, "status" included.</summary>
    local procedure CompareExample(Examples: JsonArray; Index: Integer; Answer: JsonObject)
    var
        Example: JsonObject;
        Shown: JsonToken;
        Returned: JsonToken;
        FieldName: Text;
        Path: Text;
    begin
        Example := Examples.GetObject(Index).GetObject('response');
        Path := Examples.GetObject(Index).GetText('title');
        foreach FieldName in Example.Keys() do begin
            Assert.IsTrue(Answer.Get(FieldName, Returned), Path + ' shows a field that is not returned: ' + FieldName);
            Example.Get(FieldName, Shown);
            Assert.AreEqual(JsonTypeOf(Returned), JsonTypeOf(Shown), Path + ' type of ' + FieldName);
        end;
        foreach FieldName in Answer.Keys() do
            Assert.IsTrue(Example.Contains(FieldName), Path + ' leaves out a returned field: ' + FieldName);
    end;

    local procedure JsonTypeOf(Value: JsonToken): Text
    var
        ValueText: Text;
    begin
        if Value.IsArray() then
            exit('array');
        if Value.IsObject() then
            exit('object');
        Value.WriteTo(ValueText);
        if ValueText.StartsWith('"') then
            exit('string');
        if ValueText in ['true', 'false'] then
            exit('boolean');
        exit('integer');
    end;

    local procedure CallSuccess(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer) Response: JsonObject
    begin
        Response := Dispatch(MessageType, Request, LanguageId);
        Assert.AreEqual('Success', Response.GetText('status'), LastResponse);
    end;

    local procedure Dispatch(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
        Clear(LastResponse);
        ResponseContent.GetSubText(LastResponse, 1);
        Assert.IsTrue(Response.ReadFrom(LastResponse), 'Dispatcher must return JSON. ' + CopyStr(LastResponse, 1, 500));
    end;

    local procedure RemoveRequest(Answer: JsonObject)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
    begin
        Request.Get(Answer.GetText('requestId'));
        Audit.SetRange("Request Id", Request.Id);
        Audit.DeleteAll();
        Request.Delete();
    end;

    local procedure Initialize()
    begin
        PermissionsMock.Set('SUPER');
        AssignRole(UserSecurityId(), CspRoleTok);
    end;

    local procedure AssignRole(UserSid: Guid; RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", RoleId);
        if not AccessControl.IsEmpty() then
            exit;
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := RoleId;
        AccessControl.Scope := AccessControl.Scope::System;
        if RoleId = CspRoleTok then
            Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Insert();
    end;
}

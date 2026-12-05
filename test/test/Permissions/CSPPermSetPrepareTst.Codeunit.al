namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests of the tenant permission set change type and the CSP.PermissionSets.Prepare message type (CSP#20 AC2).</summary>
codeunit 98450 "CSP PermSet Prepare Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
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
    begin
        Initialize();
        Payload := SetPayload('Edit', CspRoleTok);
        Payload.Add('addPermissions', PermissionArray('Table Data', 18, 'Yes', '', '', '', ''));
        asserterror Prepare(Payload);
        Assert.ExpectedError('is a system or extension permission set and cannot be edited');
    end;

    /// <summary>Create with an id that is taken by any permission set is refused.</summary>
    [Test]
    procedure Scenario_AC02_Create_ExistingId_Refused()
    var
        Payload: JsonObject;
    begin
        Initialize();
        asserterror Prepare(SetPayload('Create', 'SUPER'));
        Assert.ExpectedError('already exists');
        Payload := SetPayload('Create', 'XCSP20-BAD');
        Payload.Add('addPermissions', PermissionArray('Table Data', 18, 'Always', '', '', '', ''));
        asserterror Prepare(Payload);
        Assert.ExpectedError('read');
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
        RequestContent: BigText;
        ResponseContent: BigText;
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
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 500);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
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

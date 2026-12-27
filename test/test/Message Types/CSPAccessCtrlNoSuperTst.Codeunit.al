namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Utilities;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Tests CSP.AccessControl.Prepare, CSP.Maintenance.Prepare, CSP.PermissionSets.Prepare and CSP.DatabaseLocks.Get for a caller without any CSP route. The merged CSP gate lets all-company SUPER through,
/// so these scenarios remove the caller's SUPER row. They live in their own codeunit because the caller's rights stay cached
/// for the rest of the session; PermissionsMock restores SUPER at the end of each scenario.
/// </summary>
codeunit 98422 "CSP AccessCtrl NoSuper Tst ori"
{
    Subtype = Test;

    var
        TempSuper: Record "Access Control" temporary;
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        CspFullRoleTok: Label 'BIFROST CSPFull ori', Locked = true;
        TargetRoleTok: Label 'BIFROST CSPRead ori', Locked = true;
        NewSetTok: Label 'XCSP168-REFUSED', Locked = true;
        LastResponse: Text;

    /// <summary>A user without the CSP set and without all-company SUPER is refused before anything is written.</summary>
    [Test]
    procedure Scenario_AC01_NonCspUser_Refused()
    var
        UserSid: Guid;
        RequestCount: Integer;
    begin
        Initialize();
        UserSid := NewUser();
        RequestCount := CountRequests();
        DropSuper();
        VerifyError(Call(AddRequest(UserSid, TargetRoleTok), 1033), 'PermissionDenied', 'Support/CSP users');
        Assert.AreEqual(RequestCount, CountRequests(), 'A refused call must not create a change request.');
        RestoreSuper();
    end;

    /// <summary>The type is hidden from a caller without a CSP route.</summary>
    [Test]
    procedure Scenario_AC05_Contract_HiddenFromNonCspUser()
    var
        MessageType: Interface "Msg Interface ori";
    begin
        Initialize();
        MessageType := "Message Type ori"::"CSP.AccessControl.Prepare";
        DropSuper();
        Assert.IsFalse(MessageType.IsEnabled(), 'The type must be hidden from a non-CSP user.');
        RestoreSuper();
    end;

    /// <summary>CSP#168. CSP.Maintenance.Prepare refuses a user without a CSP route in English and stages nothing.</summary>
    [Test]
    procedure Scenario_CSP168_Maintenance_Refused1033()
    begin
        VerifyMaintenanceRefused(1033);
    end;

    /// <summary>CSP#168. CSP.Maintenance.Prepare refuses a user without a CSP route in Icelandic and stages nothing.</summary>
    [Test]
    procedure Scenario_CSP168_Maintenance_Refused1039()
    begin
        VerifyMaintenanceRefused(1039);
    end;

    /// <summary>CSP#168. CSP.PermissionSets.Prepare refuses a user without a CSP route in English and stages nothing.</summary>
    [Test]
    procedure Scenario_CSP168_PermissionSets_Refused1033()
    begin
        VerifyPermissionSetsRefused(1033);
    end;

    /// <summary>CSP#168. CSP.PermissionSets.Prepare refuses a user without a CSP route in Icelandic and stages nothing.</summary>
    [Test]
    procedure Scenario_CSP168_PermissionSets_Refused1039()
    begin
        VerifyPermissionSetsRefused(1039);
    end;

    /// <summary>CSP#168. CSP.DatabaseLocks.Get refuses a user without a CSP route in English and returns no lock data.</summary>
    [Test]
    procedure Scenario_CSP168_DatabaseLocks_Refused1033()
    begin
        VerifyDatabaseLocksRefused(1033);
    end;

    /// <summary>CSP#168. CSP.DatabaseLocks.Get refuses a user without a CSP route in Icelandic and returns no lock data.</summary>
    [Test]
    procedure Scenario_CSP168_DatabaseLocks_Refused1039()
    begin
        VerifyDatabaseLocksRefused(1039);
    end;

    local procedure VerifyMaintenanceRefused(LanguageId: Integer)
    var
        FeatureKey: Record "Feature Key";
        Payload: JsonObject;
        RequestJson: JsonObject;
        EnabledBefore: Option;
    begin
        Initialize();
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        FeatureKey.FindFirst();
        EnabledBefore := FeatureKey.Enabled;
        Payload.Add('featureId', FeatureKey.ID);
        Payload.Add('enabled', FeatureKey.Enabled <> FeatureKey.Enabled::"All Users");
        RequestJson.Add('changeType', 'FeatureToggle');
        RequestJson.Add('payload', Payload);

        VerifyPrepareRefused("Message Type ori"::"CSP.Maintenance.Prepare", RequestJson, LanguageId);

        FeatureKey.Get(FeatureKey.ID);
        Assert.AreEqual(EnabledBefore, FeatureKey.Enabled, 'A refused call must not switch the feature.');
    end;

    local procedure VerifyPermissionSetsRefused(LanguageId: Integer)
    var
        TenantPermissionSet: Record "Tenant Permission Set";
        Payload: JsonObject;
        RequestJson: JsonObject;
    begin
        Initialize();
        TenantPermissionSet.SetRange("Role ID", NewSetTok);
        Assert.IsTrue(TenantPermissionSet.IsEmpty(), 'The permission set must not exist before the call.');
        Payload.Add('action', 'Create');
        Payload.Add('roleId', NewSetTok);
        Payload.Add('name', 'CSP168 refused');
        RequestJson.Add('payload', Payload);

        VerifyPrepareRefused("Message Type ori"::"CSP.PermissionSets.Prepare", RequestJson, LanguageId);

        Assert.IsTrue(TenantPermissionSet.IsEmpty(), 'A refused call must not create the permission set.');
    end;

    /// <summary>
    /// Sends the same valid request twice: without a CSP route it is refused and stages nothing, and with SUPER back it
    /// stages one request. The second call proves that only the missing route stopped the first one.
    /// </summary>
    local procedure VerifyPrepareRefused(MessageType: Enum "Message Type ori"; RequestJson: JsonObject; LanguageId: Integer)
    var
        Response: JsonObject;
        RequestCount: Integer;
        AuditCount: Integer;
    begin
        RequestCount := CountRequests();
        AuditCount := CountAudits();
        DropSuper();
        Response := VerifyGateRefusal(MessageType, RequestJson, LanguageId);
        RestoreSuper();
        Assert.IsFalse(Response.Contains('requestId'), 'A refusal must not name a change request. ' + LastResponse);
        Assert.IsFalse(Response.Contains('confirmUrl'), 'A refusal must not carry a confirmation link. ' + LastResponse);
        Assert.IsFalse(Response.Contains('preview'), 'A refusal must not show a preview. ' + LastResponse);
        Assert.AreEqual(RequestCount, CountRequests(), 'A refused call must not create a change request.');
        Assert.AreEqual(AuditCount, CountAudits(), 'A refused call must not write an audit row.');

        Response := Call(MessageType, RequestJson, LanguageId);
        Assert.AreEqual('Success', TextOf(Response, 'status'), 'The same request must be accepted from a user with a CSP route. ' + LastResponse);
        Assert.AreEqual(RequestCount + 1, CountRequests(), 'The accepted call must stage one change request.');
        RemoveStagedRequest(TextOf(Response, 'requestId'));
        Assert.AreEqual(RequestCount, CountRequests(), 'The test must remove the change request it staged.');
        Assert.AreEqual(AuditCount, CountAudits(), 'The test must remove the audit rows it caused.');
    end;

    local procedure RemoveStagedRequest(RequestIdText: Text)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        RequestId: Guid;
    begin
        Evaluate(RequestId, RequestIdText);
        Audit.SetRange("Request Id", RequestId);
        Audit.DeleteAll();
        Request.Get(RequestId);
        Request.Delete();
    end;

    local procedure VerifyDatabaseLocksRefused(LanguageId: Integer)
    var
        RequestJson: JsonObject;
        Response: JsonObject;
    begin
        Initialize();
        DropSuper();
        Response := VerifyGateRefusal("Message Type ori"::"CSP.DatabaseLocks.Get", RequestJson, LanguageId);
        RestoreSuper();
        Assert.IsFalse(Response.Contains('locks'), 'A refusal must not return locks. ' + LastResponse);
        Assert.IsFalse(Response.Contains('count'), 'A refusal must not return the number of locks. ' + LastResponse);
        Assert.IsFalse(Response.Contains('truncated'), 'A refusal must not describe the snapshot. ' + LastResponse);

        Response := Call("Message Type ori"::"CSP.DatabaseLocks.Get", RequestJson, LanguageId);
        Assert.AreEqual('Success', TextOf(Response, 'status'), 'The same request must be accepted from a user with a CSP route. ' + LastResponse);
        Assert.IsTrue(Response.Contains('locks'), 'The accepted call must return the locks. ' + LastResponse);
    end;

    /// <summary>Checks that the type is hidden and that the real type answers with the refusal of the CSP gate in the call language.</summary>
    local procedure VerifyGateRefusal(MessageType: Enum "Message Type ori"; RequestJson: JsonObject; LanguageId: Integer) Response: JsonObject
    var
        Gate: Codeunit "CSP Gate ori";
        Implementation: Interface "Msg Interface ori";
        ExpectedError: Text;
        ExpectedNextStep: Text;
    begin
        ExpectedError := 'Support/CSP users';
        ExpectedNextStep := 'Ask a user administrator';
        if LanguageId = 1039 then begin
            ExpectedError := 'CSP-notendur';
            ExpectedNextStep := 'Biddu notendastjóra';
        end;
        Assert.AreEqual('', Gate.GetRoute(), 'The caller must have no CSP route.');
        Implementation := MessageType;
        Assert.IsFalse(Implementation.IsEnabled(), 'The type must be hidden from a user without a CSP route.');
        Response := Call(MessageType, RequestJson, LanguageId);
        VerifyError(Response, 'PermissionDenied', ExpectedError);
        Assert.IsTrue(TextOf(Response, 'nextStep').Contains(ExpectedNextStep), 'The next step must be in the call language. ' + LastResponse);
        Assert.IsTrue(TextOf(Response, 'nextStep').Contains(CspRoleTok), 'The next step must name the CSP permission set. ' + LastResponse);
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, CspFullRoleTok);
        AccessControl.DeleteAll();
    end;

    /// <summary>Removes the caller's all-company SUPER without triggers (Business Central refuses to remove the last SUPER user) and remembers the rows.</summary>
    local procedure DropSuper()
    var
        AccessControl: Record "Access Control";
    begin
        TempSuper.Reset();
        TempSuper.DeleteAll();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        if AccessControl.FindSet() then
            repeat
                TempSuper := AccessControl;
                TempSuper.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll(false);
    end;

    /// <summary>Puts the removed SUPER rows back before the test ends: the runner validates that a SUPER user exists.</summary>
    local procedure RestoreSuper()
    var
        AccessControl: Record "Access Control";
    begin
        if TempSuper.FindSet() then
            repeat
                AccessControl := TempSuper;
                if AccessControl.Insert() then;
            until TempSuper.Next() = 0;
        TempSuper.DeleteAll();
    end;

    local procedure Call(RequestJson: JsonObject; LanguageId: Integer): JsonObject
    begin
        exit(Call("Message Type ori"::"CSP.AccessControl.Prepare", RequestJson, LanguageId));
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; RequestJson: JsonObject; LanguageId: Integer) Response: JsonObject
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
        ResponseText: Text;
    begin
        RequestJson.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'csp-accessctrl-prepare-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 800);
    end;

    local procedure VerifyError(Response: JsonObject; ExpectedCode: Text; ExpectedText: Text)
    var
        Token: JsonToken;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'The call must be refused. ' + LastResponse);
        Response.Get('code', Token);
        Assert.AreEqual(ExpectedCode, Token.AsValue().AsText(), 'Wrong error code. ' + LastResponse);
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error text must contain ' + ExpectedText + '. ' + LastResponse);
    end;

    local procedure AddRequest(UserSid: Guid; RoleId: Text) RequestJson: JsonObject
    begin
        RequestJson.Add('action', 'Add');
        RequestJson.Add('userSecurityId', Format(UserSid, 0, 4));
        RequestJson.Add('roleId', RoleId);
    end;

    local procedure CountRequests(): Integer
    var
        Request: Record "CSP Change Request ori";
    begin
        exit(Request.Count());
    end;

    local procedure CountAudits(): Integer
    var
        Audit: Record "CSP Change Audit ori";
    begin
        exit(Audit.Count());
    end;

    local procedure TextOf(Response: JsonObject; KeyName: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Response.Get(KeyName, Token), KeyName + ' is missing. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure NewUser(): Guid
    var
        User: Record User;
    begin
        // Disabled so the insert does not take a full-user seat. The AL-Go test container allows 10 full users.
        User.Init();
        User."User Security ID" := CreateGuid();
        User."User Name" := CopyStr('CSPPRE' + Format(CreateGuid(), 8, 3), 1, MaxStrLen(User."User Name"));
        User.State := User.State::Disabled;
        User.Insert(true);
        exit(User."User Security ID");
    end;
}

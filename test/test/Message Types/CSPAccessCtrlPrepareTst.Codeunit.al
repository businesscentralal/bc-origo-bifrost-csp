namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests CSP.AccessControl.Prepare through Foundation's Dispatcher in 1033 and 1039.</summary>
codeunit 98421 "CSP AccessCtrl Prepare Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        CspFullRoleTok: Label 'BIFROST CSPFull ori', Locked = true;
        TargetRoleTok: Label 'BIFROST CSPRead ori', Locked = true;
        CspAppIdTok: Label '8f42bceb-ae75-4611-b786-3775d870a86c', Locked = true;
        LastResponse: Text;

    /// <summary>Add prepares a pending request with a link and leaves Access Control unchanged, English.</summary>
    [Test]
    procedure Scenario_AC02_Add_PreparesPendingRequest1033()
    var
        Request: Record "CSP Change Request ori";
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        Data := VerifySuccess(Call(AddRequest(UserSid, TargetRoleTok), 1033));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(Request.Get(RequestId), 'The change request must exist. ' + LastResponse);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request must be pending.');
        Assert.AreEqual('Pending', GetText(Data, 'status'), 'The response status must be Pending.');
        Assert.AreNotEqual('', GetText(Data, 'confirmUrl'), 'The response must carry the confirmation link.');
        Assert.AreNotEqual('', GetText(Data, 'expiresAt'), 'The response must carry the expiry time.');
        Assert.AreEqual('System', GetText(Data, 'scope'), 'The scope is resolved from the permission set.');
        Assert.AreEqual(CspAppIdTok, GetText(Data, 'appId'), 'The app is resolved from the permission set.');
        Assert.IsFalse(GetBool(Data, 'privileged'), 'BIFROST CSPRead ori is not privileged.');
        Assert.IsTrue(GetText(Data, 'summary').Contains('Add permission set'), 'The summary must be English.');
        Assert.IsFalse(HasRole(UserSid, TargetRoleTok), 'Prepare must not change Access Control.');
    end;

    /// <summary>Add prepares a pending request, Icelandic texts.</summary>
    [Test]
    procedure Scenario_AC02_Add_PreparesPendingRequest1039()
    var
        Data: JsonObject;
        UserSid: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        Data := VerifySuccess(Call(AddRequest(UserSid, TargetRoleTok), 1039));
        Assert.IsTrue(GetText(Data, 'summary').Contains('Bæta heimildasamstæðunni'), 'The summary must be Icelandic. ' + LastResponse);
        Assert.IsTrue(GetText(Data, 'nextStep').Contains('Framkvæma'), 'nextStep must be Icelandic. ' + LastResponse);
        Assert.IsFalse(HasRole(UserSid, TargetRoleTok), 'Prepare must not change Access Control.');
    end;

    /// <summary>A prepared add is applied only by Confirm, and then assigns the permission set.</summary>
    [Test]
    procedure Scenario_AC03_PreparedAdd_ConfirmApplies()
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize(true);
        UserSid := NewUser();
        Data := VerifySuccess(Call(AddRequest(UserSid, TargetRoleTok), 1033));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Confirm must apply the prepared change: ' + ResultText);
        Assert.IsTrue(HasRole(UserSid, TargetRoleTok), 'After Confirm the user has the permission set.');
    end;

    /// <summary>Remove of an assigned set is prepared by user name and keeps the four-eyes option.</summary>
    [Test]
    procedure Scenario_AC02_RemoveByUserName_FourEyes()
    var
        Request: Record "CSP Change Request ori";
        User: Record User;
        RequestJson: JsonObject;
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        AssignRole(UserSid, TargetRoleTok);
        User.Get(UserSid);
        RequestJson.Add('action', 'remove');
        RequestJson.Add('userName', User."User Name");
        RequestJson.Add('roleId', TargetRoleTok);
        RequestJson.Add('requireDifferentConfirmer', true);
        Data := VerifySuccess(Call(RequestJson, 1033));
        Assert.AreEqual('Remove', GetText(Data, 'action'), 'The action is normalised.');
        Assert.AreEqual(LowerCase(Format(UserSid, 0, 4)), GetText(Data, 'userSecurityId'), 'The user is resolved from the user name.');
        Assert.IsTrue(GetBool(Data, 'requireDifferentConfirmer'), 'The four-eyes option is echoed.');
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Request.Get(RequestId);
        Assert.IsTrue(Request."Require Different Confirmer", 'The four-eyes option is stored on the request.');
        Assert.IsTrue(HasRole(UserSid, TargetRoleTok), 'Prepare must not remove the permission set.');
    end;

    /// <summary>Remove of a set the user does not have is refused before any write.</summary>
    [Test]
    procedure Scenario_AC04_RemoveNotAssigned_PreconditionFailed()
    var
        RequestJson: JsonObject;
        UserSid: Guid;
        RequestCount: Integer;
    begin
        Initialize(true);
        UserSid := NewUser();
        RequestJson := AddRequest(UserSid, TargetRoleTok);
        RequestJson.Replace('action', 'Remove');
        RequestCount := CountRequests();
        VerifyError(Call(RequestJson, 1033), 'PreconditionFailed', 'does not have this permission set');
        Assert.AreEqual(RequestCount, CountRequests(), 'A refused call must not create a change request.');
    end;

    /// <summary>Add of a set the user already has is refused, Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_AddAssigned_PreconditionFailed1039()
    var
        UserSid: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        AssignRole(UserSid, TargetRoleTok);
        VerifyError(Call(AddRequest(UserSid, TargetRoleTok), 1039), 'PreconditionFailed', 'Ekki er hægt að undirbúa');
    end;

    /// <summary>An unknown user is RecordNotFound, English and Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_UnknownUser_RecordNotFound()
    begin
        Initialize(true);
        VerifyError(Call(AddRequest(CreateGuid(), TargetRoleTok), 1033), 'RecordNotFound', 'does not exist');
        VerifyError(Call(AddRequest(CreateGuid(), TargetRoleTok), 1039), 'RecordNotFound', 'er ekki til');
    end;

    /// <summary>An unknown permission set is RecordNotFound.</summary>
    [Test]
    procedure Scenario_AC04_UnknownRole_RecordNotFound()
    begin
        Initialize(true);
        VerifyError(Call(AddRequest(NewUser(), 'NO SUCH SET XYZ'), 1033), 'RecordNotFound', 'NO SUCH SET XYZ');
    end;

    /// <summary>A missing action is MissingParameter in Icelandic; a wrong one is InvalidParameterFormat.</summary>
    [Test]
    procedure Scenario_AC04_BadAction_Refused()
    var
        RequestJson: JsonObject;
        UserSid: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        RequestJson := AddRequest(UserSid, TargetRoleTok);
        RequestJson.Remove('action');
        VerifyError(Call(RequestJson, 1039), 'MissingParameter', 'vantar');
        RequestJson.Add('action', 'Grant');
        VerifyError(Call(RequestJson, 1033), 'InvalidParameterFormat', 'Add, Remove or Extend');
    end;

    /// <summary>Neither userSecurityId nor userName is MissingParameter; a bad GUID is InvalidParameterFormat.</summary>
    [Test]
    procedure Scenario_AC04_BadUser_Refused()
    var
        RequestJson: JsonObject;
    begin
        Initialize(true);
        RequestJson.Add('action', 'Add');
        RequestJson.Add('roleId', TargetRoleTok);
        VerifyError(Call(RequestJson, 1033), 'MissingParameter', 'userSecurityId or userName');
        RequestJson.Add('userSecurityId', 'not-a-guid');
        VerifyError(Call(RequestJson, 1033), 'InvalidParameterFormat', 'GUID');
    end;

    /// <summary>Adding SUPER is prepared but flagged privileged.</summary>
    [Test]
    procedure Scenario_AC02_AddSuper_FlaggedPrivileged()
    var
        RequestJson: JsonObject;
        Data: JsonObject;
    begin
        Initialize(true);
        RequestJson := AddRequest(NewUser(), 'SUPER');
        RequestJson.Add('scope', 'System');
        RequestJson.Add('reason', 'Support case');
        RequestJson.Add('approveAutoRevoke', true);
        Data := VerifySuccess(Call(RequestJson, 1033));
        Assert.IsTrue(GetBool(Data, 'privileged'), 'Adding SUPER must be flagged privileged.');
    end;

    /// <summary>D3 (#41): adding SUPER without requireDifferentConfirmer forces four eyes; the preparer is refused and another user can confirm.</summary>
    [Test]
    procedure Scenario_41_AC01_AddSuper_ForcedFourEyes()
    begin
        VerifyPrivilegedFourEyes('Add', 'SUPER', false, false);
    end;

    /// <summary>D3 (#41): adding SECURITY with requireDifferentConfirmer false still forces four eyes.</summary>
    [Test]
    procedure Scenario_41_AC02_AddSecurity_FalseIsOverridden()
    begin
        VerifyPrivilegedFourEyes('Add', 'SECURITY', true, false);
    end;

    /// <summary>D3 (#41): removing SUPER forces four eyes, is privileged and warns on the confirmation page.</summary>
    [Test]
    procedure Scenario_41_AC03_RemoveSuper_ForcedFourEyes()
    begin
        VerifyPrivilegedFourEyes('Remove', 'SUPER', false, false);
    end;

    /// <summary>D3 (#41): removing SECURITY with requireDifferentConfirmer false still forces four eyes, in Icelandic too.</summary>
    [Test]
    procedure Scenario_41_AC04_RemoveSecurity_ForcedFourEyes1039()
    begin
        VerifyPrivilegedFourEyes('Remove', 'SECURITY', true, true);
    end;

    /// <summary>D3 (#41): a plain permission set keeps four eyes optional for Add and Remove and is not privileged.</summary>
    [Test]
    procedure Scenario_41_AC05_PlainSet_NotForced()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestJson: JsonObject;
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
    begin
        Initialize(true);
        UserSid := NewUser();
        Data := VerifySuccess(Call(AddRequest(UserSid, TargetRoleTok), 1033));
        Assert.IsFalse(GetBool(Data, 'requireDifferentConfirmer'), 'A plain Add keeps four eyes off.');
        Assert.IsFalse(GetBool(Data, 'privileged'), 'A plain Add is not privileged.');

        AssignRole(UserSid, TargetRoleTok);
        RequestJson.Add('action', 'Remove');
        RequestJson.Add('userSecurityId', Format(UserSid, 0, 4));
        RequestJson.Add('roleId', TargetRoleTok);
        Data := VerifySuccess(Call(RequestJson, 1033));
        Assert.IsFalse(GetBool(Data, 'requireDifferentConfirmer'), 'A plain Remove keeps four eyes off.');
        Assert.IsFalse(GetBool(Data, 'privileged'), 'A plain Remove is not privileged.');
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Request.Get(RequestId);
        Assert.IsFalse(Request."Require Different Confirmer", 'Four eyes stays off on the stored plain request.');
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Warning, true);
        Assert.IsTrue(TempLines.IsEmpty(), 'A plain Remove has no warning line.');
    end;

    /// <summary>D3 (#41): the contract says SUPER and SECURITY always need a second person and the option is optional only for other sets.</summary>
    [Test]
    procedure Scenario_41_AC06_Contract_DescribesForcedFourEyes()
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Contract: JsonObject;
        ContractText: Text;
    begin
        Initialize(true);
        Assert.IsTrue(ContractMgt.GetContract("Message Type ori"::"CSP.AccessControl.Prepare", Contract), 'The type must publish a contract.');
        Contract.WriteTo(ContractText);
        Assert.IsTrue(ContractText.Contains('for SUPER and SECURITY, Add and Remove, it is always true whatever is sent'), 'The parameter must say four eyes is forced for SUPER and SECURITY.');
        Assert.IsTrue(ContractText.Contains('2 hours after the request is applied'), 'The parameter must state the 2-hour default.');
        Assert.IsTrue(ContractText.Contains('at most 8 hours in total'), 'The notes must state the 8-hour total.');
        Assert.IsFalse(ContractText.Contains('send force'), 'No text may suggest force.');
        Assert.IsTrue(ContractText.Contains('Optional for other permission sets'), 'The parameter must say the option is optional for other sets only.');
        Assert.IsTrue(ContractText.Contains('Adding or removing SUPER or SECURITY always needs a second person'), 'The notes must say grant and removal need a second person.');
    end;

    local procedure VerifyPrivilegedFourEyes(Action: Text; RoleId: Text; SendFalse: Boolean; Icelandic: Boolean)
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestJson: JsonObject;
        Data: JsonObject;
        UserSid: Guid;
        RequestId: Guid;
        ResultText: Text;
        LanguageId: Integer;
    begin
        Initialize(true);
        UserSid := NewUser();
        if Action = 'Remove' then
            AssignPermissionSet(UserSid, RoleId);
        RequestJson.Add('action', Action);
        RequestJson.Add('userSecurityId', Format(UserSid, 0, 4));
        RequestJson.Add('roleId', RoleId);
        RequestJson.Add('scope', 'System');
        if Action = 'Add' then begin
            RequestJson.Add('reason', 'Support case');
            RequestJson.Add('approveAutoRevoke', true);
        end;
        if SendFalse then
            RequestJson.Add('requireDifferentConfirmer', false);
        LanguageId := 1033;
        if Icelandic then
            LanguageId := 1039;
        Data := VerifySuccess(Call(RequestJson, LanguageId));
        Assert.IsTrue(GetBool(Data, 'requireDifferentConfirmer'), StrSubstNo('%1 %2 must force four eyes. %3', Action, RoleId, LastResponse));
        Assert.IsTrue(GetBool(Data, 'privileged'), StrSubstNo('%1 %2 must be privileged.', Action, RoleId));
        Evaluate(RequestId, GetText(Data, 'requestId'));
        Request.Get(RequestId);
        Assert.IsTrue(Request."Require Different Confirmer", 'Four eyes must be stored on the request.');

        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Warning, true);
        Assert.AreEqual(1, TempLines.Count(), StrSubstNo('%1 %2 must carry one warning line.', Action, RoleId));

        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'The preparer must not confirm a privileged change.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'A refused preparer leaves the request Pending.');
        Assert.AreEqual(Action = 'Remove', HasRole(UserSid, RoleId), 'Nothing may be applied by the preparer.');

        Request."Requested By" := 'CSP OTHER USER';
        Request.Modify();
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Another user must be able to confirm: ' + ResultText);
        Assert.AreEqual(Action = 'Add', HasRole(UserSid, RoleId), 'The other user applies the change.');
    end;

    local procedure AssignPermissionSet(UserSid: Guid; RoleId: Text)
    var
        AccessControl: Record "Access Control";
        AggregatePermissionSet: Record "Aggregate Permission Set";
    begin
        AggregatePermissionSet.SetRange("Role ID", RoleId);
        AggregatePermissionSet.SetRange(Scope, AggregatePermissionSet.Scope::System);
        AggregatePermissionSet.FindFirst();
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := AggregatePermissionSet."Role ID";
        AccessControl."App ID" := AggregatePermissionSet."App ID";
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    /// <summary>The type is visible to a CSP user (the hidden case is in codeunit 98422) and its effect chapter is a valid write.</summary>
    [Test]
    procedure Scenario_AC05_Contract_VisibilityAndEffect()
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        MessageType: Interface "Msg Interface ori";
        Contract: JsonObject;
    begin
        MessageType := "Message Type ori"::"CSP.AccessControl.Prepare";
        Initialize(true);
        Assert.IsTrue(MessageType.IsEnabled(), 'The type must be visible to a CSP user.');
        ContractMgt.AssertEffectContract("Message Type ori"::"CSP.AccessControl.Prepare");
        Assert.IsTrue(ContractMgt.GetContract("Message Type ori"::"CSP.AccessControl.Prepare", Contract), 'The type must publish a contract.');
    end;

    /// <summary>CSP#205: the help of both elevated access types says what is rounded, stored as text and ignored, in English in both languages.</summary>
    [Test]
    procedure Scenario_205_HelpDescribesAcceptedValues()
    var
        PrepareHelp: Text;
        ListHelp: Text;
        ParameterName: Text;
    begin
        Initialize(true);
        PrepareHelp := HelpText("Message Type ori"::"CSP.AccessControl.Prepare", 1033);
        ListHelp := HelpText("Message Type ori"::"CSP.ElevatedAccess.List", 1033);
        Assert.AreEqual(PrepareHelp, HelpText("Message Type ori"::"CSP.AccessControl.Prepare", 1039), 'The Prepare help is English in both languages.');
        Assert.AreEqual(ListHelp, HelpText("Message Type ori"::"CSP.ElevatedAccess.List", 1039), 'The List help is English in both languages.');

        foreach ParameterName in 'limit,expiringWithinMinutes'.Split(',') do
            Assert.IsTrue(ParameterHelp("Message Type ori"::"CSP.ElevatedAccess.List", ParameterName).Contains('a JSON number with decimals is rounded to a whole number'), 'Rounding of ' + ParameterName);
        Assert.IsTrue(ListHelp.Contains('expiringWithinMinutes or limit cannot be read as a whole number'), 'The List refusal: ' + ListHelp);

        Assert.IsTrue(ParameterHelp("Message Type ori"::"CSP.AccessControl.Prepare", 'reminderMinutes').Contains('a JSON number with decimals is rounded to a whole number'), 'Rounding of reminderMinutes');
        foreach ParameterName in 'reason,ticketReference'.Split(',') do
            Assert.IsTrue(ParameterHelp("Message Type ori"::"CSP.AccessControl.Prepare", ParameterName).Contains('A number or boolean is stored as its text'), 'The stored text of ' + ParameterName);
        foreach ParameterName in 'reason,ticketReference,reminderMinutes,approveAutoRevoke'.Split(',') do
            Assert.IsTrue(ParameterHelp("Message Type ori"::"CSP.AccessControl.Prepare", ParameterName).Contains('Read only when the request is time-bound (see validUntil), otherwise ignored.'), 'When it is read: ' + ParameterName);
        Assert.IsTrue(ParameterHelp("Message Type ori"::"CSP.AccessControl.Prepare", 'validUntil').Contains('A request is time-bound when it is Extend, Add with validUntil, or Add of SUPER or SECURITY. Remove does not read validUntil.'), 'validUntil defines time-bound.');
        Assert.IsTrue(PrepareHelp.Contains('Only when the request is time-bound (see validUntil): reminderMinutes cannot be read as a whole number'), 'The condition in the format refusal: ' + PrepareHelp);
        Assert.IsTrue(PrepareHelp.Contains('correct that parameter as nextStep says. Otherwise check the current assignments; send appId and scope'), 'The advice for a failed precondition: ' + PrepareHelp);
    end;

    local procedure HelpText(MessageType: Enum "Message Type ori"; LanguageId: Integer) Result: Text
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Errors: JsonArray;
        ErrorsText: Text;
        SavedLanguage: Integer;
    begin
        Contract := MessageType;
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Contract.GetParameters(Parameters);
        Contract.GetErrors(Errors);
        GlobalLanguage(SavedLanguage);
        Parameters.WriteTo(Result);
        Errors.WriteTo(ErrorsText);
        Result += ErrorsText;
    end;

    local procedure ParameterHelp(MessageType: Enum "Message Type ori"; ParameterName: Text): Text
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Parameter: JsonToken;
    begin
        Contract := MessageType;
        Contract.GetParameters(Parameters);
        foreach Parameter in Parameters do
            if GetText(Parameter.AsObject(), 'name') = ParameterName then
                exit(GetText(Parameter.AsObject(), 'description'));
        Assert.Fail(ParameterName + ' must be declared.');
    end;

    local procedure Call(RequestJson: JsonObject; LanguageId: Integer) Response: JsonObject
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
        RequestJson.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.AccessControl.Prepare", "Message Version ori"::"1.0", 'csp-accessctrl-prepare-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 800);
    end;

    local procedure VerifySuccess(Response: JsonObject) Data: JsonObject
    var
        Token: JsonToken;
    begin
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'The call must succeed. ' + LastResponse);
        Response.Get('data', Token);
        Data := Token.AsObject();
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

    local procedure GetText(Data: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Data.Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsText());
    end;

    local procedure GetBool(Data: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Data.Get(Name, Token), 'The response must contain ' + Name + '. ' + LastResponse);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure CountRequests(): Integer
    var
        Request: Record "CSP Change Request ori";
    begin
        exit(Request.Count());
    end;

    local procedure Initialize(AsCspUser: Boolean)
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleTok, CspFullRoleTok);
        AccessControl.DeleteAll();
        if AsCspUser then
            AssignRole(UserSecurityId(), CspRoleTok);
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

    local procedure AssignRole(UserSid: Guid; RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSid;
        AccessControl."Role ID" := RoleId;
        Evaluate(AccessControl."App ID", CspAppIdTok);
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure HasRole(UserSid: Guid; RoleId: Text): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", RoleId);
        exit(not AccessControl.IsEmpty());
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Security.AccessControl;
using System.Utilities;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Tests CSP.AccessControl.Prepare for a caller without any CSP route. The merged CSP gate lets all-company SUPER through,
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

    local procedure Call(RequestJson: JsonObject; LanguageId: Integer) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.AccessControl.Prepare", "Message Version ori"::"1.0", 'csp-accessctrl-prepare-test', '', '',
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

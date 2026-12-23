namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>
/// Tests of the CSP.Maintenance.Prepare message type through the Dispatcher in 1033 and 1039. The Dispatcher commits, so
/// these tests live apart from the retention and feature tests and change no maintenance setup.
/// </summary>
codeunit 98441 "CSP Maintenance Msg Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        EnglishDescriptionTxt: Label 'Prepares a maintenance setup change (retention policy, feature toggle) as a change request to apply in Business Central. Changes nothing itself.', Locked = true;
        IcelandicDescriptionTxt: Label 'Undirbýr breytingu á viðhaldsuppsetningu (varðveislustefna, eiginleikarofi) sem breytingarbeiðni til framkvæmdar í Business Central. Breytir engu sjálft.', Locked = true;
        LastResponse: Text;

    /// <summary>Through the Dispatcher in English: a CSP user prepares a feature toggle and gets the preview.</summary>
    [Test]
    procedure Scenario_AC04_Prepare_Dispatcher_1033()
    begin
        Initialize();
        VerifyPrepare(1033, 'must be RetentionPolicy', 'Enabled for', 'choose Apply before expiresAt');
    end;

    /// <summary>Through the Dispatcher in Icelandic: the refusal text is in Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_Prepare_Dispatcher_1039()
    begin
        Initialize();
        VerifyPrepare(1039, 'verður að vera RetentionPolicy', 'Virkt fyrir', 'veldu Framkvæma fyrir expiresAt');
    end;

    /// <summary>The help of the type documents both change types and the reversibility.</summary>
    [Test]
    procedure Scenario_AC04_Help_DocumentsChangeTypes()
    var
        Payload: JsonObject;
        Types: JsonArray;
        ResponseText: Text;
    begin
        Initialize();
        Types.Add('CSP.Maintenance.Prepare');
        Payload.Add('messageTypes', Types);
        CallType("Message Type ori"::"Help.Implementation.Get", 1033, Payload).WriteTo(ResponseText);
        Assert.IsTrue(ResponseText.Contains('RetentionPolicy') and ResponseText.Contains('FeatureToggle'), 'Help must describe the change types. ' + CopyStr(ResponseText, 1, 300));
        Assert.IsTrue(ResponseText.Contains('validFrom'), 'Help must describe the apply window.');
        Assert.IsTrue(ResponseText.Contains('one hour from execution'), 'Help must tell the caller to substitute a UTC time one hour ahead.');
    end;

    /// <summary>CSP#104 AC03. The feature-window example names a UTC substitution and has no fixed calendar timestamp. Language 1033.</summary>
    [Test]
    procedure Scenario_AC03_MaintenanceNoFixedDate1033()
    begin
        Initialize();
        VerifyFeatureExampleText(1033);
    end;

    /// <summary>CSP#104 AC03. The feature-window example names a UTC substitution and has no fixed calendar timestamp. Language 1039.</summary>
    [Test]
    procedure Scenario_AC03_MaintenanceNoFixedDate1039()
    begin
        Initialize();
        VerifyFeatureExampleText(1039);
    end;

    /// <summary>CSP#104 AC04. Replaying the feature example with a reversible feature and a relative validFrom stages Pending. Language 1033.</summary>
    [Test]
    procedure Scenario_AC04_MaintenancePending1033()
    begin
        Initialize();
        VerifyFeatureExamplePending(1033);
    end;

    /// <summary>CSP#104 AC04. Replaying the feature example with a reversible feature and a relative validFrom stages Pending. Language 1039.</summary>
    [Test]
    procedure Scenario_AC04_MaintenancePending1039()
    begin
        Initialize();
        VerifyFeatureExamplePending(1039);
    end;

    /// <summary>CSP#130. The retention example has a period placeholder and the help says how to find a code. Language 1033.</summary>
    [Test]
    procedure Scenario_AC130_RetentionPeriodPlaceholder1033()
    begin
        Initialize();
        VerifyRetentionExampleText(1033);
    end;

    /// <summary>CSP#130. The retention example has a period placeholder and the help says how to find a code. Language 1039.</summary>
    [Test]
    procedure Scenario_AC130_RetentionPeriodPlaceholder1039()
    begin
        Initialize();
        VerifyRetentionExampleText(1039);
    end;

    /// <summary>With session language 1039 the catalogue description is the Icelandic wording.</summary>
    [Test]
    procedure Scenario_AC01_Description_1039()
    begin
        Assert.AreEqual(IcelandicDescriptionTxt, DescriptionIn(1039), 'The 1039 description must be Icelandic.');
    end;

    /// <summary>With session language 1033 the catalogue description is the English wording.</summary>
    [Test]
    procedure Scenario_AC02_Description_1033()
    begin
        Assert.AreEqual(EnglishDescriptionTxt, DescriptionIn(1033), 'The 1033 description must be English.');
    end;

    /// <summary>Edge: 1033, then 1039, then 1033 again: no stale language is served.</summary>
    [Test]
    procedure Scenario_AC02_Description_ReturnToEnglish()
    var
        First: Text;
        Second: Text;
        Third: Text;
    begin
        First := DescriptionIn(1033);
        Second := DescriptionIn(1039);
        Third := DescriptionIn(1033);
        Assert.AreEqual(EnglishDescriptionTxt, First, 'First 1033 description.');
        Assert.AreEqual(IcelandicDescriptionTxt, Second, '1039 description.');
        Assert.AreEqual(EnglishDescriptionTxt, Third, 'Second 1033 description.');
        Assert.AreNotEqual(First, Second, 'The 1039 text must differ from the 1033 text.');
    end;

    local procedure DescriptionIn(LanguageId: Integer) Result: Text
    var
        MaintenancePrepare: Codeunit "CSP Maintenance Prepare ori";
        PriorLanguage: Integer;
    begin
        PriorLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Result := MaintenancePrepare.GetDescription();
        GlobalLanguage(PriorLanguage);
    end;

    local procedure VerifyPrepare(LanguageId: Integer; ExpectedText: Text; ExpectedPreview: Text; ExpectedNextStep: Text)
    var
        FeatureKey: Record "Feature Key";
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        WasOn: Boolean;
    begin
        AssignCspRole();
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        FeatureKey.FindFirst();
        WasOn := FeatureKey.Enabled = FeatureKey.Enabled::"All Users";
        Payload.Add('changeType', 'FeatureToggle');
        Payload.Add('payload', FeaturePayload(FeatureKey.ID, not WasOn));
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Success', Token.AsValue().AsText(), 'A CSP user must be able to prepare. ' + LastResponse);
        Assert.IsTrue(Response.Get('requestStatus', Token), LastResponse);
        Assert.AreEqual('Pending', Token.AsValue().AsText(), 'The status is the contract name in every language. ' + LastResponse);
        Assert.IsTrue(Response.Get('nextStep', Token), LastResponse);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedNextStep), 'The next step must be in the call language. ' + LastResponse);
        Response.Get('confirmUrl', Token);
        Assert.AreNotEqual('', Token.AsValue().AsText(), 'The response must carry the confirmation link.');
        Response.Get('highRisk', Token);
        Assert.IsFalse(Token.AsValue().AsBoolean(), 'A feature toggle is not high risk.');
        Response.Get('reversible', Token);
        Assert.IsTrue(Token.AsValue().AsBoolean(), 'A feature that is not one way can be switched back.');
        Response.Get('preview', Token);
        Assert.IsTrue(Token.AsArray().Count() >= 3, 'The preview lines are expected. ' + LastResponse);
        Assert.IsTrue(HasPreviewLine(Token.AsArray(), ExpectedPreview), 'The preview must be in the call language. ' + LastResponse);
        Response.Get('requestId', Token);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The request must be pending.');
        FeatureKey.Get(FeatureKey.ID);
        Assert.AreEqual(WasOn, FeatureKey.Enabled = FeatureKey.Enabled::"All Users", 'Nothing may be applied by the call.');
        Payload.Replace('changeType', 'UserState');
        Response := Call(LanguageId, Payload);
        Response.Get('status', Token);
        Assert.AreEqual('Error', Token.AsValue().AsText(), 'Another change type must be an error.');
        Response.Get('error', Token);
        Assert.IsTrue(Token.AsValue().AsText().Contains(ExpectedText), 'The error must be in the call language. ' + LastResponse);
    end;

    local procedure HasPreviewLine(Preview: JsonArray; ExpectedDescription: Text): Boolean
    var
        LineToken: JsonToken;
        DescriptionToken: JsonToken;
    begin
        foreach LineToken in Preview do
            if LineToken.AsObject().Get('description', DescriptionToken) then
                if DescriptionToken.AsValue().AsText() = ExpectedDescription then
                    exit(true);
        exit(false);
    end;

    local procedure Call(LanguageId: Integer; Payload: JsonObject): JsonObject
    begin
        exit(CallType("Message Type ori"::"CSP.Maintenance.Prepare", LanguageId, Payload));
    end;

    local procedure CallType(MessageType: Enum "Message Type ori"; LanguageId: Integer; Payload: JsonObject) Response: JsonObject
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
        Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", '', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Response.ReadFrom(ResponseText);
        LastResponse := CopyStr(ResponseText, 1, 1000);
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

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
    end;

    local procedure FeaturePayload(FeatureId: Text; Enabled: Boolean) Result: JsonObject
    begin
        Result.Add('featureId', FeatureId);
        Result.Add('enabled', Enabled);
    end;

    local procedure VerifyFeatureExampleText(LanguageId: Integer)
    var
        Request: JsonObject;
        RequestText: Text;
    begin
        Request := PublishedExampleRequest(LanguageId, '<utc-now-plus-1-hour>');
        Request.WriteTo(RequestText);
        Assert.IsTrue(StrPos(RequestText, '<reversible-feature-id>') > 0, RequestText);
        Assert.IsTrue(StrPos(RequestText, '2026-12-03') = 0, 'The feature example must not keep a fixed calendar timestamp. ' + RequestText);
        Assert.IsTrue(StrPos(LastResponse, 'one hour from execution') > 0, 'The example must instruct the UTC substitution. ' + LastResponse);
    end;

    local procedure VerifyRetentionExampleText(LanguageId: Integer)
    var
        Request: JsonObject;
        HelpRequest: JsonObject;
        Types: JsonArray;
        Token: JsonToken;
        HelpText: Text;
    begin
        Request := PublishedExampleRequest(LanguageId, '<retention-period-code>');
        Assert.IsTrue(Request.Get('payload', Token), LastResponse);
        Assert.IsTrue(Token.AsObject().Get('retentionPeriod', Token), LastResponse);
        Assert.AreEqual('<retention-period-code>', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(StrPos(LastResponse, '1 YEAR') = 0, 'No published example may name a fixed period. ' + LastResponse);

        Types.Add('CSP.Maintenance.Prepare');
        HelpRequest.Add('messageTypes', Types);
        CallType("Message Type ori"::"Help.Implementation.Get", LanguageId, HelpRequest).WriteTo(HelpText);
        Assert.IsTrue(HelpText.Contains('Retention Periods'), 'Help must name the page. ' + CopyStr(HelpText, 1, 300));
        Assert.IsTrue(HelpText.Contains('Data.Records.Get'), 'Help must name the read. ' + CopyStr(HelpText, 1, 300));
        Assert.IsTrue(HelpText.Contains('differ between companies'), 'Help must say the codes are company data. ' + CopyStr(HelpText, 1, 300));
    end;

    local procedure VerifyFeatureExamplePending(LanguageId: Integer)
    var
        FeatureKey: Record "Feature Key";
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Payload: JsonObject;
        Inner: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        WasOn: Boolean;
        Before: Integer;
        Outcome: Text;
        ValidFrom: Text;
    begin
        AssignCspRole();
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        FeatureKey.FindFirst();
        WasOn := FeatureKey.Enabled = FeatureKey.Enabled::"All Users";
        Before := Request.Count();
        Payload := PublishedExampleRequest(LanguageId, '<utc-now-plus-1-hour>');
        Substitute(Payload, '<reversible-feature-id>', FeatureKey.ID);
        ValidFrom := Format(CurrentDateTime() + 3600000, 0, 9);
        Substitute(Payload, '<utc-now-plus-1-hour>', ValidFrom);
        Assert.IsTrue(Payload.Get('payload', Token), LastResponse);
        Inner := Token.AsObject();
        Inner.Replace('enabled', not WasOn);
        Payload.Replace('payload', Inner);
        Response := Call(LanguageId, Payload);
        Assert.IsTrue(Response.Get('status', Token), LastResponse);
        Assert.AreEqual('Success', Token.AsValue().AsText(), LastResponse);
        Assert.IsTrue(Response.Get('requestStatus', Token), LastResponse);
        Assert.AreEqual('Pending', Token.AsValue().AsText(), 'The status is the contract name in every language. ' + LastResponse);
        FeatureKey.Get(FeatureKey.ID);
        Assert.AreEqual(WasOn, FeatureKey.Enabled = FeatureKey.Enabled::"All Users", 'Preparing must not toggle the feature.');
        Assert.AreEqual(Before + 1, Request.Count(), 'One request is staged.');
        Assert.IsTrue(Response.Get('requestId', Token), LastResponse);
        Request.Get(Token.AsValue().AsText());
        Assert.AreEqual(Request.Status::Pending, Request.Status, 'The staged request is Pending.');
        Mgt.Cancel(Request.Id, Outcome);
        Audit.SetRange("Request Id", Request.Id);
        Audit.DeleteAll();
        Request.Get(Request.Id);
        Request.Delete();
    end;

    local procedure PublishedExampleRequest(LanguageId: Integer; Marker: Text) Request: JsonObject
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
        ExampleText: Text;
    begin
        Types.Add('CSP.Maintenance.Prepare');
        Chapters.Add('examples');
        HelpRequest.Add('messageTypes', Types);
        HelpRequest.Add('chapters', Chapters);
        Response := CallType("Message Type ori"::"Help.Implementation.Get", LanguageId, HelpRequest);
        Response.WriteTo(LastResponse);
        Assert.IsTrue(Response.Get('result', ResultToken), LastResponse);
        Assert.IsTrue(ResultToken.AsArray().Get(0, RowToken), LastResponse);
        Assert.IsTrue(RowToken.AsObject().Get('examples', ExamplesToken), LastResponse);
        foreach ExampleToken in ExamplesToken.AsArray() do begin
            Assert.IsTrue(ExampleToken.AsObject().Get('request', RequestToken), LastResponse);
            Assert.IsTrue(RequestToken.IsObject(), 'The published request must be a JSON object.');
            RequestToken.WriteTo(ExampleText);
            if StrPos(ExampleText, Marker) > 0 then begin
                Request := RequestToken.AsObject();
                exit;
            end;
        end;
        Error('No feature-window example was published.');
    end;

    local procedure Substitute(var Request: JsonObject; Placeholder: Text; Value: Text)
    var
        RequestText: Text;
        Position: Integer;
        Updated: Text;
    begin
        Request.WriteTo(RequestText);
        Position := StrPos(RequestText, Placeholder);
        Assert.AreNotEqual(0, Position, 'The example must document ' + Placeholder + '. ' + RequestText);
        Updated := CopyStr(RequestText, 1, Position - 1) + Value + CopyStr(RequestText, Position + StrLen(Placeholder));
        Clear(Request);
        Assert.IsTrue(Request.ReadFrom(Updated), Updated);
    end;
}

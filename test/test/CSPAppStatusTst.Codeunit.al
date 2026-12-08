namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>Tests that Bifrost CSP answers Foundation's Help.Apps.Get status event, in English and Icelandic.</summary>
codeunit 98470 "CSP App Status Tst ori"
{
    Subtype = Test;

    var
        Assert: Codeunit "Library Assert";
        CspAppNameTok: Label 'Bifrost CSP', Locked = true;
        FoundationAppNameTok: Label 'Bifrost Foundation', Locked = true;
        NoteEn1033Tok: Label 'Bifrost CSP has no setup page or setup steps.', Locked = true;
        NoteIs1039Tok: Label 'Bifrost CSP hefur enga uppsetningarsíðu', Locked = true;
        NextEn1033Tok: Label 'Bifrost CSP needs no setup.', Locked = true;
        NextIs1039Tok: Label 'Bifrost CSP þarfnast engrar uppsetningar.', Locked = true;

    /// <summary>The overview lists this app as ready, answered by the app, with the read type as next action.</summary>
    [Test]
    procedure Scenario_AC06_Overview_Ready1033()
    begin
        VerifyOverviewEntry(Call('', 1033), NextEn1033Tok);
    end;

    /// <summary>The overview in Icelandic carries the Icelandic next step.</summary>
    [Test]
    procedure Scenario_AC06_Overview_Ready1039()
    begin
        VerifyOverviewEntry(Call('', 1039), NextIs1039Tok);
    end;

    /// <summary>The detail call returns the no-setup note and no steps, English.</summary>
    [Test]
    procedure Scenario_AC06_Detail_NoSetupNote1033()
    begin
        VerifyDetail(Call(CspAppNameTok, 1033), NoteEn1033Tok, NextEn1033Tok);
    end;

    /// <summary>The detail call returns the no-setup note and no steps, Icelandic.</summary>
    [Test]
    procedure Scenario_AC06_Detail_NoSetupNote1039()
    begin
        VerifyDetail(Call(CspAppNameTok, 1039), NoteIs1039Tok, NextIs1039Tok);
    end;

    /// <summary>Another app's detail never carries this app's answer.</summary>
    [Test]
    procedure Scenario_AC06_OtherApp_Ignored()
    var
        Text: Text;
    begin
        Text := Call(FoundationAppNameTok, 1033);
        Assert.IsFalse(Text.Contains(NoteEn1033Tok), 'Foundation must not show the CSP note. ' + CopyStr(Text, 1, 300));
        Assert.IsFalse(Text.Contains(NextEn1033Tok), 'Foundation must not show the CSP next step.');
    end;

    local procedure VerifyOverviewEntry(Text: Text; ExpectedNext: Text)
    begin
        Assert.IsTrue(Text.Contains(CspAppNameTok), 'The overview lists Bifrost CSP. ' + CopyStr(Text, 1, 300));
        Assert.IsTrue(Text.Contains(ExpectedNext), 'The overview carries the app next step. ' + CopyStr(Text, 1, 600));
        Assert.IsTrue(Text.Contains('CSP.Users.List'), 'The next message type is CSP.Users.List.');
    end;

    local procedure VerifyDetail(Text: Text; ExpectedNote: Text; ExpectedNext: Text)
    begin
        Assert.IsTrue(Text.Contains('"statusSource":"app"'), 'The app answered. ' + CopyStr(Text, 1, 600));
        Assert.IsTrue(Text.Contains(ExpectedNote), 'The detail carries the no-setup note. ' + CopyStr(Text, 1, 600));
        Assert.IsTrue(Text.Contains(ExpectedNext), 'The detail carries the next step.');
        Assert.IsFalse(Text.Contains('"setupSteps":[{'), 'There are no setup steps.');
    end;

    local procedure Call(Subject: Text; LanguageId: Integer) ResponseText: Text
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
    begin
        RequestContent.AddText('{}');
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Help.Apps.Get", "Message Version ori"::"1.0", CopyStr(Subject, 1, 250), 'csp-app-status-test', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>Test-app-only same-session launcher; Apply can never reach the live wizard.</summary>
page 98448 "CSP M365 Sync UI ori"
{
    Caption = 'X M365 sync UI fixtures', Locked = true;
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Administration;
    layout
    {
        area(Content)
        {
            group(Instructions)
            {
                Caption = 'Mock wizard: 10/8 to 12/10. Close the review page to clean up.', Locked = true;
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ListEN)
            {
                Caption = 'List English', Locked = true;
                ToolTip = 'Opens the real page with an isolated same-session mock and cleans its fixture after closing.', Locked = true;
                Image = TestReport;
                trigger OnAction()
                begin
                    Launch(false, 1033);
                end;
            }
            action(ConfirmEN)
            {
                Caption = 'Confirm English', Locked = true;
                ToolTip = 'Opens the real page with an isolated same-session mock and cleans its fixture after closing.', Locked = true;
                Image = TestReport;
                trigger OnAction()
                begin
                    Launch(true, 1033);
                end;
            }
            action(ListIS)
            {
                Caption = 'List Icelandic', Locked = true;
                ToolTip = 'Opens the real page with an isolated same-session mock and cleans its fixture after closing.', Locked = true;
                Image = TestReport;
                trigger OnAction()
                begin
                    Launch(false, 1039);
                end;
            }
            action(ConfirmIS)
            {
                Caption = 'Confirm Icelandic', Locked = true;
                ToolTip = 'Opens the real page with an isolated same-session mock and cleans its fixture after closing.', Locked = true;
                Image = TestReport;
                trigger OnAction()
                begin
                    Launch(true, 1039);
                end;
            }
        }
    }

    local procedure Launch(ConfirmCard: Boolean; LanguageId: Integer)
    var
        Session: Codeunit "CSP M365 Sync Session ori";
        Mock: Codeunit "CSP M365 Sync Mock ori";
        RequestId: Guid;
        PreviousLanguage: Integer;
        Failure: Text;
    begin
        PreviousLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Mock.Configure(true, false, false, false, false);
        Session.Set(Mock);
        if not TryStage(RequestId) then begin
            Failure := GetLastErrorText();
            Session.Reset();
            GlobalLanguage(PreviousLanguage);
            Error(Failure);
        end;
        Session.Reset();
        // UI helper only: finish fixture creation before opening a modal page.
        Commit();
        Mock.Configure(true, false, false, false, false);
        Session.Set(Mock);
        if not TryOpen(RequestId, ConfirmCard) then
            Failure := GetLastErrorText();
        Session.Reset();
        Cleanup(RequestId);
        GlobalLanguage(PreviousLanguage);
        if Failure <> '' then
            Error(Failure);
    end;

    [TryFunction]
    local procedure TryStage(var RequestId: Guid)
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Payload: JsonObject;
        ConfirmUrl: Text;
    begin
        RequestId := Mgt.Create("CSP Change Type ori"::UserSyncM365, Payload, 'X CRONUS M365 wizard fixture', ConfirmUrl);
    end;

    [TryFunction]
    local procedure TryOpen(RequestId: Guid; ConfirmCard: Boolean)
    var
        Request: Record "CSP Change Request ori";
        Session: Codeunit "CSP M365 Sync Session ori";
        RequestsPage: Page "CSP Change Requests ori";
        ConfirmationPage: Page "CSP Change Confirm ori";
    begin
        if not Session.IsMockInstalled() then
            Error('X UI mock is not installed.');
        Request.Get(RequestId);
        Request.SetRange(Id, RequestId);
        if ConfirmCard then begin
            ConfirmationPage.SetTableView(Request);
            ConfirmationPage.SetRecord(Request);
            ConfirmationPage.RunModal();
        end else begin
            RequestsPage.SetTableView(Request);
            RequestsPage.RunModal();
        end;
    end;

    local procedure Cleanup(RequestId: Guid)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
    begin
        Audit.SetRange("Request Id", RequestId);
        Audit.DeleteAll();
        if Request.Get(RequestId) then
            Request.Delete();
        Commit();
    end;
}

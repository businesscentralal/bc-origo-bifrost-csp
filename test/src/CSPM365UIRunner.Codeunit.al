namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>UI-only error boundary without inheriting a TryFunction write restriction into the review page.</summary>
codeunit 98448 "CSP M365 UI Runner ori"
{
    var
        RequestId: Guid;
        Review: Boolean;
        ConfirmCard: Boolean;

    trigger OnRun()
    var
        Request: Record "CSP Change Request ori";
        Session: Codeunit "CSP M365 Sync Session ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestsPage: Page "CSP Change Requests ori";
        ConfirmationPage: Page "CSP Change Confirm ori";
        Payload: JsonObject;
        ConfirmUrl: Text;
    begin
        if not Session.IsMockInstalled() then
            Error('X UI mock is not installed.');
        if not Review then begin
            RequestId := Mgt.Create("CSP Change Type ori"::UserSyncM365, Payload, 'X CRONUS M365 wizard fixture', ConfirmUrl);
            exit;
        end;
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

    /// <summary>Returns the committed fixture created under the installed SaaS seam.</summary>
    procedure GetRequestId(): Guid
    begin
        exit(RequestId);
    end;

    /// <summary>Runs the real review page inside this session's safe mock boundary.</summary>
    procedure SetReview(Id: Guid; UseConfirmationCard: Boolean)
    begin
        RequestId := Id;
        ConfirmCard := UseConfirmationCard;
        Review := true;
    end;
}

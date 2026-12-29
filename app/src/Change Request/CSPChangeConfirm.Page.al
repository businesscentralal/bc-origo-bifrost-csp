namespace Origo.Bifrost.CSP;

/// <summary>
/// The confirmation page, opened from a deep link filtered to one request. It shows the change before and after,
/// the requester and the expiry. Validate is a dry-run. Apply and Reject decide a request; Cancel withdraws your own request.
/// </summary>
page 73741114 "CSP Change Confirm ori"
{
    Caption = 'CSP Change Confirmation', Comment = 'is-IS=CSP breytingarstaðfesting';
    PageType = Card;
    ContextSensitiveHelpPage = 'change-confirmation';
    SourceTable = "CSP Change Request ori";
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    UsageCategory = None;
    ApplicationArea = All;
    AboutTitle = 'Confirm a prepared change', Comment = 'is-IS=Staðfesta undirbúna breytingu';
    AboutText = 'Check the change before and after, then choose Apply or Reject. A change is only made when you choose Apply.', Comment = 'is-IS=Skoðaðu breytinguna fyrir og eftir og veldu síðan Framkvæma eða Hafna. Breyting er aðeins gerð þegar þú velur Framkvæma.';

    layout
    {
        area(Content)
        {
            group(WarningGroup)
            {
                Caption = 'Warning', Comment = 'is-IS=Viðvörun';
                Visible = HasWarning;

                field(WarningField; WarningText)
                {
                    Caption = 'Warning', Comment = 'is-IS=Viðvörun';
                    ToolTip = 'Specifies a warning about this change.', Comment = 'is-IS=Tilgreinir viðvörun um þessa breytingu.';
                    Editable = false;
                    StyleExpr = 'Unfavorable';
                    ShowCaption = false;
                }
            }
            group(General)
            {
                Caption = 'General', Comment = 'is-IS=Almennt';

                field(Type; Rec.Type)
                {
                }
                field("Target Summary"; TargetText)
                {
                    Caption = 'Target', Comment = 'is-IS=Viðfang';
                    ToolTip = 'Specifies what the change is applied to.', Comment = 'is-IS=Tilgreinir hverju breytingin er beitt á.';
                    Editable = false;
                }
                field("Requested By"; Rec."Requested By")
                {
                }
                field("Requested By Display Name"; RequestedByDisplayName)
                {
                    Caption = 'Requested By Display Name', Comment = 'is-IS=Birtingarnafn beiðanda';
                    ToolTip = 'Specifies the full name of the user in Requested By. A delegated administrator without a readable name is shown as Delegated administrator. Empty when no name can be read.', Comment = 'is-IS=Tilgreinir fullt nafn notandans sem bað um breytinguna. Úthlutaður stjórnandi án læsilegs nafns er sýndur sem Úthlutaður stjórnandi. Tómt þegar ekkert nafn er hægt að lesa.';
                    Editable = false;
                }
                field("Requested At"; Rec."Requested At")
                {
                }
                field("Expires At"; Rec."Expires At")
                {
                }
                field(Status; Rec.Status)
                {
                }
                field("Confirmed By"; Rec."Confirmed By")
                {
                }
                field("Confirmed By Display Name"; ConfirmedByDisplayName)
                {
                    Caption = 'Confirmed By Display Name', Comment = 'is-IS=Birtingarnafn staðfestanda';
                    ToolTip = 'Specifies the full name of the user in Confirmed By. A delegated administrator without a readable name is shown as Delegated administrator. Empty when no name can be read.', Comment = 'is-IS=Tilgreinir fullt nafn notandans sem staðfesti beiðnina. Úthlutaður stjórnandi án læsilegs nafns er sýndur sem Úthlutaður stjórnandi. Tómt þegar ekkert nafn er hægt að lesa.';
                    Editable = false;
                }
                field("Confirmed At"; Rec."Confirmed At")
                {
                }
                field("Users Before Total"; Rec."Users Before Total")
                {
                }
                field("Users Before Enabled"; Rec."Users Before Enabled")
                {
                }
                field("Users After Total"; Rec."Users After Total")
                {
                }
                field("Users After Enabled"; Rec."Users After Enabled")
                {
                }
                field("Last Apply By"; Rec."Last Apply By")
                {
                }
                field("Last Apply At"; Rec."Last Apply At")
                {
                }
                field("Result Text"; ResultDisplayText)
                {
                    Caption = 'Result', Comment = 'is-IS=Niðurstaða';
                    ToolTip = 'Specifies the outcome or the reason a confirmation was refused.', Comment = 'is-IS=Tilgreinir niðurstöðuna eða ástæðu þess að staðfestingu var synjað.';
                    Editable = false;
                }
            }
            part(Lines; "CSP Change Lines ori")
            {
                Caption = 'Change', Comment = 'is-IS=Breyting';
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Apply)
            {
                Caption = 'Apply', Comment = 'is-IS=Framkvæma';
                ToolTip = 'Applies the change as you. Refused when the request is no longer pending, has expired or the state has changed.', Comment = 'is-IS=Framkvæmir breytinguna sem þú. Synjað ef beiðnin er ekki lengur í bið, er útrunnin eða ástandið hefur breyst.';
                Image = Approve;
                Enabled = IsOpenRequest;

                trigger OnAction()
                begin
                    ApplyRequest();
                end;
            }
            action(Reject)
            {
                Caption = 'Reject', Comment = 'is-IS=Hafna';
                ToolTip = 'Rejects the change. Nothing is applied.', Comment = 'is-IS=Hafnar breytingunni. Engu er beitt.';
                Image = Reject;
                Enabled = IsOpenRequest;

                trigger OnAction()
                var
                    Mgt: Codeunit "CSP Change Request Mgt ori";
                    ResultText: Text;
                begin
                    Mgt.Reject(Rec.Id, ResultText);
                    Message(ResultText);
                    Refresh();
                end;
            }
            action(Validate)
            {
                Caption = 'Validate', Comment = 'is-IS=Sannreyna';
                ToolTip = 'Runs a dry-run: checks the change and shows what Apply will do, without changing anything.', Comment = 'is-IS=Keyrir prufukeyrslu: athugar breytinguna og sýnir hvað Framkvæma mun gera, án þess að breyta neinu.';
                Image = TestReport;
                Enabled = IsOpenRequest;
                trigger OnAction()
                var
                    TempLines: Record "CSP Change Line ori" temporary;
                    Mgt: Codeunit "CSP Change Request Mgt ori";
                    ResultText: Text;
                begin
                    Mgt.Validate(Rec.Id, TempLines, ResultText);
                    Clear(CountedRequestId);
                    Message(ResultText);
                    Refresh();
                end;
            }
            action(Cancel)
            {
                Caption = 'Cancel Request', Comment = 'is-IS=Afturkalla beiðni';
                ToolTip = 'Withdraws a request you prepared. Nothing is applied.', Comment = 'is-IS=Afturkallar beiðni sem þú undirbjóst. Engu er beitt.';
                Image = Cancel;
                Enabled = IsOpenRequest;
                trigger OnAction()
                var
                    Mgt: Codeunit "CSP Change Request Mgt ori";
                    ResultText: Text;
                begin
                    Mgt.Cancel(Rec.Id, ResultText);
                    Message(ResultText);
                    Refresh();
                end;
            }
        }
        area(Promoted)
        {
            actionref(Validate_Promoted; Validate)
            {
            }
            actionref(Apply_Promoted; Apply)
            {
            }
            actionref(Reject_Promoted; Reject)
            {
            }
            actionref(Cancel_Promoted; Cancel)
            {
            }
        }
    }

    var
        WarningText: Text;
        TargetText: Text;
        ResultDisplayText: Text;
        RequestedByDisplayName: Text;
        ConfirmedByDisplayName: Text;
        HasWarning: Boolean;
        IsOpenRequest: Boolean;
        IsCounting: Boolean;
        CountTaskId: Integer;
        CountedRequestId: Guid;
        LastCount: Integer;

    trigger OnAfterGetCurrRecord()
    begin
        TargetText := Rec.GetTargetText();
        Refresh();
    end;

    trigger OnPageBackgroundTaskCompleted(TaskId: Integer; Results: Dictionary of [Text, Text])
    var
        CountTask: Codeunit "CSP Retention Count Task ori";
    begin
        if TaskId = CountTaskId then
            ShowCount(CountTask.GetExpectedCount(Results));
    end;

    trigger OnPageBackgroundTaskError(TaskId: Integer; ErrorCode: Text; ErrorText: Text; ErrorCallStack: Text; var IsHandled: Boolean)
    begin
        if TaskId <> CountTaskId then
            exit;
        // The request stays usable: the preview says that the records could not be counted.
        IsHandled := true;
        ShowCount(-1);
    end;

    local procedure Refresh()
    var
        TempLines: Record "CSP Change Line ori" temporary;
        Mgt: Codeunit "CSP Change Request Mgt ori";
        RequestGet: Codeunit "CSP Request Get Impl ori";
    begin
        if IsNullGuid(Rec.Id) then
            exit;
        Rec.Get(Rec.Id);
        ResultDisplayText := Rec.GetResultText();
        RequestedByDisplayName := RequestGet.UserDisplayName(Rec."Requested By");
        ConfirmedByDisplayName := RequestGet.UserDisplayName(Rec."Confirmed By");
        StopCount();
        IsOpenRequest := Rec.Status in [Rec.Status::Pending, Rec.Status::Validated];
        if IsOpenRequest then
            // A finished count stays while the page shows the request: a refused Apply must not make the approver wait again.
            if CountedRequestId = Rec.Id then
                Mgt.DescribeForPage(Rec, TempLines, LastCount)
            else
                IsCounting := Mgt.DescribeForPage(Rec, TempLines);
        ShowLines(TempLines);
        if IsCounting then
            StartCount();
    end;

    local procedure ShowCount(ExpectedCount: Integer)
    var
        TempLines: Record "CSP Change Line ori" temporary;
        Mgt: Codeunit "CSP Change Request Mgt ori";
    begin
        IsCounting := false;
        CountedRequestId := Rec.Id;
        LastCount := ExpectedCount;
        Mgt.DescribeForPage(Rec, TempLines, ExpectedCount);
        ShowLines(TempLines);
    end;

    local procedure ShowLines(var TempLines: Record "CSP Change Line ori" temporary)
    begin
        Clear(WarningText);
        TempLines.SetRange(Warning, true);
        HasWarning := TempLines.FindFirst();
        if HasWarning then
            WarningText := TempLines.Description;
        TempLines.SetRange(Warning);
        CurrPage.Lines.Page.SetData(TempLines);
    end;

    local procedure StartCount()
    var
        CountTask: Codeunit "CSP Retention Count Task ori";
        Parameters: Dictionary of [Text, Text];
    begin
        Parameters := CountTask.GetParameters(Rec.Id);
        CurrPage.EnqueueBackgroundTask(CountTaskId, Codeunit::"CSP Retention Count Task ori", Parameters, CountTask.GetTimeout(), PageBackgroundTaskErrorLevel::Warning);
    end;

    local procedure StopCount()
    begin
        if IsCounting then
            CurrPage.CancelBackgroundTask(CountTaskId);
        IsCounting := false;
        CountTaskId := 0;
    end;

    local procedure ApplyRequest()
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        ResultText: Text;
    begin
        Mgt.CheckCounted(IsCounting);
        Mgt.ApplyFromReview(Rec.Id, ResultText);
        Message(ResultText);
        Refresh();
    end;
}

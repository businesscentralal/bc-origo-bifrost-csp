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
                field(RequestedByDisplayName; RequestedByDisplayName)
                {
                    Caption = 'Requested By Display Name', Comment = 'is-IS=Birtingarnafn þess sem bað';
                    ToolTip = 'Specifies the full name of the person who prepared the change. This is personal data and is empty when the name cannot be read.', Comment = 'is-IS=Tilgreinir fullt nafn þess sem undirbjó breytinguna. Þetta eru persónuupplýsingar og er tómt þegar ekki er hægt að lesa nafnið.';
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
                field(ConfirmedByDisplayName; ConfirmedByDisplayName)
                {
                    Caption = 'Confirmed By Display Name', Comment = 'is-IS=Birtingarnafn þess sem staðfesti';
                    ToolTip = 'Specifies the full name of the person who confirmed the change. This is personal data and is empty when the name cannot be read.', Comment = 'is-IS=Tilgreinir fullt nafn þess sem staðfesti breytinguna. Þetta eru persónuupplýsingar og er tómt þegar ekki er hægt að lesa nafnið.';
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
                field("Result Text"; Rec."Result Text")
                {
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
        RequestedByDisplayName: Text;
        ConfirmedByDisplayName: Text;
        HasWarning: Boolean;
        IsOpenRequest: Boolean;

    trigger OnAfterGetCurrRecord()
    begin
        TargetText := Rec.GetTargetText();
        Refresh();
    end;

    local procedure Refresh()
    var
        TempLines: Record "CSP Change Line ori" temporary;
        Mgt: Codeunit "CSP Change Request Mgt ori";
    begin
        if IsNullGuid(Rec.Id) then begin
            RequestedByDisplayName := '';
            ConfirmedByDisplayName := '';
            exit;
        end;
        Rec.Get(Rec.Id);
        RequestedByDisplayName := Mgt.DisplayName(Rec."Requested By");
        ConfirmedByDisplayName := Mgt.DisplayName(Rec."Confirmed By");
        Clear(WarningText);
        HasWarning := false;
        IsOpenRequest := Rec.Status in [Rec.Status::Pending, Rec.Status::Validated];
        if IsOpenRequest then begin
            Mgt.Describe(Rec, TempLines);
            TempLines.SetRange(Warning, true);
            if TempLines.FindFirst() then begin
                WarningText := TempLines.Description;
                HasWarning := true;
            end;
            TempLines.SetRange(Warning);
        end;
        CurrPage.Lines.Page.SetData(TempLines);
    end;
    local procedure ApplyRequest()
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        ResultText: Text;
    begin
        Mgt.ApplyFromReview(Rec.Id, ResultText);
        Message(ResultText);
        Refresh();
    end;
}

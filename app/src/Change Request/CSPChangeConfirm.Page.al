namespace Origo.Bifrost.CSP;

/// <summary>
/// The confirmation page, opened from a deep link filtered to one request. It shows the change before and after,
/// the requester and the expiry. Apply and Reject are the only ways a request is decided.
/// </summary>
page 73741114 "CSP Change Confirm ori"
{
    Caption = 'CSP Change Confirmation', Comment = 'is-IS=CSP breytingarstaðfesting';
    PageType = Card;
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
                field("Target Summary"; Rec."Target Summary")
                {
                }
                field("Requested By"; Rec."Requested By")
                {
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
                field("Confirmed At"; Rec."Confirmed At")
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
                Enabled = Rec.Status = Rec.Status::Pending;

                trigger OnAction()
                var
                    Mgt: Codeunit "CSP Change Request Mgt ori";
                    ResultText: Text;
                begin
                    Mgt.ConfirmAndRecord(Rec.Id, ResultText);
                    Message(ResultText);
                    Refresh();
                end;
            }
            action(Reject)
            {
                Caption = 'Reject', Comment = 'is-IS=Hafna';
                ToolTip = 'Rejects the change. Nothing is applied.', Comment = 'is-IS=Hafnar breytingunni. Engu er beitt.';
                Image = Reject;
                Enabled = Rec.Status = Rec.Status::Pending;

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
        }
        area(Promoted)
        {
            actionref(Apply_Promoted; Apply)
            {
            }
            actionref(Reject_Promoted; Reject)
            {
            }
        }
    }

    var
        WarningText: Text;
        HasWarning: Boolean;

    trigger OnAfterGetCurrRecord()
    begin
        Refresh();
    end;

    local procedure Refresh()
    var
        TempLines: Record "CSP Change Line ori" temporary;
        Mgt: Codeunit "CSP Change Request Mgt ori";
    begin
        if IsNullGuid(Rec.Id) then
            exit;
        Rec.Get(Rec.Id);
        Clear(WarningText);
        HasWarning := false;
        if Rec.Status = Rec.Status::Pending then begin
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
}

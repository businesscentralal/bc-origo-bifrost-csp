namespace Origo.Bifrost.CSP;

/// <summary>
/// The confirmation page, opened from a deep link filtered to one request. It shows the change before and after,
/// the requester and the expiry. Validate is a dry-run. Apply and Reject decide a request; Cancel withdraws your own request.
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
                field("Offboarding Override Note"; Rec."Offboarding Override Note")
                {
                    Visible = IsOffboarding;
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
            action(OverrideOffboardingBlockers)
            {
                Caption = 'Override Blockers', Comment = 'is-IS=Hnekkja hindrunum';
                ToolTip = 'Records your audit note accepting remaining offboarding blockers. You must be the applier and hold the required target permissions.', Comment = 'is-IS=Skráir athugasemd þína um samþykki óleystra starfslokahindrana. Þú verður að vera framkvæmdaraðili og hafa nauðsynlegar heimildir.';
                Image = Approve;
                Enabled = IsOpenRequest;
                Visible = IsOffboarding;
                trigger OnAction()
                var
                    Offboarding: Codeunit "CSP Offboarding Mgt ori";
                begin
                    Offboarding.PromptOverride(Rec.Id);
                    Refresh();
                end;
            }
            action(StepResults)
            {
                Caption = 'Step Results', Comment = 'is-IS=Niðurstöður skrefa';
                ToolTip = 'Shows the outcome of each step after Apply, including why a changed or invalid step was skipped.', Comment = 'is-IS=Sýnir niðurstöðu hvers skrefs eftir framkvæmd, þar á meðal hvers vegna breyttu eða ógildu skrefi var sleppt.';
                Image = View;
                RunObject = page "CSP Change Steps ori";
                RunPageLink = "Request Id" = field(Id);
            }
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
        HasWarning: Boolean;
        IsOpenRequest: Boolean;
        IsOffboarding: Boolean;

    trigger OnOpenPage()
    begin
        // Field visibility is initialized before the client creates the controls.
        if IsNullGuid(Rec.Id) then
            if not Rec.FindFirst() then
                exit;
        IsOffboarding := Rec.Type = Rec.Type::Offboarding;
    end;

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
        IsOffboarding := Rec.Type = Rec.Type::Offboarding;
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

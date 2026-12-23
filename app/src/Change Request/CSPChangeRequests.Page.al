namespace Origo.Bifrost.CSP;

/// <summary>
/// Review &amp; Apply: the list of CSP change requests for the customer-side approver. Filters show my requests, the
/// requests waiting for a decision, or all. The preview lines of the selected request are shown beside the list.
/// Validate is a dry-run; Apply is the only way a request is applied. Users with only the read role can see the list
/// but cannot validate, apply, reject or cancel.
/// </summary>
page 73741120 "CSP Change Requests ori"
{
    Caption = 'CSP Change Requests', Comment = 'is-IS=CSP breytingarbeiðnir';
    PageType = List;
    ContextSensitiveHelpPage = 'change-requests';
    SourceTable = "CSP Change Request ori";
    SourceTableView = sorting(Id) order(descending);
    CardPageId = "CSP Change Confirm ori";
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    UsageCategory = Lists;
    ApplicationArea = All;
    AboutTitle = 'Review and apply prepared changes', Comment = 'is-IS=Fara yfir og framkvæma undirbúnar breytingar';
    AboutText = 'Support users prepare changes here for you to review. Choose Validate to see exactly what Apply will do, then Apply or Reject. Nothing is changed until you choose Apply.', Comment = 'is-IS=Þjónustuaðilar undirbúa hér breytingar sem þú ferð yfir. Veldu Sannreyna til að sjá nákvæmlega hvað Framkvæma gerir og veldu síðan Framkvæma eða Hafna. Engu er breytt fyrr en þú velur Framkvæma.';

    layout
    {
        area(Content)
        {
            repeater(Requests)
            {
                field(Status; Rec.Status)
                {
                    StyleExpr = StatusStyle;
                }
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
                field("Require Different Confirmer"; Rec."Require Different Confirmer")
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
        }
        area(FactBoxes)
        {
            part(Lines; "CSP Change Lines ori")
            {
                Caption = 'Preview', Comment = 'is-IS=Forskoðun';
                Visible = CanDecide;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Validate)
            {
                Caption = 'Validate', Comment = 'is-IS=Sannreyna';
                ToolTip = 'Runs a dry-run: checks the change and shows what Apply will do, without changing anything.', Comment = 'is-IS=Keyrir prufukeyrslu: athugar breytinguna og sýnir hvað Framkvæma mun gera, án þess að breyta neinu.';
                Image = TestReport;
                Enabled = CanDecide and IsOpenRequest;
                trigger OnAction()
                var
                    TempLines: Record "CSP Change Line ori" temporary;
                    ResultText: Text;
                begin
                    Mgt.Validate(Rec.Id, TempLines, ResultText);
                    Message(ResultText);
                    CurrPage.Update(false);
                end;
            }
            action(Apply)
            {
                Caption = 'Apply', Comment = 'is-IS=Framkvæma';
                ToolTip = 'Applies the change as you. Refused when the request is no longer open, has expired or the state has changed.', Comment = 'is-IS=Framkvæmir breytinguna sem þú. Synjað ef beiðnin er ekki lengur opin, er útrunnin eða ástandið hefur breyst.';
                Image = Approve;
                Enabled = CanDecide and IsOpenRequest;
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
                Enabled = CanDecide and IsOpenRequest;
                trigger OnAction()
                var
                    ResultText: Text;
                begin
                    Mgt.Reject(Rec.Id, ResultText);
                    Message(ResultText);
                    CurrPage.Update(false);
                end;
            }
            action(Cancel)
            {
                Caption = 'Cancel Request', Comment = 'is-IS=Afturkalla beiðni';
                ToolTip = 'Withdraws a request you prepared. Nothing is applied.', Comment = 'is-IS=Afturkallar beiðni sem þú undirbjóst. Engu er beitt.';
                Image = Cancel;
                Enabled = CanDecide and IsOpenRequest;
                trigger OnAction()
                var
                    ResultText: Text;
                begin
                    Mgt.Cancel(Rec.Id, ResultText);
                    Message(ResultText);
                    CurrPage.Update(false);
                end;
            }
        }
        area(Navigation)
        {
            action(ShowWaiting)
            {
                Caption = 'Waiting for a Decision', Comment = 'is-IS=Bíða ákvörðunar';
                ToolTip = 'Shows the requests that are open and not expired.', Comment = 'is-IS=Sýnir beiðnir sem eru opnar og ekki útrunnar.';
                Image = FilterLines;
                trigger OnAction()
                begin
                    Rec.Reset();
                    Rec.SetFilter(Status, '%1|%2', Rec.Status::Pending, Rec.Status::Validated);
                    Rec.SetFilter("Expires At", '>%1', CurrentDateTime());
                    CurrPage.Update(false);
                end;
            }
            action(ShowMine)
            {
                Caption = 'My Requests', Comment = 'is-IS=Mínar beiðnir';
                ToolTip = 'Shows the requests you prepared.', Comment = 'is-IS=Sýnir beiðnir sem þú undirbjóst.';
                Image = User;
                trigger OnAction()
                begin
                    Rec.Reset();
                    Rec.SetRange("Requested By", CopyStr(UserId(), 1, MaxStrLen(Rec."Requested By")));
                    CurrPage.Update(false);
                end;
            }
            action(ShowAll)
            {
                Caption = 'All Requests', Comment = 'is-IS=Allar beiðnir';
                ToolTip = 'Removes the filters.', Comment = 'is-IS=Fjarlægir síurnar.';
                Image = ClearFilter;
                trigger OnAction()
                begin
                    Rec.Reset();
                    CurrPage.Update(false);
                end;
            }
        }
        area(Promoted)
        {
            group(Category_Process)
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
            group(Category_Filter)
            {
                Caption = 'Filter', Comment = 'is-IS=Sía';

                actionref(ShowWaiting_Promoted; ShowWaiting)
                {
                }
                actionref(ShowMine_Promoted; ShowMine)
                {
                }
                actionref(ShowAll_Promoted; ShowAll)
                {
                }
            }
        }
    }

    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        StatusStyle: Text;
        TargetText: Text;
        RequestedByDisplayName: Text;
        ConfirmedByDisplayName: Text;
        CanDecide: Boolean;
        IsOpenRequest: Boolean;

    trigger OnOpenPage()
    begin
        // Only roles that may write change requests (BIFROST CSP ori, BIFROST CSPFull ori) can decide; the read role only sees the list.
        CanDecide := Rec.WritePermission();
    end;

    trigger OnAfterGetRecord()
    begin
        TargetText := Rec.GetTargetText();
        RequestedByDisplayName := Mgt.DisplayName(Rec."Requested By");
        ConfirmedByDisplayName := Mgt.DisplayName(Rec."Confirmed By");
        case Rec.Status of
            Rec.Status::Applied:
                StatusStyle := 'Favorable';
            Rec.Status::Failed, Rec.Status::Expired:
                StatusStyle := 'Unfavorable';
            Rec.Status::Pending, Rec.Status::Validated:
                StatusStyle := 'Strong';
            else
                StatusStyle := 'Subordinate';
        end;
    end;

    trigger OnAfterGetCurrRecord()
    var
        TempLines: Record "CSP Change Line ori" temporary;
    begin
        IsOpenRequest := Rec.Status in [Rec.Status::Pending, Rec.Status::Validated];
        if CanDecide and IsOpenRequest and not IsNullGuid(Rec.Id) then
            Mgt.Describe(Rec, TempLines);
        CurrPage.Lines.Page.SetData(TempLines);
    end;
    local procedure ApplyRequest()
    var
        ResultText: Text;
    begin
        Mgt.ApplyFromReview(Rec.Id, ResultText);
        Message(ResultText);
        CurrPage.Update(false);
    end;
}

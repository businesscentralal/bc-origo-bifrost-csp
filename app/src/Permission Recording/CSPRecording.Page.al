namespace Origo.Bifrost.CSP;

/// <summary>The requested user records a task in their own session; support stages the resulting proposal separately.</summary>
page 73741180 "CSP Recording ori"
{
    PageType = Card;
    ContextSensitiveHelpPage = 'permission-recording';
    SourceTable = "CSP Recording ori";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    Permissions = tabledata "CSP Recording ori" = r;
    Caption = 'CSP Permission Recording', Comment = 'is-IS=CSP heimildaupptaka';
    layout
    {
        area(Content)
        {
            group(Task)
            {
                Caption = 'Task', Comment = 'is-IS=Verkefni';
                field(Guidance; GuidanceTxt)
                {
                    ApplicationArea = All;
                    ShowCaption = false;
                    MultiLine = true;
                    ToolTip = 'Explains how to capture the task in the current session.', Comment = 'is-IS=Útskýrir hvernig á að taka upp verkefnið í núverandi setu.';
                }
                field("Task Description"; Rec."Task Description") { ApplicationArea = All; }
                field("Company Name"; Rec."Company Name") { ApplicationArea = All; }
                field("Status"; Rec."Status") { ApplicationArea = All; }
                field("Draft Role ID"; Rec."Draft Role ID") { ApplicationArea = All; }
                field("Entry Count"; Rec."Entry Count") { ApplicationArea = All; }
                field("Requested At"; Rec."Requested At") { ApplicationArea = All; }
                field("Recorded At"; Rec."Recorded At") { ApplicationArea = All; }
            }
            part(Entries; "CSP Recording Entries ori")
            {
                ApplicationArea = All;
                SubPageLink = "Recording ID" = field(Id);
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(StartRecording)
            {
                ApplicationArea = All;
                Caption = 'Start recording', Comment = 'is-IS=Hefja upptöku';
                Image = Start;
                ToolTip = 'Starts the native permission recorder for you in this session.', Comment = 'is-IS=Hefur innbyggða heimildaupptöku fyrir þig í þessari setu.';
                trigger OnAction()
                begin
                    Mgt.Start(Rec);
                end;
            }
            action(StopRecording)
            {
                ApplicationArea = All;
                Caption = 'Stop recording', Comment = 'is-IS=Stöðva upptöku';
                Image = Stop;
                ToolTip = 'Stops recording and saves the recorded objects and permissions only. No permission set is created.', Comment = 'is-IS=Stöðvar upptöku og vistar aðeins skráða hluti og heimildir. Engin heimildasamstæða er stofnuð.';
                trigger OnAction()
                begin
                    Mgt.Stop(Rec);
                end;
            }
            action(PrepareProposal)
            {
                ApplicationArea = All;
                Caption = 'Prepare proposal', Comment = 'is-IS=Undirbúa tillögu';
                Image = Suggest;
                ToolTip = 'Analyses this recording and stages a proposal for an administrator to confirm in Business Central.', Comment = 'is-IS=Greinir upptökuna og undirbýr tillögu sem stjórnandi staðfestir í Business Central.';
                trigger OnAction()
                begin
                    Proposal.Prepare(Rec);
                end;
            }
            action(DiscardRecording)
            {
                ApplicationArea = All;
                Caption = 'Discard', Comment = 'is-IS=Hafna';
                Image = Cancel;
                ToolTip = 'Marks this recording discarded and retains its evidence. It does not remove any permissions.', Comment = 'is-IS=Merkir upptökuna sem hafnað og varðveitir gögnin. Fjarlægir engar heimildir.';
                trigger OnAction()
                begin
                    Mgt.Discard(Rec);
                end;
            }
        }
        area(Promoted)
        {
            group(Recording)
            {
                Caption = 'Recording', Comment = 'is-IS=Upptaka';
                actionref(StartPromoted; StartRecording) { }
                actionref(StopPromoted; StopRecording) { }
                actionref(ProposalPromoted; PrepareProposal) { }
            }
        }
    }
    trigger OnOpenPage()
    begin
        Mgt.FilterVisible(Rec);
    end;
    var
        Mgt: Codeunit "CSP Recording Mgt ori";
        Proposal: Codeunit "CSP Recording Proposal ori";
        GuidanceTxt: Label 'Only the requested user can record. Start here, perform the task in this session, then return here and stop. Recording does not assign permissions. An administrator reviews and confirms any later proposal.', Comment = 'is-IS=Aðeins umbeðinn notandi getur tekið upp. Byrjaðu hér, framkvæmdu verkefnið í þessari setu og komdu svo hingað aftur og stöðvaðu. Upptaka úthlutar ekki heimildum. Stjórnandi yfirfer og staðfestir síðari tillögu.';
}

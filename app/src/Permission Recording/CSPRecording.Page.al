namespace Origo.Bifrost.CSP;

/// <summary>The requested user records a task in their own session; support stages the resulting proposal separately.</summary>
page 73741180 "CSP Recording ori"
{
    PageType = Card;
    ContextSensitiveHelpPage = 'permission-recording';
    SourceTable = "CSP Recording ori";
    ApplicationArea = All;
    UsageCategory = Tasks;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    Permissions = tabledata "CSP Recording ori" = r;
    Caption = 'CSP Permission Recording', Comment = 'is-IS=CSP heimildaupptaka';
    layout
    {
        area(Content)
        {
            // A field has no value on a page without a record, so this text is on the group.
            group(NoRecording)
            {
                ShowCaption = false;
                Visible = not HasRecording;
                InstructionalText = 'No recording was found. Support must prepare a recording first.', Comment = 'is-IS=Engin upptaka fannst. Stoðþjónusta þarf fyrst að undirbúa upptöku.';
            }
            // In a group of its own the text gets the full width, so it is not cut off.
            group(GuidanceGroup)
            {
                Caption = 'What to do', Comment = 'is-IS=Leiðbeiningar';
                Visible = HasRecording;
                field(Guidance; GuidanceText)
                {
                    ApplicationArea = All;
                    ShowCaption = false;
                    MultiLine = true;
                    ToolTip = 'Explains how to capture the task in the current session.', Comment = 'is-IS=Útskýrir hvernig á að taka upp verkefnið í núverandi setu.';
                }
            }
            group(Task)
            {
                Caption = 'Task', Comment = 'is-IS=Verkefni';
                field("Task Description"; Rec."Task Description") { ApplicationArea = All; }
                field(RecordedUser; RecordedUserName)
                {
                    ApplicationArea = All;
                    Caption = 'User', Comment = 'is-IS=Notandi';
                    Editable = false;
                    ToolTip = 'Specifies the user this recording is for.', Comment = 'is-IS=Tilgreinir notandann sem þessi upptaka er fyrir.';
                }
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
                Visible = StartVisible;
                Enabled = HasRecording;
                ToolTip = 'Starts the native permission recorder for you in this session.', Comment = 'is-IS=Hefur innbyggða heimildaupptöku fyrir þig í þessari setu.';
                trigger OnAction()
                begin
                    if Rec."Company Name" = CompanyName() then
                        RecordingAccess.AssertCanRecord(UserSecurityId());
                    Mgt.Start(Rec);
                    CurrPage.Update(false);
                    Message(RunningTxt);
                end;
            }
            action(StopRecording)
            {
                ApplicationArea = All;
                Caption = 'Stop recording', Comment = 'is-IS=Stöðva upptöku';
                Image = Stop;
                Visible = StopVisible;
                Enabled = HasRecording;
                ToolTip = 'Stops recording and saves the recorded objects and permissions only. No permission set is created.', Comment = 'is-IS=Stöðvar upptöku og vistar aðeins skráða hluti og heimildir. Engin heimildasamstæða er stofnuð.';
                trigger OnAction()
                begin
                    if not Mgt.Stop(Rec) then
                        Message(DiscardedElsewhereMsg);
                    CurrPage.Update(false);
                end;
            }
            action(PrepareProposal)
            {
                ApplicationArea = All;
                Caption = 'Prepare proposal', Comment = 'is-IS=Undirbúa tillögu';
                Image = Suggest;
                Visible = ProposalVisible;
                Enabled = HasRecording;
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
                Visible = DiscardVisible;
                Enabled = HasRecording;
                ToolTip = 'Marks this recording as discarded. Recorded permissions that are already saved are kept. If the recording has not been stopped, what was captured is lost. No permissions are removed.', Comment = 'is-IS=Merkir að upptökunni hafi verið hafnað. Skráðar heimildir sem þegar hafa verið vistaðar eru varðveittar. Ef upptakan hefur ekki verið stöðvuð glatast það sem tekið var upp. Engar heimildir eru fjarlægðar.';
                trigger OnAction()
                begin
                    if not ConfirmDiscard() then
                        exit;
                    Mgt.Discard(Rec);
                    CurrPage.Update(false);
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
                actionref(DiscardPromoted; DiscardRecording) { }
            }
        }
    }
    trigger OnOpenPage()
    var
        InitialRecording: Record "CSP Recording ori";
        OpenedOnRecording: Boolean;
    begin
        // A link or a lookup brings a filter or a record, and that recording is shown. Search brings neither.
        OpenedOnRecording := Rec.HasFilter() or not IsNullGuid(Rec.Id);
        if not TryView() then
            RecordingAccess.RefuseOwnerWithoutRights(RequestedRecordingId());
        Mgt.ReleaseEndedRecording();
        Mgt.FilterVisible(Rec);
        if not OpenedOnRecording then
            if Mgt.FindForPage(InitialRecording) then
                Rec.Get(InitialRecording.Id);
        SetPageState();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        SetPageState();
    end;

    // Reads what the page reads. A user without the rights gets an error here instead of further down.
    [TryFunction]
    local procedure TryView()
    begin
        Mgt.IsVisible(Rec.Id);
        Mgt.IsRecordingHere(Rec);
    end;

    // The recording in the link or the lookup, read from the filter because the user may not be able to read the record.
    local procedure RequestedRecordingId() RecordingId: Guid
    begin
        if Rec.GetFilter(Id) = '' then
            exit(Rec.Id);
        if not Evaluate(RecordingId, Rec.GetFilter(Id)) then
            Clear(RecordingId);
    end;

    local procedure SetPageState()
    var
        RecordingHere: Boolean;
    begin
        // A link to a hidden or missing recording leaves its ID on the empty page.
        HasRecording := Mgt.IsVisible(Rec.Id);
        RecordingHere := Mgt.IsRecordingHere(Rec);
        RecordedUserName := Mgt.RecordedUserName(Rec);
        // Without a recording every action is shown, but disabled.
        StartVisible := not HasRecording or ((Rec.Status = Rec.Status::Requested) and (Rec."User Security ID" = UserSecurityId()));
        StopVisible := not HasRecording or RecordingHere;
        ProposalVisible := not HasRecording or (Rec.Status = Rec.Status::Recorded);
        DiscardVisible := not HasRecording or (Rec.Status in [Rec.Status::Requested, Rec.Status::Recording, Rec.Status::Recorded]);
        case true of
            RecordingHere:
                GuidanceText := RunningTxt;
            Rec.Status = Rec.Status::Recording:
                GuidanceText := OtherSessionTxt;
            else
                GuidanceText := GuidanceTxt;
        end;
    end;

    local procedure ConfirmDiscard(): Boolean
    begin
        // The state can have changed in another session since the page was opened.
        Rec.Get(Rec.Id);
        if Rec.Status = Rec.Status::Recording then
            exit(Confirm(StrSubstNo(DiscardRunningQst, Mgt.RecordedUserName(Rec), Rec."Task Description"), false));
        exit(Confirm(StrSubstNo(DiscardQst, Mgt.RecordedUserName(Rec), Rec."Task Description"), false));
    end;

    var
        Mgt: Codeunit "CSP Recording Mgt ori";
        Proposal: Codeunit "CSP Recording Proposal ori";
        RecordingAccess: Codeunit "CSP Recording Access ori";
        RecordedUserName: Text;
        GuidanceText: Text;
        HasRecording: Boolean;
        StartVisible: Boolean;
        StopVisible: Boolean;
        ProposalVisible: Boolean;
        DiscardVisible: Boolean;
        GuidanceTxt: Label 'Only the requested user can record. Choose Start recording, do the task in this session, then search for "CSP Permission Recording" to come back and choose Stop recording. Do not open the link again while you record, because it starts a new session. Recording does not assign permissions. An administrator reviews and confirms any later proposal.', Comment = 'is-IS=Aðeins umbeðinn notandi getur tekið upp. Veldu Hefja upptöku, framkvæmdu verkefnið í þessari setu, leitaðu svo að „CSP heimildaupptaka“ til að komast hingað aftur og veldu Stöðva upptöku. Ekki opna tengilinn aftur á meðan þú tekur upp, því þá hefst ný seta. Upptaka úthlutar ekki heimildum. Stjórnandi yfirfer og staðfestir síðari tillögu.';
        RunningTxt: Label 'Recording is running in this session. Do the task, then search for "CSP Permission Recording" to come back and choose Stop recording. Do not open the link again, because it starts a new session.', Comment = 'is-IS=Upptaka stendur yfir í þessari setu. Framkvæmdu verkefnið, leitaðu svo að „CSP heimildaupptaka“ til að komast hingað aftur og veldu Stöðva upptöku. Ekki opna tengilinn aftur, því þá hefst ný seta.';
        OtherSessionTxt: Label 'This recording was started in another session and can only be discarded here. To save what was recorded, stop it in the session that started it.', Comment = 'is-IS=Þessi upptaka var hafin í annarri setu og hér er aðeins hægt að hafna henni. Til að vista það sem tekið var upp þarf að stöðva hana í setunni þar sem hún hófst.';
        DiscardedElsewhereMsg: Label 'This recording was discarded in another session. Nothing was saved.', Comment = 'is-IS=Þessari upptöku var hafnað í annarri setu. Ekkert var vistað.';
        DiscardQst: Label 'Discard the recording of user %1 for the task "%2"?', Comment = '%1 = user name, %2 = task||is-IS=Viltu hafna upptöku notandans %1 á verkefninu „%2“?';
        DiscardRunningQst: Label 'The recording of user %1 for the task "%2" has not been stopped. Discard it? What was captured is lost.', Comment = '%1 = user name, %2 = task||is-IS=Upptaka notandans %1 á verkefninu „%2“ hefur ekki verið stöðvuð. Viltu hafna henni? Það sem tekið var upp glatast.';
}

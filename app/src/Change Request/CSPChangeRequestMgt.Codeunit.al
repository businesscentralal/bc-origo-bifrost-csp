namespace Origo.Bifrost.CSP;

/// <summary>
/// Creates, validates, confirms, rejects and cancels CSP change requests. Nothing is applied except through
/// <c>Confirm</c>, which runs the change in the signed-in user's own session and permissions. <c>Validate</c> is a
/// dry-run: it checks and describes the change and writes only the request and its audit row, never the target.
/// </summary>
codeunit 73741112 "CSP Change Request Mgt ori"
{
    Access = Public;

    var
        StillCountingErr: Label 'The records that this change lets the next retention policy run delete are still being counted. Wait until the preview shows the number, then choose Apply again.', Comment = 'is-IS=Enn er verið að telja færslurnar sem næsta keyrsla varðveislustefnunnar eyðir eftir þessa breytingu. Bíddu þar til fjöldinn birtist í forskoðuninni og veldu þá Framkvæma aftur.';
        ExpiryMinutesTok: Label '60', Locked = true;
        MaintenanceExpiryMinutesTok: Label '1440', Locked = true;
        NotPendingTxt: Label 'The request is %1 and cannot be confirmed again.', Comment = '%1 = the status, is-IS=Beiðnin er %1 og ekki hægt að staðfesta hana aftur.';
        FourEyesTxt: Label 'A different person than the one who prepared the request must confirm it.', Comment = 'is-IS=Annar einstaklingur en sá sem undirbjó beiðnina verður að staðfesta hana.';
        M365PageTxt: Label 'Apply this request from the CSP Change Requests page.', Comment = 'is-IS=Framkvæmdu þessa beiðni á síðunni CSP breytingarbeiðnir.';
        NotFoundTxt: Label 'The change request does not exist.', Comment = 'is-IS=Breytingarbeiðnin er ekki til.';
        DeniedTxt: Label 'You may not confirm this change: %1', Comment = '%1 = the reason, is-IS=Þú mátt ekki staðfesta þessa breytingu: %1';
        NotOpenTxt: Label 'The request is %1 and cannot be changed.', Comment = '%1 = the status, is-IS=Beiðnin er %1 og ekki hægt að breyta henni.';
        NotRequesterTxt: Label 'Only %1, who prepared the request, can cancel it.', Comment = '%1 = the user who prepared the request, is-IS=Aðeins %1, sem undirbjó beiðnina, getur afturkallað hana.';
        InvalidTargetMetadataErr: Label 'The display metadata for target kind %1 is invalid.', Comment = '%1 = the target kind, is-IS=Birtingarlýsigögn fyrir viðfangstegund %1 eru ógild.';
        StepFailedTxt: Label '%1: %2', Comment = '%1 = the step, for example Step 2 of 3 (Access control), %2 = the error, is-IS=%1: %2';

    /// <summary>
    /// Prepares a change. Nothing is applied until a person confirms it from the link.
    /// </summary>
    /// <param name="ChangeType">The kind of change.</param>
    /// <param name="Payload">The change parameters, as the applier expects them.</param>
    /// <param name="TargetSummary">What the change is applied to, shown to the confirming person.</param>
    /// <param name="ConfirmUrl">Returns the deep link that opens the confirmation page for this request.</param>
    /// <returns>The id of the new request.</returns>
    procedure Create(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject; TargetSummary: Text; var ConfirmUrl: Text): Guid
    begin
        exit(Create(ChangeType, Payload, TargetSummary, false, ConfirmUrl));
    end;

    /// <summary>
    /// Prepares a change, optionally requiring that someone other than the requester confirms it.
    /// </summary>
    /// <param name="ChangeType">The kind of change.</param>
    /// <param name="Payload">The change parameters, as the applier expects them.</param>
    /// <param name="TargetSummary">What the change is applied to, shown to the confirming person.</param>
    /// <param name="RequireDifferentConfirmer">Four-eyes option. Off by default.</param>
    /// <param name="ConfirmUrl">Returns the deep link that opens the confirmation page for this request.</param>
    /// <returns>The id of the new request.</returns>
    procedure Create(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject; TargetSummary: Text; RequireDifferentConfirmer: Boolean; var ConfirmUrl: Text): Guid
    var
        NoArgs: List of [Text];
    begin
        exit(CreateRequest(ChangeType, Payload, TargetSummary, "CSP Target Kind ori"::" ", NoArgs, RequireDifferentConfirmer, ConfirmUrl));
    end;

    /// <summary>
    /// Prepares a change whose Target text is shown in the viewer's language. The kind and its arguments are stored with
    /// the request; the Target Summary is the text in the calling session's language, as for the other overloads.
    /// </summary>
    /// <param name="ChangeType">The kind of change.</param>
    /// <param name="Payload">The change parameters, as the applier expects them.</param>
    /// <param name="TargetKind">What the Target text says. Not blank.</param>
    /// <param name="TargetArgs">The values the text names, in the order of the kind (as prepared, never re-read).</param>
    /// <param name="RequireDifferentConfirmer">Four-eyes option.</param>
    /// <param name="ConfirmUrl">Returns the deep link that opens the confirmation page for this request.</param>
    /// <returns>The id of the new request.</returns>
    procedure Create(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject; TargetKind: Enum "CSP Target Kind ori"; TargetArgs: List of [Text]; RequireDifferentConfirmer: Boolean; var ConfirmUrl: Text): Guid
    var
        TargetText: Codeunit "CSP Target Text ori";
        Args: JsonArray;
        Value: Text;
        ArgsJson: Text;
        Summary: Text;
        ExpectedCount: Integer;
    begin
        if not TargetText.TryGetArgumentCount(TargetKind, ExpectedCount) then
            Error(InvalidTargetMetadataErr, Format(TargetKind, 0, 2));
        if TargetArgs.Count() <> ExpectedCount then
            Error(InvalidTargetMetadataErr, Format(TargetKind, 0, 2));
        foreach Value in TargetArgs do
            Args.Add(Value);
        Args.WriteTo(ArgsJson);
        if not TargetText.TryRender(TargetKind, ArgsJson, Summary) then
            Error(InvalidTargetMetadataErr, Format(TargetKind, 0, 2));
        exit(CreateRequest(ChangeType, Payload, Summary, TargetKind, TargetArgs, RequireDifferentConfirmer, ConfirmUrl));
    end;

    local procedure CreateRequest(ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject; TargetSummary: Text; TargetKind: Enum "CSP Target Kind ori"; TargetArgs: List of [Text]; RequireDifferentConfirmer: Boolean; var ConfirmUrl: Text): Guid
    var
        Request: Record "CSP Change Request ori";
        Applier: Interface "CSP Change Applier ori";
    begin
        Request.Init();
        Request.Id := CreateGuid();
        Request.Type := ChangeType;
        Request."Target Summary" := CopyStr(TargetSummary, 1, MaxStrLen(Request."Target Summary"));
        if TargetKind <> TargetKind::" " then begin
            Request."Target Kind" := TargetKind;
            Request.SetTargetArgs(TargetArgs);
        end;
        Request.SetPayload(Payload);
        Request."Requested By" := CopyStr(UserId(), 1, MaxStrLen(Request."Requested By"));
        Request."Requested At" := CurrentDateTime();
        Request."Expires At" := Request."Requested At" + GetExpiryMinutes(ChangeType) * 60000;
        Request."Require Different Confirmer" := RequireDifferentConfirmer;
        Request.Status := Request.Status::Pending;
        Request.Insert();
        Applier := ChangeType;
        Applier.Validate(Request);
        Request.Fingerprint := CopyStr(Applier.Fingerprint(Request), 1, MaxStrLen(Request.Fingerprint));
        Request.Modify();
        LogEvent(Request.Id, "CSP Audit Event ori"::Created, Request."Target Summary");
        ConfirmUrl := GetConfirmUrl(Request);
        exit(Request.Id);
    end;

    /// <summary>
    /// Prepares several changes as one request (a bundle). Every step is validated now, all steps are applied together
    /// in one transaction when a person chooses Apply, and nothing is applied when one step fails.
    /// </summary>
    /// <param name="Steps">The steps, each a JSON object with <c>type</c> (the CSP Change Type ordinal) and <c>payload</c>.</param>
    /// <param name="TargetSummary">What the bundle is applied to, shown to the confirming person.</param>
    /// <param name="RequireDifferentConfirmer">Four-eyes option. Off by default.</param>
    /// <param name="ConfirmUrl">Returns the deep link that opens the confirmation page for this request.</param>
    /// <returns>The id of the new request.</returns>
    procedure CreateBundle(Steps: JsonArray; TargetSummary: Text; RequireDifferentConfirmer: Boolean; var ConfirmUrl: Text): Guid
    var
        Payload: JsonObject;
    begin
        Payload.Add('steps', Steps);
        exit(Create("CSP Change Type ori"::Bundle, Payload, TargetSummary, RequireDifferentConfirmer, ConfirmUrl));
    end;

    /// <summary>
    /// Dry-run of a request: runs the applier's checks and description without writing to any target table. When the
    /// change is still valid and the state is unchanged, the request becomes Validated and an audit row is written.
    /// A request whose state changed is marked Failed, an expired one Expired. Refusals return false with the reason.
    /// </summary>
    /// <param name="RequestId">The request to validate.</param>
    /// <param name="Lines">Returns the before and after lines.</param>
    /// <param name="ResultText">Returns the outcome or the reason for refusal.</param>
    /// <returns>True when the request is Validated.</returns>
    procedure Validate(RequestId: Guid; var Lines: Record "CSP Change Line ori" temporary; var ResultText: Text): Boolean
    var
        Request: Record "CSP Change Request ori";
        StepTracker: Codeunit "CSP Bundle Step Tracker ori";
        Applier: Interface "CSP Change Applier ori";
        ResultArgs: List of [Text];
        LineCount: Integer;
        WarningCount: Integer;
    begin
        StepTracker.Clear();
        Lines.Reset();
        Lines.DeleteAll();
        if not Request.Get(RequestId) then begin
            ResultText := NotFoundTxt;
            exit(false);
        end;
        if not IsOpen(Request) then
            exit(Refuse(Request, StrSubstNo(NotOpenTxt, Request.Status), ResultText));
        if CurrentDateTime() > Request."Expires At" then begin
            Finish(Request, Request.Status::Expired, "CSP Result Kind ori"::Expired, "CSP Audit Event ori"::Expired);
            ResultText := Request."Result Text";
            exit(false);
        end;
        Applier := Request.Type;
        if not TryValidate(Applier, Request) then begin
            FinishReceived(Request, Request.Status::Failed, GetErrorWithStep(GetLastErrorText()), "CSP Audit Event ori"::Failed);
            ResultText := Request."Result Text";
            exit(false);
        end;
        if Applier.Fingerprint(Request) <> Request.Fingerprint then begin
            Finish(Request, Request.Status::Failed, "CSP Result Kind ori"::Changed, "CSP Audit Event ori"::Failed);
            ResultText := Request."Result Text";
            exit(false);
        end;
        Describe(Request, Lines);
        LineCount := Lines.Count();
        Lines.SetRange(Warning, true);
        WarningCount := Lines.Count();
        Lines.SetRange(Warning);
        ResultArgs.Add(Format(LineCount, 0, 9));
        ResultArgs.Add(Format(WarningCount, 0, 9));
        ResultText := Request.SetResult("CSP Result Kind ori"::Validated, ResultArgs);
        Request.Status := Request.Status::Validated;
        Request.Modify();
        LogEvent(Request.Id, "CSP Audit Event ori"::Validated, ResultText);
        exit(true);
    end;

    /// <summary>
    /// Cancels a request that is not decided yet. Only the person who prepared it may cancel it. Writes only the request
    /// and its audit row, never the target.
    /// </summary>
    /// <param name="RequestId">The request to cancel.</param>
    /// <param name="ResultText">Returns the outcome or the reason for refusal.</param>
    /// <returns>True when the request was cancelled.</returns>
    procedure Cancel(RequestId: Guid; var ResultText: Text): Boolean
    var
        Request: Record "CSP Change Request ori";
    begin
        if not Request.Get(RequestId) then begin
            ResultText := NotFoundTxt;
            exit(false);
        end;
        if not IsOpen(Request) then
            exit(Refuse(Request, StrSubstNo(NotOpenTxt, Request.Status), ResultText));
        if UpperCase(UserId()) <> UpperCase(Request."Requested By") then
            exit(Refuse(Request, StrSubstNo(NotRequesterTxt, Request."Requested By"), ResultText));
        Finish(Request, Request.Status::Cancelled, "CSP Result Kind ori"::Cancelled, "CSP Audit Event ori"::Cancelled);
        ResultText := Request."Result Text";
        exit(true);
    end;

    /// <summary>Whether a request can still be validated, confirmed, rejected or cancelled (Pending or Validated).</summary>
    /// <param name="Request">The request.</param>
    /// <returns>True when the request is open.</returns>
    procedure IsOpen(Request: Record "CSP Change Request ori"): Boolean
    begin
        exit(Request.Status in [Request.Status::Pending, Request.Status::Validated]);
    end;

    /// <summary>
    /// Confirms a request and applies it as the signed-in user. Refusals do not raise an error; they return false
    /// with the reason, and the request keeps or gets the status the reason calls for.
    /// </summary>
    /// <param name="RequestId">The request to confirm.</param>
    /// <param name="ResultText">Returns the outcome or the reason for refusal.</param>
    /// <returns>True when the change was applied.</returns>
    procedure Confirm(RequestId: Guid; var ResultText: Text): Boolean
    var
        Request: Record "CSP Change Request ori";
        StepTracker: Codeunit "CSP Bundle Step Tracker ori";
        Applier: Interface "CSP Change Applier ori";
        AppliedText: Text;
    begin
        StepTracker.Clear();
        if not Request.Get(RequestId) then begin
            ResultText := NotFoundTxt;
            exit(false);
        end;
        if not IsOpen(Request) then
            exit(Refuse(Request, StrSubstNo(NotPendingTxt, Request.Status), ResultText));
        if CurrentDateTime() > Request."Expires At" then begin
            Finish(Request, Request.Status::Expired, "CSP Result Kind ori"::Expired, "CSP Audit Event ori"::Expired);
            ResultText := Request."Result Text";
            exit(false);
        end;
        if Request."Require Different Confirmer" and (UpperCase(UserId()) = UpperCase(Request."Requested By")) then
            exit(Refuse(Request, FourEyesTxt, ResultText));

        if Request.Type = Request.Type::UserSyncM365 then
            exit(Refuse(Request, M365PageTxt, ResultText));

        Applier := Request.Type;
        if not TryCheckConfirmer(Applier, Request) then
            exit(Refuse(Request, StrSubstNo(DeniedTxt, GetLastErrorText()), ResultText));
        if not TryValidate(Applier, Request) then begin
            FinishReceived(Request, Request.Status::Failed, GetErrorWithStep(GetLastErrorText()), "CSP Audit Event ori"::Failed);
            ResultText := Request."Result Text";
            exit(false);
        end;
        if Applier.Fingerprint(Request) <> Request.Fingerprint then begin
            Finish(Request, Request.Status::Failed, "CSP Result Kind ori"::Changed, "CSP Audit Event ori"::Failed);
            ResultText := Request."Result Text";
            exit(false);
        end;

        // One-time use: the status is set in the same transaction as the change.
        Finish(Request, Request.Status::Applied, "CSP Result Kind ori"::Applied, "CSP Audit Event ori"::Applied);
        AppliedText := Request."Result Text";
        Applier.Apply(Request);
        ResultText := AppliedText;
        exit(true);
    end;

    /// <summary>
    /// Confirms a request like <c>Confirm</c>, and when the apply itself raises an error, rolls that apply back and
    /// records the request as Failed with the error text. Call it when no earlier write is pending in the transaction,
    /// for example from the confirmation page. <c>Confirm</c> lets an apply error roll everything back instead.
    /// </summary>
    /// <param name="RequestId">The request to confirm.</param>
    /// <param name="ResultText">Returns the outcome or the reason for refusal.</param>
    /// <returns>True when the change was applied.</returns>
    procedure ConfirmAndRecord(RequestId: Guid; var ResultText: Text): Boolean
    var
        ConfirmRunner: Codeunit "CSP Change Confirm Runner ori";
    begin
        ConfirmRunner.SetRequestId(RequestId);
        if ConfirmRunner.Run() then begin
            ResultText := ConfirmRunner.GetResultText();
            exit(ConfirmRunner.GetApplied());
        end;
        RecordApplyFailure(RequestId, GetLastErrorText(), ResultText);
        exit(false);
    end;

    /// <summary>Routes customer-side Review and Apply while preserving wizard permission checks.</summary>
    internal procedure ApplyFromReview(RequestId: Guid; var ResultText: Text): Boolean
    var
        Request: Record "CSP Change Request ori";
        Maintenance: Codeunit "CSP Maintenance Helper ori";
        M365: Codeunit "CSP M365 Sync Applier ori";
    begin
        Request.Get(RequestId);
        Maintenance.ConfirmHighRisk(Request);
        if Request.Type = Request.Type::UserSyncM365 then
            exit(M365.ApplyFromWizard(RequestId, ResultText));
        exit(ConfirmAndRecord(RequestId, ResultText));
    end;

    /// <summary>
    /// Records a request as Failed after its apply raised an error and was rolled back. For a bundle the text names the
    /// step that failed. Nothing is recorded when the request is no longer open.
    /// </summary>
    /// <param name="RequestId">The request.</param>
    /// <param name="ErrorText">The error the apply raised.</param>
    /// <param name="ResultText">Returns the recorded result.</param>
    internal procedure RecordApplyFailure(RequestId: Guid; ErrorText: Text; var ResultText: Text)
    var
        Request: Record "CSP Change Request ori";
    begin
        ResultText := GetErrorWithStep(ErrorText);
        if Request.Get(RequestId) then
            if IsOpen(Request) then
                FinishReceived(Request, Request.Status::Failed, ResultText, "CSP Audit Event ori"::Failed);
    end;

    /// <summary>Rejects a pending request.</summary>
    /// <param name="RequestId">The request to reject.</param>
    /// <param name="ResultText">Returns the outcome or the reason for refusal.</param>
    /// <returns>True when the request was rejected.</returns>
    procedure Reject(RequestId: Guid; var ResultText: Text): Boolean
    var
        Request: Record "CSP Change Request ori";
    begin
        if not Request.Get(RequestId) then begin
            ResultText := NotFoundTxt;
            exit(false);
        end;
        if not IsOpen(Request) then
            exit(Refuse(Request, StrSubstNo(NotPendingTxt, Request.Status), ResultText));
        Finish(Request, Request.Status::Rejected, "CSP Result Kind ori"::Rejected, "CSP Audit Event ori"::Rejected);
        ResultText := Request."Result Text";
        exit(true);
    end;

    /// <summary>Fills the before and after lines for a request.</summary>
    /// <param name="Request">The request.</param>
    /// <param name="Lines">The temporary lines to fill.</param>
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Applier: Interface "CSP Change Applier ori";
    begin
        Lines.Reset();
        Lines.DeleteAll();
        Applier := Request.Type;
        Applier.Describe(Request, Lines);
    end;

    /// <summary>
    /// Describes a request for a page. A change whose preview counts records is described without the count, because
    /// counting can take minutes and would keep the page from opening: the page then runs "CSP Retention Count Task ori".
    /// </summary>
    /// <param name="Request">The request.</param>
    /// <param name="Lines">The lines.</param>
    /// <returns>True when the page must count the records in the background.</returns>
    internal procedure DescribeForPage(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary): Boolean
    var
        RetentionApplier: Codeunit "CSP Retention Applier ori";
    begin
        if Request.Type = Request.Type::RetentionPolicy then
            if RetentionApplier.IsHighRisk(Request) then begin
                Lines.Reset();
                Lines.DeleteAll();
                RetentionApplier.DescribeWhileCounting(Request, Lines);
                exit(true);
            end;
        Describe(Request, Lines);
        exit(false);
    end;

    /// <summary>Describes a retention request for a page when the background count has ended.</summary>
    /// <param name="Request">The request.</param>
    /// <param name="Lines">The lines.</param>
    /// <param name="ExpectedCount">The count, or -1 when the records could not be counted.</param>
    internal procedure DescribeForPage(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary; ExpectedCount: Integer)
    var
        RetentionApplier: Codeunit "CSP Retention Applier ori";
    begin
        Lines.Reset();
        Lines.DeleteAll();
        RetentionApplier.DescribeWithCount(Request, Lines, ExpectedCount);
    end;

    /// <summary>Refuses Apply on a page while the records are being counted: the approver must see the number first.</summary>
    /// <param name="IsCounting">True while the background count runs.</param>
    internal procedure CheckCounted(IsCounting: Boolean)
    begin
        if IsCounting then
            Error(StillCountingErr);
    end;

    /// <summary>Returns the deep link that opens the confirmation page for one request.</summary>
    /// <param name="Request">The request.</param>
    /// <returns>The URL.</returns>
    procedure GetConfirmUrl(Request: Record "CSP Change Request ori"): Text
    begin
        Request.SetRecFilter();
        exit(GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, Page::"CSP Change Confirm ori", Request, true));
    end;

    /// <summary>Returns the minutes a request stays confirmable: 60 for user and permission changes (Gunnar D5, 02.12.2026). A constant for now.</summary>
    /// <returns>The minutes.</returns>
    procedure GetExpiryMinutes(): Integer
    var
        Minutes: Integer;
    begin
        Evaluate(Minutes, ExpiryMinutesTok);
        exit(Minutes);
    end;

    /// <summary>Returns the minutes a request of a change type stays confirmable: 24 hours (1440) for environment maintenance changes; 60 minutes for user, permission and bundle requests (Gunnar D5, 02.12.2026).</summary>
    /// <param name="ChangeType">The change type.</param>
    /// <returns>The minutes.</returns>
    procedure GetExpiryMinutes(ChangeType: Enum "CSP Change Type ori"): Integer
    var
        Minutes: Integer;
    begin
        if ChangeType in [ChangeType::UserSyncM365, ChangeType::RetentionPolicy, ChangeType::FeatureToggle] then begin
            Evaluate(Minutes, MaintenanceExpiryMinutesTok);
            exit(Minutes);
        end;
        exit(GetExpiryMinutes());
    end;

    /// <summary>
    /// Writes the audit row of a maintenance change just before it is applied, in the same transaction: the value before
    /// and after, whether the change can be reversed and the expected number of records affected.
    /// </summary>
    /// <param name="RequestId">The request.</param>
    /// <param name="Detail">What changes.</param>
    /// <param name="BeforeValue">The value before.</param>
    /// <param name="AfterValue">The value after.</param>
    /// <param name="IsReversible">True when a new change can reverse it.</param>
    /// <param name="ExpectedCount">The expected number of records affected; -1 when unknown.</param>
    internal procedure LogChange(RequestId: Guid; Detail: Text; BeforeValue: Text; AfterValue: Text; IsReversible: Boolean; ExpectedCount: Integer)
    var
        Audit: Record "CSP Change Audit ori";
        CspGate: Codeunit "CSP Gate ori";
    begin
        Audit.Init();
        Audit."Request Id" := RequestId;
        Audit."Audit Event" := "CSP Audit Event ori"::Changed;
        Audit."User Id" := CopyStr(UserId(), 1, MaxStrLen(Audit."User Id"));
        Audit."Logged At" := CurrentDateTime();
        Audit.Detail := CopyStr(Detail, 1, MaxStrLen(Audit.Detail));
        Audit."Gate Route" := CspGate.GetRoute();
        Audit."Before Value" := CopyStr(BeforeValue, 1, MaxStrLen(Audit."Before Value"));
        Audit."After Value" := CopyStr(AfterValue, 1, MaxStrLen(Audit."After Value"));
        Audit.Reversible := IsReversible;
        Audit."Expected Count" := ExpectedCount;
        Audit.Insert();
    end;

    local procedure GetErrorWithStep(ErrorText: Text): Text
    var
        StepTracker: Codeunit "CSP Bundle Step Tracker ori";
        StepText: Text;
    begin
        StepText := StepTracker.GetStepText();
        StepTracker.Clear();
        if StepText = '' then
            exit(CopyStr(ErrorText, 1, 250));
        exit(CopyStr(StrSubstNo(StepFailedTxt, StepText, ErrorText), 1, 250));
    end;

    /// <summary>Records a refusal without changing the request status.</summary>
    internal procedure Refuse(var Request: Record "CSP Change Request ori"; Reason: Text; var ResultText: Text): Boolean
    begin
        LogEvent(Request.Id, "CSP Audit Event ori"::Refused, Reason);
        ResultText := Reason;
        exit(false);
    end;

    /// <summary>Persists the final status, actor and outcome audit row. The outcome is one of this app's own texts, without arguments.</summary>
    internal procedure Finish(var Request: Record "CSP Change Request ori"; NewStatus: Enum "CSP Request Status ori"; ResultKind: Enum "CSP Result Kind ori"; AuditEvent: Enum "CSP Audit Event ori")
    var
        NoArgs: List of [Text];
    begin
        SaveFinished(Request, NewStatus, Request.SetResult(ResultKind, NoArgs), AuditEvent);
    end;

    /// <summary>Persists the final status, actor and outcome audit row. The outcome is a text from Business Central or a provider, kept as received.</summary>
    local procedure FinishReceived(var Request: Record "CSP Change Request ori"; NewStatus: Enum "CSP Request Status ori"; ReceivedText: Text; AuditEvent: Enum "CSP Audit Event ori")
    begin
        Request.SetReceivedResult(ReceivedText);
        SaveFinished(Request, NewStatus, ReceivedText, AuditEvent);
    end;

    local procedure SaveFinished(var Request: Record "CSP Change Request ori"; NewStatus: Enum "CSP Request Status ori"; AuditDetail: Text; AuditEvent: Enum "CSP Audit Event ori")
    begin
        Request.Status := NewStatus;
        Request."Confirmed By" := CopyStr(UserId(), 1, MaxStrLen(Request."Confirmed By"));
        Request."Confirmed At" := CurrentDateTime();
        Request.Modify();
        LogEvent(Request.Id, AuditEvent, AuditDetail);
    end;

    local procedure LogEvent(RequestId: Guid; AuditEvent: Enum "CSP Audit Event ori"; Detail: Text)
    var
        Audit: Record "CSP Change Audit ori";
        CspGate: Codeunit "CSP Gate ori";
    begin
        Audit.Init();
        Audit."Request Id" := RequestId;
        Audit."Audit Event" := AuditEvent;
        Audit."User Id" := CopyStr(UserId(), 1, MaxStrLen(Audit."User Id"));
        Audit."Logged At" := CurrentDateTime();
        Audit.Detail := CopyStr(Detail, 1, MaxStrLen(Audit.Detail));
        Audit."Gate Route" := CspGate.GetRoute();
        Audit.Insert();
    end;

    [TryFunction]
    local procedure TryCheckConfirmer(Applier: Interface "CSP Change Applier ori"; var Request: Record "CSP Change Request ori")
    begin
        Applier.CheckConfirmer(Request);
    end;

    [TryFunction]
    local procedure TryValidate(Applier: Interface "CSP Change Applier ori"; var Request: Record "CSP Change Request ori")
    begin
        Applier.Validate(Request);
    end;
}

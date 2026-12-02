namespace Origo.Bifrost.CSP;

/// <summary>
/// Creates, confirms and rejects CSP change requests. Nothing is applied except through <c>Confirm</c>,
/// which runs the change in the signed-in user's own session and permissions.
/// </summary>
codeunit 73741112 "CSP Change Request Mgt ori"
{
    Access = Public;

    var
        ExpiryMinutesTok: Label '60', Locked = true;
        NotPendingTxt: Label 'The request is %1 and cannot be confirmed again.', Comment = '%1 = the status, is-IS=Beiðnin er %1 og ekki hægt að staðfesta hana aftur.';
        ExpiredTxt: Label 'The request expired at %1.', Comment = '%1 = the expiry time, is-IS=Beiðnin rann út %1.';
        ChangedTxt: Label 'The state changed after the request was prepared. Prepare a new request.', Comment = 'is-IS=Ástandið breyttist eftir að beiðnin var undirbúin. Undirbúðu nýja beiðni.';
        FourEyesTxt: Label 'A different person than the one who prepared the request must confirm it.', Comment = 'is-IS=Annar einstaklingur en sá sem undirbjó beiðnina verður að staðfesta hana.';
        AppliedTxt: Label 'The change was applied.', Comment = 'is-IS=Breytingin var framkvæmd.';
        RejectedTxt: Label 'The request was rejected.', Comment = 'is-IS=Beiðninni var hafnað.';
        NotFoundTxt: Label 'The change request does not exist.', Comment = 'is-IS=Breytingarbeiðnin er ekki til.';
        DeniedTxt: Label 'You may not confirm this change: %1', Comment = '%1 = the reason, is-IS=Þú mátt ekki staðfesta þessa breytingu: %1';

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
        Request: Record "CSP Change Request ori";
        Applier: Interface "CSP Change Applier ori";
    begin
        Request.Init();
        Request.Id := CreateGuid();
        Request.Type := ChangeType;
        Request."Target Summary" := CopyStr(TargetSummary, 1, MaxStrLen(Request."Target Summary"));
        Request.SetPayload(Payload);
        Request."Requested By" := CopyStr(UserId(), 1, MaxStrLen(Request."Requested By"));
        Request."Requested At" := CurrentDateTime();
        Request."Expires At" := Request."Requested At" + GetExpiryMinutes() * 60000;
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
    /// Confirms a request and applies it as the signed-in user. Refusals do not raise an error; they return false
    /// with the reason, and the request keeps or gets the status the reason calls for.
    /// </summary>
    /// <param name="RequestId">The request to confirm.</param>
    /// <param name="ResultText">Returns the outcome or the reason for refusal.</param>
    /// <returns>True when the change was applied.</returns>
    procedure Confirm(RequestId: Guid; var ResultText: Text): Boolean
    var
        Request: Record "CSP Change Request ori";
        Applier: Interface "CSP Change Applier ori";
    begin
        if not Request.Get(RequestId) then begin
            ResultText := NotFoundTxt;
            exit(false);
        end;
        if Request.Status <> Request.Status::Pending then
            exit(Refuse(Request, StrSubstNo(NotPendingTxt, Request.Status), ResultText));
        if CurrentDateTime() > Request."Expires At" then begin
            Finish(Request, Request.Status::Expired, StrSubstNo(ExpiredTxt, Request."Expires At"), "CSP Audit Event ori"::Expired);
            ResultText := Request."Result Text";
            exit(false);
        end;
        if Request."Require Different Confirmer" and (UpperCase(UserId()) = UpperCase(Request."Requested By")) then
            exit(Refuse(Request, FourEyesTxt, ResultText));

        Applier := Request.Type;
        if not TryCheckConfirmer(Applier, Request) then
            exit(Refuse(Request, StrSubstNo(DeniedTxt, GetLastErrorText()), ResultText));
        if not TryValidate(Applier, Request) then begin
            Finish(Request, Request.Status::Failed, CopyStr(GetLastErrorText(), 1, 250), "CSP Audit Event ori"::Failed);
            ResultText := Request."Result Text";
            exit(false);
        end;
        if Applier.Fingerprint(Request) <> Request.Fingerprint then begin
            Finish(Request, Request.Status::Failed, ChangedTxt, "CSP Audit Event ori"::Failed);
            ResultText := Request."Result Text";
            exit(false);
        end;

        // One-time use: the status is set in the same transaction as the change.
        Finish(Request, Request.Status::Applied, AppliedTxt, "CSP Audit Event ori"::Applied);
        Applier.Apply(Request);
        ResultText := AppliedTxt;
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
        Request: Record "CSP Change Request ori";
        ConfirmRunner: Codeunit "CSP Change Confirm Runner ori";
    begin
        ConfirmRunner.SetRequestId(RequestId);
        if ConfirmRunner.Run() then begin
            ResultText := ConfirmRunner.GetResultText();
            exit(ConfirmRunner.GetApplied());
        end;
        ResultText := CopyStr(GetLastErrorText(), 1, 250);
        if Request.Get(RequestId) then
            if Request.Status = Request.Status::Pending then
                Finish(Request, Request.Status::Failed, ResultText, "CSP Audit Event ori"::Failed);
        exit(false);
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
        if Request.Status <> Request.Status::Pending then
            exit(Refuse(Request, StrSubstNo(NotPendingTxt, Request.Status), ResultText));
        Finish(Request, Request.Status::Rejected, RejectedTxt, "CSP Audit Event ori"::Rejected);
        ResultText := RejectedTxt;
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

    /// <summary>Returns the deep link that opens the confirmation page for one request.</summary>
    /// <param name="Request">The request.</param>
    /// <returns>The URL.</returns>
    procedure GetConfirmUrl(Request: Record "CSP Change Request ori"): Text
    begin
        Request.SetRecFilter();
        exit(GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, Page::"CSP Change Confirm ori", Request, true));
    end;

    /// <summary>Returns the minutes a request stays confirmable. A constant for now.</summary>
    /// <returns>The minutes.</returns>
    procedure GetExpiryMinutes(): Integer
    var
        Minutes: Integer;
    begin
        Evaluate(Minutes, ExpiryMinutesTok);
        exit(Minutes);
    end;

    local procedure Refuse(var Request: Record "CSP Change Request ori"; Reason: Text; var ResultText: Text): Boolean
    begin
        LogEvent(Request.Id, "CSP Audit Event ori"::Refused, Reason);
        ResultText := Reason;
        exit(false);
    end;

    local procedure Finish(var Request: Record "CSP Change Request ori"; NewStatus: Enum "CSP Request Status ori"; Result: Text; AuditEvent: Enum "CSP Audit Event ori")
    begin
        Request.Status := NewStatus;
        Request."Confirmed By" := CopyStr(UserId(), 1, MaxStrLen(Request."Confirmed By"));
        Request."Confirmed At" := CurrentDateTime();
        Request."Result Text" := CopyStr(Result, 1, MaxStrLen(Request."Result Text"));
        Request.Modify();
        LogEvent(Request.Id, AuditEvent, Result);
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

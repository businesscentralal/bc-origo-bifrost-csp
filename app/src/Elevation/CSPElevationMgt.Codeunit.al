namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;
using System.Threading;

/// <summary>
/// Time-bound elevated access: validation, the elevated access records, extend, early revoke and the pre-approved
/// auto-revoke at expiry. All elevated-access code reads time from <see cref="Now"/>, so tests can pin one clock.
/// Prepare-time validation (<see cref="ValidatePrepare"/>) and the check at expiry (<see cref="CheckApproval"/>) are
/// separate: expiry never asks for a future end time, it only needs the approval given when the grant was applied.
/// </summary>
codeunit 73741114 "CSP Elevation Mgt ori"
{
    Access = Internal;
    SingleInstance = true;
    Permissions = tabledata "Access Control" = rd,
                  tabledata "CSP Elevated Access ori" = rimd,
                  tabledata "CSP Change Audit ori" = ri,
                  tabledata "Job Queue Entry" = rim;

    var
        TestClock: DateTime;
        CheckedParameter: Text;
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;
        AddTok: Label 'Add', Locked = true;
        AutoRevokeTok: Label 'auto-revoke by pre-approval', Locked = true;
        FutureErr: Label 'validUntil must be in the future.', Comment = 'is-IS=validUntil verður að vera í framtíðinni.';
        ReasonErr: Label 'reason is required for time-bound access.', Comment = 'is-IS=reason er áskilið fyrir tímabundinn aðgang.';
        ConsentErr: Label 'approveAutoRevoke must be true: the approver also approves the scheduled revoke.', Comment = 'is-IS=approveAutoRevoke verður að vera true: samþykkjandi samþykkir einnig fyrirhugaða afturköllun.';
        ReminderErr: Label 'reminderMinutes must be between 0 and 10080.', Comment = 'is-IS=reminderMinutes verður að vera á bilinu 0 til 10080.';
        ReminderFormatErr: Label 'reminderMinutes must be a whole number from 0 to 10080.', Comment = 'is-IS=reminderMinutes verður að vera heiltala frá 0 til 10080.';
        NoConsentErr: Label 'The request carries no approval of the auto-revoke.', Comment = 'is-IS=Beiðnin inniheldur ekki samþykki fyrir sjálfvirkri afturköllun.';
        TooLongErr: Label 'validUntil must not be later than %1: SUPER and SECURITY are granted for at most 8 hours.', Comment = '%1 = the latest allowed end time, is-IS=validUntil má ekki vera síðar en %1: SUPER og SECURITY eru veitt í mesta lagi í 8 klukkustundir.';
        ExtendTooLongErr: Label 'SUPER and SECURITY can be extended to at most 8 hours after the first grant. The latest allowed end time is %1.', Comment = '%1 = the latest allowed end time, is-IS=SUPER og SECURITY má framlengja í mesta lagi í 8 klukkustundir frá fyrstu veitingu. Síðasti leyfilegi lokatími er %1.';
        NoActiveErr: Label 'The user has no active elevated access record for this permission set.', Comment = 'is-IS=Notandinn er ekki með virka færslu hækkaðs aðgangs fyrir þessa heimildasamstæðu.';
        NotLaterErr: Label 'The new end time must be later than the current end time %1.', Comment = '%1 = the current end time, is-IS=Nýr lokatími verður að vera síðar en núverandi lokatími %1.';
        NoPreApprovalFindingLbl: Label 'Auto-revoke skipped: no pre-approval is stored for this access.', Comment = 'is-IS=Sjálfvirkri afturköllun sleppt: ekkert fyrirfram samþykki er skráð fyrir þennan aðgang.';
        LastSuperFindingLbl: Label 'Auto-revoke skipped: the last enabled SUPER user cannot lose SUPER.', Comment = 'is-IS=Sjálfvirkri afturköllun sleppt: síðasti virki SUPER notandinn getur ekki misst SUPER.';
        AssignedLbl: Label 'Assigned', Locked = true;
        NotAssignedLbl: Label 'Not assigned', Locked = true;
        BackgroundTxt: Label 'Auto-revoke of elevated access', Comment = 'is-IS=Sjálfvirk afturköllun hækkaðs aðgangs';

    /// <summary>The current time of all elevated-access code: the test clock when one is set, otherwise the system time.</summary>
    /// <returns>The current date and time.</returns>
    procedure Now(): DateTime
    begin
        if TestClock <> 0DT then
            exit(TestClock);
        exit(CurrentDateTime());
    end;

    /// <summary>Pins the clock. Tests only.</summary>
    /// <param name="NewTime">The time to return from Now; 0DT restores the system time.</param>
    internal procedure SetClock(NewTime: DateTime)
    begin
        TestClock := NewTime;
    end;

    /// <summary>The default length of a SUPER or SECURITY grant without validUntil, in minutes (2 hours). Fixed, not a setup field.</summary>
    /// <returns>120.</returns>
    procedure DefaultMinutes(): Integer
    begin
        exit(120);
    end;

    /// <summary>The longest total lifetime of a SUPER or SECURITY grant chain, in minutes (8 hours). Fixed, not a setup field.</summary>
    /// <returns>480.</returns>
    procedure MaxMinutes(): Integer
    begin
        exit(480);
    end;

    /// <summary>True for the permission sets SUPER and SECURITY, in any case.</summary>
    /// <param name="RoleId">The permission set id.</param>
    /// <returns>True when privileged.</returns>
    procedure IsPrivilegedRole(RoleId: Text): Boolean
    begin
        exit(UpperCase(RoleId) in [SuperTok, SecurityTok]);
    end;

    /// <summary>True when the grant ends DefaultMinutes after it is applied: the request carries the internal flag useDefaultEnd.</summary>
    /// <param name="Payload">The change request payload.</param>
    /// <returns>True when the default end applies.</returns>
    procedure UsesDefaultEnd(Payload: JsonObject): Boolean
    begin
        exit(GetBoolean(Payload, 'useDefaultEnd'));
    end;

    /// <summary>The latest end time of a grant chain.</summary>
    /// <param name="FirstGrantedAt">The time of the first grant of the chain.</param>
    /// <returns>The first grant plus MaxMinutes.</returns>
    procedure GetLatestEnd(FirstGrantedAt: DateTime): DateTime
    begin
        exit(FirstGrantedAt + MaxMinutes() * 60000);
    end;

    /// <summary>The time of the first grant of the chain the record belongs to.</summary>
    /// <param name="Elevated">The elevated access record.</param>
    /// <returns>First Granted At; the record's own Granted At for records from before the field existed.</returns>
    procedure GetFirstGrantedAt(Elevated: Record "CSP Elevated Access ori"): DateTime
    begin
        if Elevated."First Granted At" <> 0DT then
            exit(Elevated."First Granted At");
        exit(Elevated."Granted At");
    end;

    /// <summary>The latest end time an Extend request can reach: the first grant of the active record plus MaxMinutes.</summary>
    /// <param name="Payload">The Extend request payload.</param>
    /// <returns>The latest end time; 0DT when there is no active record.</returns>
    procedure GetExtendLatestEnd(Payload: JsonObject): DateTime
    var
        Elevated: Record "CSP Elevated Access ori";
    begin
        if not FindActive(Elevated, Payload) then
            exit(0DT);
        exit(GetLatestEnd(GetFirstGrantedAt(Elevated)));
    end;

    /// <summary>True when the payload carries a validUntil or the default end, so the grant or extension is time-bound.</summary>
    /// <param name="Payload">The change request payload.</param>
    /// <returns>True when time-bound.</returns>
    procedure IsTimeBound(Payload: JsonObject): Boolean
    var
        Token: JsonToken;
    begin
        exit(Payload.Get('validUntil', Token) or UsesDefaultEnd(Payload));
    end;

    /// <summary>Copies the elevation request fields (reason, approveAutoRevoke, ticketReference, reminderMinutes, validUntil) from a request payload to a step payload and marks the step for the default end when there is no validUntil.</summary>
    /// <param name="Source">The payload that carries the fields; an empty object copies nothing.</param>
    /// <param name="StepPayload">The AccessControl Add or UserCopy step payload that receives them.</param>
    internal procedure AddElevationFields(Source: JsonObject; var StepPayload: JsonObject)
    var
        Token: JsonToken;
        FieldName: Text;
    begin
        foreach FieldName in ElevationFieldNames() do
            if Source.Get(FieldName, Token) then
                if StepPayload.Contains(FieldName) then
                    StepPayload.Replace(FieldName, Token)
                else
                    StepPayload.Add(FieldName, Token);
        if not StepPayload.Contains('validUntil') and not UsesDefaultEnd(StepPayload) then
            StepPayload.Add('useDefaultEnd', true);
    end;

    /// <summary>Adds the elevation fields to every AccessControl step of a bulk payload that adds SUPER or SECURITY.</summary>
    /// <param name="Source">The payload that carries the fields; an empty object only marks the default end.</param>
    /// <param name="BulkPayload">The bulk payload with a steps array.</param>
    internal procedure AddElevationFieldsToSteps(Source: JsonObject; var BulkPayload: JsonObject)
    var
        StepToken: JsonToken;
        PayloadToken: JsonToken;
        Token: JsonToken;
        Steps: JsonArray;
        NewSteps: JsonArray;
        Step: JsonObject;
        StepPayload: JsonObject;
    begin
        if not BulkPayload.Get('steps', Token) or not Token.IsArray() then
            exit;
        Steps := Token.AsArray();
        foreach StepToken in Steps do
            if StepToken.IsObject() then begin
                Step := StepToken.AsObject();
                if Step.Get('payload', PayloadToken) and PayloadToken.IsObject() then begin
                    StepPayload := PayloadToken.AsObject();
                    if IsPrivilegedAddStep(Step) then begin
                        AddElevationFields(Source, StepPayload);
                        Step.Replace('payload', StepPayload);
                    end;
                end;
                NewSteps.Add(Step);
            end else
                NewSteps.Add(StepToken);
        BulkPayload.Replace('steps', NewSteps);
    end;

    /// <summary>True when a bulk step is an AccessControl step that adds SUPER or SECURITY.</summary>
    /// <param name="Step">The step object with changeType and payload.</param>
    /// <returns>True when privileged and an Add.</returns>
    internal procedure IsPrivilegedAddStep(Step: JsonObject): Boolean
    begin
        exit(IsPrivilegedAccessStep(Step, true));
    end;

    /// <summary>True when a bulk step is an AccessControl step that adds or removes SUPER or SECURITY (D3: a second person).</summary>
    /// <param name="Step">The step object with changeType and payload.</param>
    /// <returns>True when privileged.</returns>
    internal procedure IsPrivilegedAccessChange(Step: JsonObject): Boolean
    begin
        exit(IsPrivilegedAccessStep(Step, false));
    end;

    local procedure IsPrivilegedAccessStep(Step: JsonObject; AddOnly: Boolean): Boolean
    var
        PayloadToken: JsonToken;
        StepPayload: JsonObject;
    begin
        if GetText(Step, 'changeType') <> 'AccessControl' then
            exit(false);
        if not Step.Get('payload', PayloadToken) or not PayloadToken.IsObject() then
            exit(false);
        StepPayload := PayloadToken.AsObject();
        if not IsPrivilegedRole(GetText(StepPayload, 'roleId')) then
            exit(false);
        if AddOnly then
            exit(GetText(StepPayload, 'action') = AddTok);
        exit(GetText(StepPayload, 'action') in [AddTok, 'Remove']);
    end;

    local procedure ElevationFieldNames() Result: List of [Text]
    begin
        Result.AddRange('reason', 'approveAutoRevoke', 'ticketReference', 'reminderMinutes', 'validUntil');
    end;

    /// <summary>Rounds an end time down to whole seconds, the value stored in the payload and the record.</summary>
    /// <param name="ValidUntil">The requested end time.</param>
    /// <returns>The end time without milliseconds.</returns>
    procedure NormalizeValidUntil(ValidUntil: DateTime): DateTime
    begin
        exit(RoundDateTime(ValidUntil, 1000, '<'));
    end;

    /// <summary>Validation at prepare, dry-run and apply of a grant or extension: one error per condition.</summary>
    /// <param name="Payload">The change request payload.</param>
    procedure ValidatePrepare(Payload: JsonObject)
    var
        ValidUntil: DateTime;
        Reminder: Integer;
    begin
        // CheckedParameter names the payload key under check, so a refusal can report it; empty when no key is checked.
        CheckedParameter := 'validUntil';
        ValidUntil := GetValidUntil(Payload);
        if not UsesDefaultEnd(Payload) then begin
            if ValidUntil <= Now() then
                Error(FutureErr);
            if (GetText(Payload, 'action') = AddTok) and IsPrivilegedRole(GetText(Payload, 'roleId')) then
                if ValidUntil > Now() + MaxMinutes() * 60000 then
                    Error(TooLongErr, Format(Now() + MaxMinutes() * 60000, 0, 9));
        end;
        CheckedParameter := 'reason';
        if GetText(Payload, 'reason') = '' then
            Error(ReasonErr);
        CheckedParameter := 'approveAutoRevoke';
        if not GetConsent(Payload) then
            Error(ConsentErr);
        CheckedParameter := 'reminderMinutes';
        Reminder := GetReminder(Payload);
        if (Reminder < 0) or (Reminder > 10080) then
            Error(ReminderErr);
        CheckedParameter := '';
    end;

    /// <summary>Forgets the key of an earlier refusal. Call before a validation whose refused key is read afterwards.</summary>
    internal procedure ClearRefusedParameter()
    begin
        CheckedParameter := '';
    end;

    /// <summary>The payload key that the last failed validation refused.</summary>
    /// <returns>The key; empty when the refusal concerns the assignment itself.</returns>
    internal procedure GetRefusedParameter(): Text
    begin
        exit(CheckedParameter);
    end;

    /// <summary>The check at expiry: only that the stored approval of the auto-revoke is there. No future check.</summary>
    /// <param name="Elevated">The elevated access record.</param>
    procedure CheckApproval(Elevated: Record "CSP Elevated Access ori")
    begin
        if not Elevated."Auto Revoke Approved" then
            Error(NoConsentErr);
    end;

    /// <summary>Reads validUntil from the payload (ISO 8601, round-trip format).</summary>
    /// <param name="Payload">The change request payload.</param>
    /// <returns>The end time; 0DT when missing or unreadable.</returns>
    procedure GetValidUntil(Payload: JsonObject): DateTime
    var
        Value: DateTime;
    begin
        if not Evaluate(Value, GetText(Payload, 'validUntil'), 9) then
            exit(0DT);
        exit(Value);
    end;

    /// <summary>Records the grant after Access Control was assigned.</summary>
    /// <param name="Request">The applied change request.</param>
    /// <param name="Payload">Its payload.</param>
    procedure RecordGrant(Request: Record "CSP Change Request ori"; Payload: JsonObject)
    var
        Elevated: Record "CSP Elevated Access ori";
    begin
        InsertRecord(Elevated, Request, Payload, 0DT);
        EnsureJobQueueEntry();
    end;

    /// <summary>Validates an extension: an active record exists and the new end time is later.</summary>
    /// <param name="Payload">The change request payload.</param>
    procedure ValidateExtend(Payload: JsonObject)
    var
        Elevated: Record "CSP Elevated Access ori";
    begin
        ValidatePrepare(Payload);
        if not FindActive(Elevated, Payload) then
            Error(NoActiveErr);
        CheckedParameter := 'validUntil';
        if GetValidUntil(Payload) <= Elevated."Expires At" then
            Error(NotLaterErr, Elevated."Expires At");
        if IsPrivilegedRole(GetText(Payload, 'roleId')) then
            if GetValidUntil(Payload) > GetLatestEnd(GetFirstGrantedAt(Elevated)) then
                Error(ExtendTooLongErr, Format(GetLatestEnd(GetFirstGrantedAt(Elevated)), 0, 9));
        CheckedParameter := '';
    end;

    /// <summary>Closes the active record as Extended and records the new one.</summary>
    /// <param name="Request">The applied change request.</param>
    /// <param name="Payload">Its payload.</param>
    procedure RecordExtend(Request: Record "CSP Change Request ori"; Payload: JsonObject)
    var
        Old: Record "CSP Elevated Access ori";
        Elevated: Record "CSP Elevated Access ori";
    begin
        if not FindActive(Old, Payload) then
            Error(NoActiveErr);
        Old.Status := Old.Status::Extended;
        Old."Closed At" := Now();
        Old."Closed By" := CopyStr(UserId(), 1, MaxStrLen(Old."Closed By"));
        Old.Modify();
        InsertRecord(Elevated, Request, Payload, GetFirstGrantedAt(Old));
        EnsureJobQueueEntry();
    end;

    /// <summary>Marks the active records of an assignment Revoked after a normal removal.</summary>
    /// <param name="Payload">The payload of the applied Remove request.</param>
    procedure RecordRevoked(Payload: JsonObject)
    var
        Elevated: Record "CSP Elevated Access ori";
    begin
        FilterAssignment(Elevated, Payload);
        Elevated.SetRange(Status, Elevated.Status::Active);
        if Elevated.FindSet(true) then
            repeat
                Elevated.Status := Elevated.Status::Revoked;
                Elevated."Closed At" := Now();
                Elevated."Closed By" := CopyStr(UserId(), 1, MaxStrLen(Elevated."Closed By"));
                Elevated.Modify();
            until Elevated.Next() = 0;
    end;

    /// <summary>Auto-revokes every active record whose end time has been reached.</summary>
    /// <returns>The number of records revoked.</returns>
    procedure ExpireDue(): Integer
    var
        Elevated: Record "CSP Elevated Access ori";
        Revoked: Integer;
    begin
        Elevated.SetRange(Status, Elevated.Status::Active);
        Elevated.SetFilter("Expires At", '<>%1&<=%2', 0DT, Now());
        if Elevated.FindSet(true) then
            repeat
                if ExpireOne(Elevated) then
                    Revoked += 1;
            until Elevated.Next() = 0;
        exit(Revoked);
    end;

    local procedure ExpireOne(var Elevated: Record "CSP Elevated Access ori"): Boolean
    var
        AccessControl: Record "Access Control";
        Applier: Codeunit "CSP AccessControl Applier ori";
    begin
        // The decision rests on the stored grant, not on the request payload. The end time itself is expired.
        if Now() < Elevated."Expires At" then
            exit(false);
        if not Elevated."Auto Revoke Approved" then begin
            RaiseFinding(Elevated, NoPreApprovalFindingLbl);
            exit(false);
        end;
        FilterAssignment(AccessControl, Elevated);
        if AccessControl.IsEmpty() then begin
            Close(Elevated, Elevated.Status::Revoked, CopyStr(UserId(), 1, MaxStrLen(Elevated."Closed By")));
            exit(false);
        end;
        // The last-SUPER guard comes first: raise a finding instead of removing the final SUPER user.
        if (UpperCase(Elevated."Role ID") = SuperTok) and (Elevated."Company Name" = '') and (Applier.CountOtherEnabledSupers(Elevated."User Security ID") = 0) then begin
            RaiseFinding(Elevated, LastSuperFindingLbl);
            exit(false);
        end;
        AccessControl.DeleteAll(true);
        Close(Elevated, Elevated.Status::Expired, AutoRevokeTok);
        LogAudit(Elevated."Grant Request Id", "CSP Audit Event ori"::Changed, AutoRevokeTok, AssignedLbl, NotAssignedLbl);
        exit(true);
    end;

    local procedure Close(var Elevated: Record "CSP Elevated Access ori"; NewStatus: Enum "CSP Elevation Status ori"; ClosedBy: Text)
    begin
        Elevated.Status := NewStatus;
        Elevated."Closed At" := Now();
        Elevated."Closed By" := CopyStr(ClosedBy, 1, MaxStrLen(Elevated."Closed By"));
        Elevated.Finding := '';
        Elevated.Modify();
    end;

    local procedure RaiseFinding(var Elevated: Record "CSP Elevated Access ori"; FindingText: Text)
    begin
        // One audit row per finding, not one per job run.
        if Elevated.Finding = CopyStr(FindingText, 1, MaxStrLen(Elevated.Finding)) then
            exit;
        Elevated.Finding := CopyStr(FindingText, 1, MaxStrLen(Elevated.Finding));
        Elevated.Modify();
        LogAudit(Elevated."Grant Request Id", "CSP Audit Event ori"::Refused, FindingText, '', '');
    end;

    local procedure LogAudit(RequestId: Guid; AuditEvent: Enum "CSP Audit Event ori"; Detail: Text; BeforeValue: Text; AfterValue: Text)
    var
        Audit: Record "CSP Change Audit ori";
        CspGate: Codeunit "CSP Gate ori";
    begin
        Audit.Init();
        Audit."Request Id" := RequestId;
        Audit."Audit Event" := AuditEvent;
        Audit."User Id" := CopyStr(UserId(), 1, MaxStrLen(Audit."User Id"));
        Audit."Logged At" := Now();
        Audit.Detail := CopyStr(Detail, 1, MaxStrLen(Audit.Detail));
        Audit."Gate Route" := CspGate.GetRoute();
        Audit."Before Value" := CopyStr(BeforeValue, 1, MaxStrLen(Audit."Before Value"));
        Audit."After Value" := CopyStr(AfterValue, 1, MaxStrLen(Audit."After Value"));
        Audit."Expected Count" := -1;
        Audit.Insert();
    end;

    local procedure InsertRecord(var Elevated: Record "CSP Elevated Access ori"; Request: Record "CSP Change Request ori"; Payload: JsonObject; FirstGrantedAt: DateTime)
    begin
        Elevated.Init();
        Elevated."Grant Request Id" := Request.Id;
        Elevated."User Security ID" := GetGuid(Payload, 'userSecurityId');
        Elevated."Role ID" := CopyStr(GetText(Payload, 'roleId'), 1, MaxStrLen(Elevated."Role ID"));
        Elevated."App ID" := GetGuid(Payload, 'appId');
        if LowerCase(GetText(Payload, 'scope')) = 'tenant' then
            Elevated.Scope := Elevated.Scope::Tenant;
        Elevated."Company Name" := CopyStr(GetText(Payload, 'companyName'), 1, MaxStrLen(Elevated."Company Name"));
        Elevated."Granted By" := CopyStr(UserId(), 1, MaxStrLen(Elevated."Granted By"));
        Elevated."Granted At" := Now();
        if FirstGrantedAt = 0DT then
            Elevated."First Granted At" := Elevated."Granted At"
        else
            Elevated."First Granted At" := FirstGrantedAt;
        if UsesDefaultEnd(Payload) then
            Elevated."Expires At" := NormalizeValidUntil(Now() + DefaultMinutes() * 60000)
        else
            Elevated."Expires At" := GetValidUntil(Payload);
        Elevated.Reason := CopyStr(GetText(Payload, 'reason'), 1, MaxStrLen(Elevated.Reason));
        Elevated."Ticket Reference" := CopyStr(GetText(Payload, 'ticketReference'), 1, MaxStrLen(Elevated."Ticket Reference"));
        Elevated."Reminder Minutes" := GetReminder(Payload);
        Elevated."Auto Revoke Approved" := GetConsent(Payload);
        Elevated.Status := Elevated.Status::Active;
        Elevated.Insert();
    end;

    local procedure FindActive(var Elevated: Record "CSP Elevated Access ori"; Payload: JsonObject): Boolean
    begin
        FilterAssignment(Elevated, Payload);
        Elevated.SetRange(Status, Elevated.Status::Active);
        exit(Elevated.FindFirst());
    end;

    local procedure FilterAssignment(var Elevated: Record "CSP Elevated Access ori"; Payload: JsonObject)
    begin
        Elevated.SetRange("User Security ID", GetGuid(Payload, 'userSecurityId'));
        Elevated.SetRange("Role ID", CopyStr(GetText(Payload, 'roleId'), 1, MaxStrLen(Elevated."Role ID")));
        Elevated.SetRange("Company Name", CopyStr(GetText(Payload, 'companyName'), 1, MaxStrLen(Elevated."Company Name")));
        Elevated.SetRange("App ID", GetGuid(Payload, 'appId'));
        if LowerCase(GetText(Payload, 'scope')) = 'tenant' then
            Elevated.SetRange(Scope, Elevated.Scope::Tenant)
        else
            Elevated.SetRange(Scope, Elevated.Scope::System);
    end;

    local procedure FilterAssignment(var AccessControl: Record "Access Control"; Elevated: Record "CSP Elevated Access ori")
    begin
        AccessControl.SetRange("User Security ID", Elevated."User Security ID");
        AccessControl.SetRange("Role ID", Elevated."Role ID");
        AccessControl.SetRange("Company Name", Elevated."Company Name");
        AccessControl.SetRange("App ID", Elevated."App ID");
        AccessControl.SetRange(Scope, Elevated.Scope);
    end;

    local procedure EnsureJobQueueEntry()
    var
        JobQueueEntry: Record "Job Queue Entry";
    begin
        // Two early exits: a test clock means a test run, so no real background job is scheduled;
        // an existing entry for the expiry codeunit makes this call idempotent (one entry only).
        if TestClock <> 0DT then
            exit;
        JobQueueEntry.SetRange("Object Type to Run", JobQueueEntry."Object Type to Run"::Codeunit);
        JobQueueEntry.SetRange("Object ID to Run", Codeunit::"CSP Elevation Expiry ori");
        if not JobQueueEntry.IsEmpty() then
            exit;
        JobQueueEntry.Init();
        JobQueueEntry."Object Type to Run" := JobQueueEntry."Object Type to Run"::Codeunit;
        JobQueueEntry."Object ID to Run" := Codeunit::"CSP Elevation Expiry ori";
        JobQueueEntry.Description := CopyStr(BackgroundTxt, 1, MaxStrLen(JobQueueEntry.Description));
        JobQueueEntry."Recurring Job" := true;
        JobQueueEntry."Run on Mondays" := true;
        JobQueueEntry."Run on Tuesdays" := true;
        JobQueueEntry."Run on Wednesdays" := true;
        JobQueueEntry."Run on Thursdays" := true;
        JobQueueEntry."Run on Fridays" := true;
        JobQueueEntry."Run on Saturdays" := true;
        JobQueueEntry."Run on Sundays" := true;
        JobQueueEntry."No. of Minutes between Runs" := 5;
        JobQueueEntry."Maximum No. of Attempts to Run" := 3;
        JobQueueEntry.Insert(true);
        Codeunit.Run(Codeunit::"Job Queue - Enqueue", JobQueueEntry);
    end;

    local procedure GetText(Payload: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if Payload.Get(PropertyName, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    exit(Token.AsValue().AsText());
        exit('');
    end;

    local procedure GetGuid(Payload: JsonObject; PropertyName: Text): Guid
    var
        Result: Guid;
    begin
        if GetText(Payload, PropertyName) <> '' then
            Evaluate(Result, GetText(Payload, PropertyName));
        exit(Result);
    end;

    local procedure GetBoolean(Payload: JsonObject; PropertyName: Text): Boolean
    var
        Token: JsonToken;
    begin
        if Payload.Get(PropertyName, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    exit(Token.AsValue().AsBoolean());
        exit(false);
    end;

    local procedure GetConsent(Payload: JsonObject): Boolean
    var
        Consent: Boolean;
    begin
        // A value that is not a boolean is no consent; the platform text of the failed conversion must not reach the caller.
        if not TryGetConsent(Payload, Consent) then
            Error(ConsentErr);
        exit(Consent);
    end;

    [TryFunction]
    local procedure TryGetConsent(Payload: JsonObject; var Consent: Boolean)
    begin
        Consent := GetBoolean(Payload, 'approveAutoRevoke');
    end;

    local procedure GetReminder(Payload: JsonObject): Integer
    var
        Token: JsonToken;
        Reminder: Integer;
    begin
        if Payload.Get('reminderMinutes', Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    if not TryGetInteger(Token.AsValue(), Reminder) then
                        Error(ReminderFormatErr);
        exit(Reminder);
    end;

    [TryFunction]
    local procedure TryGetInteger(Value: JsonValue; var Result: Integer)
    begin
        Result := Value.AsInteger();
    end;
}

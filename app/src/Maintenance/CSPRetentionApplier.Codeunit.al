namespace Origo.Bifrost.CSP;

using System.DataAdministration;

/// <summary>
/// Change type RetentionPolicy: enables or disables an existing retention policy or changes its retention period.
/// Payload: <c>tableId</c>, at least one of <c>enabled</c> (true or false) and <c>retentionPeriod</c> (a Retention
/// Period code), and an optional <c>validFrom</c>. The change never deletes records itself, but an enabled policy lets
/// the next retention policy run delete the expired records, so enabling or changing the period of an enabled policy
/// is high risk and cannot be reversed. The preview shows the cutoff date and the estimated number of records.
/// </summary>
codeunit 73741125 "CSP Retention Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        Helper: Codeunit "CSP User Helper ori";
        Maintenance: Codeunit "CSP Maintenance Helper ori";
        BadTableErr: Label 'The property tableId must be a table number.', Comment = 'is-IS=Eigindin tableId verður að vera töflunúmer.';
        NoPolicyErr: Label 'Table %1 has no retention policy. Create the policy on the Retention Policies page first.', Comment = '%1 = the table number, is-IS=Tafla %1 er ekki með varðveislustefnu. Stofnaðu stefnuna fyrst á síðunni Varðveislustefnur.';
        NoPeriodErr: Label 'The retention period %1 does not exist.', Comment = '%1 = the period code, is-IS=Varðveislutímabilið %1 er ekki til.';
        NeedsPeriodErr: Label 'An enabled retention policy needs a retention period.', Comment = 'is-IS=Virk varðveislustefna þarf varðveislutímabil.';
        NothingErr: Label 'Nothing would change: give enabled or retentionPeriod with a value different from the current policy.', Comment = 'is-IS=Ekkert myndi breytast: gefðu enabled eða retentionPeriod með öðru gildi en í núverandi stefnu.';
        NoPermissionErr: Label 'You need permission to change retention policies.', Comment = 'is-IS=Þú þarft heimild til að breyta varðveislustefnum.';
        PolicyLbl: Label 'Retention policy', Comment = 'is-IS=Varðveislustefna';
        EnabledLbl: Label 'Enabled', Comment = 'is-IS=Virk';
        PeriodLbl: Label 'Retention period', Comment = 'is-IS=Varðveislutímabil';
        ExpiredLbl: Label 'Records dated before %1 that the next policy run would delete (estimate)', Comment = '%1 = the cutoff date, is-IS=Færslur dagsettar fyrir %1 sem næsta keyrsla stefnunnar myndi eyða (áætlun)';
        ExpiredNoDateLbl: Label 'Records that the next policy run would delete (estimate)', Comment = 'is-IS=Færslur sem næsta keyrsla stefnunnar myndi eyða (áætlun)';
        NotCountedLbl: Label 'could not be counted', Comment = 'is-IS=ekki tókst að telja';
        HighRiskLbl: Label 'HIGH RISK, cannot be reversed: after Apply the next retention policy run deletes about %1 records. Type %2 to confirm.', Comment = '%1 = the record count, %2 = the table number, is-IS=MIKIL ÁHÆTTA, ekki afturkræft: eftir Framkvæma eyðir næsta keyrsla varðveislustefnunnar um %1 færslum. Sláðu inn %2 til að staðfesta.';
        HighRiskNoCountLbl: Label 'HIGH RISK, cannot be reversed: after Apply the next retention policy run deletes the expired records. Type %1 to confirm.', Comment = '%1 = the table number, is-IS=MIKIL ÁHÆTTA, ekki afturkræft: eftir Framkvæma eyðir næsta keyrsla varðveislustefnunnar útrunnu færslunum. Sláðu inn %1 til að staðfesta.';
        CountingLbl: Label 'being counted...', Comment = 'is-IS=talning stendur yfir...';
        ReversibleLbl: Label 'Reversible: a new request can enable the policy again.', Comment = 'is-IS=Afturkræft: ný beiðni getur gert stefnuna virka aftur.';
        StateTok: Label 'Enabled=%1;Period=%2', Locked = true;
        FingerprintTok: Label 'Enabled=%1;Period=%2;All=%3;DateField=%4;Manual=%5', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Setup: Record "Retention Policy Setup";
        NewEnabled: Boolean;
        NewPeriod: Code[20];
    begin
        GetSetup(Request, Setup);
        GetNewState(Request, Setup, NewEnabled, NewPeriod);
        if (NewEnabled = Setup.Enabled) and (NewPeriod = Setup."Retention Period") then
            Error(NothingErr);
        if NewEnabled and (NewPeriod = '') then
            Error(NeedsPeriodErr);
        Maintenance.ValidateWindow(Request);
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        Setup: Record "Retention Policy Setup";
    begin
        if not (Setup.ReadPermission() and Setup.WritePermission()) then
            Error(NoPermissionErr);
        Maintenance.CheckWindow(Request);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        Setup: Record "Retention Policy Setup";
    begin
        GetSetup(Request, Setup);
        exit(StrSubstNo(FingerprintTok, Format(Setup.Enabled, 0, 9), Setup."Retention Period", Format(Setup."Apply to all records", 0, 9), Format(Setup."Date Field No.", 0, 9), Format(Setup.Manual, 0, 9)));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    begin
        DescribeWithCount(Request, Lines, GetExpectedCount(Request));
    end;

    /// <summary>Describes the change without counting records, so a page can open at once. The count line says that the count is running.</summary>
    /// <param name="Request">The request.</param>
    /// <param name="Lines">The lines.</param>
    internal procedure DescribeWhileCounting(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    begin
        AddLines(Request, Lines, CountingLbl, StrSubstNo(HighRiskNoCountLbl, GetConfirmationText(Request)));
    end;

    /// <summary>Describes the change with a count that is already known.</summary>
    /// <param name="Request">The request.</param>
    /// <param name="Lines">The lines.</param>
    /// <param name="ExpectedCount">The number of records the next policy run would delete, or -1 when they could not be counted.</param>
    internal procedure DescribeWithCount(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary; ExpectedCount: Integer)
    begin
        if ExpectedCount < 0 then
            AddLines(Request, Lines, NotCountedLbl, StrSubstNo(HighRiskNoCountLbl, GetConfirmationText(Request)))
        else
            AddLines(Request, Lines, Format(ExpectedCount), StrSubstNo(HighRiskLbl, ExpectedCount, GetConfirmationText(Request)));
    end;

    local procedure AddLines(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary; CountText: Text; WarningText: Text)
    var
        Setup: Record "Retention Policy Setup";
        NewEnabled: Boolean;
        NewPeriod: Code[20];
    begin
        GetSetup(Request, Setup);
        GetNewState(Request, Setup, NewEnabled, NewPeriod);
        Lines.AddLine(PolicyLbl, StrSubstNo('%1 %2', Setup."Table Id", Setup."Table Caption"), StrSubstNo('%1 %2', Setup."Table Id", Setup."Table Caption"), false);
        Lines.AddLine(EnabledLbl, Format(Setup.Enabled), Format(NewEnabled), false);
        Lines.AddLine(PeriodLbl, Setup."Retention Period", NewPeriod, false);
        if NewEnabled then
            Lines.AddLine(ExpiredLineText(GetCutoff(NewPeriod)), '', CountText, false);
        Maintenance.DescribeWindow(Request, Lines);
        if NewEnabled then
            Lines.AddLine(WarningText, '', '', true)
        else
            Lines.AddLine(ReversibleLbl, '', '', false);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Setup: Record "Retention Policy Setup";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        NewEnabled: Boolean;
        NewPeriod: Code[20];
        Cutoff: Date;
        ExpectedCount: Integer;
    begin
        GetSetup(Request, Setup);
        GetNewState(Request, Setup, NewEnabled, NewPeriod);
        if NewEnabled then
            ExpectedCount := CountExpired(Setup, NewPeriod, Cutoff);
        // Irreversible changes write the expected count into the audit row before the policy changes.
        Mgt.LogChange(Request.Id, StrSubstNo('%1 %2', PolicyLbl, Setup."Table Id"),
            StrSubstNo(StateTok, Setup.Enabled, Setup."Retention Period"), StrSubstNo(StateTok, NewEnabled, NewPeriod),
            not IsHighRisk(Request), ExpectedCount);
        if NewPeriod <> Setup."Retention Period" then
            Setup.Validate("Retention Period", NewPeriod);
        if NewEnabled <> Setup.Enabled then
            Setup.Validate(Enabled, NewEnabled);
        Setup.Modify(true);
    end;

    /// <summary>
    /// Returns true when the change lets the retention policy delete records: the policy is enabled after the change.
    /// Such a change cannot be reversed and needs a typed confirmation on the confirmation page.
    /// </summary>
    /// <param name="Request">The request.</param>
    /// <returns>True for a high-risk change.</returns>
    procedure IsHighRisk(var Request: Record "CSP Change Request ori"): Boolean
    var
        Setup: Record "Retention Policy Setup";
        NewEnabled: Boolean;
        NewPeriod: Code[20];
    begin
        if not TryGetNewState(Request, Setup, NewEnabled, NewPeriod) then
            exit(false);
        exit(NewEnabled);
    end;

    /// <summary>Returns the text the approver types to confirm a high-risk change: the table number.</summary>
    /// <param name="Request">The request.</param>
    /// <returns>The text.</returns>
    procedure GetConfirmationText(var Request: Record "CSP Change Request ori"): Text
    begin
        exit(Format(GetTableId(Request)));
    end;

    /// <summary>Returns the estimated number of records the next policy run would delete after the change; 0 when the policy is disabled, -1 when they cannot be counted.</summary>
    /// <param name="Request">The request.</param>
    /// <returns>The estimate.</returns>
    procedure GetExpectedCount(var Request: Record "CSP Change Request ori"): Integer
    var
        Setup: Record "Retention Policy Setup";
        NewEnabled: Boolean;
        NewPeriod: Code[20];
        Cutoff: Date;
    begin
        GetSetup(Request, Setup);
        GetNewState(Request, Setup, NewEnabled, NewPeriod);
        if not NewEnabled then
            exit(0);
        exit(CountExpired(Setup, NewPeriod, Cutoff));
    end;

    [TryFunction]
    local procedure TryGetNewState(var Request: Record "CSP Change Request ori"; var Setup: Record "Retention Policy Setup"; var NewEnabled: Boolean; var NewPeriod: Code[20])
    begin
        GetSetup(Request, Setup);
        GetNewState(Request, Setup, NewEnabled, NewPeriod);
    end;

    local procedure GetTableId(var Request: Record "CSP Change Request ori"): Integer
    var
        TableId: Integer;
    begin
        if not Evaluate(TableId, Helper.GetText(Request.GetPayload(), 'tableId')) then
            Error(BadTableErr);
        exit(TableId);
    end;

    local procedure GetSetup(var Request: Record "CSP Change Request ori"; var Setup: Record "Retention Policy Setup")
    var
        TableId: Integer;
    begin
        TableId := GetTableId(Request);
        if not Setup.Get(TableId) then
            Error(NoPolicyErr, TableId);
    end;

    local procedure GetNewState(var Request: Record "CSP Change Request ori"; Setup: Record "Retention Policy Setup"; var NewEnabled: Boolean; var NewPeriod: Code[20])
    var
        RetentionPeriod: Record "Retention Period";
        Payload: JsonObject;
        PeriodText: Text;
    begin
        Payload := Request.GetPayload();
        if not Maintenance.TryGetBool(Payload, 'enabled', NewEnabled) then
            NewEnabled := Setup.Enabled;
        PeriodText := Helper.GetText(Payload, 'retentionPeriod', false);
        if PeriodText = '' then
            NewPeriod := Setup."Retention Period"
        else begin
            if StrLen(PeriodText) > MaxStrLen(NewPeriod) then
                Error(NoPeriodErr, PeriodText);
            NewPeriod := CopyStr(UpperCase(PeriodText), 1, MaxStrLen(NewPeriod));
            if not RetentionPeriod.Get(NewPeriod) then
                Error(NoPeriodErr, PeriodText);
        end;
    end;

    local procedure CountExpired(Setup: Record "Retention Policy Setup"; NewPeriod: Code[20]; var Cutoff: Date): Integer
    var
        ApplyRetentionPolicy: Codeunit "Apply Retention Policy";
        RecRef: RecordRef;
    begin
        RecRef.Open(Setup."Table Id");
        if not RecRef.ReadPermission() then
            exit(-1);
        RecRef.Close();
        Setup."Retention Period" := NewPeriod;
        Setup.Enabled := true;
        Cutoff := GetCutoff(NewPeriod);
        exit(ApplyRetentionPolicy.GetExpiredRecordCount(Setup));
    end;

    local procedure ExpiredLineText(Cutoff: Date): Text
    begin
        if Cutoff = 0D then
            exit(ExpiredNoDateLbl);
        exit(StrSubstNo(ExpiredLbl, Format(Cutoff, 0, 9)));
    end;

    local procedure GetCutoff(NewPeriod: Code[20]): Date
    var
        RetentionPeriod: Record "Retention Period";
    begin
        if not RetentionPeriod.Get(NewPeriod) then
            exit(0D);
        if Format(RetentionPeriod."Ret. Period Calculation") = '' then
            exit(0D);
        exit(CalcDate(RetentionPeriod."Ret. Period Calculation", Today()));
    end;
}

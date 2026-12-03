namespace Origo.Bifrost.CSP;

/// <summary>
/// Applies a bundle: several steps, each with its own change type and payload, in one request. Every step is checked
/// before anything is applied, and all steps are applied in the same transaction, so an error in any step rolls back
/// the steps before it (all-or-nothing). Bundles cannot contain bundles.
/// Payload: <c>{"steps":[{"type":&lt;CSP Change Type ordinal&gt;,"payload":{...}}]}</c>.
/// </summary>
codeunit 73741123 "CSP Bundle Applier ori" implements "CSP Change Applier ori"
{
    Access = Internal;

    var
        StepTracker: Codeunit "CSP Bundle Step Tracker ori";
        NoStepsErr: Label 'A bundle needs at least one step in "steps".', Comment = 'is-IS=Samsett beiðni þarf að minnsta kosti eitt skref í "steps".';
        TooManyStepsErr: Label 'A bundle can hold at most %1 steps.', Comment = '%1 = the maximum number of steps, is-IS=Samsett beiðni getur mest haft %1 skref.';
        BadStepErr: Label 'Step %1 needs a "type" that is a CSP change type other than Bundle, and a "payload" object.', Comment = '%1 = the step number, is-IS=Skref %1 þarf "type" sem er CSP breytingartegund önnur en Samsett beiðni, og "payload" hlut.';
        FingerprintTooLongErr: Label 'The bundle steps depend on too much state to be checked together. Split the bundle.', Comment = 'is-IS=Skref samsettu beiðninnar eru háð of miklu ástandi til að hægt sé að athuga þau saman. Skiptu beiðninni upp.';
        StepLineTxt: Label 'Step %1: %2', Comment = '%1 = the step number, %2 = what is changed, is-IS=Skref %1: %2';
        MaxStepsTok: Label '5', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        TempStep: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        StepCount: Integer;
        StepNo: Integer;
    begin
        StepCount := CountSteps(Request);
        for StepNo := 1 to StepCount do begin
            GetStep(Request, StepNo, TempStep);
            StepTracker.SetStep(StepNo, StepCount, TempStep.Type);
            Applier := TempStep.Type;
            Applier.Validate(TempStep);
        end;
        StepTracker.Clear();
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        TempStep: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        StepCount: Integer;
        StepNo: Integer;
    begin
        StepCount := CountSteps(Request);
        for StepNo := 1 to StepCount do begin
            GetStep(Request, StepNo, TempStep);
            Applier := TempStep.Type;
            Applier.CheckConfirmer(TempStep);
        end;
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        TempStep: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        Result: TextBuilder;
        StepCount: Integer;
        StepNo: Integer;
    begin
        StepCount := CountSteps(Request);
        for StepNo := 1 to StepCount do begin
            GetStep(Request, StepNo, TempStep);
            Applier := TempStep.Type;
            if StepNo > 1 then
                Result.Append('|');
            Result.Append(Applier.Fingerprint(TempStep));
        end;
        if Result.Length() > MaxStrLen(Request.Fingerprint) then
            Error(FingerprintTooLongErr);
        exit(Result.ToText());
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        TempStep: Record "CSP Change Request ori" temporary;
        TempStepLines: Record "CSP Change Line ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        StepCount: Integer;
        StepNo: Integer;
    begin
        StepCount := CountSteps(Request);
        for StepNo := 1 to StepCount do begin
            GetStep(Request, StepNo, TempStep);
            TempStepLines.Reset();
            TempStepLines.DeleteAll();
            Applier := TempStep.Type;
            Applier.Describe(TempStep, TempStepLines);
            if TempStepLines.FindSet() then
                repeat
                    Lines.AddLine(StrSubstNo(StepLineTxt, StepNo, TempStepLines.Description), TempStepLines.Before, TempStepLines.After, TempStepLines.Warning);
                until TempStepLines.Next() = 0;
        end;
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        TempStep: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        StepCount: Integer;
        StepNo: Integer;
    begin
        StepCount := CountSteps(Request);
        for StepNo := 1 to StepCount do begin
            GetStep(Request, StepNo, TempStep);
            StepTracker.SetStep(StepNo, StepCount, TempStep.Type);
            Applier := TempStep.Type;
            Applier.Apply(TempStep);
        end;
        StepTracker.Clear();
    end;

    local procedure CountSteps(var Request: Record "CSP Change Request ori"): Integer
    var
        Steps: JsonArray;
        MaxSteps: Integer;
    begin
        Steps := GetSteps(Request);
        if Steps.Count() = 0 then
            Error(NoStepsErr);
        Evaluate(MaxSteps, MaxStepsTok);
        if Steps.Count() > MaxSteps then
            Error(TooManyStepsErr, MaxSteps);
        exit(Steps.Count());
    end;

    local procedure GetSteps(var Request: Record "CSP Change Request ori"): JsonArray
    var
        Steps: JsonArray;
        Token: JsonToken;
    begin
        if Request.GetPayload().Get('steps', Token) then
            if Token.IsArray() then
                Steps := Token.AsArray();
        exit(Steps);
    end;

    local procedure GetStep(var Request: Record "CSP Change Request ori"; StepNo: Integer; var TempStep: Record "CSP Change Request ori" temporary)
    var
        StepToken: JsonToken;
        TypeToken: JsonToken;
        PayloadToken: JsonToken;
        TypeOrdinal: Integer;
    begin
        GetSteps(Request).Get(StepNo - 1, StepToken);
        if not StepToken.IsObject() then
            Error(BadStepErr, StepNo);
        if not StepToken.AsObject().Get('type', TypeToken) or not StepToken.AsObject().Get('payload', PayloadToken) then
            Error(BadStepErr, StepNo);
        if not TypeToken.IsValue() or not PayloadToken.IsObject() then
            Error(BadStepErr, StepNo);
        TypeOrdinal := TypeToken.AsValue().AsInteger();
        if not "CSP Change Type ori".Ordinals().Contains(TypeOrdinal) then
            Error(BadStepErr, StepNo);
        if TypeOrdinal = "CSP Change Type ori"::Bundle.AsInteger() then
            Error(BadStepErr, StepNo);
        TempStep.Reset();
        TempStep.DeleteAll();
        TempStep := Request;
        TempStep.Type := "CSP Change Type ori".FromInteger(TypeOrdinal);
        TempStep.SetPayload(PayloadToken.AsObject());
        TempStep.Insert();
    end;
}

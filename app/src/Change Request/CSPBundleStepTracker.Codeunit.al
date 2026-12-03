namespace Origo.Bifrost.CSP;

/// <summary>
/// Remembers which bundle step is being checked or applied, so that a failure can name the step after the error has
/// rolled the transaction back. Single instance; request management clears it before and after each use.
/// </summary>
codeunit 73741122 "CSP Bundle Step Tracker ori"
{
    Access = Internal;
    SingleInstance = true;

    var
        StepText: Text;
        StepTxt: Label 'Step %1 of %2 (%3)', Comment = '%1 = the step number, %2 = the number of steps, %3 = the change type, is-IS=Skref %1 af %2 (%3)';

    /// <summary>Sets the current step.</summary>
    /// <param name="StepNo">The step number, from 1.</param>
    /// <param name="StepCount">The number of steps.</param>
    /// <param name="ChangeType">The change type of the step.</param>
    procedure SetStep(StepNo: Integer; StepCount: Integer; ChangeType: Enum "CSP Change Type ori")
    begin
        StepText := StrSubstNo(StepTxt, StepNo, StepCount, ChangeType);
    end;

    /// <summary>Returns the current step, empty when no step is running.</summary>
    /// <returns>The step text.</returns>
    procedure GetStepText(): Text
    begin
        exit(StepText);
    end;

    /// <summary>Forgets the current step.</summary>
    procedure Clear()
    begin
        StepText := '';
    end;
}

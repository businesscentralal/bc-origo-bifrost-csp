namespace Origo.Bifrost.CSP.Test;

/// <summary>Holds the behaviour the test applier shows in the current test. Single instance; call Reset first.</summary>
codeunit 98403 "CSP Test State Tst ori"
{
    SingleInstance = true;

    var
        FingerprintValue: Text;
        AppliedCountValue: Integer;
        DenyConfirmerValue: Boolean;
        FailApplyValue: Boolean;

    /// <summary>Restores the defaults.</summary>
    procedure Reset()
    begin
        FingerprintValue := 'state-1';
        AppliedCountValue := 0;
        DenyConfirmerValue := false;
        FailApplyValue := false;
    end;

    /// <summary>Gets the fingerprint the test applier returns.</summary>
    /// <returns>The fingerprint.</returns>
    procedure GetFingerprint(): Text
    begin
        exit(FingerprintValue);
    end;

    /// <summary>Sets the fingerprint the test applier returns.</summary>
    /// <param name="Value">The fingerprint.</param>
    procedure SetFingerprint(Value: Text)
    begin
        FingerprintValue := Value;
    end;

    /// <summary>Counts one apply.</summary>
    procedure CountApply()
    begin
        AppliedCountValue += 1;
    end;

    /// <summary>Gets the number of applies.</summary>
    /// <returns>The count.</returns>
    procedure GetAppliedCount(): Integer
    begin
        exit(AppliedCountValue);
    end;

    /// <summary>Makes the confirmer check fail.</summary>
    /// <param name="Value">Whether to deny.</param>
    procedure SetDenyConfirmer(Value: Boolean)
    begin
        DenyConfirmerValue := Value;
    end;

    /// <summary>Whether the confirmer is denied.</summary>
    /// <returns>True when denied.</returns>
    procedure GetDenyConfirmer(): Boolean
    begin
        exit(DenyConfirmerValue);
    end;

    /// <summary>Makes Apply fail.</summary>
    /// <param name="Value">Whether to fail.</param>
    procedure SetFailApply(Value: Boolean)
    begin
        FailApplyValue := Value;
    end;

    /// <summary>Whether Apply fails.</summary>
    /// <returns>True when it fails.</returns>
    procedure GetFailApply(): Boolean
    begin
        exit(FailApplyValue);
    end;
}

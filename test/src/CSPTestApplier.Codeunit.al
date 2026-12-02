namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>A test change type that proves the applier interface. Its behaviour is set in the test state codeunit.</summary>
codeunit 98404 "CSP Test Applier Tst ori" implements "CSP Change Applier ori"
{
    var
        State: Codeunit "CSP Test State Tst ori";
        DeniedErr: Label 'Test confirmer denied.', Locked = true;
        ApplyErr: Label 'Test apply failed.', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    begin
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    begin
        if State.GetDenyConfirmer() then
            Error(DeniedErr);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    begin
        exit(State.GetFingerprint());
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    begin
        Lines.AddLine('Test value', 'before', 'after', false);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    begin
        if State.GetFailApply() then
            Error(ApplyErr);
        State.CountApply();
    end;
}

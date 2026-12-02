namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>A test change type that proves the applier interface. Its behaviour is set in the test state codeunit.</summary>
codeunit 98407 "CSP Test Applier Tst ori" implements "CSP Change Applier ori"
{
    var
        State: Codeunit "CSP Test State Tst ori";
        DeniedErr: Label 'Test confirmer denied.', Locked = true;
        ApplyErr: Label 'Test apply failed.', Locked = true;
        InvalidErr: Label 'Test payload invalid.', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    begin
        if GetFlag(Request, 'invalid') then
            Error(InvalidErr);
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
    var
        Target: Record "CSP Test Target Tst ori";
        Token: JsonToken;
    begin
        if State.GetFailApply() or GetFlag(Request, 'fail') then
            Error(ApplyErr);
        Target.Init();
        if Request.GetPayload().Get('value', Token) then
            Target.Value := Token.AsValue().AsInteger();
        Target.Insert();
        State.CountApply();
    end;

    local procedure GetFlag(var Request: Record "CSP Change Request ori"; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        if Request.GetPayload().Get(Name, Token) then
            exit(Token.AsValue().AsBoolean());
        exit(false);
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;

/// <summary>A minimal CSP-style message type that uses the shared gate exactly as a real CSP type must.</summary>
codeunit 98404 "CSP Test Probe Impl ori" implements "Msg Interface ori"
{
    Access = Internal;

    procedure IsEnabled(): Boolean
    var
        CspGate: Codeunit "CSP Gate ori";
        TestUser: Codeunit "CSP Test Gate User ori";
    begin
        exit(CspGate.IsEnabled(TestUser.Get()));
    end;

    procedure GetFilterTableNo(): Integer
    begin
    end;

    procedure GetDescription(): Text[250]
    begin
        exit('Test probe that uses the CSP gate.');
    end;

    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        CspGate: Codeunit "CSP Gate ori";
        TestUser: Codeunit "CSP Test Gate User ori";
        Result: JsonObject;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if CspGate.RefuseIfNotCsp(Argument, TestUser.Get()) then
            exit;
        Result.Add('ran', true);
        Argument.SetResponseJson(Result);
    end;
}

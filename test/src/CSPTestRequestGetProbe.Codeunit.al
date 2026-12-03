namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;

/// <summary>
/// Runs the real CSP.ChangeRequest.Get implementation with the user held by CSP Test Gate User, so a test can check
/// the type's own refusal for a user who holds neither a CSP set nor SUPER for all companies.
/// </summary>
codeunit 98410 "CSP Test Request Get Probe ori" implements "Msg Interface ori"
{
    Access = Internal;

    procedure IsEnabled(): Boolean
    var
        RequestGet: Codeunit "CSP Request Get Impl ori";
        TestUser: Codeunit "CSP Test Gate User ori";
    begin
        exit(RequestGet.IsEnabled(TestUser.Get()));
    end;

    procedure GetFilterTableNo(): Integer
    var
        RequestGet: Codeunit "CSP Request Get Impl ori";
    begin
        exit(RequestGet.GetFilterTableNo());
    end;

    procedure GetDescription(): Text[250]
    begin
        exit('Test probe that runs CSP.ChangeRequest.Get for a chosen user.');
    end;

    procedure GetMessageDirection(): Enum "Msg Direction ori"
    var
        RequestGet: Codeunit "CSP Request Get Impl ori";
    begin
        exit(RequestGet.GetMessageDirection());
    end;

    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        RequestGet: Codeunit "CSP Request Get Impl ori";
        TestUser: Codeunit "CSP Test Gate User ori";
    begin
        RequestGet.ExecuteBifrostTask(Argument, TestUser.Get());
    end;
}

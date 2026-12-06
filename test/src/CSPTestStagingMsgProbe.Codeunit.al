namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;

/// <summary>
/// Runs the real CSP staging message types (List, Preview, Cancel, ChangeAudit.Get) with the user held by
/// CSP Test Gate User, so a test can check each type's own gate refusal for a user who holds neither a CSP set nor
/// SUPER for all companies. The test message type value picks the type.
/// </summary>
codeunit 98415 "CSP Test Staging Probe ori" implements "Msg Interface ori"
{
    Access = Internal;

    procedure IsEnabled(): Boolean
    var
        RequestsList: Codeunit "CSP Requests List Impl ori";
        TestUser: Codeunit "CSP Test Gate User ori";
    begin
        exit(RequestsList.IsEnabled(TestUser.Get()));
    end;

    procedure GetFilterTableNo(): Integer
    begin
        exit(Database::"CSP Change Request ori");
    end;

    procedure GetDescription(): Text[250]
    begin
        exit('Test probe that runs a CSP staging message type for a chosen user.');
    end;

    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit(Enum::"Msg Direction ori"::Outbound);
    end;

    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        RequestsList: Codeunit "CSP Requests List Impl ori";
        RequestPreview: Codeunit "CSP Request Preview Impl ori";
        RequestCancel: Codeunit "CSP Request Cancel Impl ori";
        AuditGet: Codeunit "CSP Audit Get Impl ori";
        TestUser: Codeunit "CSP Test Gate User ori";
    begin
        case Argument.Type of
            Argument.Type::"Test.CSP.ChangeRequests.List":
                RequestsList.ExecuteBifrostTask(Argument, TestUser.Get());
            Argument.Type::"Test.CSP.ChangeRequest.Preview":
                RequestPreview.ExecuteBifrostTask(Argument, TestUser.Get());
            Argument.Type::"Test.CSP.ChangeRequest.Cancel":
                RequestCancel.ExecuteBifrostTask(Argument, TestUser.Get());
            Argument.Type::"Test.CSP.ChangeAudit.Get":
                AuditGet.ExecuteBifrostTask(Argument, TestUser.Get());
        end;
    end;
}

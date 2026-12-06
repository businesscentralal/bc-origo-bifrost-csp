namespace Origo.Bifrost.CSP;

using System.Azure.Identity;
using System.Environment;
using System.Security.AccessControl;

/// <summary>Uses public Microsoft operations under the applying user's own permissions.</summary>
codeunit 73741167 "CSP M365 Sync Impl ori" implements "CSP M365 Sync Seam ori"
{
    Access = Internal;
    trigger OnRun()
    begin
        Page.RunModal(Page::"Azure AD User Update Wizard");
    end;

    /// <summary>Returns the supported environment boundary.</summary>
    procedure IsSaaS(): Boolean
    var
        EnvironmentInfo: Codeunit "Environment Information";
    begin
        exit(EnvironmentInfo.IsSaaS() and EnvironmentInfo.IsSaaSInfrastructure());
    end;

    /// <summary>Reads user counts without raising an error into the staging transaction.</summary>
    procedure TryGetUserCounts(var Total: Integer; var Enabled: Integer; var ErrorText: Text): Boolean
    begin
        if ReadCounts(Total, Enabled) then
            exit(true);
        Total := -1;
        Enabled := -1;
        ErrorText := GetLastErrorText();
        exit(false);
    end;

    [TryFunction]
    local procedure ReadCounts(var Total: Integer; var Enabled: Integer)
    var
        Users: Record User;
    begin
        Users.ReadIsolation := IsolationLevel::ReadCommitted;
        Total := Users.Count();
        Users.SetRange(State, Users.State::Enabled);
        Enabled := Users.Count();
    end;

    /// <summary>Runs the standard wizard in an error-catching codeunit boundary.</summary>
    procedure TryRunUpdateWizard(var ErrorText: Text): Boolean
    begin
        if Codeunit.Run(Codeunit::"CSP M365 Sync Impl ori") then
            exit(true);
        ErrorText := GetLastErrorText();
        exit(false);
    end;
}

namespace Origo.Bifrost.CSP.Test;

using System.Security.AccessControl;

/// <summary>
/// Holds the user the test probe asks the CSP gate about. The test runner keeps SUPER, so the tests check
/// disabled users with chosen roles instead of changing the runner's own roles. Blank means the current user.
/// </summary>
codeunit 98408 "CSP Test Gate User ori"
{
    Access = Internal;
    SingleInstance = true;

    var
        TempSavedSuper: Record "Access Control" temporary;
        TempSavedCsp: Record "Access Control" temporary;
        GateUserSid: Guid;
        SuperCleared: Boolean;
        CspSnapshotted: Boolean;

    procedure Set(UserSid: Guid)
    begin
        GateUserSid := UserSid;
    end;

    procedure Get(): Guid
    begin
        if IsNullGuid(GateUserSid) then
            exit(UserSecurityId());
        exit(GateUserSid);
    end;

    /// <summary>
    /// Remembers the current user's CSP role rows and removes them for one sessions test.
    /// </summary>
    procedure BeginSessionTest()
    var
        AccessControl: Record "Access Control";
    begin
        TempSavedCsp.Reset();
        TempSavedCsp.DeleteAll();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'BIFROST CSP ori', 'BIFROST CSPFull ori');
        if AccessControl.FindSet() then
            repeat
                TempSavedCsp := AccessControl;
                TempSavedCsp.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        CspSnapshotted := true;
    end;

    /// <summary>
    /// Removes the current user's all-companies SUPER rows so CSP Gate ori refuses the call.
    /// Story #14 treats that row as access. The caller must invoke RestoreAllCompaniesSuper,
    /// through EndSessionTest, before the test returns. A dispatcher call made while the row
    /// is gone must omit its commit when this user is the only NavUserPassword SUPER user:
    /// committing that removal is refused, and the test runner checks the same rule at the end.
    /// </summary>
    procedure ClearAllCompaniesSuper()
    var
        AccessControl: Record "Access Control";
    begin
        TempSavedSuper.Reset();
        TempSavedSuper.DeleteAll();
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        AccessControl.SetRange(Scope, AccessControl.Scope::System);
        if AccessControl.FindSet() then
            repeat
                TempSavedSuper := AccessControl;
                TempSavedSuper.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        SuperCleared := true;
    end;

    procedure RestoreAllCompaniesSuper()
    var
        AccessControl: Record "Access Control";
    begin
        if not SuperCleared then
            exit;
        if TempSavedSuper.FindSet() then
            repeat
                AccessControl := TempSavedSuper;
                AccessControl.Insert();
            until TempSavedSuper.Next() = 0;
        SuperCleared := false;
    end;

    procedure EndSessionTest()
    begin
        RestoreAllCompaniesSuper();
        RestoreCspRoles();
    end;

    local procedure RestoreCspRoles()
    var
        AccessControl: Record "Access Control";
        Restored: Record "Access Control";
    begin
        if not CspSnapshotted then
            exit;
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', 'BIFROST CSP ori', 'BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        if TempSavedCsp.FindSet() then
            repeat
                Restored := TempSavedCsp;
                Restored.Insert();
            until TempSavedCsp.Next() = 0;
        CspSnapshotted := false;
    end;
}

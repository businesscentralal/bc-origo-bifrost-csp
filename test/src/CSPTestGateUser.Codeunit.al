namespace Origo.Bifrost.CSP.Test;

/// <summary>
/// Holds the user the test probe asks the CSP gate about. The test runner keeps SUPER, so the tests check
/// disabled users with chosen roles instead of changing the runner's own roles. Blank means the current user.
/// </summary>
codeunit 98408 "CSP Test Gate User ori"
{
    Access = Internal;
    SingleInstance = true;

    var
        GateUserSid: Guid;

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
}

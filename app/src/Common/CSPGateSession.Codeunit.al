namespace Origo.Bifrost.CSP;

/// <summary>
/// The user a CSP message type asks the gate about. Unset means the signed-in user, which is every production call.
/// Tests set a disabled user here so they can prove the gate without removing the test runner's SUPER.
/// Only this app and the test app (internalsVisibleTo) can set it.
/// </summary>
codeunit 73741149 "CSP Gate Session ori"
{
    Access = Internal;
    SingleInstance = true;
    InherentEntitlements = X;
    InherentPermissions = X;

    var
        GateUserSid: Guid;
        HasGateUser: Boolean;

    /// <summary>Points the gate at a user. Pass a null GUID to follow the signed-in user again.</summary>
    /// <param name="UserSid">The user the next gate check should use.</param>
    procedure Set(UserSid: Guid)
    begin
        GateUserSid := UserSid;
        HasGateUser := not IsNullGuid(UserSid);
    end;

    /// <summary>Follows the signed-in user again.</summary>
    procedure UseSignedInUser()
    begin
        Clear(GateUserSid);
        HasGateUser := false;
    end;

    /// <summary>The user the gate should be asked about.</summary>
    /// <returns>The user set for this session, or the signed-in user when none is set.</returns>
    procedure Get(): Guid
    begin
        if HasGateUser then
            exit(GateUserSid);
        exit(UserSecurityId());
    end;
}

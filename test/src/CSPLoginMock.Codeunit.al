namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>Supplies per-user login dates, or a read failure, for the shared CSP login read (issue 72). User Login is internal, so tests cannot seed it.</summary>
codeunit 98425 "CSP Login Mock ori"
{
    Access = Internal;
    EventSubscriberInstance = Manual;

    var
        Logins: Dictionary of [Guid, DateTime];
        Failures: List of [Guid];
        ReadFailedErr: Label 'Simulated login read failure.', Locked = true;

    /// <summary>Returns the given login date (0DT = no previous recorded sign-in) for the user.</summary>
    procedure SetLogin(UserSid: Guid; LastLogin: DateTime)
    begin
        if Logins.ContainsKey(UserSid) then
            Logins.Remove(UserSid);
        Logins.Add(UserSid, LastLogin);
    end;

    /// <summary>Makes the login read fail for the user.</summary>
    procedure SetFail(UserSid: Guid)
    begin
        if not Failures.Contains(UserSid) then
            Failures.Add(UserSid);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CSP User Reader ori", OnAfterReadLastLogin, '', false, false)]
    local procedure ReadLogin(UserSid: Guid; var LastLogin: DateTime)
    begin
        if Failures.Contains(UserSid) then
            Error(ReadFailedErr);
        if Logins.ContainsKey(UserSid) then
            LastLogin := Logins.Get(UserSid);
    end;
}

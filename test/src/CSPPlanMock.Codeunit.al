namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>Supplies the result of the plan filter, or a read failure, for one user (issue 202). Plan assignments cannot be seeded from a test.</summary>
codeunit 98479 "CSP Plan Mock ori"
{
    Access = Internal;
    EventSubscriberInstance = Manual;

    var
        AssignedUsers: List of [Guid];
        Failures: List of [Guid];
        ReadFailedErr: Label 'Simulated plan read failure.', Locked = true;

    /// <summary>Makes every plan match for the user.</summary>
    procedure SetAssigned(UserSid: Guid)
    begin
        if not AssignedUsers.Contains(UserSid) then
            AssignedUsers.Add(UserSid);
    end;

    /// <summary>Makes the plan filter unreadable for the user.</summary>
    procedure SetFail(UserSid: Guid)
    begin
        if not Failures.Contains(UserSid) then
            Failures.Add(UserSid);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CSP User Reader ori", OnAfterMatchPlan, '', false, false)]
    local procedure MatchPlan(UserSid: Guid; var Matches: Boolean)
    begin
        if Failures.Contains(UserSid) then
            Error(ReadFailedErr);
        if AssignedUsers.Contains(UserSid) then
            Matches := true;
    end;
}

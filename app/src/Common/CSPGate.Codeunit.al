namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>
/// The one gate for every CSP message type. A CSP type returns <see cref="IsEnabled"/> from its own IsEnabled,
/// so it is hidden from Discovery for everyone but Support/CSP users, and calls <see cref="RefuseIfNotCsp"/>
/// first in ExecuteBifrostTask, so a direct call from anyone else is refused with PermissionDenied.
/// A Support/CSP user is a user assigned the permission set BIFROST CSP ori or BIFROST CSPFull ori.
/// </summary>
codeunit 73741107 "CSP Gate ori"
{
    Access = Public;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "Access Control" = r;

    var
        CspRoleIdTok: Label 'BIFROST CSP ori', Locked = true;
        CspFullRoleIdTok: Label 'BIFROST CSPFull ori', Locked = true;
        NotCspUserErr: Label 'This message type is only for Support/CSP users. Your user does not hold the permission set BIFROST CSP ori or BIFROST CSPFull ori.', Comment = 'is-IS=Þessi skilaboðagerð er aðeins fyrir stoðþjónustu/CSP-notendur. Notandinn þinn hefur ekki aðgangsmengið BIFROST CSP ori eða BIFROST CSPFull ori.';
        ExpectedTxt: Label 'A user with the permission set BIFROST CSP ori or BIFROST CSPFull ori.', Comment = 'is-IS=Notandi með aðgangsmengið BIFROST CSP ori eða BIFROST CSPFull ori.';
        NextStepTxt: Label 'Ask a user administrator to assign the permission set BIFROST CSP ori (or BIFROST CSPFull ori) to your user, then repeat the call.', Comment = 'is-IS=Biddu notendastjóra um að úthluta aðgangsmenginu BIFROST CSP ori (eða BIFROST CSPFull ori) á notandann þinn og endurtaktu kallið.';

    /// <summary>True when the current user is a Support/CSP user.</summary>
    /// <returns>True when the user holds BIFROST CSP ori or BIFROST CSPFull ori.</returns>
    procedure IsEnabled(): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleIdTok, CspFullRoleIdTok);
        exit(not AccessControl.IsEmpty());
    end;

    /// <summary>Refuses the call with PermissionDenied when the user is not a Support/CSP user.</summary>
    /// <param name="Argument">The request and response carrier of the message type.</param>
    /// <returns>True when the call was refused; the type must then exit without doing work.</returns>
    procedure RefuseIfNotCsp(var Argument: Record "Message Argument ori"): Boolean
    begin
        if IsEnabled() then
            exit(false);
        Argument.RespondWithError("Bifrost Error Code ori"::PermissionDenied, NotCspUserErr, '', '', ExpectedTxt, NextStepTxt);
        exit(true);
    end;
}

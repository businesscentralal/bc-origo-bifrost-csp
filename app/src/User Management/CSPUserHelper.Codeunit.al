namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>
/// Shared helpers of the user management change types: payload reading, user lookups and the SUPER guards.
/// </summary>
codeunit 73741135 "CSP User Helper ori"
{
    Access = Public;

    var
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;
        MissingErr: Label 'The payload must contain %1.', Comment = '%1 = the property name, is-IS=Gögnin verða að innihalda %1.';
        NoUserErr: Label 'The user does not exist.', Comment = 'is-IS=Notandinn er ekki til.';

    /// <summary>Reads a required text property from a payload.</summary>
    /// <param name="Payload">The payload.</param>
    /// <param name="PropertyName">The property.</param>
    /// <returns>The text; an error is raised when it is missing.</returns>
    procedure GetText(Payload: JsonObject; PropertyName: Text): Text
    begin
        exit(GetText(Payload, PropertyName, true));
    end;

    /// <summary>Reads a text property from a payload.</summary>
    /// <param name="Payload">The payload.</param>
    /// <param name="PropertyName">The property.</param>
    /// <param name="Required">True to raise an error when the property is missing or empty.</param>
    /// <returns>The text, or an empty text when it is optional and missing.</returns>
    procedure GetText(Payload: JsonObject; PropertyName: Text; Required: Boolean): Text
    var
        Token: JsonToken;
    begin
        if Payload.Get(PropertyName, Token) then
            if Token.IsValue() then
                if not Token.AsValue().IsNull() then
                    if Token.AsValue().AsText() <> '' then
                        exit(Token.AsValue().AsText());
        if Required then
            Error(MissingErr, PropertyName);
        exit('');
    end;

    /// <summary>Reads a user security id from a payload property.</summary>
    /// <param name="Payload">The payload.</param>
    /// <param name="PropertyName">The property.</param>
    /// <returns>The security id of an existing user; an error is raised otherwise.</returns>
    procedure GetUserSid(Payload: JsonObject; PropertyName: Text): Guid
    var
        Result: Guid;
    begin
        if not Evaluate(Result, GetText(Payload, PropertyName)) then
            Error(MissingErr, PropertyName);
        if not UserExists(Result) then
            Error(NoUserErr);
        exit(Result);
    end;

    /// <summary>True when the user exists.</summary>
    /// <param name="UserSid">The user security id.</param>
    /// <returns>True when found.</returns>
    procedure UserExists(UserSid: Guid): Boolean
    var
        User: Record User;
    begin
        exit(User.Get(UserSid));
    end;

    /// <summary>True when the user exists and is enabled.</summary>
    /// <param name="UserSid">The user security id.</param>
    /// <returns>True when enabled.</returns>
    procedure IsEnabled(UserSid: Guid): Boolean
    var
        User: Record User;
    begin
        exit(User.Get(UserSid) and (User.State = User.State::Enabled));
    end;

    /// <summary>Returns the user name of a user.</summary>
    /// <param name="UserSid">The user security id.</param>
    /// <returns>The user name, or an empty text.</returns>
    procedure GetUserName(UserSid: Guid): Text
    var
        User: Record User;
    begin
        if User.Get(UserSid) then
            exit(User."User Name");
    end;

    /// <summary>True when the user holds SUPER for all companies.</summary>
    /// <param name="UserSid">The user security id.</param>
    /// <returns>True when the user is a SUPER user.</returns>
    procedure IsSuperUser(UserSid: Guid): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetRange("Role ID", SuperTok);
        AccessControl.SetRange("Company Name", '');
        exit(not AccessControl.IsEmpty());
    end;

    /// <summary>Counts the enabled SUPER users, not counting one user.</summary>
    /// <param name="ExceptUserSid">The user to leave out.</param>
    /// <returns>The number of other enabled SUPER users.</returns>
    procedure CountOtherEnabledSupers(ExceptUserSid: Guid): Integer
    var
        AccessControl: Record "Access Control";
        Count: Integer;
    begin
        AccessControl.SetRange("Role ID", SuperTok);
        AccessControl.SetRange("Company Name", '');
        if AccessControl.FindSet() then
            repeat
                if (AccessControl."User Security ID" <> ExceptUserSid) and IsEnabled(AccessControl."User Security ID") then
                    Count += 1;
            until AccessControl.Next() = 0;
        exit(Count);
    end;

    /// <summary>True when the permission set is SUPER or SECURITY.</summary>
    /// <param name="RoleId">The permission set id.</param>
    /// <returns>True when privileged.</returns>
    procedure IsPrivileged(RoleId: Text): Boolean
    begin
        exit(UpperCase(RoleId) in [SuperTok, SecurityTok]);
    end;

    /// <summary>True when the user holds SUPER or SECURITY in any company.</summary>
    /// <param name="UserSid">The user security id.</param>
    /// <returns>True when the user holds a privileged permission set.</returns>
    procedure HoldsPrivileged(UserSid: Guid): Boolean
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetFilter("Role ID", '%1|%2', SuperTok, SecurityTok);
        exit(not AccessControl.IsEmpty());
    end;

    /// <summary>
    /// Returns only the full name for a stored user name.
    /// Empty when the identifier is empty, the user is missing, the full name is empty, or the caller cannot read users.
    /// Never raises an error and does not fall back to a label, a sign-in name or a home tenant.
    /// </summary>
    /// <param name="StoredUserName">The user name stored on a request or an audit row.</param>
    /// <returns>The full name, or an empty string.</returns>
    internal procedure FullName(StoredUserName: Text): Text
    var
        Name: Text;
    begin
        if StoredUserName = '' then
            exit('');
        if not TryFullName(StoredUserName, Name) then
            exit('');
        exit(Name);
    end;

    [TryFunction]
    local procedure TryFullName(StoredUserName: Text; var Name: Text)
    var
        TargetUser: Record User;
    begin
        if not TargetUser.ReadPermission() then
            exit;
        TargetUser.SetLoadFields("Full Name");
        TargetUser.SetRange("User Name", CopyStr(StoredUserName, 1, MaxStrLen(TargetUser."User Name")));
        if not TargetUser.FindFirst() then
            exit;
        Name := TargetUser."Full Name";
    end;
}

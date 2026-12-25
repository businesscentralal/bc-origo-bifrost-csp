namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>
/// The one gate for every CSP message type. A CSP type returns <see cref="IsEnabled"/> from its own IsEnabled,
/// so it is hidden from Discovery for everyone but Support/CSP users, and calls <see cref="RefuseIfNotCsp"/>
/// first in ExecuteBifrostTask, so a direct call from anyone else is refused with PermissionDenied.
/// A Support/CSP user is a user assigned the permission set BIFROST CSP ori or BIFROST CSPFull ori, or a user holding
/// SUPER for all companies (Access Control with a blank Company Name). A company-limited SUPER and SUPER (DATA) do not
/// count. Passing the gate only lets the user stage and read; apply runs under the applier's own permissions.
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
        SuperRoleIdTok: Label 'SUPER', Locked = true;
        CspRouteTok: Label 'CSP set', Locked = true;
        SuperRouteTok: Label 'SUPER', Locked = true;
        NotCspUserErr: Label 'This message type is only for Support/CSP users. Your user does not hold the permission set BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies).', Comment = 'is-IS=Þessi skilaboðagerð er aðeins fyrir stoðþjónustu/CSP-notendur. Notandinn þinn hefur ekki heimildasamstæðuna BIFROST CSP ori, BIFROST CSPFull ori eða SUPER (fyrir öll fyrirtæki).';
        ExpectedTxt: Label 'A user with the permission set BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies).', Comment = 'is-IS=Notandi með heimildasamstæðuna BIFROST CSP ori, BIFROST CSPFull ori eða SUPER (fyrir öll fyrirtæki).';
        NextStepTxt: Label 'Ask a user administrator to assign the permission set BIFROST CSP ori (or BIFROST CSPFull ori, or SUPER for all companies) to your user, then repeat the call.', Comment = 'is-IS=Biddu notendastjóra um að úthluta heimildasamstæðunni BIFROST CSP ori (eða BIFROST CSPFull ori, eða SUPER fyrir öll fyrirtæki) á notandann þinn og endurtaktu kallið.';
        UnknownParameterErr: Label 'Parameter ''%1'' is not declared by this message type. Nothing was read.', Comment = '%1 = parameter name||is-IS=Færibreytan ''%1'' er ekki skilgreind fyrir þessa skilaboðategund. Ekkert var lesið.';
        UnknownNextStepTxt: Label 'Remove the unknown parameter and repeat the call. expected lists the declared parameters.', Comment = 'is-IS=Fjarlægðu óþekktu færibreytuna og endurtaktu kallið. expected telur upp skilgreindu færibreyturnar.';
        UnknownWhenLbl: Label 'data carries a parameter that this message type does not declare. The call is refused and nothing is read.', Locked = true;
        UnknownFixLbl: Label 'Remove the parameter named in parameter. expected lists the declared parameters.', Locked = true;

    /// <summary>Refuses the call with UnknownParameter when data carries a key the type does not declare. Nothing is read.</summary>
    /// <param name="Argument">The request and response carrier of the message type.</param>
    /// <param name="DeclaredParameters">The parameter contract of the type, as returned by GetParameters.</param>
    /// <returns>True when the call was refused; the type must then exit without doing work.</returns>
    internal procedure RefuseUnknownParameter(var Argument: Record "Message Argument ori"; DeclaredParameters: JsonArray): Boolean
    var
        Request: JsonObject;
        Parameter: JsonToken;
        Name: JsonToken;
        Declared: List of [Text];
        ExpectedNames: TextBuilder;
        KeyName: Text;
    begin
        // Data that is not a JSON object keeps the answer of the type itself.
        if not TryReadRequest(Argument, Request) then
            exit(false);
        foreach Parameter in DeclaredParameters do
            if Parameter.AsObject().Get('name', Name) then begin
                Declared.Add(Name.AsValue().AsText());
                if ExpectedNames.Length() > 0 then
                    ExpectedNames.Append(', ');
                ExpectedNames.Append(Name.AsValue().AsText());
            end;
        foreach KeyName in Request.Keys() do
            if not Declared.Contains(KeyName) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::UnknownParameter, StrSubstNo(UnknownParameterErr, KeyName), KeyName, '', ExpectedNames.ToText(), UnknownNextStepTxt);
                exit(true);
            end;
        exit(false);
    end;

    /// <summary>Adds the UnknownParameter row to the errors chapter of a type that uses <see cref="RefuseUnknownParameter"/>.</summary>
    /// <param name="Errors">The errors chapter.</param>
    internal procedure AddUnknownParameterError(var Errors: JsonArray)
    var
        Entry: JsonObject;
    begin
        Entry.Add('code', 'UnknownParameter');
        Entry.Add('when', UnknownWhenLbl);
        Entry.Add('fix', UnknownFixLbl);
        Errors.Add(Entry);
    end;

    [TryFunction]
    local procedure TryReadRequest(var Argument: Record "Message Argument ori"; var Request: JsonObject)
    begin
        Request := Argument.GetRequestJson();
    end;

    /// <summary>True when the current user is a Support/CSP user.</summary>
    /// <returns>True when the user holds BIFROST CSP ori, BIFROST CSPFull ori or SUPER for all companies.</returns>
    procedure IsEnabled(): Boolean
    begin
        exit(GetRoute(UserSecurityId()) <> '');
    end;

    internal procedure IsEnabled(UserSid: Guid): Boolean
    begin
        exit(GetRoute(UserSid) <> '');
    end;

    /// <summary>Tells why the current user passes the gate, for the audit row.</summary>
    /// <returns>'CSP set', 'SUPER', or blank when the user is refused.</returns>
    procedure GetRoute(): Text[20]
    begin
        exit(GetRoute(UserSecurityId()));
    end;

    internal procedure GetRoute(UserSid: Guid): Text[20]
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.SetRange("User Security ID", UserSid);
        AccessControl.SetFilter("Role ID", '%1|%2', CspRoleIdTok, CspFullRoleIdTok);
        if not AccessControl.IsEmpty() then
            exit(CspRouteTok);
        AccessControl.SetRange("Role ID", SuperRoleIdTok);
        AccessControl.SetRange("Company Name", '');
        AccessControl.SetRange(Scope, AccessControl.Scope::System);
        if not AccessControl.IsEmpty() then
            exit(SuperRouteTok);
        exit('');
    end;

    /// <summary>Refuses the call with PermissionDenied when the user is not a Support/CSP user.</summary>
    /// <param name="Argument">The request and response carrier of the message type.</param>
    /// <returns>True when the call was refused; the type must then exit without doing work.</returns>
    procedure RefuseIfNotCsp(var Argument: Record "Message Argument ori"): Boolean
    begin
        exit(RefuseIfNotCsp(Argument, UserSecurityId()));
    end;

    internal procedure RefuseIfNotCsp(var Argument: Record "Message Argument ori"; UserSid: Guid): Boolean
    begin
        if IsEnabled(UserSid) then
            exit(false);
        Argument.RespondWithError("Bifrost Error Code ori"::PermissionDenied, NotCspUserErr, '', '', ExpectedTxt, NextStepTxt);
        exit(true);
    end;
}

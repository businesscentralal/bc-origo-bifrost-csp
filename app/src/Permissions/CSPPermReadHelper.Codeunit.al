namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Environment;
using System.Security.AccessControl;
using System.Security.User;

/// <summary>Shared request reading for the permission set, assignment and diff reads (CSP#52): users, company, paging and invariant names.</summary>
codeunit 73741170 "CSP Perm Read Helper ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata User = r,
                  tabledata Company = r,
                  tabledata "Access Control" = r;

    var
        InvalidInputErr: Label 'The value of %1 is invalid.', Comment = '%1 = request parameter; is-IS=Gildi %1 er ógilt.';
        ExpectedTxt: Label 'A valid value as described in the message contract.', Comment = 'is-IS=Gilt gildi eins og lýst er í skilaboðasamningnum.';
        NextStepTxt: Label 'Correct the named parameter and repeat the request. Use Help.Implementation.Get for the message type.', Comment = 'is-IS=Leiðréttu tilgreinda færibreytu og endurtaktu beiðnina. Notaðu Help.Implementation.Get fyrir skilaboðategundina.';
        NotFoundErr: Label 'The requested user or company does not exist.', Comment = 'is-IS=Umbeðinn notandi eða fyrirtæki er ekki til.';
        MissingUserErr: Label 'Specify a user name or user security ID.', Comment = 'is-IS=Tilgreindu notandanafn eða öryggisauðkenni notanda.';

    /// <summary>Reads an optional string; false after answering with an error when the value is not a string.</summary>
    procedure ReadText(Request: JsonObject; ParameterName: Text; var Value: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Serialized.StartsWith('"') then
            exit(Invalid(ParameterName, Argument));
        Value := Token.AsValue().AsText();
        exit(true);
    end;

    /// <summary>Reads an optional whole number.</summary>
    procedure ReadInteger(Request: JsonObject; ParameterName: Text; var Value: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Evaluate(Value, Serialized, 9) then
            exit(Invalid(ParameterName, Argument));
        exit(true);
    end;

    /// <summary>Reads an optional boolean.</summary>
    procedure ReadBoolean(Request: JsonObject; ParameterName: Text; var Value: Boolean; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not (Serialized in ['true', 'false']) then
            exit(Invalid(ParameterName, Argument));
        Value := Serialized = 'true';
        exit(true);
    end;

    /// <summary>Reads limit (1 to 500, default 100) and offset (0 or more, default 0).</summary>
    procedure ReadPaging(Request: JsonObject; var Limit: Integer; var Offset: Integer; var Argument: Record "Message Argument ori"): Boolean
    begin
        Limit := 100;
        Offset := 0;
        if not ReadInteger(Request, 'limit', Limit, Argument) then
            exit(false);
        if not ReadInteger(Request, 'offset', Offset, Argument) then
            exit(false);
        if (Limit < 1) or (Limit > 500) then
            exit(Invalid('limit', Argument));
        if Offset < 0 then
            exit(Invalid('offset', Argument));
        exit(true);
    end;

    /// <summary>Reads an optional guid; the empty guid means not supplied.</summary>
    procedure ReadGuid(Request: JsonObject; ParameterName: Text; var Value: Guid; var Argument: Record "Message Argument ori"): Boolean
    var
        ValueText: Text;
    begin
        if not Request.Contains(ParameterName) then
            exit(true);
        if not ReadText(Request, ParameterName, ValueText, Argument) then
            exit(false);
        if not Evaluate(Value, ValueText) then
            exit(Invalid(ParameterName, Argument));
        exit(true);
    end;

    /// <summary>
    /// Finds a user by userSecurityId (precedence), userName, or the envelope subject when allowed.
    /// Returns 0 when no identifier was supplied, 1 when the user was found, -1 after an error response.
    /// </summary>
    procedure ResolveUser(Request: JsonObject; var Argument: Record "Message Argument ori"; SecurityIdParameter: Text; NameParameter: Text; UseSubject: Boolean; var TargetUser: Record User): Integer
    var
        Identifier: Text;
        SecurityId: Guid;
    begin
        if Request.Contains(SecurityIdParameter) then begin
            if not Argument.TryReadSystemId(Request, SecurityIdParameter, true, SecurityId) then
                exit(-1);
            if TargetUser.Get(SecurityId) then
                exit(1);
            NotFound(SecurityIdParameter, Argument);
            exit(-1);
        end;
        if not ReadText(Request, NameParameter, Identifier, Argument) then
            exit(-1);
        if (Identifier = '') and UseSubject then
            Identifier := Argument.Subject;
        if Identifier = '' then
            exit(0);
        if Evaluate(SecurityId, Identifier) then begin
            if TargetUser.Get(SecurityId) then
                exit(1);
        end else begin
            TargetUser.SetRange("User Name", Identifier);
            if TargetUser.FindFirst() then
                exit(1);
        end;
        NotFound(NameParameter, Argument);
        exit(-1);
    end;

    /// <summary>Answers MissingParameter for a user that must be named.</summary>
    procedure MissingUser(ParameterName: Text; var Argument: Record "Message Argument ori")
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, MissingUserErr, ParameterName, '', ExpectedTxt, NextStepTxt);
    end;

    /// <summary>Checks that a company exists; answers RecordNotFound otherwise.</summary>
    procedure ValidateCompany(RequestedCompany: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Company: Record Company;
    begin
        if (RequestedCompany <> '') and (StrLen(RequestedCompany) <= 50) then
            if Company.Get(RequestedCompany) then
                exit(true);
        NotFound('companyName', Argument);
        exit(false);
    end;

    /// <summary>Answers RecordNotFound for the named parameter.</summary>
    procedure NotFound(ParameterName: Text; var Argument: Record "Message Argument ori")
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, ParameterName, '', ExpectedTxt, NextStepTxt);
    end;

    /// <summary>Answers InvalidParameterFormat and returns false.</summary>
    procedure Invalid(ParameterName: Text; var Argument: Record "Message Argument ori"): Boolean
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidInputErr, ParameterName), ParameterName, '', ExpectedTxt, NextStepTxt);
        exit(false);
    end;

    /// <summary>Invariant scope name for an Access Control or Aggregate Permission Set scope (0 System, 1 Tenant).</summary>
    procedure ScopeName(ScopeIndex: Integer): Text
    begin
        exit(SelectStr(ScopeIndex + 1, 'System,Tenant'));
    end;

    /// <summary>Parses the optional scope filter; empty means both. Returns -1 for both, else 0 or 1.</summary>
    procedure ParseScope(Request: JsonObject; var ScopeIndex: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        ScopeText: Text;
    begin
        ScopeIndex := -1;
        if not ReadText(Request, 'scope', ScopeText, Argument) then
            exit(false);
        case ScopeText.ToLower() of
            '':
                exit(true);
            'system':
                ScopeIndex := 0;
            'tenant':
                ScopeIndex := 1;
            else
                exit(Invalid('scope', Argument));
        end;
        exit(true);
    end;

    /// <summary>Loads security groups and their members; false when the caller cannot read them (the result is then partial).</summary>
    procedure LoadGroups(var TempGroup: Record "Security Group Buffer" temporary; var TempMember: Record "Security Group Member Buffer" temporary): Boolean
    begin
        exit(TryLoadGroups(TempGroup, TempMember));
    end;

    [TryFunction]
    local procedure TryLoadGroups(var TempGroup: Record "Security Group Buffer" temporary; var TempMember: Record "Security Group Member Buffer" temporary)
    var
        SecurityGroupMgt: Codeunit "Security Group";
    begin
        SecurityGroupMgt.GetGroups(TempGroup, false);
        SecurityGroupMgt.GetMembers(TempMember);
    end;

    /// <summary>
    /// Collects the permission sets of one user for a company (assignments for all companies included), directly or through security groups.
    /// AssignKey scope|appId|roleId; value Direct, or SecurityGroup:CODE when only a group grants it.
    /// </summary>
    procedure GetAssignmentKeys(TargetSid: Guid; RequestedCompany: Text; var Assigned: Dictionary of [Text, Text]; var Partial: Boolean)
    var
        TempGroup: Record "Security Group Buffer" temporary;
        TempMember: Record "Security Group Member Buffer" temporary;
    begin
        AddHolderKeys(TargetSid, RequestedCompany, 'Direct', Assigned);
        if not LoadGroups(TempGroup, TempMember) then begin
            Partial := true;
            exit;
        end;
        TempMember.SetRange("User Security ID", TargetSid);
        if TempMember.FindSet() then
            repeat
                if TempGroup.Get(TempMember."Security Group Code") then
                    AddHolderKeys(TempGroup."Group User SID", RequestedCompany, 'SecurityGroup:' + TempGroup.Code, Assigned);
            until TempMember.Next() = 0;
    end;

    local procedure AddHolderKeys(HolderSid: Guid; RequestedCompany: Text; Source: Text; var Assigned: Dictionary of [Text, Text])
    var
        AccessControl: Record "Access Control";
        AssignKey: Text;
    begin
        AccessControl.SetRange("User Security ID", HolderSid);
        if RequestedCompany <> '' then
            AccessControl.SetFilter("Company Name", '%1|%2', '', CopyStr(RequestedCompany, 1, 30));
        if AccessControl.FindSet() then
            repeat
                AssignKey := PermissionSetKey(AccessControl.Scope = AccessControl.Scope::Tenant, AccessControl."App ID", AccessControl."Role ID");
                if not Assigned.ContainsKey(AssignKey) then
                    Assigned.Add(AssignKey, Source);
            until AccessControl.Next() = 0;
    end;

    /// <summary>Builds the scope|appId|roleId key.</summary>
    procedure PermissionSetKey(IsTenant: Boolean; AppId: Guid; RoleId: Text): Text
    begin
        exit(ScopeName(IsTenant) + '|' + Format(AppId, 0, 4) + '|' + RoleId);
    end;

    /// <summary>Reads a scope|appId|roleId key. The permission set ID is everything after the second separator, because the ID may contain the separator itself.</summary>
    procedure ReadPermissionSetKey(SetKey: Text; var SetScope: Text; var AppIdText: Text; var RoleId: Text)
    var
        FirstSeparator: Integer;
        SecondSeparator: Integer;
    begin
        FirstSeparator := SetKey.IndexOf('|');
        SecondSeparator := SetKey.IndexOf('|', FirstSeparator + 1);
        SetScope := CopyStr(SetKey, 1, FirstSeparator - 1);
        AppIdText := CopyStr(SetKey, FirstSeparator + 1, SecondSeparator - FirstSeparator - 1);
        RoleId := CopyStr(SetKey, SecondSeparator + 1);
    end;

    /// <summary>Scope name for a boolean tenant flag.</summary>
    procedure ScopeName(IsTenant: Boolean): Text
    begin
        if IsTenant then
            exit(ScopeName(1));
        exit(ScopeName(0));
    end;

    /// <summary>Reads the effective read, insert, modify, delete and execute rights (0 none, 1 yes, 2 indirect) of one user for one object.</summary>
    procedure EffectiveRights(SecurityId: Guid; RequestedCompany: Text[50]; ObjectType: Integer; ObjectId: Integer; var Rights: array[5] of Integer)
    var
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        PermissionRef: RecordRef;
        PermissionValue: Variant;
        Index: Integer;
    begin
        // Same RecordRef-backed temporary Permission record as CSP.EffectivePermissions.Check.
        PermissionRef.Open(2000000005, true);
        PermissionValue := PermissionRef;
        PermissionRef.SetTable(PermissionValue);
        EffectivePermissionsMgt.PopulatePermissionRecordWithEffectivePermissionsForObject(PermissionValue, SecurityId, RequestedCompany, ObjectType, ObjectId);
        PermissionRef.GetTable(PermissionValue);
        for Index := 1 to 5 do
            Rights[Index] := PermissionRef.Field(5 + Index).Value();
        PermissionRef.Close();
    end;

    /// <summary>Invariant right name.</summary>
    procedure RightName(Right: Integer): Text
    begin
        case Right of
            1:
                exit('Yes');
            2:
                exit('Indirect');
        end;
        exit('None');
    end;
}

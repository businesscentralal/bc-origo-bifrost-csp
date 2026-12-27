namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Reflection;

/// <summary>Validates object searches and English or Icelandic permission error text without evaluating filters.</summary>
codeunit 73741150 "CSP Permission Find Input ori"
{
    Access = Internal;

    var
        InvalidTxt: Label 'The value of %1 is invalid.', Comment = '%1 = parameter; is-IS=Gildi %1 er ógilt.';
        ShapeTxt: Label 'Supply objectType, a positive objectId or exact objectName, and permission; or an error ending in "TableData 18 Customer: Read". Supported permissions: read, insert, modify, delete, execute.', Comment = 'is-IS=Tilgreindu objectType, jákvætt objectId eða nákvæmt objectName, og permission; eða villu sem endar á "TableData 18 Viðskiptamaður: Lesa". Leyfðar heimildir: read, insert, modify, delete, execute.';
        FixTxt: Label 'Correct the parameter using Help.Implementation.Get for CSP.PermissionSets.Find.', Comment = 'is-IS=Leiðréttu færibreytuna samkvæmt Help.Implementation.Get fyrir CSP.PermissionSets.Find.';
        MissingTxt: Label 'The parameter %1 is missing. It is required without errorText.', Comment = '%1 = parameter; is-IS=Færibreytuna %1 vantar. Hún er áskilin án errorText.';
        MissingFixTxt: Label 'Send %1, or send only errorText instead of objectType, objectId, objectName and permission.', Comment = '%1 = parameter; is-IS=Sendu %1, eða sendu aðeins errorText í stað objectType, objectId, objectName og permission.';
        ExpectedTypeTxt: Label 'TableData, Table, Page, Report, Codeunit, XMLport, Query or System.', Comment = 'is-IS=TableData, Table, Page, Report, Codeunit, XMLport, Query eða System.';
        ExpectedObjectTxt: Label 'A positive objectId or an exact objectName, not both.', Comment = 'is-IS=Jákvætt objectId eða nákvæmt objectName, ekki bæði.';
        ExpectedPermissionTxt: Label 'One or more of read, insert, modify, delete and execute. Objects other than TableData accept only execute.', Comment = 'is-IS=Eitt eða fleiri af read, insert, modify, delete og execute. Aðrir hlutir en TableData samþykkja aðeins execute.';

    /// <summary>Returns a verified object and a nonempty set of permission operations.</summary>
    procedure Parse(Request: JsonObject; var Object: Record AllObjWithCaption; var Rights: array[5] of Boolean; var Argument: Record "Message Argument ori"): Boolean
    var
        ErrorText: Text;
        TypeText: Text;
        NameText: Text;
        ObjectId: Integer;
        ObjectType: Integer;
        Token: JsonToken;
    begin
        Clear(Rights);
        if Request.Contains('errorText') then begin
            if Request.Contains('objectType') or Request.Contains('objectId') or Request.Contains('objectName') or Request.Contains('permission') then
                exit(Invalid('errorText', Argument));
            if not ReadText(Request, 'errorText', ErrorText, Argument) then
                exit(false);
            if not ParseError(ErrorText, ObjectType, ObjectId, Rights) then
                exit(Invalid('errorText', Argument));
        end else begin
            if not Request.Contains('objectType') then
                exit(Missing('objectType', ExpectedTypeTxt, Argument));
            if not ReadText(Request, 'objectType', TypeText, Argument) then
                exit(false);
            ObjectType := TypeNumber(TypeText);
            if ObjectType < 0 then
                exit(Invalid('objectType', Argument));
            if not (Request.Contains('objectId') or Request.Contains('objectName')) then
                exit(Missing('objectId/objectName', ExpectedObjectTxt, Argument));
            if Request.Contains('objectId') and Request.Contains('objectName') then
                exit(Invalid('objectId/objectName', Argument));
            if Request.Contains('objectName') then begin
                if not ReadText(Request, 'objectName', NameText, Argument) then
                    exit(false);
                if (NameText = '') or (StrLen(NameText) > MaxStrLen(Object."Object Name")) then
                    exit(Invalid('objectName', Argument));
                Object.SetRange("Object Type", ObjectType);
                Object.SetRange("Object Name", NameText);
                if Object.Count() <> 1 then
                    exit(Invalid('objectName', Argument));
                Object.FindFirst();
                ObjectId := Object."Object ID";
                Object.Reset();
            end else
                if not ReadInteger(Request, 'objectId', ObjectId, 1, 2147483647, Argument) then
                    exit(false);
            if not Request.Get('permission', Token) then
                exit(Missing('permission', ExpectedPermissionTxt, Argument));
            if not ParsePermissions(Token, Rights) then
                exit(Invalid('permission', Argument));
        end;
        if (ObjectId < 1) or not Object.Get(ObjectType, ObjectId) then
            exit(Invalid('objectId', Argument));
        if (ObjectType <> 0) and (Rights[1] or Rights[2] or Rights[3] or Rights[4]) then
            exit(Invalid('permission', Argument));
        exit(true);
    end;

    /// <summary>Reads text with strict JSON typing; absence preserves the supplied default.</summary>
    procedure ReadText(Request: JsonObject; Name: Text; var Value: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(Name, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Serialized.StartsWith('"') then
            exit(Invalid(Name, Argument));
        Value := Token.AsValue().AsText();
        exit(true);
    end;

    /// <summary>Reads a bounded JSON integer without coercing strings, booleans or decimals.</summary>
    procedure ReadInteger(Request: JsonObject; Name: Text; var Value: Integer; Minimum: Integer; Maximum: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(Name, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if (DelChr(Serialized, '=', '0123456789-') <> '') or not Evaluate(Value, Serialized, 9) then
            exit(Invalid(Name, Argument));
        if (Value < Minimum) or (Value > Maximum) then
            exit(Invalid(Name, Argument));
        exit(true);
    end;

    /// <summary>Returns the stable object-type token.</summary>
    procedure TypeName(ObjectType: Integer): Text
    begin
        case ObjectType of
            0: exit('TableData');
            1: exit('Table');
            3: exit('Report');
            5: exit('Codeunit');
            6: exit('XMLport');
            8: exit('Page');
            9: exit('Query');
            10: exit('System');
        end;
    end;

    /// <summary>Returns stable operation tokens in read, insert, modify, delete, execute order.</summary>
    procedure PermissionNames(Rights: array[5] of Boolean) Names: JsonArray
    var
        Index: Integer;
    begin
        for Index := 1 to 5 do
            if Rights[Index] then
                Names.Add(SelectStr(Index, 'read,insert,modify,delete,execute'));
    end;

    /// <summary>Returns a structured validation error without echoing arbitrary caller text.</summary>
    procedure Invalid(Name: Text; var Argument: Record "Message Argument ori"): Boolean
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, StrSubstNo(InvalidTxt, Name), Name, '', ShapeTxt, FixTxt);
        exit(false);
    end;

    local procedure Missing(Name: Text; Expected: Text; var Argument: Record "Message Argument ori"): Boolean
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, StrSubstNo(MissingTxt, Name), Name, '', Expected, StrSubstNo(MissingFixTxt, Name));
        exit(false);
    end;

    local procedure ParsePermissions(Token: JsonToken; var Rights: array[5] of Boolean): Boolean
    var
        Item: JsonToken;
        Items: JsonArray;
        TextValue: Text;
        Serialized: Text;
    begin
        if Token.IsArray() then begin
            Items := Token.AsArray();
            if (Items.Count() = 0) or (Items.Count() > 5) then
                exit(false);
            foreach Item in Items do
                if Item.IsArray() or not ParsePermissions(Item, Rights) then
                    exit(false);
            exit(true);
        end;
        Token.WriteTo(Serialized);
        if not Serialized.StartsWith('"') then
            exit(false);
        TextValue := Token.AsValue().AsText();
        exit(ParsePermissionText(TextValue, Rights));
    end;

    local procedure ParsePermissionText(Value: Text; var Rights: array[5] of Boolean): Boolean
    var
        Part: Text;
        Index: Integer;
    begin
        foreach Part in Value.Split(',') do begin
            Index := PermissionNumber(Part.Trim());
            if Index = 0 then
                exit(false);
            Rights[Index] := true;
        end;
        exit(true);
    end;

    local procedure ParseError(Value: Text; var ObjectType: Integer; var ObjectId: Integer; var Rights: array[5] of Boolean): Boolean
    var
        Words: List of [Text];
        Index: Integer;
        Colon: Integer;
        ObjectText: Text;
        Found: Boolean;
    begin
        if (StrLen(Value) > 4096) or (Value = '') then
            exit(false);
        Colon := Value.LastIndexOf(':');
        if Colon = 0 then
            exit(false);
        if not ParsePermissionText(CopyStr(Value, Colon + 1).Trim().TrimEnd('.'), Rights) then
            exit(false);
        ObjectText := CopyStr(Value, 1, Colon - 1).Replace('Table Data', 'TableData').Replace('Töflugögn', 'TableData');
        Words := ObjectText.Split(' ');
        for Index := 1 to Words.Count() - 1 do begin
            ObjectType := TypeNumber(Words.Get(Index));
            if ObjectType >= 0 then
                if Evaluate(ObjectId, Words.Get(Index + 1), 9) then begin
                    Found := true;
                    break;
                end;
        end;
        exit(Found and (ObjectId > 0));
    end;

    /// <summary>Maps the shared object type names and aliases to their numeric contract value, or -1 for an unknown name.</summary>
    internal procedure TypeNumber(Value: Text): Integer
    begin
        case LowerCase(Value.Trim()) of
            'tabledata', 'table data', 'töflugögn': exit(0);
            'table', 'tafla': exit(1);
            'report', 'skýrsla': exit(3);
            'codeunit', 'kóðaeining': exit(5);
            'xmlport': exit(6);
            'page', 'síða': exit(8);
            'query', 'fyrirspurn': exit(9);
            'system', 'kerfi': exit(10);
        end;
        exit(-1);
    end;

    local procedure PermissionNumber(Value: Text): Integer
    begin
        case LowerCase(Value) of
            'read', 'lesa', 'lestur': exit(1);
            'insert', 'setja inn', 'bæta við', 'innsetning': exit(2);
            'modify', 'breyta', 'breyting': exit(3);
            'delete', 'eyða', 'eyðing': exit(4);
            'execute', 'keyra', 'framkvæma', 'keyrsla': exit(5);
        end;
        exit(0);
    end;
}

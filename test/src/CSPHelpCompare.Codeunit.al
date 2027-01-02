namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.TestLibraries.Utilities;
using System.Utilities;

/// <summary>
/// Compares the response chapter of Help.Implementation.Get with real answers (issue 206): path, JSON type and description.
/// Call Load for a type, CompareAnswer for each answer, and AssertEveryFieldSeen at the end.
/// </summary>
codeunit 98481 "CSP Help Compare ori"
{
    var
        Assert: Codeunit "Library Assert";
        Schema: JsonArray;
        AppFields: List of [Text];
        DocumentedPaths: List of [Text];
        SeenPaths: List of [Text];
        TypeName: Text;

    /// <summary>Reads the response chapter in the language of the test and checks every field in it, also those no answer returns.</summary>
    /// <param name="MessageType">The type whose help is read.</param>
    /// <param name="LanguageId">1033 or 1039.</param>
    procedure Load(MessageType: Enum "Message Type ori"; LanguageId: Integer)
    var
        Contract: Interface "Msg Contract ori";
        Chapter: JsonObject;
        FieldToken: JsonToken;
        EnglishText: Text;
        ChapterText: Text;
        FieldName: Text;
    begin
        Clear(AppFields);
        Clear(DocumentedPaths);
        Clear(SeenPaths);
        TypeName := MessageType.Names().Get(MessageType.Ordinals().IndexOf(MessageType.AsInteger()));
        ReadFields(1033).WriteTo(EnglishText);
        Schema := ReadFields(LanguageId);
        Schema.WriteTo(ChapterText);
        Assert.AreEqual(EnglishText, ChapterText, TypeName + ': the response fields are described in English in every language.');
        Assert.IsTrue(Schema.Count() > 0, TypeName + ' documents response fields.');
        Contract := MessageType;
        Contract.GetResponse(Chapter);
        foreach FieldToken in Chapter.GetArray('fields') do
            AppFields.Add(FieldToken.AsObject().GetText('name'));
        CheckFields(Schema, '');
        foreach FieldName in AppFields do
            Assert.IsTrue(DocumentedPaths.Contains(FieldName), TypeName + ' publishes the field of the app: ' + FieldName);
    end;

    /// <summary>Checks that every returned field is documented at the same path with the same JSON type. Only the top-level status, which Foundation adds, is left out.</summary>
    /// <param name="Answer">A successful answer of the loaded type.</param>
    procedure CompareAnswer(Answer: JsonObject)
    begin
        Assert.AreEqual('Success', Answer.GetText('status'), TypeName + ' must answer before it is compared.');
        CompareObject(Schema, Answer, '');
    end;

    /// <summary>Checks that the compared answers together returned every documented field, except the named ones, which no answer returned.</summary>
    /// <param name="NotReturned">Paths separated by commas; empty when the answers return everything.</param>
    procedure AssertEveryFieldSeen(NotReturned: Text)
    var
        Exceptions: List of [Text];
        Path: Text;
    begin
        if NotReturned <> '' then
            Exceptions := NotReturned.Split(',');
        foreach Path in Exceptions do
            Assert.IsTrue(DocumentedPaths.Contains(Path), TypeName + ' does not document the exception ' + Path);
        foreach Path in DocumentedPaths do
            Assert.AreEqual(not Exceptions.Contains(Path), SeenPaths.Contains(Path), TypeName + ': is the field returned by the answers of this test: ' + Path);
    end;

    /// <summary>Tells whether the loaded help documents a path, for example items.settings.</summary>
    /// <param name="Path">Field names separated by periods.</param>
    /// <returns>True when the path is documented.</returns>
    procedure IsDocumented(Path: Text): Boolean
    begin
        exit(DocumentedPaths.Contains(Path));
    end;

    local procedure ReadFields(LanguageId: Integer): JsonArray
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseInStream: InStream;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        MessageTypes: JsonArray;
        Chapters: JsonArray;
        Request: JsonObject;
        Response: JsonObject;
        RequestText: Text;
        ResponseText: Text;
    begin
        MessageTypes.Add(TypeName);
        Chapters.Add('response');
        Request.Add('messageTypes', MessageTypes);
        Request.Add('chapters', Chapters);
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"Help.Implementation.Get", "Message Version ori"::"1.0", '', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
        ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
        ResponseContent.Read(ResponseInStream);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON.');
        Assert.IsTrue(Response.Contains('result'), ResponseText);
        exit(Response.GetArray('result').GetObject(0).GetObject('response').GetArray('fields'));
    end;

    local procedure CheckFields(Fields: JsonArray; Parent: Text)
    var
        FieldToken: JsonToken;
    begin
        foreach FieldToken in Fields do
            if not IsFoundationField(FieldToken.AsObject().GetText('name'), Parent) then
                CheckField(FieldToken.AsObject(), Parent);
    end;

    local procedure CheckField(Field: JsonObject; Parent: Text)
    var
        Path: Text;
        Description: Text;
    begin
        Path := Parent + Field.GetText('name');
        Assert.IsFalse(DocumentedPaths.Contains(Path), TypeName + ' documents a field twice: ' + Path);
        DocumentedPaths.Add(Path);
        Assert.IsTrue(Field.GetText('type') in ['string', 'integer', 'boolean', 'object', 'array'], TypeName + ' gives the JSON type of ' + Path);
        Assert.IsTrue(Field.Contains('description'), TypeName + ' describes ' + Path);
        Description := Field.GetText('description');
        Assert.IsTrue((StrLen(Description) > 9) and Description.Contains(' ') and Description.EndsWith('.'), TypeName + ' describes in a sentence ' + Path + ': ' + Description);
        Assert.AreEqual('', DelChr(Description, '=', DelChr(Description, '=', 'áðéíóúýþæöÁÐÉÍÓÚÝÞÆÖ')), TypeName + ' describes in English ' + Path);
        if Field.GetText('type') = 'object' then
            Assert.IsTrue(Field.Contains('children'), TypeName + ' documents the fields of the object ' + Path);
        if Field.Contains('children') then begin
            Assert.IsTrue(Field.GetText('type') in ['object', 'array'], TypeName + ' gives children to a container only: ' + Path);
            Assert.IsTrue(Field.GetArray('children').Count() > 0, TypeName + ' documents the children of ' + Path);
            CheckFields(Field.GetArray('children'), Path + '.');
        end;
        if (Field.GetText('type') = 'array') and not Field.Contains('children') then
            Assert.IsTrue(Description.Contains('text'), TypeName + ' says that the array without children holds text: ' + Path);
    end;

    local procedure CompareObject(Fields: JsonArray; Answer: JsonObject; Parent: Text)
    var
        Field: JsonObject;
        Value: JsonToken;
        FieldName: Text;
        Path: Text;
    begin
        foreach FieldName in Answer.Keys() do
            if (Parent <> '') or (FieldName <> 'status') then begin
                Path := Parent + FieldName;
                Assert.IsTrue(FindField(Fields, FieldName, Field), TypeName + ' returns a field that is not documented: ' + Path);
                Answer.Get(FieldName, Value);
                if IsFoundationField(FieldName, Parent) then
                    AssertFoundationWarnings(FieldName, Value)
                else
                    CompareValue(Field, Value, Path);
            end;
    end;

    local procedure CompareValue(Field: JsonObject; Value: JsonToken; Path: Text)
    var
        Element: JsonToken;
    begin
        Assert.AreEqual(Field.GetText('type'), JsonTypeOf(Value), TypeName + ' documents the JSON type of ' + Path);
        if not SeenPaths.Contains(Path) then
            SeenPaths.Add(Path);
        if Value.IsObject() then
            CompareObject(Field.GetArray('children'), Value.AsObject(), Path + '.');
        if Value.IsArray() then
            foreach Element in Value.AsArray() do
                CompareElement(Field, Element, Path);
    end;

    // Foundation adds its own top-level fields (status, code, warnings) to the help of every type. The contract of the app does not have them.
    local procedure IsFoundationField(FieldName: Text; Parent: Text): Boolean
    begin
        exit((Parent = '') and not AppFields.Contains(FieldName));
    end;

    local procedure AssertFoundationWarnings(FieldName: Text; Warnings: JsonToken)
    var
        Warning: JsonToken;
    begin
        Assert.AreEqual('warnings', FieldName, TypeName + ' returns a field that the app does not document.');
        // The test fixtures send a subject that these types do not use. No other warning may hide here.
        foreach Warning in Warnings.AsArray() do
            Assert.AreEqual('UnknownParameter', Warning.AsObject().GetText('code'), TypeName + ' returns a warning that is not documented.');
    end;

    local procedure CompareElement(Field: JsonObject; Element: JsonToken; Path: Text)
    begin
        Assert.AreEqual(Field.Contains('children'), Element.IsObject(), TypeName + ' documents children exactly when the array holds objects: ' + Path);
        if Element.IsObject() then
            CompareObject(Field.GetArray('children'), Element.AsObject(), Path + '.')
        else
            Assert.AreEqual('string', JsonTypeOf(Element), TypeName + ' returns an array of text: ' + Path);
    end;

    local procedure FindField(Fields: JsonArray; FieldName: Text; var Field: JsonObject): Boolean
    var
        FieldToken: JsonToken;
    begin
        foreach FieldToken in Fields do
            if FieldToken.AsObject().GetText('name') = FieldName then begin
                Field := FieldToken.AsObject();
                exit(true);
            end;
        exit(false);
    end;

    local procedure JsonTypeOf(Value: JsonToken): Text
    var
        ValueText: Text;
    begin
        if Value.IsArray() then
            exit('array');
        if Value.IsObject() then
            exit('object');
        Value.WriteTo(ValueText);
        if ValueText.StartsWith('"') then
            exit('string');
        if ValueText in ['true', 'false'] then
            exit('boolean');
        if ValueText = 'null' then
            exit('null');
        if DelChr(ValueText, '=', '-0123456789') = '' then
            exit('integer');
        exit('decimal');
    end;
}

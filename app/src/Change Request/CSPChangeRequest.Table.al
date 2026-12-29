namespace Origo.Bifrost.CSP;

/// <summary>
/// A sensitive CSP change that was prepared and waits for a person to confirm it in Business Central.
/// </summary>
table 73741109 "CSP Change Request ori"
{
    Caption = 'CSP Change Request', Comment = 'is-IS=CSP breytingarbeiðni';
    DataClassification = CustomerContent;
    LookupPageId = "CSP Change Confirm ori";
    DrillDownPageId = "CSP Change Confirm ori";

    fields
    {
        field(1; Id; Guid)
        {
            Caption = 'Id', Comment = 'is-IS=Auðkenni';
            ToolTip = 'Specifies the identifier of the change request.', Comment = 'is-IS=Tilgreinir auðkenni breytingarbeiðninnar.';
        }
        field(2; Type; Enum "CSP Change Type ori")
        {
            Caption = 'Type', Comment = 'is-IS=Tegund';
            ToolTip = 'Specifies the kind of change.', Comment = 'is-IS=Tilgreinir tegund breytingarinnar.';
        }
        field(3; "Target Summary"; Text[250])
        {
            Caption = 'Target', Comment = 'is-IS=Viðfang';
            ToolTip = 'Specifies what the change is applied to.', Comment = 'is-IS=Tilgreinir hverju breytingin er beitt á.';
        }
        field(4; Payload; Blob)
        {
            Caption = 'Payload', Comment = 'is-IS=Gögn';
        }
        field(5; "Requested By"; Code[50])
        {
            Caption = 'Requested By', Comment = 'is-IS=Beðið um af';
            ToolTip = 'Specifies who prepared the change.', Comment = 'is-IS=Tilgreinir hver undirbjó breytinguna.';
            Editable = false;
        }
        field(6; "Requested At"; DateTime)
        {
            Caption = 'Requested At', Comment = 'is-IS=Beðið um þann';
            ToolTip = 'Specifies when the change was prepared.', Comment = 'is-IS=Tilgreinir hvenær breytingin var undirbúin.';
            Editable = false;
        }
        field(7; "Expires At"; DateTime)
        {
            Caption = 'Expires At', Comment = 'is-IS=Rennur út';
            ToolTip = 'Specifies when the request can no longer be confirmed.', Comment = 'is-IS=Tilgreinir hvenær ekki er lengur hægt að staðfesta beiðnina.';
            Editable = false;
        }
        field(8; Fingerprint; Text[250])
        {
            Caption = 'Fingerprint', Comment = 'is-IS=Fingrafar';
            Editable = false;
        }
        field(9; Status; Enum "CSP Request Status ori")
        {
            Caption = 'Status', Comment = 'is-IS=Staða';
            ToolTip = 'Specifies where the request is in its life cycle.', Comment = 'is-IS=Tilgreinir stöðu beiðninnar.';
            Editable = false;
        }
        field(10; "Confirmed By"; Code[50])
        {
            Caption = 'Confirmed By', Comment = 'is-IS=Staðfest af';
            ToolTip = 'Specifies who made the decision.', Comment = 'is-IS=Tilgreinir hver tók ákvörðunina.';
            Editable = false;
        }
        field(11; "Confirmed At"; DateTime)
        {
            Caption = 'Confirmed At', Comment = 'is-IS=Staðfest þann';
            ToolTip = 'Specifies when the decision was made.', Comment = 'is-IS=Tilgreinir hvenær ákvörðunin var tekin.';
            Editable = false;
        }
        field(12; "Result Text"; Text[250])
        {
            Caption = 'Result', Comment = 'is-IS=Niðurstaða';
            ToolTip = 'Specifies the outcome or the reason a confirmation was refused.', Comment = 'is-IS=Tilgreinir niðurstöðuna eða ástæðu þess að staðfestingu var synjað.';
            Editable = false;
        }
        field(13; "Require Different Confirmer"; Boolean)
        {
            Caption = 'Require Different Confirmer', Comment = 'is-IS=Krefjast annars staðfestanda';
            ToolTip = 'Specifies that the person who prepared the change cannot confirm it (four eyes). Off by default.', Comment = 'is-IS=Tilgreinir að sá sem undirbjó breytinguna geti ekki staðfest hana (fjögur augu). Slökkt sjálfgefið.';
            Editable = false;
        }
        field(14; "Target Kind"; Enum "CSP Target Kind ori")
        {
            Caption = 'Target Kind', Comment = 'is-IS=Viðfangstegund';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(15; "Target Args"; Blob)
        {
            Caption = 'Target Arguments', Comment = 'is-IS=Viðfangsbreytur';
            DataClassification = CustomerContent;
        }
        field(16; "Result Kind"; Enum "CSP Result Kind ori")
        {
            Access = Internal;
            Caption = 'Result Kind', Comment = 'is-IS=Tegund niðurstöðu';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(17; "Result Args"; Blob)
        {
            Access = Internal;
            Caption = 'Result Arguments', Comment = 'is-IS=Breytur niðurstöðu';
            DataClassification = CustomerContent;
        }
        field(20; "Users Before Total"; Integer)
        {
            Caption = 'Users Before Total', Comment = 'is-IS=Notendur alls fyrir';
            ToolTip = 'Specifies the last Microsoft 365 wizard attempt: users before total. A count of -1 means unavailable.', Comment = 'is-IS=Tilgreinir síðustu tilraun með Microsoft 365 leiðarvísinum: notendur alls fyrir. Fjöldinn -1 merkir að upplýsingar vanti.';
            Editable = false;
            InitValue = -1;
        }
        field(21; "Users Before Enabled"; Integer)
        {
            Caption = 'Users Before Enabled', Comment = 'is-IS=Virkir notendur fyrir';
            ToolTip = 'Specifies the last Microsoft 365 wizard attempt: users before enabled. A count of -1 means unavailable.', Comment = 'is-IS=Tilgreinir síðustu tilraun með Microsoft 365 leiðarvísinum: virkir notendur fyrir. Fjöldinn -1 merkir að upplýsingar vanti.';
            Editable = false;
            InitValue = -1;
        }
        field(22; "Users After Total"; Integer)
        {
            Caption = 'Users After Total', Comment = 'is-IS=Notendur alls eftir';
            ToolTip = 'Specifies the last Microsoft 365 wizard attempt: users after total. A count of -1 means unavailable.', Comment = 'is-IS=Tilgreinir síðustu tilraun með Microsoft 365 leiðarvísinum: notendur alls eftir. Fjöldinn -1 merkir að upplýsingar vanti.';
            Editable = false;
            InitValue = -1;
        }
        field(23; "Users After Enabled"; Integer)
        {
            Caption = 'Users After Enabled', Comment = 'is-IS=Virkir notendur eftir';
            ToolTip = 'Specifies the last Microsoft 365 wizard attempt: users after enabled. A count of -1 means unavailable.', Comment = 'is-IS=Tilgreinir síðustu tilraun með Microsoft 365 leiðarvísinum: virkir notendur eftir. Fjöldinn -1 merkir að upplýsingar vanti.';
            Editable = false;
            InitValue = -1;
        }
        field(24; "Last Apply By"; Code[50])
        {
            Caption = 'Last Apply By', Comment = 'is-IS=Síðast framkvæmt af';
            ToolTip = 'Specifies the last Microsoft 365 wizard attempt: last apply by. A count of -1 means unavailable.', Comment = 'is-IS=Tilgreinir síðustu tilraun með Microsoft 365 leiðarvísinum: síðast framkvæmt af. Fjöldinn -1 merkir að upplýsingar vanti.';
            Editable = false;
        }
        field(25; "Last Apply At"; DateTime)
        {
            Caption = 'Last Apply At', Comment = 'is-IS=Síðast framkvæmt þann';
            ToolTip = 'Specifies the last Microsoft 365 wizard attempt: last apply at. A count of -1 means unavailable.', Comment = 'is-IS=Tilgreinir síðustu tilraun með Microsoft 365 leiðarvísinum: síðast framkvæmt þann. Fjöldinn -1 merkir að upplýsingar vanti.';
            Editable = false;
        }
    }

    keys
    {
        key(PK; Id)
        {
            Clustered = true;
        }
        key(Status; Status, "Expires At")
        {
        }
    }

    /// <summary>Stores the JSON payload.</summary>
    /// <param name="Value">The payload.</param>
    procedure SetPayload(Value: JsonObject)
    var
        OutStr: OutStream;
        Text: Text;
    begin
        Value.WriteTo(Text);
        Clear(Payload);
        Payload.CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Text);
    end;

    /// <summary>Reads the JSON payload.</summary>
    /// <returns>The payload, empty when none is stored.</returns>
    procedure GetPayload(): JsonObject
    var
        Result: JsonObject;
        InStr: InStream;
        Text: Text;
    begin
        CalcFields(Payload);
        if not Payload.HasValue() then
            exit(Result);
        Payload.CreateInStream(InStr, TextEncoding::UTF8);
        InStr.ReadText(Text);
        if Text <> '' then
            Result.ReadFrom(Text);
        exit(Result);
    end;

    /// <summary>Stores the target display arguments as a UTF-8 JSON array of strings.</summary>
    /// <param name="Values">The arguments, in the order of the target kind.</param>
    procedure SetTargetArgs(Values: List of [Text])
    var
        Args: JsonArray;
        OutStr: OutStream;
        Value: Text;
        Text: Text;
    begin
        foreach Value in Values do
            Args.Add(Value);
        Args.WriteTo(Text);
        Clear("Target Args");
        "Target Args".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(Text);
    end;

    /// <summary>
    /// The Target text in the language of this session. Legacy and free-text requests, and requests whose stored
    /// display data is missing or invalid, show the stored Target Summary. Writes nothing and never errors.
    /// </summary>
    /// <returns>The Target text.</returns>
    procedure GetTargetText(): Text
    var
        Rendered: Text;
    begin
        if "Target Kind" = "Target Kind"::" " then
            exit("Target Summary");
        if TryRenderTarget(Rendered) then
            exit(Rendered);
        exit("Target Summary");
    end;

    /// <summary>
    /// Sets the result to one of this app's own texts: the kind, its arguments and the Result Text in the language of this
    /// session. Does not modify the record in the database.
    /// </summary>
    /// <param name="Kind">The result kind.</param>
    /// <param name="Values">The arguments, in the order of the kind. Counts are in XML format.</param>
    /// <returns>The text, also the part that does not fit in Result Text.</returns>
    internal procedure SetResult(Kind: Enum "CSP Result Kind ori"; Values: List of [Text]) Result: Text
    var
        ResultText: Codeunit "CSP Result Text ori";
        Args: JsonArray;
        OutStr: OutStream;
        Value: Text;
        ArgsJson: Text;
    begin
        ResultText.Render(Kind, Values, "Expires At", Result);
        "Result Text" := CopyStr(Result, 1, MaxStrLen("Result Text"));
        "Result Kind" := Kind;
        Clear("Result Args");
        if Values.Count() = 0 then
            exit;
        foreach Value in Values do
            Args.Add(Value);
        Args.WriteTo(ArgsJson);
        "Result Args".CreateOutStream(OutStr, TextEncoding::UTF8);
        OutStr.WriteText(ArgsJson);
    end;

    /// <summary>
    /// Sets the result to a text that Business Central or a provider returned. It is shown as it was received. Does not
    /// modify the record in the database.
    /// </summary>
    /// <param name="ReceivedText">The text.</param>
    internal procedure SetReceivedResult(ReceivedText: Text)
    begin
        "Result Text" := CopyStr(ReceivedText, 1, MaxStrLen("Result Text"));
        "Result Kind" := "Result Kind"::Received;
        Clear("Result Args");
    end;

    /// <summary>
    /// The Result text in the language of this session. A text from Business Central or a provider, an unknown text from an
    /// earlier version, and a result whose stored arguments are missing or invalid show the stored Result Text. Writes
    /// nothing and never errors.
    /// </summary>
    /// <returns>The Result text.</returns>
    internal procedure GetResultText(): Text
    var
        ResultText: Codeunit "CSP Result Text ori";
        Kind: Enum "CSP Result Kind ori";
        Args: List of [Text];
        Rendered: Text;
    begin
        Kind := "Result Kind";
        if Kind = Kind::" " then begin
            if not ResultText.Recognize(Type, Status, "Result Text", Kind, Args) then
                exit("Result Text");
        end else
            if ResultText.GetArgumentCount(Kind) > 0 then
                if not TryReadResultArgs(Args) then
                    exit("Result Text");
        if ResultText.Render(Kind, Args, "Expires At", Rendered) then
            exit(Rendered);
        exit("Result Text");
    end;

    [TryFunction]
    local procedure TryReadResultArgs(var Values: List of [Text])
    var
        Args: JsonArray;
        Token: JsonToken;
        InStr: InStream;
        Text: Text;
        Json: Text;
    begin
        CalcFields("Result Args");
        if not "Result Args".HasValue() then
            Error('');
        "Result Args".CreateInStream(InStr, TextEncoding::UTF8);
        InStr.ReadText(Text);
        if not Args.ReadFrom(Text) then
            Error('');
        foreach Token in Args do begin
            if not Token.IsValue() then
                Error('');
            Token.WriteTo(Json);
            if not Json.StartsWith('"') then
                Error('');
            Values.Add(Token.AsValue().AsText());
        end;
    end;

    [TryFunction]
    local procedure TryRenderTarget(var Result: Text)
    var
        TargetText: Codeunit "CSP Target Text ori";
        InStr: InStream;
        Text: Text;
        Rendered: Text;
    begin
        CalcFields("Target Args");
        if not "Target Args".HasValue() then
            Error('');
        "Target Args".CreateInStream(InStr, TextEncoding::UTF8);
        InStr.ReadText(Text);
        if not TargetText.TryRender("Target Kind", Text, Rendered) then
            Error('');
        Result := Rendered;
    end;
}

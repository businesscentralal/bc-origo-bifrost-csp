namespace Origo.Bifrost.CSP;

/// <summary>
/// Shared rules of the maintenance change types: the optional <c>validFrom</c> window and reading Boolean payload
/// properties. A maintenance request is never applied automatically; with <c>validFrom</c> it is a reminder that the
/// approver can apply only from that time until the request expires.
/// </summary>
codeunit 73741127 "CSP Maintenance Helper ori"
{
    Access = Internal;

    var
        BadBoolErr: Label 'The property %1 must be true or false.', Comment = '%1 = the property name, is-IS=Eigindin %1 verður að vera true eða false.';
        BadValidFromErr: Label 'The property validFrom must be a date and time, for example 2026-12-24T08:00:00Z.', Comment = 'is-IS=Eigindin validFrom verður að vera dagsetning og tími, til dæmis 2026-12-24T08:00:00Z.';
        ValidFromTooLateErr: Label 'validFrom must be before the request expires, within %1 hours from now.', Comment = '%1 = the hours, is-IS=validFrom verður að vera áður en beiðnin rennur út, innan %1 klukkustunda frá núna.';
        NotYetErr: Label 'This maintenance request can be applied from %1. Apply it again in that window.', Comment = '%1 = the time, is-IS=Þessa viðhaldsbeiðni má framkvæma frá %1. Framkvæmdu hana aftur á þeim tíma.';
        NotConfirmedErr: Label 'The change was not applied: the confirmation text did not match.', Comment = 'is-IS=Breytingin var ekki framkvæmd: staðfestingartextinn passaði ekki.';
        HighRiskInstructionLbl: Label 'This change cannot be reversed. After Apply the next retention policy run deletes the expired records counted in the preview. Type %1 to confirm.', Comment = '%1 = the text to type, is-IS=Ekki er hægt að snúa þessari breytingu til baka. Eftir Framkvæma eyðir næsta keyrsla varðveislustefnunnar útrunnu færslunum sem taldar eru í forskoðuninni. Sláðu inn %1 til að staðfesta.';
        WindowLbl: Label 'Apply window starts', Comment = 'is-IS=Framkvæmdagluggi hefst';

    /// <summary>Reads an optional Boolean property.</summary>
    /// <param name="Payload">The payload.</param>
    /// <param name="PropertyName">The property.</param>
    /// <param name="Value">Returns the value when present.</param>
    /// <returns>True when the property is present.</returns>
    procedure TryGetBool(Payload: JsonObject; PropertyName: Text; var Value: Boolean): Boolean
    var
        Token: JsonToken;
    begin
        if not Payload.Get(PropertyName, Token) then
            exit(false);
        if not Token.IsValue() then
            Error(BadBoolErr, PropertyName);
        if Token.AsValue().IsNull() then
            exit(false);
        case LowerCase(Token.AsValue().AsText()) of
            'true':
                Value := true;
            'false':
                Value := false;
            else
                Error(BadBoolErr, PropertyName);
        end;
        exit(true);
    end;

    /// <summary>Reads the optional <c>validFrom</c> property.</summary>
    /// <param name="Payload">The payload.</param>
    /// <returns>The time, or 0DT when the request has no window.</returns>
    procedure GetValidFrom(Payload: JsonObject): DateTime
    var
        Helper: Codeunit "CSP User Helper ori";
        Token: JsonToken;
        Value: DateTime;
    begin
        if Helper.GetText(Payload, 'validFrom', false) = '' then
            exit(0DT);
        Payload.Get('validFrom', Token);
        if not TryReadDateTime(Token, Value) then
            Error(BadValidFromErr);
        exit(Value);
    end;

    /// <summary>Checks at prepare and dry-run time that <c>validFrom</c> is well formed and inside the expiry window.</summary>
    /// <param name="Request">The request.</param>
    procedure ValidateWindow(var Request: Record "CSP Change Request ori")
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
        ValidFrom: DateTime;
        Latest: DateTime;
    begin
        ValidFrom := GetValidFrom(Request.GetPayload());
        if ValidFrom = 0DT then
            exit;
        Latest := Request."Expires At";
        if Latest = 0DT then
            Latest := CurrentDateTime() + Mgt.GetExpiryMinutes(Request.Type) * 60000;
        if ValidFrom >= Latest then
            Error(ValidFromTooLateErr, Mgt.GetExpiryMinutes(Request.Type) div 60);
    end;

    /// <summary>Refuses an apply before the request's <c>validFrom</c> time. The request stays open.</summary>
    /// <param name="Request">The request.</param>
    procedure CheckWindow(var Request: Record "CSP Change Request ori")
    var
        ValidFrom: DateTime;
    begin
        ValidFrom := GetValidFrom(Request.GetPayload());
        if (ValidFrom <> 0DT) and (CurrentDateTime() < ValidFrom) then
            Error(NotYetErr, ValidFrom);
    end;

    /// <summary>Adds the apply window line when the request has one.</summary>
    /// <param name="Request">The request.</param>
    /// <param name="Lines">The lines.</param>
    procedure DescribeWindow(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        ValidFrom: DateTime;
    begin
        ValidFrom := GetValidFrom(Request.GetPayload());
        if ValidFrom <> 0DT then
            Lines.AddLine(WindowLbl, '', Format(ValidFrom, 0, 9), false);
    end;

    /// <summary>
    /// Asks for the typed confirmation of a high-risk change before Apply on a page. Returns true at once for a change
    /// that is not high risk. Raises an error when the typed text does not match, so nothing is applied.
    /// </summary>
    /// <param name="Request">The request about to be applied.</param>
    procedure ConfirmHighRisk(var Request: Record "CSP Change Request ori")
    var
        RetentionApplier: Codeunit "CSP Retention Applier ori";
        TypedConfirm: Page "CSP Typed Confirm ori";
        Expected: Text;
    begin
        if Request.Type <> Request.Type::RetentionPolicy then
            exit;
        if not RetentionApplier.IsHighRisk(Request) then
            exit;
        Expected := RetentionApplier.GetConfirmationText(Request);
        // No count here: counting writes, and the dialog must open before any write in the transaction.
        TypedConfirm.SetInstruction(StrSubstNo(HighRiskInstructionLbl, Expected));
        if TypedConfirm.RunModal() <> Action::OK then
            Error(NotConfirmedErr);
        if DelChr(TypedConfirm.GetTypedText(), '<>', ' ') <> Expected then
            Error(NotConfirmedErr);
    end;

    [TryFunction]
    local procedure TryReadDateTime(Token: JsonToken; var Value: DateTime)
    begin
        Value := Token.AsValue().AsDateTime();
    end;
}

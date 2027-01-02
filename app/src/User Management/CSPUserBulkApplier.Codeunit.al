namespace Origo.Bifrost.CSP;

using System.Security.Encryption;

/// <summary>
/// Applies several user changes in one request. Payload: <c>steps</c>, an array of objects with <c>changeType</c>
/// (UserState, UserSettings, UserCopy or AccessControl) and <c>payload</c> (that type's payload).
/// A step that is no longer valid when the request is confirmed is skipped and recorded as Failed in the step table;
/// the other steps are applied.
/// </summary>
codeunit 73741141 "CSP User Bulk Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        NoStepsErr: Label 'The payload must contain a steps array with 1 to %1 steps.', Comment = '%1 = the maximum number of steps, is-IS=Gögnin verða að innihalda steps lista með 1 til %1 skrefum.';
        BadStepErr: Label 'Step %1 is not valid: %2', Comment = '%1 = step number, %2 = reason, is-IS=Skref %1 er ekki gilt: %2';
        BadTypeErr: Label 'The change type %1 cannot be used in a bulk request.', Comment = '%1 = the change type, is-IS=Ekki er hægt að nota breytingartegundina %1 í magnbeiðni.';
        StepObjectErr: Label 'The step must be a JSON object with changeType and payload.', Comment = 'is-IS=Skrefið verður að vera JSON-hlutur með changeType og payload.';
        StepPayloadErr: Label 'The step must contain payload, a JSON object.', Comment = 'is-IS=Skrefið verður að innihalda payload, sem er JSON-hlutur.';
        NoneValidErr: Label 'None of the steps can be applied.', Comment = 'is-IS=Ekkert skrefanna er framkvæmanlegt.';
        StepLbl: Label 'Step %1: %2', Comment = '%1 = step number, %2 = change type, is-IS=Skref %1: %2';
        WillApplyLbl: Label 'Will be applied', Comment = 'is-IS=Verður framkvæmt';
        WillSkipLbl: Label 'Will be skipped', Comment = 'is-IS=Verður sleppt';
        OkTxt: Label 'Applied', Comment = 'is-IS=Framkvæmt';

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        TempStepRequest: Record "CSP Change Request ori" temporary;
        Steps: JsonArray;
        Index: Integer;
        ValidCount: Integer;
        Privileged: Boolean;
        StepError: Text;
    begin
        Steps := GetSteps(Request);
        for Index := 1 to Steps.Count() do begin
            if not TryLoadStep(Steps, Index, TempStepRequest) then
                Error(BadStepErr, Index, GetLastErrorText());
            if TryValidateStep(TempStepRequest) then
                ValidCount += 1
            else begin
                StepError := GetLastErrorText();
                // A SUPER or SECURITY step that fails (for example without consent) refuses the whole request.
                if TryIsPrivilegedStep(TempStepRequest, Privileged) and Privileged then
                    Error(BadStepErr, Index, StepError);
            end;
        end;
        if ValidCount = 0 then
            Error(NoneValidErr);
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        TempStepRequest: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        Steps: JsonArray;
        Index: Integer;
    begin
        Steps := GetSteps(Request);
        for Index := 1 to Steps.Count() do
            if TryLoadStep(Steps, Index, TempStepRequest) then begin
                Applier := TempStepRequest.Type;
                Applier.CheckConfirmer(TempStepRequest);
            end;
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        TempStepRequest: Record "CSP Change Request ori" temporary;
        CryptographyManagement: Codeunit "Cryptography Management";
        Helper: Codeunit "CSP User Helper ori";
        Steps: JsonArray;
        Identities: JsonArray;
        Identity: JsonObject;
        Payload: JsonObject;
        TypeNames: List of [Text];
        TypeOrdinals: List of [Integer];
        Index: Integer;
        Combined: Text;
    begin
        Steps := GetSteps(Request);
        TypeNames := Enum::"CSP Change Type ori".Names();
        TypeOrdinals := Enum::"CSP Change Type ori".Ordinals();
        for Index := 1 to Steps.Count() do
            if TryLoadStep(Steps, Index, TempStepRequest) then begin
                // Preserve step order and boundaries without localized display text.
                Clear(Identity);
                Identity.Add('changeType', TypeNames.Get(TypeOrdinals.IndexOf(TempStepRequest.Type.AsInteger())));
                Payload := TempStepRequest.GetPayload();
                Identity.Add('userSecurityId', Helper.GetText(Payload, 'userSecurityId'));
                Identities.Add(Identity);
            end;
        Identities.WriteTo(Combined);
        exit(CopyStr(CryptographyManagement.GenerateHash(Combined, 2), 1, 250));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        TempStepRequest: Record "CSP Change Request ori" temporary;
        Steps: JsonArray;
        Index: Integer;
        begin
        Steps := GetSteps(Request);
        for Index := 1 to Steps.Count() do
            if TryLoadStep(Steps, Index, TempStepRequest) then
                DescribeStep(Index, TempStepRequest, Lines);
    end;

    local procedure DescribeStep(Index: Integer; var TempStepRequest: Record "CSP Change Request ori" temporary; var Lines: Record "CSP Change Line ori" temporary)
    var
        TempStepLines: Record "CSP Change Line ori" temporary;
        Applier: Interface "CSP Change Applier ori";
    begin
        if not TryValidateStep(TempStepRequest) then begin
            Lines.AddLine(StrSubstNo(StepLbl, Index, Format(TempStepRequest.Type)), GetLastErrorText(), WillSkipLbl, true);
            exit;
        end;
        Lines.AddLine(StrSubstNo(StepLbl, Index, Format(TempStepRequest.Type)), '', WillApplyLbl, false);
        Applier := TempStepRequest.Type;
        Applier.Describe(TempStepRequest, TempStepLines);
        if TempStepLines.FindSet() then
            repeat
                Lines.AddLine(TempStepLines.Description, TempStepLines.Before, TempStepLines.After, TempStepLines.Warning);
            until TempStepLines.Next() = 0;
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Step: Record "CSP Change Step ori";
        TempStepRequest: Record "CSP Change Request ori" temporary;
        Applier: Interface "CSP Change Applier ori";
        Steps: JsonArray;
        ResultArgs: List of [Text];
        Index: Integer;
        Applied: Integer;
        Failed: Integer;
    begin
        Steps := GetSteps(Request);
        for Index := 1 to Steps.Count() do begin
            Step.Init();
            Step."Request Id" := Request.Id;
            Step."Step No." := Index;
            if not TryLoadStep(Steps, Index, TempStepRequest) then begin
                Step.Status := Step.Status::Failed;
                Step."Result Text" := CopyStr(GetLastErrorText(), 1, MaxStrLen(Step."Result Text"));
                Failed += 1;
            end else begin
                Step."Change Type" := CopyStr(Format(TempStepRequest.Type), 1, MaxStrLen(Step."Change Type"));
                Step.Target := TempStepRequest."Target Summary";
                if TryValidateStep(TempStepRequest) then begin
                    Applier := TempStepRequest.Type;
                    Applier.Apply(TempStepRequest);
                    Step.Status := Step.Status::Applied;
                    Step."Result Text" := OkTxt;
                    Applied += 1;
                end else begin
                    Step.Status := Step.Status::Failed;
                    Step."Result Text" := CopyStr(GetLastErrorText(), 1, MaxStrLen(Step."Result Text"));
                    Failed += 1;
                end;
            end;
            Step.Insert();
        end;
        ResultArgs.Add(Format(Applied, 0, 9));
        ResultArgs.Add(Format(Steps.Count(), 0, 9));
        ResultArgs.Add(Format(Failed, 0, 9));
        Request.SetResult("CSP Result Kind ori"::BulkSummary, ResultArgs);
        Request.Modify();
    end;

    /// <summary>The largest number of steps in one bulk request.</summary>
    /// <returns>The maximum.</returns>
    procedure GetMaxSteps(): Integer
    begin
        exit(50);
    end;

    local procedure GetSteps(var Request: Record "CSP Change Request ori"): JsonArray
    var
        Token: JsonToken;
        Payload: JsonObject;
    begin
        Payload := Request.GetPayload();
        if Payload.Get('steps', Token) then
            if Token.IsArray() then
                if (Token.AsArray().Count() >= 1) and (Token.AsArray().Count() <= GetMaxSteps()) then
                    exit(Token.AsArray());
        Error(NoStepsErr, GetMaxSteps());
    end;

    [TryFunction]
    local procedure TryLoadStep(Steps: JsonArray; Index: Integer; var TempStepRequest: Record "CSP Change Request ori" temporary)
    var
        Helper: Codeunit "CSP User Helper ori";
        Token: JsonToken;
        PayloadToken: JsonToken;
        StepObject: JsonObject;
        ChangeType: Enum "CSP Change Type ori";
        TypeName: Text;
        TypeNames: List of [Text];
        TypeOrdinals: List of [Integer];
        TypeIndex: Integer;
    begin
        Steps.Get(Index - 1, Token);
        if not Token.IsObject() then
            Error(StepObjectErr);
        StepObject := Token.AsObject();
        TypeName := Helper.GetText(StepObject, 'changeType');
        // Use the same canonical names as the approval check; captions and ordinals must not bypass D3.
        TypeNames := ChangeType.Names();
        TypeIndex := TypeNames.IndexOf(TypeName);
        if TypeIndex = 0 then
            Error(BadTypeErr, TypeName);
        TypeOrdinals := ChangeType.Ordinals();
        ChangeType := Enum::"CSP Change Type ori".FromInteger(TypeOrdinals.Get(TypeIndex));
        if ChangeType = ChangeType::UserBulk then
            Error(BadTypeErr, TypeName);
        if not StepObject.Get('payload', PayloadToken) or not PayloadToken.IsObject() then
            Error(StepPayloadErr);
        TempStepRequest.Reset();
        TempStepRequest.DeleteAll();
        TempStepRequest.Init();
        TempStepRequest.Id := CreateGuid();
        TempStepRequest.Type := ChangeType;
        TempStepRequest."Target Summary" := CopyStr(Format(ChangeType) + ' ' + Helper.GetText(PayloadToken.AsObject(), 'userSecurityId'), 1, MaxStrLen(TempStepRequest."Target Summary"));
        TempStepRequest.SetPayload(PayloadToken.AsObject());
        TempStepRequest.Insert();
    end;

    [TryFunction]
    local procedure TryIsPrivilegedStep(var TempStepRequest: Record "CSP Change Request ori" temporary; var Privileged: Boolean)
    var
        CopyApplier: Codeunit "CSP User Copy Applier ori";
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Payload: JsonObject;
    begin
        Privileged := false;
        case TempStepRequest.Type of
            TempStepRequest.Type::AccessControl:
                begin
                    Payload := TempStepRequest.GetPayload();
                    Privileged := ElevationMgt.IsPrivilegedRole(GetPayloadText(Payload, 'roleId')) and (GetPayloadText(Payload, 'action') = 'Add');
                end;
            TempStepRequest.Type::UserCopy:
                Privileged := CopyApplier.GrantsPrivileged(TempStepRequest);
        end;
    end;

    local procedure GetPayloadText(Payload: JsonObject; PropertyName: Text): Text
    var
        Helper: Codeunit "CSP User Helper ori";
    begin
        exit(Helper.GetText(Payload, PropertyName, false));
    end;

    [TryFunction]
    local procedure TryValidateStep(var TempStepRequest: Record "CSP Change Request ori" temporary)
    var
        Applier: Interface "CSP Change Applier ori";
    begin
        Applier := TempStepRequest.Type;
        Applier.Validate(TempStepRequest);
    end;
}

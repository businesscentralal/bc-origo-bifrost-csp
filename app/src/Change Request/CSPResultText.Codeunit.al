namespace Origo.Bifrost.CSP;

/// <summary>
/// Renders the Result text of a change request from a language-neutral kind and its string arguments, in the language of
/// the calling session, and recognises the texts that 28.0.0 and 28.0.1 stored without a kind. Reads no table and writes
/// nothing. Used by the change request table, for every place that writes or shows a result.
/// </summary>
codeunit 73741133 "CSP Result Text ori"
{
    Access = Internal;

    var
        AppliedTxt: Label 'The change was applied.', Comment = 'is-IS=Breytingin var framkvæmd.';
        RejectedTxt: Label 'The request was rejected.', Comment = 'is-IS=Beiðninni var hafnað.';
        CancelledTxt: Label 'The request was cancelled. Nothing was applied.', Comment = 'is-IS=Beiðnin var afturkölluð. Engu var beitt.';
        ExpiredTxt: Label 'The request expired at %1.', Comment = '%1 = the expiry time, is-IS=Beiðnin rann út %1.';
        ChangedTxt: Label 'The state changed after the request was prepared. Prepare a new request.', Comment = 'is-IS=Ástandið breyttist eftir að beiðnin var undirbúin. Undirbúðu nýja beiðni.';
        ValidatedTxt: Label 'The dry-run passed with %1 lines and %2 warnings. Nothing was applied.', Comment = '%1 = the number of lines, %2 = the number of warnings, is-IS=Prufukeyrslan tókst með %1 línum og %2 viðvörunum. Engu var beitt.';
        BulkSummaryTxt: Label '%1 of %2 steps applied, %3 failed.', Comment = '%1 = applied, %2 = total, %3 = failed, is-IS=%1 af %2 skrefum framkvæmd, %3 mistókust.';
        M365ExpiredTxt: Label 'The request expired at %1. Users may have changed; stage a new request.', Comment = '%1 = expiry, is-IS=Beiðnin rann út %1. Notendur gætu hafa breyst; undirbúðu nýja beiðni.';
        M365BeforeErrorTxt: Label 'User counts could not be read (%1); the wizard was not opened.', Comment = '%1 = error, is-IS=Ekki tókst að lesa fjölda notenda (%1); leiðarvísirinn var ekki opnaður.';
        M365WizardErrorTxt: Label 'The update wizard stopped: %1. Changes made before the error are not rolled back; apply again or cancel.', Comment = '%1 = error, is-IS=Uppfærsluleiðarvísirinn stöðvaðist: %1. Breytingum fyrir villuna er ekki snúið við; reyndu aftur eða afturkallaðu.';
        M365AfterErrorTxt: Label 'The wizard closed but user counts could not be read (%1). Changes made in the wizard are not rolled back; check users, then apply again or cancel.', Comment = '%1 = error, is-IS=Leiðarvísinum var lokað en ekki tókst að lesa fjölda notenda (%1). Breytingum er ekki snúið við; athugaðu notendur og reyndu aftur eða afturkallaðu.';
        M365NoChangeTxt: Label 'No change in user counts was detected; apply again or cancel.', Comment = 'is-IS=Engin breyting á fjölda notenda fannst; reyndu aftur eða afturkallaðu.';
        M365AppliedTxt: Label 'The Microsoft 365 wizard completed and user counts changed.', Comment = 'is-IS=Microsoft 365 leiðarvísinum lauk og fjöldi notenda breyttist.';
        // The texts exactly as 28.0.0 and 28.0.1 stored them. They only recognise old rows and are never shown.
        // Do not change them when a label above changes.
        ReleasedAppliedEnTok: Label 'The change was applied.', Locked = true;
        ReleasedAppliedIsTok: Label 'Breytingin var framkvæmd.', Locked = true;
        ReleasedRejectedEnTok: Label 'The request was rejected.', Locked = true;
        ReleasedRejectedIsTok: Label 'Beiðninni var hafnað.', Locked = true;
        ReleasedCancelledEnTok: Label 'The request was cancelled. Nothing was applied.', Locked = true;
        ReleasedCancelledIsTok: Label 'Beiðnin var afturkölluð. Engu var beitt.', Locked = true;
        ReleasedExpiredEnTok: Label 'The request expired at %1.', Locked = true;
        ReleasedExpiredIsTok: Label 'Beiðnin rann út %1.', Locked = true;
        ReleasedChangedEnTok: Label 'The state changed after the request was prepared. Prepare a new request.', Locked = true;
        ReleasedChangedIsTok: Label 'Ástandið breyttist eftir að beiðnin var undirbúin. Undirbúðu nýja beiðni.', Locked = true;
        ReleasedValidatedEnTok: Label 'The dry-run passed with %1 lines and %2 warnings. Nothing was applied.', Locked = true;
        ReleasedValidatedIsTok: Label 'Prufukeyrslan tókst með %1 línum og %2 viðvörunum. Engu var beitt.', Locked = true;
        ReleasedBulkSummaryEnTok: Label '%1 of %2 steps applied, %3 failed.', Locked = true;
        ReleasedBulkSummaryIsTok: Label '%1 af %2 skrefum framkvæmd, %3 mistókust.', Locked = true;
        ReleasedM365ExpiredEnTok: Label 'The request expired at %1. Users may have changed; stage a new request.', Locked = true;
        ReleasedM365ExpiredIsTok: Label 'Beiðnin rann út %1. Notendur gætu hafa breyst; undirbúðu nýja beiðni.', Locked = true;
        ReleasedM365BeforeErrorEnTok: Label 'User counts could not be read (%1); the wizard was not opened.', Locked = true;
        ReleasedM365BeforeErrorIsTok: Label 'Ekki tókst að lesa fjölda notenda (%1); leiðarvísirinn var ekki opnaður.', Locked = true;
        ReleasedM365WizardErrorEnTok: Label 'The update wizard stopped: %1. Changes made before the error are not rolled back; apply again or cancel.', Locked = true;
        ReleasedM365WizardErrorIsTok: Label 'Uppfærsluleiðarvísirinn stöðvaðist: %1. Breytingum fyrir villuna er ekki snúið við; reyndu aftur eða afturkallaðu.', Locked = true;
        ReleasedM365AfterErrorEnTok: Label 'The wizard closed but user counts could not be read (%1). Changes made in the wizard are not rolled back; check users, then apply again or cancel.', Locked = true;
        ReleasedM365AfterErrorIsTok: Label 'Leiðarvísinum var lokað en ekki tókst að lesa fjölda notenda (%1). Breytingum er ekki snúið við; athugaðu notendur og reyndu aftur eða afturkallaðu.', Locked = true;
        ReleasedM365NoChangeEnTok: Label 'No change in user counts was detected; apply again or cancel.', Locked = true;
        ReleasedM365NoChangeIsTok: Label 'Engin breyting á fjölda notenda fannst; reyndu aftur eða afturkallaðu.', Locked = true;
        ReleasedM365AppliedEnTok: Label 'The Microsoft 365 wizard completed and user counts changed.', Locked = true;
        ReleasedM365AppliedIsTok: Label 'Microsoft 365 leiðarvísinum lauk og fjöldi notenda breyttist.', Locked = true;

    /// <summary>Returns how many arguments a kind has.</summary>
    /// <param name="Kind">The result kind.</param>
    /// <returns>The number of arguments.</returns>
    procedure GetArgumentCount(Kind: Enum "CSP Result Kind ori"): Integer
    begin
        case Kind of
            Kind::M365BeforeError, Kind::M365WizardError, Kind::M365AfterError:
                exit(1);
            Kind::Validated:
                exit(2);
            Kind::BulkSummary:
                exit(3);
        end;
        exit(0);
    end;

    /// <summary>Renders a result in the language of this session. Never writes and never raises an error.</summary>
    /// <param name="Kind">The result kind.</param>
    /// <param name="Args">The arguments, in the order of the kind. Counts are in XML format.</param>
    /// <param name="ExpiresAt">When the request expires.</param>
    /// <param name="Result">Returns the text.</param>
    /// <returns>False for a blank, received or unknown kind, a wrong argument count or a count that is not a number.</returns>
    procedure Render(Kind: Enum "CSP Result Kind ori"; Args: List of [Text]; ExpiresAt: DateTime; var Result: Text): Boolean
    var
        Counts: List of [Integer];
    begin
        if Args.Count() <> GetArgumentCount(Kind) then
            exit(false);
        case Kind of
            Kind::Applied:
                Result := AppliedTxt;
            Kind::Rejected:
                Result := RejectedTxt;
            Kind::Cancelled:
                Result := CancelledTxt;
            Kind::Expired:
                Result := StrSubstNo(ExpiredTxt, ExpiresAt);
            Kind::Changed:
                Result := ChangedTxt;
            Kind::Validated:
                begin
                    if not ReadCounts(Args, Counts) then
                        exit(false);
                    Result := StrSubstNo(ValidatedTxt, Counts.Get(1), Counts.Get(2));
                end;
            Kind::BulkSummary:
                begin
                    if not ReadCounts(Args, Counts) then
                        exit(false);
                    Result := StrSubstNo(BulkSummaryTxt, Counts.Get(1), Counts.Get(2), Counts.Get(3));
                end;
            Kind::M365Expired:
                Result := StrSubstNo(M365ExpiredTxt, ExpiresAt);
            Kind::M365BeforeError:
                Result := StrSubstNo(M365BeforeErrorTxt, Args.Get(1));
            Kind::M365WizardError:
                Result := StrSubstNo(M365WizardErrorTxt, Args.Get(1));
            Kind::M365AfterError:
                Result := StrSubstNo(M365AfterErrorTxt, Args.Get(1));
            Kind::M365NoChange:
                Result := M365NoChangeTxt;
            Kind::M365Applied:
                Result := M365AppliedTxt;
            else
                exit(false);
        end;
        exit(true);
    end;

    /// <summary>
    /// Finds the kind and the arguments of a text that 28.0.0 or 28.0.1 stored. The whole text must match, in English or
    /// Icelandic, and only a text that a request of this type and status can have is recognised.
    /// </summary>
    /// <param name="ChangeType">The type of the request.</param>
    /// <param name="Status">The status of the request.</param>
    /// <param name="StoredText">The stored Result Text.</param>
    /// <param name="Kind">Returns the kind.</param>
    /// <param name="Args">Returns the arguments.</param>
    /// <returns>True when the text is one of this app's own texts.</returns>
    procedure Recognize(ChangeType: Enum "CSP Change Type ori"; Status: Enum "CSP Request Status ori"; StoredText: Text; var Kind: Enum "CSP Result Kind ori"; var Args: List of [Text]): Boolean
    begin
        Clear(Args);
        if StoredText = '' then
            exit(false);
        case Status of
            Status::Applied:
                case true of
                    Matches(StoredText, ReleasedAppliedEnTok, ReleasedAppliedIsTok, Args):
                        Kind := Kind::Applied;
                    (ChangeType = ChangeType::UserBulk) and Matches(StoredText, ReleasedBulkSummaryEnTok, ReleasedBulkSummaryIsTok, Args):
                        begin
                            Kind := Kind::BulkSummary;
                            exit(NormalizeCounts(Args));
                        end;
                    (ChangeType = ChangeType::UserSyncM365) and Matches(StoredText, ReleasedM365AppliedEnTok, ReleasedM365AppliedIsTok, Args):
                        Kind := Kind::M365Applied;
                    else
                        exit(false);
                end;
            Status::Rejected:
                begin
                    Kind := Kind::Rejected;
                    exit(Matches(StoredText, ReleasedRejectedEnTok, ReleasedRejectedIsTok, Args));
                end;
            Status::Cancelled:
                begin
                    Kind := Kind::Cancelled;
                    exit(Matches(StoredText, ReleasedCancelledEnTok, ReleasedCancelledIsTok, Args));
                end;
            Status::Failed:
                begin
                    Kind := Kind::Changed;
                    exit(Matches(StoredText, ReleasedChangedEnTok, ReleasedChangedIsTok, Args));
                end;
            Status::Validated:
                begin
                    Kind := Kind::Validated;
                    exit(Matches(StoredText, ReleasedValidatedEnTok, ReleasedValidatedIsTok, Args) and NormalizeCounts(Args));
                end;
            Status::Expired:
                exit(RecognizeExpired(ChangeType, StoredText, Kind, Args));
            Status::Pending:
                exit((ChangeType = ChangeType::UserSyncM365) and RecognizeWizardAttempt(StoredText, Kind, Args));
            else
                exit(false);
        end;
        exit(true);
    end;

    local procedure RecognizeExpired(ChangeType: Enum "CSP Change Type ori"; StoredText: Text; var Kind: Enum "CSP Result Kind ori"; var Args: List of [Text]): Boolean
    var
        TimeText: Text;
    begin
        // The Microsoft 365 text starts like the general one, so it is tried first.
        case true of
            (ChangeType = ChangeType::UserSyncM365) and Matches(StoredText, ReleasedM365ExpiredEnTok, ReleasedM365ExpiredIsTok, Args):
                Kind := Kind::M365Expired;
            Matches(StoredText, ReleasedExpiredEnTok, ReleasedExpiredIsTok, Args):
                Kind := Kind::Expired;
            else
                exit(false);
        end;
        // The stored time is in the regional format of the person who acted; the time shown comes from Expires At.
        TimeText := Args.Get(1);
        Clear(Args);
        exit((StrLen(TimeText) <= 40) and (DelChr(TimeText, '=', '0123456789') <> TimeText));
    end;

    local procedure RecognizeWizardAttempt(StoredText: Text; var Kind: Enum "CSP Result Kind ori"; var Args: List of [Text]): Boolean
    begin
        case true of
            Matches(StoredText, ReleasedM365NoChangeEnTok, ReleasedM365NoChangeIsTok, Args):
                Kind := Kind::M365NoChange;
            Matches(StoredText, ReleasedM365BeforeErrorEnTok, ReleasedM365BeforeErrorIsTok, Args):
                Kind := Kind::M365BeforeError;
            Matches(StoredText, ReleasedM365WizardErrorEnTok, ReleasedM365WizardErrorIsTok, Args):
                Kind := Kind::M365WizardError;
            Matches(StoredText, ReleasedM365AfterErrorEnTok, ReleasedM365AfterErrorIsTok, Args):
                Kind := Kind::M365AfterError;
            else
                exit(false);
        end;
        exit(true);
    end;

    local procedure Matches(StoredText: Text; EnglishText: Text; IcelandicText: Text; var Args: List of [Text]): Boolean
    begin
        if MatchesOne(StoredText, EnglishText, Args) then
            exit(true);
        exit(MatchesOne(StoredText, IcelandicText, Args));
    end;

    /// <summary>Compares the whole text with a released text and returns what stands in the place of %1, %2 and %3.</summary>
    local procedure MatchesOne(StoredText: Text; ReleasedText: Text; var Args: List of [Text]): Boolean
    var
        Parts: List of [Text];
        Rest: Text;
        Part: Text;
        Index: Integer;
        Position: Integer;
    begin
        Clear(Args);
        Parts := ReleasedText.Split('%1', '%2', '%3');
        if Parts.Count() = 1 then
            exit(StoredText = ReleasedText);
        if not StoredText.StartsWith(Parts.Get(1)) then
            exit(false);
        Rest := CopyStr(StoredText, StrLen(Parts.Get(1)) + 1);
        for Index := 2 to Parts.Count() - 1 do begin
            Part := Parts.Get(Index);
            Position := Rest.IndexOf(Part);
            if Position = 0 then
                exit(false);
            Args.Add(CopyStr(Rest, 1, Position - 1));
            Rest := CopyStr(Rest, Position + StrLen(Part));
        end;
        Part := Parts.Get(Parts.Count());
        if not Rest.EndsWith(Part) then
            exit(false);
        Args.Add(CopyStr(Rest, 1, StrLen(Rest) - StrLen(Part)));
        exit(true);
    end;

    /// <summary>Counts are stored as the first person saw them, so a large one can hold a thousands separator.</summary>
    local procedure NormalizeCounts(var Args: List of [Text]): Boolean
    var
        Count: Text;
        Digits: Text;
        Index: Integer;
        Number: Integer;
    begin
        for Index := 1 to Args.Count() do begin
            Count := Args.Get(Index);
            Digits := DelChr(Count, '=', DelChr(Count, '=', '0123456789'));
            if not Evaluate(Number, Digits, 9) then
                exit(false);
            if (Count <> Digits) and not IsGrouped(Count, Digits) then
                exit(false);
            Args.Set(Index, Digits);
        end;
        exit(true);
    end;

    /// <summary>True when the count is digits in groups of three with one separator, for example 1.234 or 1,234.</summary>
    local procedure IsGrouped(Count: Text; Digits: Text): Boolean
    var
        Grouped: Text;
        Separator: Text;
        Index: Integer;
    begin
        Separator := CopyStr(DelChr(Count, '=', '0123456789'), 1, 1);
        for Index := 1 to StrLen(Digits) do begin
            if (Index > 1) and ((StrLen(Digits) - Index + 1) mod 3 = 0) then
                Grouped += Separator;
            Grouped += CopyStr(Digits, Index, 1);
        end;
        exit(Count = Grouped);
    end;

    local procedure ReadCounts(Args: List of [Text]; var Counts: List of [Integer]): Boolean
    var
        Arg: Text;
        Count: Integer;
    begin
        foreach Arg in Args do begin
            if not Evaluate(Count, Arg, 9) then
                exit(false);
            Counts.Add(Count);
        end;
        exit(true);
    end;
}

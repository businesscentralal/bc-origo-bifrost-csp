namespace Origo.Bifrost.CSP;

/// <summary>Applies staged M365 user updates only from the customer-side review pages.</summary>
codeunit 73741166 "CSP M365 Sync Applier ori" implements "CSP Change Applier ori"
{
    Access = Internal;
    var
        SaaSErr: Label 'Microsoft 365 user updates are available only in Business Central online.', Comment = 'is-IS=Uppfærsla notenda úr Microsoft 365 er aðeins í boði í Business Central á netinu.';
        PageErr: Label 'Apply this request from the CSP Change Requests page.', Comment = 'is-IS=Framkvæmdu þessa beiðni á síðunni CSP breytingarbeiðnir.';
        NotOpenTxt: Label 'The request is not open.', Comment = 'is-IS=Beiðnin er ekki opin.';
        FourEyesTxt: Label 'A different person must apply this request.', Comment = 'is-IS=Annar einstaklingur verður að framkvæma þessa beiðni.';
        ExpiredTxt: Label 'The request expired at %1. Users may have changed; stage a new request.', Comment = '%1 = expiry, is-IS=Beiðnin rann út %1. Notendur gætu hafa breyst; undirbúðu nýja beiðni.';
        BeforeErrorTxt: Label 'User counts could not be read (%1); the wizard was not opened.', Comment = '%1 = error, is-IS=Ekki tókst að lesa fjölda notenda (%1); leiðarvísirinn var ekki opnaður.';
        WizardErrorTxt: Label 'The update wizard stopped: %1. Changes made before the error are not rolled back; apply again or cancel.', Comment = '%1 = error, is-IS=Uppfærsluleiðarvísirinn stöðvaðist: %1. Breytingum fyrir villuna er ekki snúið við; reyndu aftur eða afturkallaðu.';
        AfterErrorTxt: Label 'The wizard closed but user counts could not be read (%1). Changes made in the wizard are not rolled back; check users, then apply again or cancel.', Comment = '%1 = error, is-IS=Leiðarvísinum var lokað en ekki tókst að lesa fjölda notenda (%1). Breytingum er ekki snúið við; athugaðu notendur og reyndu aftur eða afturkallaðu.';
        NoChangeTxt: Label 'No change in user counts was detected; apply again or cancel.', Comment = 'is-IS=Engin breyting á fjölda notenda fannst; reyndu aftur eða afturkallaðu.';
        AppliedTxt: Label 'The Microsoft 365 wizard completed and user counts changed.', Comment = 'is-IS=Microsoft 365 leiðarvísinum lauk og fjöldi notenda breyttist.';
        ObservationTxt: Label 'Microsoft 365 user count observation', Comment = 'is-IS=Athugun á fjölda Microsoft 365 notenda';
        CountsTok: Label 'total %1, enabled %2', Locked = true;
        UnavailableTok: Label 'total unavailable, enabled unavailable', Locked = true;

    /// <summary>Refuses on-prem staging.</summary>
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Session: Codeunit "CSP M365 Sync Session ori";
        Seam: Interface "CSP M365 Sync Seam ori";
    begin
        Seam := Session.Get();
        if not Seam.IsSaaS() then
            Error(SaaSErr);
    end;

    /// <summary>Microsoft's wizard enforces its own permissions.</summary>
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    begin
    end;

    /// <summary>The wizard previews the current directory state at Apply time.</summary>
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    begin
        exit('');
    end;

    /// <summary>No duplicated per-user preview; Microsoft displays it in the wizard.</summary>
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    begin
    end;

    /// <summary>Prevents generic or agent-side application.</summary>
    procedure Apply(var Request: Record "CSP Change Request ori")
    begin
        Error(PageErr);
    end;

    /// <summary>Records every count observation, keeping inconclusive or failed attempts retryable.</summary>
    internal procedure ApplyFromWizard(RequestId: Guid; var ResultText: Text): Boolean
    var
        Request: Record "CSP Change Request ori";
        Session: Codeunit "CSP M365 Sync Session ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Seam: Interface "CSP M365 Sync Seam ori";
        BeforeTotal: Integer;
        BeforeEnabled: Integer;
        AfterTotal: Integer;
        AfterEnabled: Integer;
        WizardOk: Boolean;
        AfterOk: Boolean;
        Applied: Boolean;
        ErrorText: Text;
        WizardError: Text;
    begin
        Request.Get(RequestId);
        if Request.Type <> Request.Type::UserSyncM365 then
            Error(PageErr);
        if not Mgt.IsOpen(Request) then
            exit(Mgt.Refuse(Request, NotOpenTxt, ResultText));
        if CurrentDateTime() > Request."Expires At" then begin
            ResultText := StrSubstNo(ExpiredTxt, Request."Expires At");
            Mgt.Finish(Request, Request.Status::Expired, ResultText, "CSP Audit Event ori"::Expired);
            exit(false);
        end;
        if Request."Require Different Confirmer" and (UpperCase(UserId()) = UpperCase(Request."Requested By")) then
            exit(Mgt.Refuse(Request, FourEyesTxt, ResultText));
        BeforeTotal := -1;
        BeforeEnabled := -1;
        AfterTotal := -1;
        AfterEnabled := -1;
        Seam := Session.Get();
        if not Seam.IsSaaS() then
            exit(Mgt.Refuse(Request, SaaSErr, ResultText));
        if not Seam.TryGetUserCounts(BeforeTotal, BeforeEnabled, ErrorText) then begin
            BeforeTotal := -1;
            BeforeEnabled := -1;
            ResultText := StrSubstNo(BeforeErrorTxt, ErrorText);
        end else begin
            WizardOk := Seam.TryRunUpdateWizard(WizardError);
            AfterOk := Seam.TryGetUserCounts(AfterTotal, AfterEnabled, ErrorText);
            if not AfterOk then begin
                AfterTotal := -1;
                AfterEnabled := -1;
            end;
            if not WizardOk then
                ResultText := StrSubstNo(WizardErrorTxt, WizardError)
            else
                if not AfterOk then
                    ResultText := StrSubstNo(AfterErrorTxt, ErrorText)
                else begin
                    Applied := (BeforeTotal <> AfterTotal) or (BeforeEnabled <> AfterEnabled);
                    if Applied then
                        ResultText := AppliedTxt
                    else
                        ResultText := NoChangeTxt;
                end;
        end;
        Request."Users Before Total" := BeforeTotal;
        Request."Users Before Enabled" := BeforeEnabled;
        Request."Users After Total" := AfterTotal;
        Request."Users After Enabled" := AfterEnabled;
        Request."Last Apply By" := CopyStr(UserId(), 1, MaxStrLen(Request."Last Apply By"));
        Request."Last Apply At" := CurrentDateTime();
        Request."Result Text" := CopyStr(ResultText, 1, MaxStrLen(Request."Result Text"));
        Request.Status := Request.Status::Pending;
        Request.Modify();
        Mgt.LogChange(RequestId, ObservationTxt, CountText(BeforeTotal, BeforeEnabled), CountText(AfterTotal, AfterEnabled), false, -1);
        if Applied then
            Mgt.Finish(Request, Request.Status::Applied, ResultText, "CSP Audit Event ori"::Applied)
        else
            Mgt.Refuse(Request, ResultText, ResultText);
        exit(Applied);
    end;

    local procedure CountText(Total: Integer; Enabled: Integer): Text
    begin
        if (Total < 0) or (Enabled < 0) then
            exit(UnavailableTok);
        exit(StrSubstNo(CountsTok, Format(Total, 0, 9), Format(Enabled, 0, 9)));
    end;
}

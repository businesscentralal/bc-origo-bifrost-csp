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
        ResultKind: Enum "CSP Result Kind ori";
        ResultArgs: List of [Text];
        ErrorText: Text;
        WizardError: Text;
    begin
        Request.Get(RequestId);
        if Request.Type <> Request.Type::UserSyncM365 then
            Error(PageErr);
        if not Mgt.IsOpen(Request) then
            exit(Mgt.Refuse(Request, NotOpenTxt, ResultText));
        if CurrentDateTime() > Request."Expires At" then begin
            Mgt.Finish(Request, Request.Status::Expired, "CSP Result Kind ori"::M365Expired, "CSP Audit Event ori"::Expired);
            ResultText := Request."Result Text";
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
            ResultKind := ResultKind::M365BeforeError;
            ResultArgs.Add(ErrorText);
        end else begin
            WizardOk := Seam.TryRunUpdateWizard(WizardError);
            AfterOk := Seam.TryGetUserCounts(AfterTotal, AfterEnabled, ErrorText);
            if not AfterOk then begin
                AfterTotal := -1;
                AfterEnabled := -1;
            end;
            if not WizardOk then begin
                ResultKind := ResultKind::M365WizardError;
                ResultArgs.Add(WizardError);
            end else
                if not AfterOk then begin
                    ResultKind := ResultKind::M365AfterError;
                    ResultArgs.Add(ErrorText);
                end else begin
                    Applied := (BeforeTotal <> AfterTotal) or (BeforeEnabled <> AfterEnabled);
                    if Applied then
                        ResultKind := ResultKind::M365Applied
                    else
                        ResultKind := ResultKind::M365NoChange;
                end;
        end;
        Request."Users Before Total" := BeforeTotal;
        Request."Users Before Enabled" := BeforeEnabled;
        Request."Users After Total" := AfterTotal;
        Request."Users After Enabled" := AfterEnabled;
        Request."Last Apply By" := CopyStr(UserId(), 1, MaxStrLen(Request."Last Apply By"));
        Request."Last Apply At" := CurrentDateTime();
        ResultText := Request.SetResult(ResultKind, ResultArgs);
        Request.Status := Request.Status::Pending;
        Request.Modify();
        Mgt.LogChange(RequestId, ObservationTxt, CountText(BeforeTotal, BeforeEnabled), CountText(AfterTotal, AfterEnabled), false, -1);
        if Applied then
            Mgt.Finish(Request, Request.Status::Applied, ResultKind, "CSP Audit Event ori"::Applied)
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

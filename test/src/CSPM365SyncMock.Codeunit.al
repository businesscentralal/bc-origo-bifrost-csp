namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>Session-local scripted counts and wizard outcomes. Never calls a provider.</summary>
codeunit 98447 "CSP M365 Sync Mock ori" implements "CSP M365 Sync Seam ori"
{
    SingleInstance = true;
    var
        SaaS: Boolean;
        BeforeFails: Boolean;
        AfterFails: Boolean;
        WizardFails: Boolean;
        SameCounts: Boolean;
        ReadCount: Integer;
        Runs: Integer;

    /// <summary>Starts an independent scripted attempt.</summary>
    procedure Configure(IsOnline: Boolean; FailBefore: Boolean; FailAfter: Boolean; FailWizard: Boolean; Unchanged: Boolean)
    begin
        SaaS := IsOnline;
        BeforeFails := FailBefore;
        AfterFails := FailAfter;
        WizardFails := FailWizard;
        SameCounts := Unchanged;
        ReadCount := 0;
        Runs := 0;
    end;

    /// <summary>Returns the scripted environment.</summary>
    procedure IsSaaS(): Boolean
    begin
        exit(SaaS);
    end;

    /// <summary>Returns unavailable, equal or changed snapshots.</summary>
    procedure TryGetUserCounts(var Total: Integer; var Enabled: Integer; var ErrorText: Text): Boolean
    begin
        ReadCount += 1;
        if ((ReadCount = 1) and BeforeFails) or ((ReadCount > 1) and AfterFails) then begin
            ErrorText := 'X count read failed';
            exit(false);
        end;
        Total := 10;
        Enabled := 8;
        if (ReadCount > 1) and not SameCounts then
            if WizardFails then begin
                Total := 11;
                Enabled := 9;
            end else begin
                Total := 12;
                Enabled := 10;
            end;
        exit(true);
    end;

    /// <summary>Records invocation without opening the live wizard.</summary>
    procedure TryRunUpdateWizard(var ErrorText: Text): Boolean
    begin
        Runs += 1;
        if WizardFails then
            ErrorText := 'X wizard failed';
        exit(not WizardFails);
    end;

    /// <summary>Number of wizard invocations.</summary>
    procedure WizardRuns(): Integer
    begin
        exit(Runs);
    end;

    /// <summary>Number of user count reads.</summary>
    procedure Reads(): Integer
    begin
        exit(ReadCount);
    end;
}

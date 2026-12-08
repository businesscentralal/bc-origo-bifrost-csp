namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Answers Foundation's Help.Apps.Get status event for Bifrost CSP only.
/// The app has no setup of its own, so it reports ready with no steps and one note saying so.
/// Read-only: no tables, no writes, no external calls.
/// </summary>
codeunit 73741179 "CSP App Status ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Help Apps Events ori", OnGetAppStatus, '', false, false)]
    local procedure OnGetAppStatus(AppId: Guid; Detail: Boolean; var AppStatus: Codeunit "Help App Status ori")
    var
        AppInfo: ModuleInfo;
        NextStepLbl: Label 'Bifrost CSP needs no setup. Run CSP.Users.List to list the users of this environment.', Comment = 'is-IS=Bifrost CSP þarfnast engrar uppsetningar. Keyrðu CSP.Users.List til að birta notendur þessa umhverfis.';
        NoSetupNoteLbl: Label 'Bifrost CSP has no setup page or setup steps. A user needs the BIFROST CSP permission set to see its message types.', Comment = 'is-IS=Bifrost CSP hefur enga uppsetningarsíðu eða uppsetningarskref. Notandi þarf aðgangsheimildasettið BIFROST CSP til að sjá skilaboðategundir þess.';
    begin
        NavApp.GetCurrentModuleInfo(AppInfo);
        if AppId <> AppInfo.Id() then
            exit;

        AppStatus.SetReady(true);
        AppStatus.SetNextStep(NextStepLbl, 'CSP.Users.List', 0);
        if Detail then
            AppStatus.AddNote(NoSetupNoteLbl);
    end;
}

namespace Origo.Bifrost.CSP;

/// <summary>Stages the analysis as an existing atomic bundle, without applying any assignment or tenant permission.</summary>
codeunit 73741189 "CSP Recording Proposal ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Recording ori" = rm;
    var
        ExistingErr: Label 'This recording already has a change request. Inspect that request before preparing another recording.', Comment = 'is-IS=Þessi upptaka er þegar með breytingarbeiðni. Skoðaðu hana áður en þú undirbýrð aðra upptöku.';
        EmptyErr: Label 'No permissions are missing. No change request was created.', Comment = 'is-IS=Engar heimildir vantar. Engin breytingarbeiðni var stofnuð.';

    /// <summary>Recomputes the proposal and opens the existing confirmation page for a separate administrator decision.</summary>
    internal procedure Prepare(var Recording: Record "CSP Recording ori")
    var
        Request: Record "CSP Change Request ori";
        Analysis: Codeunit "CSP Recording Analysis ori";
        Requests: Codeunit "CSP Change Request Mgt ori";
        Result: JsonObject;
        Steps: JsonArray;
        ConfirmUrl: Text;
    begin
        Recording.Get(Recording.Id);
        Recording.TestField("Company Name", CompanyName());
        if not IsNullGuid(Recording."Change Request ID") then
            Error(ExistingErr);
        Result := Analysis.Analyse(Recording);
        Steps := Result.GetObject('proposal').GetArray('steps');
        if Steps.Count() = 0 then
            Error(EmptyErr);
        Recording."Change Request ID" := Requests.CreateBundle(Steps, Recording."Task Description", false, ConfirmUrl);
        Recording.Modify(true);
        Request.Get(Recording."Change Request ID");
        Page.Run(Page::"CSP Change Confirm ori", Request);
    end;
}

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Stages a reviewable local offboarding plan. Only a person using the BC confirmation page applies it.</summary>
codeunit 73741160 "CSP Offboarding Prepare ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    var
        ExpectedTxt: Label 'An existing userSecurityId and optional replacement user IDs.', Comment = 'is-IS=Öryggisauðkenni notanda sem er til og valfrjáls auðkenni staðgengla.';
        NextStepTxt: Label 'Correct the request and prepare again. Review every step in Business Central before applying.', Comment = 'is-IS=Leiðréttu beiðnina og undirbúðu aftur. Yfirfarðu öll skref í Business Central áður en þú framkvæmir.';
    /// <summary>Hides the type unless the current user passes the shared CSP gate.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>This Prepare type does not accept a Foundation table filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized catalogue description.</summary>
    procedure GetDescription(): Text[250]
    var
        DescriptionTxt: Label 'Prepare user offboarding for review: disable, remove direct permissions and optionally reassign jobs or set an approval substitute.', Comment = 'is-IS=Undirbúa starfslok til yfirferðar: gera óvirkan, fjarlægja beinar heimildir og valfrjálst endurúthluta verkum eða setja staðgengil samþykkjanda.';
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>Declares an inbound staged write.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Inbound);
    end;

    /// <summary>Returns localized offboarding terms.</summary>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'offboarding, user leaves, disable user, checklist, job queue owner, approver, substitute, last SUPER', Comment = 'is-IS=starfslok, notandi hættir, gera notanda óvirkan, gátlisti, eigandi verkraðar, samþykkjandi, staðgengill, síðasti SUPER';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Explains when to choose this read.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Builds and validates a plan, then stores a single pending request. Nothing is applied.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        Gate: Codeunit "CSP Gate ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Plan: JsonObject;
        Response: JsonObject;
        RequestId: Guid;
        ConfirmUrl: Text;
        FourEyes: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        if not TryBuild(Argument.GetRequestJson(), Plan, FourEyes) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        RequestId := Mgt.Create("CSP Change Type ori"::Offboarding, Plan, GetDescription(), FourEyes, ConfirmUrl);
        Request.Get(RequestId);
        Response.Add('requestId', Format(RequestId, 0, 4));
        Response.Add('requestStatus', 'Pending');
        Response.Add('expiresAt', Request."Expires At");
        Response.Add('confirmUrl', ConfirmUrl);
        Response.Add('fourEyes', FourEyes);
        Response.Add('manualReviewRequired', true);
        Argument.SetResponseJson(Response);
    end;

    [TryFunction]
    local procedure TryBuild(Input: JsonObject; var Plan: JsonObject; var FourEyes: Boolean)
    var
        Offboarding: Codeunit "CSP Offboarding Mgt ori";
    begin
        Plan := Offboarding.BuildPlan(Input, FourEyes);
    end;

    /// <summary>Declares version and staging direction.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"type":"CSP.Offboarding.Prepare","version":"1.0","direction":"Inbound","description":"Stage local user offboarding. A person reviews and applies in Business Central."}');
        exit(true);
    end;

    /// <summary>The target user is provided explicitly.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.ReadFrom('[{"source":"data.userSecurityId","description":"Existing user. No M365 identity, mailbox or directory membership is changed."}]');
        exit(true);
    end;

    /// <summary>Lists all accepted parameters.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Parameters.Add(Contract.Parameter('userSecurityId', 'string', true, 'Existing user security ID (GUID).'));
        Parameters.Add(Contract.Parameter('reassignJobsToUserSecurityId', 'string', false, 'Enabled replacement user (GUID). Includes every current-company job owned by the leaving user.'));
        Parameters.Add(Contract.Parameter('substituteUserSecurityId', 'string', false, 'Enabled approval substitute (GUID). Both users must have User Setup. Open approvals remain manual.'));
        Parameters.Add(Contract.Parameter('acknowledgeSelf', 'boolean', false, 'Explicit acknowledgement to stage disabling your own user.'));
        exit(true);
    end;

    /// <summary>Describes the pending staging result.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    begin
        Response.ReadFrom('{"fields":[{"name":"requestId","type":"string","description":"Prepared request ID."},{"name":"requestStatus","type":"string","description":"Pending."},{"name":"expiresAt","type":"string","description":"60-minute expiry."},{"name":"confirmUrl","type":"string","description":"Review and Apply link in BC."},{"name":"fourEyes","type":"boolean","description":"Different confirmer required for SUPER or SECURITY removal."},{"name":"manualReviewRequired","type":"boolean","description":"Always true: external group membership, licenses and email accounts are reviewed separately."}]}');
        exit(true);
    end;

    /// <summary>Describes invalid input and application safeguards.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, 'Unknown parameter, missing or invalid user, invalid replacement, empty plan or more than 50 steps.', 'Correct the parameter and prepare again.'));
        exit(true);
    end;

    /// <summary>Staging writes only; Apply is a separate human action.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"write","changes":"Creates a pending CSP change request and audit row only. Does not modify users, permissions, jobs or approvals.","idempotent":false,"permissionSet":"BIFROST CSP ori or BIFROST CSPFull ori or tenant-wide SUPER"}');
        exit(true);
    end;

    /// <summary>No extra app-specific metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Points to the checklist and request status.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Related.Add(Contract.RelatedEntry('CSP.Offboarding.Check', 'Read the current checklist before preparing.'));
        Related.Add(Contract.RelatedEntry('CSP.ChangeRequest.Get', 'Read request status after a person applies or rejects it.'));
        exit(true);
    end;

    /// <summary>Describes explicit review and confirmation.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.Offboarding.Check","purpose":"Read current blockers."},{"messageType":"CSP.Offboarding.Prepare","purpose":"Stage local changes. Review every step at confirmUrl. Clear blockers or use Override Blockers with an audit note as the applier. Last-SUPER safeguards cannot be overridden."},{"messageType":"CSP.ChangeRequest.Get","purpose":"Read final status. Step Results on the confirmation page shows each applied or failed step."}]}');
        exit(true);
    end;

    /// <summary>Shows a minimal staged request.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Stage a demo user leaving","request":{"type":"CSP.Offboarding.Prepare","version":"1.0","data":{"userSecurityId":"00000000-0000-0000-0000-000000000001"}},"response":{"requestStatus":"Pending","manualReviewRequired":true}}]');
        exit(true);
    end;

    /// <summary>Explains scope and preview.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Stages one local offboarding plan: disable the user, remove all current direct permission assignments, optionally reassign current-company jobs and set an approval substitute. The user must already exist. The confirmation page previews every step and current checklist findings. No target changes occur during Prepare.';
        exit(true);
    end;

    /// <summary>Explains blockers, partial outcomes and external work.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Clear checklist blockers before Apply, or choose Override Blockers and provide an audit note as the applying user. Overrides belong to that user and never override last-SUPER safety, permissions, expiry or four-eyes. A planned fix is not treated as already complete. Every child step is fingerprinted: a changed or invalid step is skipped and recorded Failed; other valid steps apply. A runtime apply error rolls back the transaction. Step Results shows per-step outcomes. Direct permissions are tenant-wide; jobs and User Setup are current-company only. External security-group membership, license release and email-account ownership require separate manual review. No Entra, email or other provider is called. This is a local offboarding slice, not complete directory offboarding.';
        exit(true);
    end;
}

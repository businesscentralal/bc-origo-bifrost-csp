namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Stages the approved Microsoft 365 user update; only customer-side BC pages can apply it.</summary>
codeunit 73741165 "CSP M365 Sync Prepare ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    var
        SaaSErr: Label 'Microsoft 365 user updates are available only in Business Central online.', Comment = 'is-IS=Uppfærsla notenda úr Microsoft 365 er aðeins í boði í Business Central á netinu.';
        DescriptionTxt: Label 'Stage a Microsoft 365 user update for review and application in Business Central.', Comment = 'is-IS=Undirbúa uppfærslu Microsoft 365 notenda til yfirferðar og framkvæmdar í Business Central.';
        KeywordsTxt: Label 'users, Microsoft 365, sync, update, review', Comment = 'is-IS=notendur, Microsoft 365, samstilling, uppfærsla, yfirferð';
        NextTxt: Label 'Use Business Central online to stage this request.', Comment = 'is-IS=Notaðu Business Central á netinu til að undirbúa þessa beiðni.';

    /// <summary>Uses the shared CSP discovery gate.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        exit(Gate.IsEnabled(GateSession.Get()));
    end;

    /// <summary>No implicit record filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the translated catalogue description.</summary>
    procedure GetDescription(): Text[250]
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>Inbound staging write.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Inbound);
    end;

    /// <summary>Returns discovery terms.</summary>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsTxt);
    end;

    /// <summary>Returns the selection description.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>Checks gate and SaaS before staging anything. Never runs the wizard.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Request: Record "CSP Change Request ori";
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        Session: Codeunit "CSP M365 Sync Session ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Seam: Interface "CSP M365 Sync Seam ori";
        Payload: JsonObject;
        Response: JsonObject;
        NoArgs: List of [Text];
        RequestId: Guid;
        ConfirmUrl: Text;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument, GateSession.Get()) then
            exit;
        Seam := Session.Get();
        if not Seam.IsSaaS() then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, SaaSErr, '', '', '', NextTxt);
            exit;
        end;
        RequestId := Mgt.Create("CSP Change Type ori"::UserSyncM365, Payload, "CSP Target Kind ori"::M365Sync, NoArgs, false, ConfirmUrl);
        Request.Get(RequestId);
        Response.Add('requestId', Format(RequestId, 0, 4));
        Response.Add('requestStatus', Request.Status.Names().Get(Request.Status.Ordinals().IndexOf(Request.Status.AsInteger())));
        Response.Add('confirmUrl', ConfirmUrl);
        Response.Add('expiresAt', Request."Expires At");
        Argument.SetResponseJson(Response);
    end;

    /// <summary>Returns canonical English help at every LCID.</summary>
    procedure GetMessageHelpAsMarkdownDocument(var Argument: Record "Message Argument ori")
    begin
        Argument.SetResponseMarkdown(HelpText());
    end;

    /// <summary>Returns the canonical English envelope chapter.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"notUsed"},"dataRequired":true,"version":"1.0","contentType":"application/json"}');
        exit(true);
    end;

    /// <summary>Returns the canonical English target chapter.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(true);
    end;

    /// <summary>Returns the canonical English parameters chapter.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    begin
        exit(true);
    end;

    /// <summary>Returns the canonical English response chapter.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
        Item: JsonObject;
    begin
        Clear(Item);
        Item.Add('name', 'requestId');
        Item.Add('type', 'string');
        Item.Add('description', 'Identifier of the staged request.');
        Fields.Add(Item);
        Clear(Item);
        Item.Add('name', 'requestStatus');
        Item.Add('type', 'string');
        Item.Add('description', 'Pending; review and apply in Business Central.');
        Fields.Add(Item);
        Clear(Item);
        Item.Add('name', 'confirmUrl');
        Item.Add('type', 'string');
        Item.Add('description', 'Link to the customer-side Review and Apply page.');
        Fields.Add(Item);
        Clear(Item);
        Item.Add('name', 'expiresAt');
        Item.Add('type', 'string');
        Item.Add('description', 'ISO 8601 timestamp, 24 hours after staging.');
        Fields.Add(Item);
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Returns the canonical English errors chapter.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'Support/CSP gate refused.', 'Ask a customer administrator for the CSP role.'));
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::PreconditionFailed, 'Business Central is on-premises.', 'Stage in Business Central online.'));
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, 'The request contains a key this type does not accept.', 'Remove the key.'));
        exit(true);
    end;

    /// <summary>Returns the canonical English effect chapter.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.Add('effect', 'write');
        Effect.Add('changes', 'CSP change request and audit only; users are unchanged until the customer runs the wizard in BC.');
        Effect.Add('idempotent', false);
        exit(true);
    end;

    /// <summary>Returns the canonical English metering chapter.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        Metering.Add('kind', 'standard');
        exit(true);
    end;

    /// <summary>Returns the canonical English related chapter.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Related.Add(Contract.RelatedEntry('CSP.ChangeRequest.Get', 'Read the staged request.'));
        exit(true);
    end;

    /// <summary>Returns the canonical English workflow chapter.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.Add('text', 'Stage, review in BC, Apply with the standard wizard or Cancel. Retry inconclusive results.');
        exit(true);
    end;

    /// <summary>Returns the canonical English examples chapter.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        Item: JsonObject;
        Request: JsonObject;
        Response: JsonObject;
    begin
        Item.Add('title', 'Stage a Microsoft 365 user update. Pass this empty object as data to CSP.Users.SyncFromM365, version 1.0. Online, the answer is Pending and preparation does not open the wizard. On-premises, the answer is PreconditionFailed and no change request is created.');
        Item.Add('description', 'Stage a Microsoft 365 user update for customer-side application.');
        Item.Add('request', Request);
        Response.ReadFrom('{"status":"Success","requestStatus":"Pending","confirmUrl":"<review link>","nextStep":"Online only. On-premises answers PreconditionFailed and writes nothing. Preparation does not open the wizard."}');
        Item.Add('response', Response);
        Examples.Add(Item);
        exit(true);
    end;

    /// <summary>Returns the canonical English overview chapter.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Stages a Microsoft 365 user update for customer-side review and application in Business Central.';
        exit(true);
    end;

    /// <summary>Returns the canonical English notes chapter.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := HelpText();
        exit(true);
    end;

    local procedure HelpText(): Text
    var
        Help: TextBuilder;
    begin
        Help.AppendLine('# CSP.Users.SyncFromM365');
        Help.AppendLine();
        Help.AppendLine('No parameters. Stages one Pending change request; returns requestId, requestStatus, confirmUrl and expiresAt. Expires after 24 hours.');
        Help.AppendLine();
        Help.AppendLine('In Business Central, open CSP Change Requests or confirmUrl and choose Apply. The standard Update users from Microsoft 365 wizard presents the changes and enforces your permissions. No agent applies the request and no per-user list is returned.');
        Help.AppendLine();
        Help.AppendLine('After the wizard closes, total and enabled User counts are recorded before and after, with the applying user and time. Applied requires a successful wizard return and changed readable counts. Names-only or plan-only changes cannot be detected by counts and leave Pending. Equal counts, wizard errors and unavailable counts leave Pending for retry or Cancel. Changes made in the wizard are not rolled back. A count of -1 means unavailable.');
        Help.AppendLine();
        Help.AppendLine('Support/CSP gate required. Business Central online only. No licence assignment or Entra ID writes are made by this message type.');
        Help.AppendLine();
        Help.AppendLine('Pass an empty JSON object as data, version 1.0. Online, the answer is Pending and this call does not open the wizard. On-premises, the answer is PreconditionFailed and no change request is created.');
        Help.AppendLine();
        exit(Help.ToText());
    end;
}

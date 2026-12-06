namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Bilingual contracts for native permission recording, retrieval and staged proposals.</summary>
codeunit 73741185 "CSP Recording Contract ori"
{
    Access = Internal;
    var
        OverviewTxt: Label 'Prepare a task for a user. That user opens recordingUrl in the requested company, starts recording, performs the task and stops in the same session. Get reads the object-only recording; Analyse proposes changes without staging or applying them.', Comment = 'is-IS=Undirbúðu verkefni fyrir notanda. Sá notandi opnar recordingUrl í umbeðnu fyrirtæki, byrjar upptöku, framkvæmir verkefnið og stöðvar í sömu setu. Get les upptökuna sem inniheldur aðeins hluti; Analyse leggur til breytingar án þess að undirbúa eða beita þeim.';
        NotesTxt: Label 'The native recorder preserves direct and indirect rights. Drafts are never assigned by this feature. Unused means not observed in this task, not safe to remove. SUPER/SECURITY and sets granting security administration or wildcard table-data access are excluded from proposals. No assignments are removed automatically. Prepare proposal on the recording page stages a bundle; an administrator confirms it on the existing CSP confirmation page. Evidence drafts are retained. Framework exclusions and cover ranking are documented in the recording guide.', Comment = 'is-IS=Innbyggð upptaka varðveitir beinar og óbeinar heimildir. Þessi virkni úthlutar aldrei drögum. Ónotað merkir ekki séð í þessu verkefni, ekki að óhætt sé að fjarlægja. SUPER/SECURITY og mengi sem veita öryggisstjórnun eða almennan töflugagnaaðgang eru útilokuð frá tillögum. Engar úthlutanir eru fjarlægðar sjálfvirkt. Undirbúa tillögu á upptökusíðunni undirbýr samsetta beiðni; stjórnandi staðfestir hana á núverandi CSP staðfestingarsíðu. Drög eru varðveitt sem gögn. Undanþágur kerfis og röðun heimildamengja eru skjalfestar í upptökuleiðbeiningum.';
        UserTxt: Label 'Existing user security ID or userName; supply exactly one.', Comment = 'is-IS=Öryggisauðkenni notanda eða userName sem er til; tilgreindu nákvæmlega eitt.';
        CompanyTxt: Label 'Existing company; default current company.', Comment = 'is-IS=Fyrirtæki sem er til; sjálfgefið er núverandi fyrirtæki.';
        TaskTxt: Label 'Task description, 1 to 250 characters. Do not include personal or business record data.', Comment = 'is-IS=Verkefnalýsing, 1 til 250 stafir. Ekki hafa persónuupplýsingar eða viðskiptagögn með.';
        IdTxt: Label 'Recording GUID. Required for Analyse. Get with an ID includes entries; without it lists recording headers.', Comment = 'is-IS=GUID upptöku. Áskilið fyrir Analyse. Get með auðkenni inniheldur færslur; án þess birtast hausar upptaka.';
        PagingTxt: Label 'List paging: limit 1 to 500 (default 100), offset 0 or greater.', Comment = 'is-IS=Síðuskipting lista: limit 1 til 500 (sjálfgefið 100), offset 0 eða meira.';
        ResponseTxt: Label 'Recording identifiers, state, company, draftRoleId, entryCount and recordingUrl; Get by ID adds entries. Analyse returns missing, unusedSets, standardCover, fallbackPermissions and an unstaged bundle proposal.', Comment = 'is-IS=Auðkenni upptöku, staða, fyrirtæki, draftRoleId, entryCount og recordingUrl; Get eftir auðkenni bætir við entries. Analyse skilar missing, unusedSets, standardCover, fallbackPermissions og óundirbúinni samsettri tillögu.';
        GateTxt: Label 'CSP Gate is required for all three messages. The recording page permits recording only by the requested user in the requested company.', Comment = 'is-IS=CSP Gate er áskilið fyrir allar þrjár skilaboðategundir. Upptökusíðan leyfir aðeins umbeðnum notanda að taka upp í umbeðnu fyrirtæki.';
        ErrorTxt: Label 'Invalid input, missing recording, wrong owner/session, incomplete metadata or an invalid recording state is refused without granting access.', Comment = 'is-IS=Ógildu inntaki, upptöku sem vantar, röngum eiganda/setu, ófullnægjandi lýsigögnum eða ógildri stöðu upptöku er hafnað án þess að veita aðgang.';

    /// <summary>Envelope for the three version 1.0 JSON contracts.</summary>
    procedure GetEnvelope(MessageType: Enum "Message Type ori"; var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"notUsed"},"dataRequired":true,"version":"1.0","contentType":"application/json"}');
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>No subject target is used.</summary>
    procedure GetTarget(MessageType: Enum "Message Type ori"; var Target: JsonArray): Boolean
    begin
        Clear(Target);
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>Documents accepted parameters.</summary>
    procedure GetParameters(MessageType: Enum "Message Type ori"; var Parameters: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        if MessageType = MessageType::"CSP.PermissionRecording.Prepare" then begin
            Parameters.Add(Contract.Parameter('userSecurityId', 'string', false, UserTxt));
            Parameters.Add(Contract.Parameter('userName', 'string', false, UserTxt));
            Parameters.Add(Contract.Parameter('companyName', 'string', false, CompanyTxt));
            Parameters.Add(Contract.Parameter('task', 'string', true, TaskTxt));
        end else begin
            Parameters.Add(Contract.Parameter('recordingId', 'string', MessageType = MessageType::"CSP.PermissionRecording.Analyse", IdTxt));
            if MessageType = MessageType::"CSP.PermissionRecording.Get" then begin
                Parameters.Add(Contract.Parameter('limit', 'integer', false, PagingTxt));
                Parameters.Add(Contract.Parameter('offset', 'integer', false, PagingTxt));
            end;
        end;
        exit(true);
    end;
    /// <summary>Documents the response data.</summary>
    procedure GetResponse(MessageType: Enum "Message Type ori"; var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
        Item: JsonObject;
    begin
        Item.Add('name', 'data');
        Item.Add('type', 'object');
        Item.Add('description', ResponseTxt);
        Fields.Add(Item);
        Response.Add('fields', Fields);
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>Documents refusals.</summary>
    procedure GetErrors(MessageType: Enum "Message Type ori"; var Errors: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, ErrorTxt, TaskTxt));
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, ErrorTxt, TaskTxt));
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, ErrorTxt, IdTxt));
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::PreconditionFailed, ErrorTxt, IdTxt));
        Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, GateTxt, GateTxt));
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>Prepare writes a request only; Get and Analyse are read-only.</summary>
    procedure GetEffect(MessageType: Enum "Message Type ori"; var Effect: JsonObject): Boolean
    begin
        if MessageType = MessageType::"CSP.PermissionRecording.Prepare" then
            Effect.Add('effect', 'write')
        else
            Effect.Add('effect', 'read');
        Effect.Add('changes', OverviewTxt);
        Effect.Add('idempotent', MessageType <> MessageType::"CSP.PermissionRecording.Prepare");
        Effect.Add('permissionSet', GateTxt);
        exit(true);
    end;
    /// <summary>Uses standard Foundation metering only.</summary>
    procedure GetMetering(MessageType: Enum "Message Type ori"; var Metering: JsonObject): Boolean
    begin
        Metering.Add('kind', 'standard');
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>Existing staged types remain the only apply path.</summary>
    procedure GetRelated(MessageType: Enum "Message Type ori"; var Related: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Related.Add(Contract.RelatedEntry('CSP.PermissionSets.Find', NotesTxt));
        Related.Add(Contract.RelatedEntry('CSP.PermissionSets.Prepare', NotesTxt));
        Related.Add(Contract.RelatedEntry('CSP.AccessControl.Prepare', NotesTxt));
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>Documents the user-owned recording workflow.</summary>
    procedure GetWorkflow(MessageType: Enum "Message Type ori"; var Workflow: JsonObject): Boolean
    begin
        Workflow.Add('text', OverviewTxt);
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>Example of a recording task.</summary>
    procedure GetExamples(MessageType: Enum "Message Type ori"; var Examples: JsonArray): Boolean
    var
        Item: JsonObject;
    begin
        Item.Add('description', OverviewTxt);
        if MessageType = MessageType::"CSP.PermissionRecording.Prepare" then
            Item.Add('request', '{"userName":"DEMO","task":"Open the customer list"}')
        else
            Item.Add('request', '{"recordingId":"11111111-1111-4111-8111-111111111111"}');
        Examples.Add(Item);
        exit(true);
    end;
    /// <summary>Localized workflow overview.</summary>
    procedure GetOverview(MessageType: Enum "Message Type ori"; var Overview: Text): Boolean
    begin
        Overview := OverviewTxt;
        exit(MessageType.AsInteger() <> 0);
    end;
    /// <summary>Localized scope and least-privilege safeguards.</summary>
    procedure GetNotes(MessageType: Enum "Message Type ori"; var Notes: Text): Boolean
    begin
        Notes := NotesTxt;
        exit(MessageType.AsInteger() <> 0);
    end;
}

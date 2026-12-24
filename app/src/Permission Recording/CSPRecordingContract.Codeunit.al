namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Bilingual contracts for native permission recording, retrieval and staged proposals.</summary>
codeunit 73741185 "CSP Recording Contract ori"
{
    Access = Internal;
    var
        OverviewTxt: Label 'Prepare a task for a user. That user opens recordingUrl in the requested company, starts recording, performs the task and stops in the same session. Get reads the object-only recording; Analyse proposes changes without staging or applying them.', Comment = 'is-IS=Undirbúðu verkefni fyrir notanda. Sá notandi opnar recordingUrl í umbeðnu fyrirtæki, byrjar upptöku, framkvæmir verkefnið og stöðvar í sömu setu. Get les upptökuna sem inniheldur aðeins hluti; Analyse leggur til breytingar án þess að undirbúa eða beita þeim.';
        NotesTxt: Label 'The native recorder preserves direct and indirect rights. Drafts are never assigned by this feature. Unused means not observed in this task, not safe to remove. SUPER/SECURITY and sets granting security administration or wildcard table-data access are excluded from proposals. No assignments are removed automatically. Prepare proposal on the recording page stages a bundle; an administrator confirms it on the existing CSP confirmation page. Evidence drafts are retained. Framework exclusions and cover ranking are documented in the recording guide.', Comment = 'is-IS=Innbyggð upptaka varðveitir beinar og óbeinar heimildir. Þessi virkni úthlutar aldrei drögum. Ónotað merkir ekki séð í þessu verkefni, ekki að óhætt sé að fjarlægja. SUPER/SECURITY og samstæður sem veita öryggisstjórnun eða almennan töflugagnaaðgang eru útilokaðar frá tillögum. Engar úthlutanir eru fjarlægðar sjálfvirkt. Undirbúa tillögu á upptökusíðunni undirbýr samsetta beiðni; stjórnandi staðfestir hana á núverandi CSP staðfestingarsíðu. Drög eru varðveitt sem gögn. Undanþágur kerfis og röðun heimildasamstæðna eru skjalfestar í upptökuleiðbeiningum.';
        UserTxt: Label 'Existing user security ID or userName; supply exactly one.', Comment = 'is-IS=Öryggisauðkenni notanda eða userName sem er til; tilgreindu nákvæmlega eitt.';
        CompanyTxt: Label 'Existing company; default current company.', Comment = 'is-IS=Fyrirtæki sem er til; sjálfgefið er núverandi fyrirtæki.';
        TaskTxt: Label 'Task description, 1 to 250 characters. Do not include personal or business record data.', Comment = 'is-IS=Verkefnalýsing, 1 til 250 stafir. Ekki hafa persónuupplýsingar eða viðskiptagögn með.';
        IdTxt: Label 'Recording GUID. Required for Analyse. Get with an ID includes entries; without it lists recording headers.', Comment = 'is-IS=GUID upptöku. Áskilið fyrir Analyse. Get með auðkenni inniheldur færslur; án þess birtast hausar upptaka.';
        PagingTxt: Label 'List paging: limit 1 to 500 (default 100), offset 0 or greater.', Comment = 'is-IS=Síðuskipting lista: limit 1 til 500 (sjálfgefið 100), offset 0 eða meira.';
        ResponseTxt: Label 'Recording identifiers, state, company, draftRoleId, entryCount and recordingUrl; Get by ID adds entries. Analyse returns missing, unusedSets, standardCover, fallbackPermissions and an unstaged bundle proposal.', Comment = 'is-IS=Auðkenni upptöku, staða, fyrirtæki, draftRoleId, entryCount og recordingUrl; Get eftir auðkenni bætir við entries. Analyse skilar missing, unusedSets, standardCover, fallbackPermissions og óundirbúinni samsettri tillögu.';
        GateTxt: Label 'CSP Gate is required for all three messages. The recording page permits recording only by the requested user in the requested company.', Comment = 'is-IS=CSP Gate er áskilið fyrir allar þrjár skilaboðategundir. Upptökusíðan leyfir aðeins umbeðnum notanda að taka upp í umbeðnu fyrirtæki.';
        UnknownWhenTxt: Label 'The request contains a key that this message type does not declare.', Comment = 'is-IS=Beiðnin inniheldur lykil sem þessi skilaboðategund skilgreinir ekki.';
        UnknownFixTxt: Label 'Remove the key. Help.Implementation.Get lists the declared parameters.', Comment = 'is-IS=Fjarlægðu lykilinn. Help.Implementation.Get telur upp skilgreindar færibreytur.';
        PrepareFormatWhenTxt: Label 'Both userSecurityId and userName are sent, a value has the wrong type, or task is empty or longer than 250 characters.', Comment = 'is-IS=Bæði userSecurityId og userName eru send, gildi er af rangri gerð eða task er tómt eða lengra en 250 stafir.';
        PrepareFormatFixTxt: Label 'Send exactly one user identifier and a task description of 1 to 250 characters.', Comment = 'is-IS=Sendu nákvæmlega eitt notandaauðkenni og verkefnalýsingu sem er 1 til 250 stafir.';
        PrepareMissingWhenTxt: Label 'Neither userSecurityId nor userName is sent.', Comment = 'is-IS=Hvorki userSecurityId né userName er sent.';
        PrepareNotFoundWhenTxt: Label 'The user named by userSecurityId or userName, or the company named by companyName, does not exist.', Comment = 'is-IS=Notandinn sem userSecurityId eða userName vísar á, eða fyrirtækið sem companyName vísar á, er ekki til.';
        PrepareNotFoundFixTxt: Label 'Check the user and the company. The parameter in the error names the value that was not found.', Comment = 'is-IS=Athugaðu notandann og fyrirtækið. Færibreytan í villunni tilgreinir gildið sem fannst ekki.';
        GetFormatWhenTxt: Label 'recordingId is not a GUID, or limit or offset is out of range.', Comment = 'is-IS=recordingId er ekki GUID, eða limit eða offset er utan marka.';
        GetFormatFixTxt: Label 'Send a recordingId returned by Prepare; use limit 1 to 500 and offset 0 or greater.', Comment = 'is-IS=Sendu recordingId sem Prepare skilaði; notaðu limit 1 til 500 og offset 0 eða meira.';
        AnalyseFormatWhenTxt: Label 'recordingId is missing or is not a GUID.', Comment = 'is-IS=recordingId vantar eða er ekki GUID.';
        AnalyseFormatFixTxt: Label 'Send the recordingId returned by Prepare.', Comment = 'is-IS=Sendu recordingId sem Prepare skilaði.';
        RecordingNotFoundWhenTxt: Label 'No recording has the requested recordingId.', Comment = 'is-IS=Engin upptaka hefur umbeðið recordingId.';
        RecordingNotFoundFixTxt: Label 'Call CSP.PermissionRecording.Get without recordingId to list recordings, then send an existing recordingId.', Comment = 'is-IS=Kallaðu á CSP.PermissionRecording.Get án recordingId til að birta upptökur og sendu síðan recordingId sem er til.';
        StateWhenTxt: Label 'The recording is not completed: the requested user has not started and stopped it yet.', Comment = 'is-IS=Upptakan er ekki lokið: umbeðinn notandi hefur ekki enn hafið og stöðvað hana.';
        StateFixTxt: Label 'Ask the requested user to start and stop the task recording on recordingUrl, then analyse again.', Comment = 'is-IS=Biddu umbeðinn notanda að hefja og stöðva upptöku verkefnisins á recordingUrl og greindu svo aftur.';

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
    /// <summary>Documents the refusals each type can return.</summary>
    procedure GetErrors(MessageType: Enum "Message Type ori"; var Errors: JsonArray): Boolean
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        case MessageType of
            MessageType::"CSP.PermissionRecording.Prepare":
                begin
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, PrepareFormatWhenTxt, PrepareFormatFixTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownWhenTxt, UnknownFixTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::MissingParameter, PrepareMissingWhenTxt, UserTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, PrepareNotFoundWhenTxt, PrepareNotFoundFixTxt));
                end;
            MessageType::"CSP.PermissionRecording.Get":
                begin
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, GetFormatWhenTxt, GetFormatFixTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownWhenTxt, UnknownFixTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, RecordingNotFoundWhenTxt, RecordingNotFoundFixTxt));
                end;
            MessageType::"CSP.PermissionRecording.Analyse":
                begin
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, AnalyseFormatWhenTxt, AnalyseFormatFixTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, UnknownWhenTxt, UnknownFixTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, RecordingNotFoundWhenTxt, RecordingNotFoundFixTxt));
                    Errors.Add(Contract.ErrorEntry("Bifrost Error Code ori"::PreconditionFailed, StateWhenTxt, StateFixTxt));
                end;
        end;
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
        Request: JsonObject;
        Response: JsonObject;
    begin
        Item.Add('description', OverviewTxt);
        if MessageType = MessageType::"CSP.PermissionRecording.Prepare" then begin
            Item.Add('title', 'Prepare a recording. Pass this object as data to CSP.PermissionRecording.Prepare, version 1.0. Substitute userName with an existing demo user. The answer includes recordingUrl for that user to open. Preparing does not grant permissions.');
            Request.ReadFrom('{"userName":"<existing-demo-user-name>","task":"Open the customer list"}');
            Item.Add('request', Request);
            Response.ReadFrom('{"status":"Success","state":"requested","recordingUrl":"<recording page for the demo user>","nextStep":"The requested user opens recordingUrl. This call grants nothing."}');
            Item.Add('response', Response);
        end else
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

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Bilingual contracts for native permission recording, retrieval and staged proposals.</summary>
codeunit 73741185 "CSP Recording Contract ori"
{
    Access = Internal;
    var
        OverviewTxt: Label 'Prepare a task for a user. That user opens recordingUrl in the requested company, starts recording, performs the task and stops in the same session. Get reads the object-only recording; Analyse proposes changes without staging or applying them.', Comment = 'is-IS=Undirbúðu verkefni fyrir notanda. Sá notandi opnar recordingUrl í umbeðnu fyrirtæki, byrjar upptöku, framkvæmir verkefnið og stöðvar í sömu setu. Get les upptökuna sem inniheldur aðeins hluti; Analyse leggur til breytingar án þess að undirbúa eða beita þeim.';
        NotesTxt: Label 'The native recorder preserves direct and indirect rights. Stop recording saves the recorded objects and rights only; no permission set is created. Unused means not observed in this task, not safe to remove. SUPER/SECURITY and sets granting security administration or wildcard table-data access are excluded from proposals. No assignments are removed automatically. Prepare proposal on the recording page stages a bundle; an administrator confirms it on the existing CSP confirmation page. A permission set in the proposal is created only when the administrator applies it. Framework exclusions and cover ranking are documented in the recording guide.', Locked = true;
        RightsTxt: Label 'The user who records needs the permission set BIFROST CSPRec ori in the requested company, or the same rights from other permission sets, and a licence that allows the page CSP Permission Recording. ', Locked = true;
        PrepareRightsTxt: Label 'Prepare succeeds without them and says so in warnings; add the permission set with CSP.AccessControl.Prepare before the user opens recordingUrl.', Locked = true;
        UserTxt: Label 'Existing user security ID or userName; supply exactly one.', Comment = 'is-IS=Öryggisauðkenni notanda eða userName sem er til; tilgreindu nákvæmlega eitt.';
        CompanyTxt: Label 'Existing company; default current company.', Comment = 'is-IS=Fyrirtæki sem er til; sjálfgefið er núverandi fyrirtæki.';
        TaskTxt: Label 'Task description, 1 to 250 characters. Do not include personal or business record data.', Comment = 'is-IS=Verkefnalýsing, 1 til 250 stafir. Ekki hafa persónuupplýsingar eða viðskiptagögn með.';
        IdTxt: Label 'Recording GUID. Required for Analyse. Get with an ID includes entries; without it lists recording headers.', Comment = 'is-IS=GUID upptöku. Áskilið fyrir Analyse. Get með auðkenni inniheldur færslur; án þess birtast hausar upptaka.';
        PagingTxt: Label 'List paging: limit 1 to 500 (default 100), offset 0 or greater.', Comment = 'is-IS=Síðuskipting lista: limit 1 til 500 (sjálfgefið 100), offset 0 eða meira.';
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
    /// <summary>Documents the fields each type returns at the top level of its answer.</summary>
    procedure GetResponse(MessageType: Enum "Message Type ori"; var Response: JsonObject): Boolean
    var
        Fields: JsonArray;
    begin
        case MessageType of
            MessageType::"CSP.PermissionRecording.Prepare":
                begin
                    AddHeaderFields(Fields, '');
                    AddWarnings(Fields);
                end;
            MessageType::"CSP.PermissionRecording.Get":
                AddGetFields(Fields);
            MessageType::"CSP.PermissionRecording.Analyse":
                AddAnalyseFields(Fields);
        end;
        Response.Add('fields', Fields);
        exit(MessageType.AsInteger() <> 0);
    end;

    local procedure AddHeaderFields(var Fields: JsonArray; Presence: Text)
    begin
        AddField(Fields, 'recordingId', 'string', Presence + 'Recording GUID. Send it to CSP.PermissionRecording.Get and CSP.PermissionRecording.Analyse.');
        AddField(Fields, 'userSecurityId', 'string', Presence + 'Security ID of the user who must make the recording.');
        AddField(Fields, 'companyName', 'string', Presence + 'Company in which the task is recorded.');
        AddField(Fields, 'task', 'string', Presence + 'Task description from the request.');
        AddField(Fields, 'state', 'string', Presence + 'requested, recording, recorded, applied or discarded; the same in all languages. Analyse needs recorded.');
        AddField(Fields, 'draftRoleId', 'string', Presence + 'Preferred ID for the permission set in the proposal. It does not mean that the set exists; the ID used is in proposal.steps of CSP.PermissionRecording.Analyse.');
        AddField(Fields, 'entryCount', 'integer', Presence + 'Number of recorded objects; 0 until the recording is stopped.');
        AddField(Fields, 'recordingUrl', 'string', Presence + 'Link to the recording page. The requested user opens it to start and stop the recording.');
        AddField(Fields, 'changeRequestId', 'string', Presence + 'GUID of the staged change request. The empty GUID (00000000-0000-0000-0000-000000000000) until a proposal is staged.');
    end;

    local procedure AddWarnings(var Fields: JsonArray)
    var
        Children: JsonArray;
    begin
        AddField(Children, 'code', 'string', 'RecordingPermissionMissing: the user lacks one or more rights in BIFROST CSPRec ori. RecordingLicenceLimited: the permission sets give the rights, but the licence limits them. RecordingPermissionNotChecked: the caller may not view the rights of the user, or they could not be read.');
        AddField(Children, 'message', 'string', 'The warning in the language of the call.');
        AddField(Children, 'parameter', 'string', 'The parameter that named the user: userSecurityId or userName.');
        AddField(Children, 'nextStep', 'string', 'What to do before the user opens recordingUrl, in the language of the call.');
        AddParent(Fields, 'warnings', 'array', 'Only when the user cannot record in the requested company or it could not be checked. The recording is prepared all the same.', Children);
    end;

    local procedure AddGetFields(var Fields: JsonArray)
    var
        Children: JsonArray;
        WithIdTok: Label 'Only with recordingId in the request. ', Locked = true;
        WithoutIdTok: Label 'Only without recordingId in the request. ', Locked = true;
    begin
        AddHeaderFields(Fields, WithIdTok);
        AddRightsFields(Children, 'Recorded right: None, Yes or Indirect.');
        AddParent(Fields, 'entries', 'array', WithIdTok + 'Recorded objects, without record data. An empty array when nothing is recorded.', Children);
        Clear(Children);
        AddHeaderFields(Children, '');
        AddParent(Fields, 'recordings', 'array', WithoutIdTok + 'Recording headers of this page, without entries.', Children);
        AddField(Fields, 'totalCount', 'integer', WithoutIdTok + 'Number of all recordings.');
        AddField(Fields, 'count', 'integer', WithoutIdTok + 'Number of recordings in this answer.');
        AddField(Fields, 'hasMore', 'boolean', WithoutIdTok + 'True when more recordings follow; repeat with offset + count.');
    end;

    local procedure AddAnalyseFields(var Fields: JsonArray)
    var
        Children: JsonArray;
    begin
        AddField(Fields, 'recordingId', 'string', 'GUID of the analysed recording.');
        AddRightsFields(Children, 'Missing right: Yes or Indirect; None when this item is about another right.');
        AddParent(Fields, 'missing', 'array', 'Recorded rights that the user does not have, one item per object and right.', Children);
        Clear(Children);
        AddRightsFields(Children, 'Recorded right: None, Yes or Indirect.');
        AddParent(Fields, 'frameworkExcluded', 'array', 'Recorded reads of system and recorder tables that the analysis leaves out.', Children);
        AddUnusedSets(Fields);
        AddStandardCover(Fields);
        Clear(Children);
        AddRightsFields(Children, 'Right to grant: None, Yes or Indirect.');
        AddParent(Fields, 'fallbackPermissions', 'array', 'Missing rights that standardCover does not give, one item per object. The proposal puts them in a new permission set.', Children);
        AddProposal(Fields);
        AddField(Fields, 'partial', 'boolean', 'Always false. An analysis that cannot be completed is refused.');
    end;

    local procedure AddUnusedSets(var Fields: JsonArray)
    var
        Children: JsonArray;
    begin
        AddField(Children, 'roleId', 'string', 'Permission set ID.');
        AddField(Children, 'scope', 'string', 'System or Tenant.');
        AddField(Children, 'appId', 'string', 'App ID of the permission set; the empty GUID when it belongs to no app.');
        AddField(Children, 'source', 'string', 'Direct, or SecurityGroup: followed by the security group code.');
        AddField(Children, 'protected', 'boolean', 'True for SUPER, SECURITY and other sets with security administration or wildcard table data access.');
        AddField(Children, 'removeAutomatically', 'boolean', 'Always false. Nothing is removed automatically.');
        AddParent(Fields, 'unusedSets', 'array', 'Assigned permission sets that this recording did not use. Not a sign that they are safe to remove.', Children);
    end;

    local procedure AddStandardCover(var Fields: JsonArray)
    var
        App: JsonArray;
        Children: JsonArray;
        Entries: JsonArray;
        Path: JsonArray;
        Rights: JsonArray;
        SetRightTok: Label 'None, Direct or Indirect.', Locked = true;
    begin
        AddRights(Rights, SetRightTok);
        AddField(App, 'id', 'string', 'App ID.');
        AddField(App, 'name', 'string', 'App name.');
        AddField(App, 'publisher', 'string', 'App publisher.');
        AddField(Path, 'roleId', 'string', 'Permission set ID.');
        AddField(Path, 'appId', 'string', 'App ID of the permission set.');
        AddField(Path, 'scope', 'string', 'System or Tenant.');
        AddField(Path, 'excluded', 'boolean', 'True when this step is reached through an exclusion.');
        AddField(Entries, 'objectId', 'integer', 'Object ID of the permission entry; 0 means all objects.');
        AddField(Entries, 'wildcard', 'boolean', 'True when objectId is 0.');
        AddField(Entries, 'excluded', 'boolean', 'True when the entry removes the right.');
        AddParent(Entries, 'path', 'array', 'Permission sets from the suggested set to the set that has the entry.', Path);
        AddParent(Entries, 'permissions', 'object', 'Rights in this entry.', Rights);

        AddField(Children, 'roleId', 'string', 'Permission set ID.');
        AddField(Children, 'name', 'string', 'Permission set name.');
        AddField(Children, 'scope', 'string', 'Always System: only permission sets from apps are suggested.');
        AddParent(Children, 'app', 'object', 'App that has the permission set.', App);
        AddParent(Children, 'grantingEntries', 'array', 'Permission entries behind the right.', Entries);
        AddField(Children, 'excluded', 'boolean', 'True when an exclusion removes the right.');
        AddField(Children, 'indirectOnly', 'boolean', 'True when a requested right is only indirect.');
        AddField(Children, 'objectCount', 'integer', 'Number of objects the permission set covers. Fewer is narrower.');
        AddField(Children, 'broad', 'boolean', 'True for SUPER and SECURITY.');
        AddParent(Children, 'effectivePermissions', 'object', 'Rights of the whole permission set on the object.', Rights);
        AddParent(Fields, 'standardCover', 'array', 'At most two existing permission sets that together give the most missing rights. Empty when none fits.', Children);
    end;

    local procedure AddProposal(var Fields: JsonArray)
    var
        Children: JsonArray;
        Messages: JsonArray;
        Steps: JsonArray;
    begin
        AddField(Steps, 'type', 'integer', 'Change type: 0 = permission set assignment, 40 = new permission set.');
        AddField(Steps, 'payload', 'object', 'Values of the step. Type 0: see the parameters of CSP.AccessControl.Prepare. Type 40: see payload in CSP.PermissionSets.Prepare.');
        AddField(Messages, 'type', 'string', 'CSP.PermissionSets.Prepare or CSP.AccessControl.Prepare.');
        AddField(Messages, 'data', 'object', 'Request data for that message type; its help describes the content.');
        AddParent(Children, 'steps', 'array', 'Changes in the order in which they are applied. Empty when nothing is missing.', Steps);
        AddParent(Children, 'messages', 'array', 'The same changes as requests, one per step.', Messages);
        AddField(Children, 'requiresConfirmation', 'boolean', 'Always true. An administrator confirms the changes.');
        AddField(Children, 'removals', 'array', 'Always an empty array. No assignment is removed.');
        AddField(Children, 'retainsRecordingDraft', 'boolean', 'Always false. No draft permission set is created; the recorded rights are in entries of CSP.PermissionRecording.Get.');
        AddParent(Fields, 'proposal', 'object', 'Suggested changes. Nothing is staged or applied.', Children);
    end;

    local procedure AddRightsFields(var Fields: JsonArray; RightDescription: Text)
    begin
        AddField(Fields, 'objectType', 'integer', 'Object type number as in the permission tables, for example 0 = table data and 5 = codeunit.');
        AddField(Fields, 'objectId', 'integer', 'Object ID.');
        AddRights(Fields, RightDescription);
    end;

    local procedure AddRights(var Fields: JsonArray; RightDescription: Text)
    var
        Index: Integer;
    begin
        for Index := 1 to 5 do
            AddField(Fields, SelectStr(Index, 'read,insert,modify,delete,execute'), 'string', RightDescription);
    end;

    local procedure AddField(var Fields: JsonArray; Name: Text; JsonType: Text; Description: Text)
    var
        Contract: Codeunit "Msg Contract Mgt ori";
    begin
        Fields.Add(Contract.ResponseField(Name, JsonType, Description));
    end;

    local procedure AddParent(var Fields: JsonArray; Name: Text; JsonType: Text; Description: Text; Children: JsonArray)
    var
        Contract: Codeunit "Msg Contract Mgt ori";
        Item: JsonObject;
    begin
        Item := Contract.ResponseField(Name, JsonType, Description);
        Item.Add('children', Children.Clone().AsArray());
        Fields.Add(Item);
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
    var
        Preconditions: JsonArray;
    begin
        if MessageType = MessageType::"CSP.PermissionRecording.Prepare" then
            Effect.Add('effect', 'write')
        else
            Effect.Add('effect', 'read');
        Effect.Add('changes', OverviewTxt);
        Effect.Add('idempotent', MessageType <> MessageType::"CSP.PermissionRecording.Prepare");
        Effect.Add('permissionSet', GateTxt);
        if MessageType = MessageType::"CSP.PermissionRecording.Prepare" then begin
            Preconditions.Add(RightsTxt + PrepareRightsTxt);
            Effect.Add('preconditions', Preconditions);
        end;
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
        Workflow.Add('text', OverviewTxt + ' ' + RightsTxt + PrepareRightsTxt);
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
            Response.ReadFrom('{"status":"Success","recordingId":"11111111-1111-4111-8111-111111111111","state":"requested","recordingUrl":"<recording page for the demo user>"}');
            Item.Add('response', Response);
        end else begin
            Request.ReadFrom('{"recordingId":"11111111-1111-4111-8111-111111111111"}');
            Item.Add('request', Request);
        end;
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
        Notes := NotesTxt + ' ' + RightsTxt + PrepareRightsTxt;
        exit(MessageType.AsInteger() <> 0);
    end;
}

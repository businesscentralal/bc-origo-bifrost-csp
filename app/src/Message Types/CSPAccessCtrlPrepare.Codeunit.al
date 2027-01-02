namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Environment;
using System.Security.AccessControl;

/// <summary>
/// Implementation of the <c>CSP.AccessControl.Prepare</c> message type. Prepares a permission set add or remove for a
/// user as a CSP change request and returns the link to the CSP Change Confirmation page. It writes only the change
/// request and its audit row; Access Control changes only when a person chooses Apply on that page.
/// </summary>
codeunit 73741121 "CSP AccessCtrl Prepare ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "Access Control" = r,
                  tabledata "Aggregate Permission Set" = r,
                  tabledata User = r,
                  tabledata Company = r;

    var
        AddTok: Label 'Add', Locked = true;
        RemoveTok: Label 'Remove', Locked = true;
        ExtendTok: Label 'Extend', Locked = true;
        SystemTok: Label 'System', Locked = true;
        TenantTok: Label 'Tenant', Locked = true;
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;
        MissingParameterErr: Label 'The parameter %1 is missing.', Comment = '%1 = the parameter name, is-IS=Færibreytuna %1 vantar.';
        MissingUserErr: Label 'Send userSecurityId or userName to name the user.', Comment = 'is-IS=Sendu userSecurityId eða userName til að tilgreina notandann.';
        BadActionErr: Label 'The action must be Add, Remove or Extend.', Comment = 'is-IS=Aðgerðin verður að vera Add, Remove eða Extend.';
        BadScopeErr: Label 'The scope must be System or Tenant.', Comment = 'is-IS=Umfangið verður að vera System eða Tenant.';
        BadGuidErr: Label 'The parameter %1 must be a GUID.', Comment = '%1 = the parameter name, is-IS=Færibreytan %1 verður að vera GUID.';
        BadBooleanErr: Label 'The parameter %1 must be true or false.', Comment = '%1 = the parameter name, is-IS=Færibreytan %1 verður að vera true eða false.';
        UserNotFoundErr: Label 'The user %1 does not exist.', Comment = '%1 = the user name or id as sent, is-IS=Notandinn %1 er ekki til.';
        RoleNotFoundErr: Label 'The permission set %1 does not exist.', Comment = '%1 = the role id, is-IS=Heimildasamstæðan %1 er ekki til.';
        RoleAmbiguousErr: Label 'More than one permission set has the id %1. Send appId and scope to choose one.', Comment = '%1 = the role id, is-IS=Fleiri en ein heimildasamstæða hefur auðkennið %1. Sendu appId og scope til að velja eina.';
        CompanyNotFoundErr: Label 'The company %1 does not exist.', Comment = '%1 = the company name, is-IS=Fyrirtækið %1 er ekki til.';
        NotPossibleErr: Label 'The change cannot be prepared: %1', Comment = '%1 = the reason, is-IS=Ekki er hægt að undirbúa breytinguna: %1';
        NextStepLbl: Label 'Open confirmUrl in Business Central and choose Apply before expiresAt. Nothing changes until then.', Comment = 'is-IS=Opnaðu confirmUrl í Business Central og veldu Framkvæma fyrir expiresAt. Engu er breytt fyrr en þá.';
        ActionValuesLbl: Label 'Add, Remove or Extend', Comment = 'is-IS=Add, Remove eða Extend';
        ScopeValuesLbl: Label 'System or Tenant', Comment = 'is-IS=System eða Tenant';
        GuidFormatLbl: Label 'A GUID, for example 00000000-0000-0000-0000-000000000000', Comment = 'is-IS=GUID, til dæmis 00000000-0000-0000-0000-000000000000';
        BooleanValuesLbl: Label 'true or false', Comment = 'is-IS=true eða false';
        AppIdAndScopeLbl: Label 'appId and scope', Comment = 'is-IS=appId og scope';
        UserIdOrNameLbl: Label 'userSecurityId or userName', Comment = 'is-IS=userSecurityId eða userName';
        FixUserLbl: Label 'Check the user name or security id in the Users list, then repeat the call.', Comment = 'is-IS=Athugaðu notandanafnið eða öryggisauðkennið í notendalistanum og endurtaktu kallið.';
        FixRoleLbl: Label 'Check the permission set id in the Permission Sets list, then repeat the call.', Comment = 'is-IS=Athugaðu auðkenni heimildasamstæðunnar í lista yfir heimildasamstæður og endurtaktu kallið.';
        FixCompanyLbl: Label 'Send an existing company name, or leave companyName out for all companies.', Comment = 'is-IS=Sendu heiti fyrirtækis sem er til, eða slepptu companyName fyrir öll fyrirtæki.';
        FixPreconditionLbl: Label 'Check the current permission sets of the user, then prepare a change that is still needed.', Comment = 'is-IS=Athugaðu núverandi heimildasamstæður notandans og undirbúðu breytingu sem enn er þörf á.';
        FixReasonLbl: Label 'Send reason with the purpose of the access, then repeat the call.', Comment = 'is-IS=Sendu reason með tilgangi aðgangsins og endurtaktu kallið.';
        FixConsentLbl: Label 'Send approveAutoRevoke as true if the access may be removed automatically at the end time, then repeat the call.', Comment = 'is-IS=Sendu approveAutoRevoke sem true ef fjarlægja má aðganginn sjálfkrafa á lokatíma og endurtaktu kallið.';
        FixReminderLbl: Label 'Send reminderMinutes from 0 to 10080, or leave it out, then repeat the call.', Comment = 'is-IS=Sendu reminderMinutes frá 0 til 10080, eða slepptu því, og endurtaktu kallið.';
        FixValidUntilLbl: Label 'Correct validUntil as the error says, then repeat the call.', Comment = 'is-IS=Leiðréttu validUntil eins og villan segir til um og endurtaktu kallið.';
        FixInputLbl: Label 'Correct the parameter and repeat the call.', Comment = 'is-IS=Leiðréttu færibreytuna og endurtaktu kallið.';
        BadDateTimeErr: Label 'The parameter %1 must be a date and time in ISO 8601 format, for example 2026-12-05T16:00:00Z.', Comment = '%1 = the parameter name, is-IS=Færibreytan %1 verður að vera dagsetning og tími á ISO 8601 sniði, til dæmis 2026-12-05T16:00:00Z.';
        BadIntegerErr: Label 'The parameter %1 must be a whole number.', Comment = '%1 = the parameter name, is-IS=Færibreytan %1 verður að vera heiltala.';
        DateTimeValuesLbl: Label 'An ISO 8601 date and time, for example 2026-12-05T16:00:00Z', Comment = 'is-IS=Dagsetning og tími á ISO 8601 sniði, til dæmis 2026-12-05T16:00:00Z';
        WholeNumberLbl: Label 'A whole number from 0 to 10080', Comment = 'is-IS=Heiltala frá 0 til 10080';
        DefaultEndLbl: Label '2 hours after Apply', Comment = 'is-IS=2 klukkustundir eftir að beiðnin er framkvæmd';
        PendingTok: Label 'Pending', Locked = true;

    /// <summary>Visible only to Support/CSP users who may prepare change requests.</summary>
    /// <returns>True when the CSP gate passes and the user may create change requests.</returns>
    procedure IsEnabled(): Boolean
    var
        Request: Record "CSP Change Request ori";
        CspGate: Codeunit "CSP Gate ori";
    begin
        exit(CspGate.IsEnabled() and Request.WritePermission());
    end;

    /// <summary>The type has no filter table.</summary>
    /// <returns>Zero.</returns>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Describes this message type for callers selecting an operation.</summary>
    /// <returns>The description in the current language.</returns>
    procedure GetDescription(): Text[250]
    var
        DescriptionLbl: Label 'Prepares adding or removing a permission set for a user as a change request and returns the link where a person confirms it. Changes no permissions itself.', Comment = 'is-IS=Undirbýr að bæta heimildasamstæðu við notanda eða fjarlægja hana sem breytingarbeiðni og skilar tenglinum þar sem einstaklingur staðfestir hana. Breytir sjálf engum heimildum.';
    begin
        exit(CopyStr(DescriptionLbl, 1, 250));
    end;

    /// <summary>Search keywords for Discovery.</summary>
    /// <returns>Comma-separated keywords in the current language.</returns>
    procedure GetKeywords(): Text
    var
        KeywordsLbl: Label 'grant permission set, revoke permission set, assign role to user, remove role from user, access control change request, CSP permission change', Comment = 'is-IS=veita heimildasamstæðu, afturkalla heimildasamstæðu, úthluta hlutverki á notanda, fjarlægja hlutverk af notanda, breytingarbeiðni aðgangsstýringar, CSP heimildabreyting';
    begin
        exit(KeywordsLbl);
    end;

    /// <summary>Selection text for Discovery.</summary>
    /// <returns>The selection description in the current language.</returns>
    procedure GetSelectionDescription(): Text
    var
        SelectionLbl: Label 'Use to stage a permission set grant or removal for a user; a person applies it from the returned link.', Comment = 'is-IS=Notaðu til að undirbúa veitingu eða fjarlægingu heimildasamstæðu fyrir notanda; einstaklingur framkvæmir hana úr tenglinum sem er skilað.';
    begin
        exit(SelectionLbl);
    end;

    /// <summary>Supplies the envelope chapter: the request has no subject record and carries data.</summary>
    /// <param name="Envelope">Out: the envelope chapter.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Subject: JsonObject;
        Forms: JsonArray;
    begin
        Clear(Envelope);
        Subject.Add('use', 'notUsed');
        Subject.Add('forms', Forms);
        Subject.Add('description', 'The change is named in data; the message has no subject record.');
        Envelope.Add('subject', Subject);
        Envelope.Add('dataRequired', true);
        Envelope.Add('version', '1.0');
        Envelope.Add('contentType', 'text/json');
        exit(true);
    end;

    /// <summary>Declares that this type supplies no target chapter.</summary>
    /// <param name="Target">Unchanged; callers must ignore this value when the procedure returns false.</param>
    /// <returns>False; this chapter is not supplied.</returns>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Supplies the parameters chapter.</summary>
    /// <param name="Parameters">Out: the parameter list.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        ActionParameter: JsonObject;
        ScopeParameter: JsonObject;
        Allowed: JsonArray;
        ScopeAllowed: JsonArray;
    begin
        Clear(Parameters);
        ActionParameter := ContractMgt.Parameter('action', 'string', true, 'Add assigns the permission set to the user; Remove takes it away.');
        Allowed.Add(AddTok);
        Allowed.Add(RemoveTok);
        Allowed.Add(ExtendTok);
        ActionParameter.Add('allowed', Allowed);
        Parameters.Add(ActionParameter);
        Parameters.Add(ContractMgt.Parameter('userSecurityId', 'string', false, 'The User Security ID of the user. Send this or userName.'));
        Parameters.Add(ContractMgt.Parameter('userName', 'string', false, 'The user name of the user, used when userSecurityId is not sent.'));
        Parameters.Add(ContractMgt.Parameter('roleId', 'string', true, 'The permission set id (Role ID), for example D365 BASIC.'));
        ScopeParameter := ContractMgt.Parameter('scope', 'string', false, 'System or Tenant. Omitted, the scope of the single permission set with this roleId is used.');
        ScopeAllowed.Add(SystemTok);
        ScopeAllowed.Add(TenantTok);
        ScopeParameter.Add('allowed', ScopeAllowed);
        Parameters.Add(ScopeParameter);
        Parameters.Add(ContractMgt.Parameter('appId', 'string', false, 'The id of the app that ships the permission set. Omitted, the app of the single permission set with this roleId is used.'));
        Parameters.Add(ContractMgt.Parameter('companyName', 'string', false, 'Limits the assignment to one company. Omitted, the assignment covers all companies.'));
        Parameters.Add(ContractMgt.Parameter('validUntil', 'string', false, 'For SUPER and SECURITY the Add is always time-bound: omitted, the access ends 2 hours after the request is applied; the end time can be at most 8 hours after the check time. For other permission sets it makes the Add time-bound: the end time in ISO 8601, for example 2026-12-05T16:00:00Z, rounded down to whole seconds. Required for Extend (the new end time). Needs reason and approveAutoRevoke true. A request is time-bound when it is Extend, Add with validUntil, or Add of SUPER or SECURITY. Remove does not read validUntil.'));
        Parameters.Add(ContractMgt.Parameter('reason', 'string', false, 'Why the elevated access is needed. Required when the request is time-bound: Extend, Add with validUntil, and every Add of SUPER or SECURITY. A number or boolean is stored as its text; null, an empty text, an object or an array counts as missing. Read only when the request is time-bound (see validUntil), otherwise ignored.'));
        Parameters.Add(ContractMgt.Parameter('ticketReference', 'string', false, 'The support ticket the access belongs to. A number or boolean is stored as its text; null, an empty text, an object or an array is stored as empty. Read only when the request is time-bound (see validUntil), otherwise ignored.'));
        Parameters.Add(ContractMgt.Parameter('reminderMinutes', 'integer', false, 'Minutes before the end time when the access is flagged as expiring, 0 to 10080 (default 0). A whole number; a JSON number with decimals is rounded to a whole number before the range is checked. Read only when the request is time-bound (see validUntil), otherwise ignored.'));
        Parameters.Add(ContractMgt.Parameter('approveAutoRevoke', 'boolean', false, 'Must be true when the request is time-bound (Extend, Add with validUntil, and every Add of SUPER or SECURITY): whoever applies the request also approves the scheduled revoke at the end time (decision D5, option a). The revoke is audited as auto-revoke by pre-approval. Read only when the request is time-bound (see validUntil), otherwise ignored.'));
        Parameters.Add(ContractMgt.Parameter('requireDifferentConfirmer', 'boolean', false, 'True requires that someone other than the caller applies the change. Optional for other permission sets (default false); for SUPER and SECURITY, Add and Remove, it is always true whatever is sent.'));
        exit(true);
    end;

    /// <summary>Supplies the response chapter.</summary>
    /// <param name="Response">Out: the response chapter.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
    begin
        Clear(Response);
        Response.Add('contentType', 'text/json');
        Response.Add('description', 'The prepared change request. Nothing is applied yet.');
        Response.Add('status', 'Success');
        Response.Add('payloadPath', 'data');
        Fields.Add(ContractMgt.ResponseField('requestId', 'string', 'The id of the change request.'));
        Fields.Add(ContractMgt.ResponseField('status', 'string', 'Always Pending.'));
        Fields.Add(ContractMgt.ResponseField('confirmUrl', 'string', 'The Business Central link that opens the CSP Change Confirmation page for this request.'));
        Fields.Add(ContractMgt.ResponseField('expiresAt', 'string', 'The time after which the request can no longer be applied (UTC, ISO 8601).'));
        Fields.Add(ContractMgt.ResponseField('summary', 'string', 'What the change does, in the caller language.'));
        Fields.Add(ContractMgt.ResponseField('action', 'string', 'Add or Remove.'));
        Fields.Add(ContractMgt.ResponseField('userSecurityId', 'string', 'The User Security ID of the user.'));
        Fields.Add(ContractMgt.ResponseField('userName', 'string', 'The user name of the user.'));
        Fields.Add(ContractMgt.ResponseField('roleId', 'string', 'The permission set id.'));
        Fields.Add(ContractMgt.ResponseField('scope', 'string', 'System or Tenant.'));
        Fields.Add(ContractMgt.ResponseField('appId', 'string', 'The app of the permission set; empty for a tenant permission set without an app.'));
        Fields.Add(ContractMgt.ResponseField('companyName', 'string', 'The company the assignment is limited to; empty for all companies.'));
        Fields.Add(ContractMgt.ResponseField('validUntil', 'string', 'Only for time-bound requests: the end time (ISO 8601, whole seconds).'));
        Fields.Add(ContractMgt.ResponseField('defaultEnd', 'string', 'Only for SUPER and SECURITY without validUntil: 2 hours after Apply. The end time is set when the request is applied.'));
        Fields.Add(ContractMgt.ResponseField('approveAutoRevoke', 'boolean', 'Only for time-bound requests (also the default end of SUPER and SECURITY): true, the apply also approves the auto-revoke.'));
        Fields.Add(ContractMgt.ResponseField('requireDifferentConfirmer', 'boolean', 'Whether someone other than the caller must apply the change. Always true for SUPER and SECURITY.'));
        Fields.Add(ContractMgt.ResponseField('privileged', 'boolean', 'True when the change adds or removes SUPER or SECURITY; then someone other than the caller must apply it and the confirmation page shows a warning.'));
        Fields.Add(ContractMgt.ResponseField('nextStep', 'string', 'What the person who applies the change does next.'));
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Supplies the errors chapter.</summary>
    /// <param name="Errors">Out: the error list.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Errors);
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user (no BIFROST CSP ori or BIFROST CSPFull ori).', 'Ask a user administrator to assign BIFROST CSP ori, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::MissingParameter, 'action or roleId is missing, or neither userSecurityId nor userName is sent.', 'Send the missing parameter.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, 'action is not Add, Remove or Extend, validUntil of an Add or Extend is not an ISO 8601 date and time, scope is not System or Tenant, userSecurityId or appId is not a GUID, or requireDifferentConfirmer is not a boolean. Only when the request is time-bound (see validUntil): reminderMinutes cannot be read as a whole number (for example the text x, 1.5 sent as text, an empty text or null), or approveAutoRevoke is not a boolean.', 'Correct the parameter and repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, 'The user, the permission set or the company does not exist.', 'Check the name or id, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PreconditionFailed, 'The change is not possible now: the user already has the permission set (Add), does not have it (Remove, Extend), validUntil is not in the future, validUntil for SUPER or SECURITY is more than 8 hours ahead, an Extend of SUPER or SECURITY would end more than 8 hours after the first grant, reason is empty, approveAutoRevoke is not true, reminderMinutes is outside 0 to 10080, Extend finds no active time-bound access or the new end time is not later, the last enabled SUPER user would lose SUPER, or more than one permission set has the roleId.', 'When the answer names validUntil, reason, approveAutoRevoke or reminderMinutes, correct that parameter as nextStep says. Otherwise check the current assignments; send appId and scope when the roleId is ambiguous.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, 'The request contains a key this type does not accept.', 'Remove the key.'));
        exit(true);
    end;

    /// <summary>Supplies the effect chapter: a write of the change request only.</summary>
    /// <param name="Effect">Out: the effect chapter.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Preconditions: JsonArray;
    begin
        Clear(Effect);
        Effect.Add('effect', 'write');
        Effect.Add('changes', 'Creates one pending CSP change request and one audit row. Access Control is not changed: the permission set is added or removed only when a person chooses Apply on the CSP Change Confirmation page within 60 minutes.');
        Effect.Add('idempotent', false);
        Effect.Add('permissionSet', 'BIFROST CSP ori');
        Preconditions.Add('The caller holds BIFROST CSP ori or BIFROST CSPFull ori.');
        Preconditions.Add('The user and the permission set exist; for Add the user does not have it yet, for Remove the user has it.');
        Preconditions.Add('Remove never takes SUPER from the last enabled SUPER user.');
        Effect.Add('preconditions', Preconditions);
        exit(true);
    end;

    /// <summary>Declares that this type supplies no metering chapter.</summary>
    /// <param name="Metering">Unchanged; callers must ignore this value when the procedure returns false.</param>
    /// <returns>False; this chapter is not supplied.</returns>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Declares that this type supplies no related chapter yet.</summary>
    /// <param name="Related">Unchanged; callers must ignore this value when the procedure returns false.</param>
    /// <returns>False; this chapter is not supplied.</returns>
    procedure GetRelated(var Related: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Declares that this type supplies no workflow chapter.</summary>
    /// <param name="Workflow">Unchanged; callers must ignore this value when the procedure returns false.</param>
    /// <returns>False; this chapter is not supplied.</returns>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Supplies one example request and answer.</summary>
    /// <param name="Examples">Out: the examples.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Examples);
        Examples.Add(ContractMgt.Example('Prepare adding a permission set',
            '{"action":"Add","userName":"ANNA","roleId":"D365 BASIC"}',
            '{"status":"Success","data":{"requestId":"6f1c...","status":"Pending","confirmUrl":"https://businesscentral.dynamics.com/...","expiresAt":"2026-12-02T12:00:00Z","summary":"Add permission set D365 BASIC to user ANNA","action":"Add","roleId":"D365 BASIC","scope":"System","privileged":false}}'));
        exit(true);
    end;

    /// <summary>Supplies the English overview.</summary>
    /// <param name="Overview">Out: the overview text.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Prepares a permission set add or remove for one user as a CSP change request. The call checks the user, the permission set and the current assignment, stores a pending request and returns confirmUrl. ' +
            'Access Control changes only when a person with permission to change user permission sets opens confirmUrl in Business Central and chooses Apply. The request expires after 60 minutes, can be applied once, and is refused if the assignment changed after it was prepared. ' +
            'Only Support/CSP users (BIFROST CSP ori or BIFROST CSPFull ori) see and run this type.';
        exit(true);
    end;

    /// <summary>Supplies the notes chapter.</summary>
    /// <param name="Notes">Out: the notes text.</param>
    /// <returns>True; the chapter is supplied.</returns>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Adding SUPER or SECURITY is always time-bound: 2 hours after the request is applied unless validUntil is sent, and at most 8 hours in total from the first grant, extensions included; reason and approveAutoRevoke true are required. The stored end time is exact; the auto-revoke job runs every 5 minutes, so removal can be a few minutes late. Adding or removing SUPER or SECURITY always needs a second person: requireDifferentConfirmer is forced to true whatever is sent, privileged is true and the confirmation page shows a warning. For other permission sets requireDifferentConfirmer is optional; with true the caller cannot apply the change. ' +
            'When scope or appId is left out and more than one permission set has the roleId, the call is refused; send appId and scope.';
        exit(true);
    end;

    /// <summary>A write that stages a change: inbound.</summary>
    /// <returns>Inbound.</returns>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Inbound);
    end;

    /// <summary>Checks the gate and the request, then prepares the change request and returns its link.</summary>
    /// <param name="Argument">In: the request. Out: the prepared request, or an error response before any write.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        CspGate: Codeunit "CSP Gate ori";
        RequestJson: JsonObject;
        Payload: JsonObject;
        UserSid: Guid;
        UserName: Text;
        Action: Text;
        RoleId: Text;
        Privileged: Boolean;
        RequireDifferentConfirmer: Boolean;
    begin
        Argument.AssertVersion1();
        Argument.AssertIsLicensed();
        if CspGate.RefuseIfNotCsp(Argument) then
            exit;
        RequestJson := Argument.GetRequestJson();
        // Every refusal is answered before the first write.
        if not ReadAction(Argument, RequestJson, Action) then
            exit;
        if not ReadUser(Argument, RequestJson, UserSid, UserName) then
            exit;
        if not ReadRoleId(Argument, RequestJson, RoleId) then
            exit;
        if not BuildPayload(Argument, RequestJson, Action, UserSid, RoleId, Payload) then
            exit;
        if not ReadElevation(Argument, RequestJson, Action, Payload) then
            exit;
        if not ReadRequireDifferentConfirmer(Argument, RequestJson, RequireDifferentConfirmer) then
            exit;
        if not CheckApplicable(Argument, Payload) then
            exit;
        // Decision D3: granting or removing SUPER or SECURITY always needs a second person.
        Privileged := UpperCase(RoleId) in [SuperTok, SecurityTok];
        if Privileged then
            RequireDifferentConfirmer := true;
        RespondPrepared(Argument, Payload, Action, UserSid, UserName, RoleId, Privileged, RequireDifferentConfirmer);
    end;

    local procedure ReadAction(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; var Action: Text): Boolean
    var
        Token: JsonToken;
    begin
        if not RequestJson.Get('action', Token) then
            exit(RespondMissing(Argument, 'action'));
        Action := TokenText(Token);
        if Action = '' then
            exit(RespondMissing(Argument, 'action'));
        case LowerCase(Action) of
            LowerCase(AddTok):
                Action := AddTok;
            LowerCase(RemoveTok):
                Action := RemoveTok;
            LowerCase(ExtendTok):
                Action := ExtendTok;
            else begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, BadActionErr, 'action', Action, ActionValuesLbl, FixInputLbl);
                exit(false);
            end;
        end;
        exit(true);
    end;

    local procedure ReadUser(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; var UserSid: Guid; var UserName: Text): Boolean
    var
        User: Record User;
        Token: JsonToken;
        SidText: Text;
    begin
        if RequestJson.Get('userSecurityId', Token) then
            SidText := TokenText(Token);
        if SidText <> '' then begin
            if not Evaluate(UserSid, SidText) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadGuidErr, 'userSecurityId'), 'userSecurityId', SidText, GuidFormatLbl, FixInputLbl);
                exit(false);
            end;
            if not User.Get(UserSid) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(UserNotFoundErr, SidText), 'userSecurityId', SidText, '', FixUserLbl);
                exit(false);
            end;
            UserName := User."User Name";
            exit(true);
        end;
        if RequestJson.Get('userName', Token) then
            UserName := TokenText(Token);
        if UserName = '' then begin
            Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, MissingUserErr, 'userSecurityId', '', UserIdOrNameLbl, FixInputLbl);
            exit(false);
        end;
        if StrLen(UserName) <= MaxStrLen(User."User Name") then
            User.SetRange("User Name", CopyStr(UserName, 1, MaxStrLen(User."User Name")));
        if (StrLen(UserName) > MaxStrLen(User."User Name")) or not User.FindFirst() then begin
            Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(UserNotFoundErr, UserName), 'userName', UserName, '', FixUserLbl);
            exit(false);
        end;
        UserSid := User."User Security ID";
        UserName := User."User Name";
        exit(true);
    end;

    local procedure ReadRoleId(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; var RoleId: Text): Boolean
    var
        Token: JsonToken;
    begin
        if RequestJson.Get('roleId', Token) then
            RoleId := TokenText(Token);
        if RoleId = '' then
            exit(RespondMissing(Argument, 'roleId'));
        exit(true);
    end;

    local procedure BuildPayload(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; Action: Text; UserSid: Guid; RoleId: Text; var Payload: JsonObject): Boolean
    var
        AggregatePermissionSet: Record "Aggregate Permission Set";
        Company: Record Company;
        Token: JsonToken;
        ScopeText: Text;
        AppIdText: Text;
        CompanyText: Text;
        AppId: Guid;
    begin
        if RequestJson.Get('scope', Token) then
            ScopeText := TokenText(Token);
        if RequestJson.Get('appId', Token) then
            AppIdText := TokenText(Token);
        if RequestJson.Get('companyName', Token) then
            CompanyText := TokenText(Token);

        AggregatePermissionSet.SetRange("Role ID", CopyStr(RoleId, 1, MaxStrLen(AggregatePermissionSet."Role ID")));
        if StrLen(RoleId) > MaxStrLen(AggregatePermissionSet."Role ID") then begin
            Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(RoleNotFoundErr, RoleId), 'roleId', RoleId, '', FixRoleLbl);
            exit(false);
        end;
        if ScopeText <> '' then
            case LowerCase(ScopeText) of
                LowerCase(SystemTok):
                    AggregatePermissionSet.SetRange(Scope, AggregatePermissionSet.Scope::System);
                LowerCase(TenantTok):
                    AggregatePermissionSet.SetRange(Scope, AggregatePermissionSet.Scope::Tenant);
                else begin
                    Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, BadScopeErr, 'scope', ScopeText, ScopeValuesLbl, FixInputLbl);
                    exit(false);
                end;
            end;
        if AppIdText <> '' then begin
            if not Evaluate(AppId, AppIdText) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadGuidErr, 'appId'), 'appId', AppIdText, GuidFormatLbl, FixInputLbl);
                exit(false);
            end;
            AggregatePermissionSet.SetRange("App ID", AppId);
        end;
        if not AggregatePermissionSet.FindFirst() then begin
            Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(RoleNotFoundErr, RoleId), 'roleId', RoleId, '', FixRoleLbl);
            exit(false);
        end;
        if AggregatePermissionSet.Count() > 1 then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, StrSubstNo(RoleAmbiguousErr, RoleId), 'roleId', RoleId, AppIdAndScopeLbl, FixInputLbl);
            exit(false);
        end;
        if CompanyText <> '' then
            if (StrLen(CompanyText) > MaxStrLen(Company.Name)) or not Company.Get(CopyStr(CompanyText, 1, MaxStrLen(Company.Name))) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(CompanyNotFoundErr, CompanyText), 'companyName', CompanyText, '', FixCompanyLbl);
                exit(false);
            end;

        Payload.Add('action', Action);
        Payload.Add('userSecurityId', Format(UserSid, 0, 4));
        Payload.Add('roleId', AggregatePermissionSet."Role ID");
        if AggregatePermissionSet.Scope = AggregatePermissionSet.Scope::Tenant then
            Payload.Add('scope', TenantTok)
        else
            Payload.Add('scope', SystemTok);
        if not IsNullGuid(AggregatePermissionSet."App ID") then
            Payload.Add('appId', Format(AggregatePermissionSet."App ID", 0, 4));
        if CompanyText <> '' then
            Payload.Add('companyName', CompanyText);
        exit(true);
    end;

    local procedure ReadElevation(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; Action: Text; var Payload: JsonObject): Boolean
    var
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Token: JsonToken;
        ValidUntil: DateTime;
        Reminder: Integer;
        Consent: Boolean;
    begin
        if Action = RemoveTok then
            exit(true);
        if not RequestJson.Get('validUntil', Token) then begin
            if Action = ExtendTok then
                exit(RespondMissing(Argument, 'validUntil'));
            if not ((Action = AddTok) and ElevationMgt.IsPrivilegedRole(PayloadText(Payload, 'roleId'))) then
                exit(true);
            // SUPER and SECURITY are always time-bound: the end is DefaultMinutes after Apply.
            Payload.Add('useDefaultEnd', true);
        end else begin
            if not Evaluate(ValidUntil, TokenText(Token), 9) or (ValidUntil = 0DT) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadDateTimeErr, 'validUntil'), 'validUntil', TokenText(Token), DateTimeValuesLbl, FixInputLbl);
                exit(false);
            end;
            Payload.Add('validUntil', Format(ElevationMgt.NormalizeValidUntil(ValidUntil), 0, 9));
        end;
        if RequestJson.Get('reason', Token) then
            Payload.Add('reason', TokenText(Token));
        if RequestJson.Get('ticketReference', Token) then
            Payload.Add('ticketReference', TokenText(Token));
        if RequestJson.Get('reminderMinutes', Token) then begin
            if not TryReadInteger(Token, Reminder) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadIntegerErr, 'reminderMinutes'), 'reminderMinutes', TokenText(Token), WholeNumberLbl, FixInputLbl);
                exit(false);
            end;
            Payload.Add('reminderMinutes', Reminder);
        end;
        if RequestJson.Get('approveAutoRevoke', Token) then begin
            if not TryReadBoolean(Token, Consent) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadBooleanErr, 'approveAutoRevoke'), 'approveAutoRevoke', TokenText(Token), BooleanValuesLbl, FixInputLbl);
                exit(false);
            end;
            Payload.Add('approveAutoRevoke', Consent);
        end;
        exit(true);
    end;

    local procedure PayloadText(Payload: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if Payload.Get(PropertyName, Token) then
            exit(TokenText(Token));
        exit('');
    end;

    [TryFunction]
    local procedure TryReadInteger(Token: JsonToken; var Value: Integer)
    begin
        Value := Token.AsValue().AsInteger();
    end;

    local procedure ReadRequireDifferentConfirmer(var Argument: Record "Message Argument ori"; RequestJson: JsonObject; var RequireDifferentConfirmer: Boolean): Boolean
    var
        Token: JsonToken;
    begin
        RequireDifferentConfirmer := false;
        if not RequestJson.Get('requireDifferentConfirmer', Token) then
            exit(true);
        if Token.IsValue() then
            if Token.AsValue().IsNull() then
                exit(true);
        if not TryReadBoolean(Token, RequireDifferentConfirmer) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(BadBooleanErr, 'requireDifferentConfirmer'), 'requireDifferentConfirmer', TokenText(Token), BooleanValuesLbl, FixInputLbl);
            exit(false);
        end;
        exit(true);
    end;

    [TryFunction]
    local procedure TryReadBoolean(Token: JsonToken; var Value: Boolean)
    begin
        Value := Token.AsValue().AsBoolean();
    end;

    local procedure CheckApplicable(var Argument: Record "Message Argument ori"; Payload: JsonObject): Boolean
    var
        TempRequest: Record "CSP Change Request ori" temporary;
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
        Applier: Interface "CSP Change Applier ori";
        RefusedParameter: Text;
    begin
        TempRequest.Init();
        TempRequest.Type := "CSP Change Type ori"::AccessControl;
        TempRequest.SetPayload(Payload);
        TempRequest.Insert();
        Applier := TempRequest.Type;
        ElevationMgt.ClearRefusedParameter();
        if TryValidate(Applier, TempRequest) then
            exit(true);
        // A refusal without a key concerns the assignment itself, so action is the parameter to correct.
        RefusedParameter := ElevationMgt.GetRefusedParameter();
        if RefusedParameter = '' then
            RefusedParameter := 'action';
        Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, StrSubstNo(NotPossibleErr, GetLastErrorText()), RefusedParameter, '', '', FixRefusedText(RefusedParameter));
        exit(false);
    end;

    local procedure FixRefusedText(RefusedParameter: Text): Text
    begin
        case RefusedParameter of
            'validUntil':
                exit(FixValidUntilLbl);
            'reason':
                exit(FixReasonLbl);
            'approveAutoRevoke':
                exit(FixConsentLbl);
            'reminderMinutes':
                exit(FixReminderLbl);
            else
                exit(FixPreconditionLbl);
        end;
    end;

    [TryFunction]
    local procedure TryValidate(Applier: Interface "CSP Change Applier ori"; var Request: Record "CSP Change Request ori")
    begin
        Applier.Validate(Request);
    end;

    local procedure RespondPrepared(var Argument: Record "Message Argument ori"; Payload: JsonObject; Action: Text; UserSid: Guid; UserName: Text; RoleId: Text; Privileged: Boolean; RequireDifferentConfirmer: Boolean)
    var
        Request: Record "CSP Change Request ori";
        ChangeRequestMgt: Codeunit "CSP Change Request Mgt ori";
        ResponseJson: JsonObject;
        Data: JsonObject;
        Token: JsonToken;
        ConfirmUrl: Text;
        TargetKind: Enum "CSP Target Kind ori";
        TargetArgs: List of [Text];
        RequestId: Guid;
    begin
        case true of
            Action = ExtendTok:
                TargetKind := TargetKind::AccessExtend;
            (Action = AddTok) and Payload.Contains('validUntil'):
                TargetKind := TargetKind::AccessAddUntil;
            (Action = AddTok) and Payload.Contains('useDefaultEnd'):
                TargetKind := TargetKind::AccessAddDefault;
            Action = AddTok:
                TargetKind := TargetKind::AccessAdd;
            else
                TargetKind := TargetKind::AccessRemove;
        end;
        TargetArgs.Add(RoleId);
        TargetArgs.Add(UserName);
        if TargetKind in [TargetKind::AccessExtend, TargetKind::AccessAddUntil] then
            TargetArgs.Add(TimeText(Payload));
        RequestId := ChangeRequestMgt.Create("CSP Change Type ori"::AccessControl, Payload, TargetKind, TargetArgs, RequireDifferentConfirmer, ConfirmUrl);
        Request.Get(RequestId);

        Data.Add('requestId', LowerCase(Format(RequestId, 0, 4)));
        Data.Add('status', PendingTok);
        Data.Add('confirmUrl', ConfirmUrl);
        Data.Add('expiresAt', Format(Request."Expires At", 0, 9));
        Data.Add('summary', Request."Target Summary");
        Data.Add('action', Action);
        Data.Add('userSecurityId', LowerCase(Format(UserSid, 0, 4)));
        Data.Add('userName', UserName);
        Payload.Get('roleId', Token);
        Data.Add('roleId', TokenText(Token));
        Payload.Get('scope', Token);
        Data.Add('scope', TokenText(Token));
        if Payload.Get('appId', Token) then
            Data.Add('appId', LowerCase(TokenText(Token)))
        else
            Data.Add('appId', '');
        if Payload.Get('companyName', Token) then
            Data.Add('companyName', TokenText(Token))
        else
            Data.Add('companyName', '');
        if Payload.Contains('validUntil') then
            Data.Add('validUntil', TimeText(Payload))
        else
            if Payload.Contains('useDefaultEnd') then
                Data.Add('defaultEnd', DefaultEndLbl);
        if Payload.Contains('validUntil') or Payload.Contains('useDefaultEnd') then begin
            Payload.Get('approveAutoRevoke', Token);
            Data.Add('approveAutoRevoke', Token.AsValue().AsBoolean());
        end;
        Data.Add('requireDifferentConfirmer', RequireDifferentConfirmer);
        Data.Add('privileged', Privileged);
        Data.Add('nextStep', NextStepLbl);
        ResponseJson.Add('status', 'Success');
        ResponseJson.Add('data', Data);
        Argument.SetResponseJson(ResponseJson);
    end;

    local procedure TimeText(Payload: JsonObject): Text
    var
        Token: JsonToken;
    begin
        Payload.Get('validUntil', Token);
        exit(TokenText(Token));
    end;

    local procedure RespondMissing(var Argument: Record "Message Argument ori"; ParameterName: Text): Boolean
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, StrSubstNo(MissingParameterErr, ParameterName), ParameterName, '', '', FixInputLbl);
        exit(false);
    end;

    local procedure TokenText(Token: JsonToken): Text
    begin
        if not Token.IsValue() then
            exit('');
        if Token.AsValue().IsNull() then
            exit('');
        exit(Token.AsValue().AsText());
    end;
}

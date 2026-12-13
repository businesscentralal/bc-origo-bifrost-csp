namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>Reads company and user monthly quotas and the chargeable counts Foundation uses this month.</summary>
codeunit 73741190 "CSP Usage Limit Get ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    Permissions = tabledata User = r;

    var
        DescriptionTxt: Label 'Reads the company quota, the initial-user quota, this month''s chargeable count, and one user''s quota and count when a user is named.', Comment = 'is-IS=Les kvóta fyrirtækis, upphafskvóta notanda, gjaldskyldan fjölda þessa mánaðar og kvóta og fjölda eins notanda þegar notandi er nefndur.';
        KeywordsTxt: Label 'support, usage, quota', Comment = 'is-IS=stoðþjónusta, notkun, kvóti';
        BadUserErr: Label 'The property userSecurityId must be the security id of a user.', Comment = 'is-IS=Eigindin userSecurityId verður að vera öryggisauðkenni notanda.';
        UnknownUserErr: Label 'The user %1 does not exist.', Comment = '%1 = user security id, is-IS=Notandinn %1 er ekki til.';
        UnknownKeyErr: Label 'The property %1 is not a parameter of this message type.', Comment = '%1 = property name, is-IS=Eigindin %1 er ekki færibreyta þessarar skilaboðagerðar.';
        ReadFailedErr: Label 'The usage limits could not be read. %1', Comment = '%1 = the reason, is-IS=Ekki tókst að lesa notkunarmörkin. %1';
        ExpectedTxt: Label 'No properties, or userSecurityId of an existing user.', Comment = 'is-IS=Engar eigindir, eða userSecurityId notanda sem er til.';
        NextStepTxt: Label 'Remove the unknown property, or send the security id of a user, and repeat the call.', Comment = 'is-IS=Fjarlægðu óþekktu eigindina, eða sendu öryggisauðkenni notanda, og endurtaktu kallið.';
        UserKeyTok: Label 'userSecurityId', Locked = true;

    /// <summary>Uses the shared CSP access gate for discovery.</summary>
    /// <returns>True when the caller is a Support/CSP user.</returns>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>Parameters are documented in the contract; no implicit table filter.</summary>
    /// <returns>Zero.</returns>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized description.</summary>
    /// <returns>The description.</returns>
    procedure GetDescription(): Text[250]
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>This message reads data.</summary>
    /// <returns>Outbound.</returns>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Returns the quotas and this month's chargeable counts.</summary>
    /// <param name="Argument">The Bifrost request and response.</param>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Gate: Codeunit "CSP Gate ori";
        RequestJson: JsonObject;
        ResponseJson: JsonObject;
        UserSid: Guid;
        HasUser: Boolean;
        CompanyQuota: Integer;
        InitialQuota: Integer;
        CompanyCount: Integer;
        UserQuota: Integer;
        UserCount: Integer;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        RequestJson := Argument.GetRequestJson();
        if not TryReadRequest(RequestJson, HasUser, UserSid) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, CopyStr(GetLastErrorText(), 1, 250), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        if not TryReadQuotas(HasUser, UserSid, CompanyQuota, InitialQuota, CompanyCount, UserQuota, UserCount) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::PermissionDenied, StrSubstNo(ReadFailedErr, CopyStr(GetLastErrorText(), 1, 180)), '', '', ExpectedTxt, NextStepTxt);
            exit;
        end;
        ResponseJson.Add('companyQuota', CompanyQuota);
        ResponseJson.Add('initialUserQuota', InitialQuota);
        ResponseJson.Add('companyChargeableThisMonth', CompanyCount);
        if HasUser then begin
            ResponseJson.Add(UserKeyTok, Format(UserSid, 0, 4));
            ResponseJson.Add('userQuota', UserQuota);
            ResponseJson.Add('userChargeableThisMonth', UserCount);
        end;
        Argument.SetResponseJson(ResponseJson);
    end;

    /// <summary>Returns localized discovery keywords.</summary>
    /// <returns>The keywords.</returns>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsTxt);
    end;

    /// <summary>Returns the distinguishing description.</summary>
    /// <returns>The description.</returns>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Returns the help of the type.</summary>
    /// <param name="Argument">Receives the markdown help.</param>
    procedure GetMessageHelpAsMarkdownDocument(var Argument: Record "Message Argument ori")
    var
        Help: TextBuilder;
    begin
        Help.AppendLine('# CSP.UsageLimit.Get');
        Help.AppendLine();
        Help.AppendLine('Reads the company monthly quota, the initial-user monthly quota and the company chargeable count for this month. Send userSecurityId to also read that user''s quota and chargeable count. 0 means unlimited. The call changes nothing.');
        Help.AppendLine();
        Help.AppendLine('The counts are the ones the Foundation gate uses. A user without Bifrost user setup has quota 0 and count 0. This type is chargeable and has no exemption.');
        Argument.SetResponseMarkdown(Help.ToText());
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Envelope">Not used.</param>
    /// <returns>False.</returns>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Target">Not used.</param>
    /// <returns>False.</returns>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        exit(false);
    end;

    /// <summary>Declares the request parameters.</summary>
    /// <param name="Parameters">Receives the parameters chapter.</param>
    /// <returns>True.</returns>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Parameters);
        Parameters.Add(ContractMgt.Parameter(UserKeyTok, 'string', false, 'Security id of one user. Omit it to read only the company figures. 0 means unlimited on every quota in the response.'));
        exit(true);
    end;

    /// <summary>Declares the response fields.</summary>
    /// <param name="Response">Receives the response chapter.</param>
    /// <returns>True.</returns>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
    begin
        Clear(Response);
        Response.Add('contentType', 'text/json');
        Response.Add('description', 'The quotas and this month''s chargeable counts. 0 means unlimited.');
        Response.Add('status', 'Success');
        Response.Add('payloadPath', 'data');
        Fields.Add(ContractMgt.ResponseField('companyQuota', 'integer', 'Company monthly quota. 0 means unlimited.'));
        Fields.Add(ContractMgt.ResponseField('initialUserQuota', 'integer', 'Quota given to a new Bifrost user. 0 means unlimited.'));
        Fields.Add(ContractMgt.ResponseField('companyChargeableThisMonth', 'integer', 'Chargeable messages this month for the company, using the Foundation gate rules.'));
        Fields.Add(ContractMgt.ResponseField(UserKeyTok, 'string', 'Present only when the request named a user.'));
        Fields.Add(ContractMgt.ResponseField('userQuota', 'integer', 'That user''s monthly quota. 0 means unlimited or no Bifrost user setup. Present only when a user was named.'));
        Fields.Add(ContractMgt.ResponseField('userChargeableThisMonth', 'integer', 'That user''s chargeable count this month. Present only when a user was named.'));
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Declares the errors.</summary>
    /// <param name="Errors">Receives the errors chapter.</param>
    /// <returns>True.</returns>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Errors);
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user, or the usage figures cannot be read.', 'Ask a user administrator to assign BIFROST CSP ori, BIFROST CSPRead ori or BIFROST CSPFull ori, then repeat the call.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameter, 'A property is unknown, or userSecurityId is not the security id of a user.', 'Remove the unknown property or send a user security id, then repeat the call.'));
        exit(true);
    end;

    /// <summary>Declares the effect of the call.</summary>
    /// <param name="Effect">Receives the effect chapter.</param>
    /// <returns>True.</returns>
    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Preconditions: JsonArray;
    begin
        Clear(Effect);
        Effect.Add('effect', 'read');
        Effect.Add('changes', 'Reads quotas and counts. It writes nothing.');
        Effect.Add('idempotent', true);
        Effect.Add('permissionSet', 'BIFROST CSPRead ori');
        Preconditions.Add('The caller holds BIFROST CSP ori, BIFROST CSPRead ori or BIFROST CSPFull ori, or SUPER for all companies.');
        Effect.Add('preconditions', Preconditions);
        exit(true);
    end;

    /// <summary>Declares that the call is chargeable.</summary>
    /// <param name="Metering">Receives the metering chapter.</param>
    /// <returns>True.</returns>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        Clear(Metering);
        Metering.Add('kind', 'standard');
        Metering.Add('chargeable', true);
        Metering.Add('exemption', 'none');
        exit(true);
    end;

    /// <summary>Names the type that stages a change.</summary>
    /// <param name="Related">Receives the related chapter.</param>
    /// <returns>True.</returns>
    procedure GetRelated(var Related: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Related);
        Related.Add(ContractMgt.RelatedEntry('CSP.UsageLimit.Prepare', 'Stage a change to one or more of these quotas.'));
        exit(true);
    end;

    /// <summary>Not declared by this message type.</summary>
    /// <param name="Workflow">Not used.</param>
    /// <returns>False.</returns>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Returns a request that reads the company figures.</summary>
    /// <param name="Examples">Receives the examples.</param>
    /// <returns>True.</returns>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Clear(Examples);
        Examples.Add(ContractMgt.Example('Read the company usage limits',
            '{}',
            '{"status":"Success","data":{"companyQuota":0,"initialUserQuota":0,"companyChargeableThisMonth":0}}'));
        exit(true);
    end;

    /// <summary>Returns a one-sentence overview.</summary>
    /// <param name="Overview">Receives the overview.</param>
    /// <returns>True.</returns>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Reads the existing Foundation monthly quotas and this month''s chargeable counts. 0 means unlimited. The call changes nothing.';
        exit(true);
    end;

    /// <summary>Returns the help of the type as its notes chapter.</summary>
    /// <param name="Notes">Receives the notes.</param>
    /// <returns>True when the type has help.</returns>
    procedure GetNotes(var Notes: Text): Boolean
    var
        TempArgument: Record "Message Argument ori" temporary;
    begin
        this.GetMessageHelpAsMarkdownDocument(TempArgument);
        Notes := TempArgument.GetResponseText();
        exit(Notes <> '');
    end;

    [TryFunction]
    local procedure TryReadRequest(RequestJson: JsonObject; var HasUser: Boolean; var UserSid: Guid)
    var
        Token: JsonToken;
        KeyName: Text;
        UserText: Text;
    begin
        HasUser := false;
        Clear(UserSid);
        foreach KeyName in RequestJson.Keys() do
            if KeyName <> UserKeyTok then
                Error(UnknownKeyErr, KeyName);
        if not RequestJson.Get(UserKeyTok, Token) then
            exit;
        if not Token.IsValue() or Token.AsValue().IsNull() then
            Error(BadUserErr);
        UserText := Token.AsValue().AsText();
        if not Evaluate(UserSid, UserText) or IsNullGuid(UserSid) then
            Error(BadUserErr);
        if not UserExists(UserSid) then
            Error(UnknownUserErr, UserText);
        HasUser := true;
    end;

    [TryFunction]
    local procedure TryReadQuotas(HasUser: Boolean; UserSid: Guid; var CompanyQuota: Integer; var InitialQuota: Integer; var CompanyCount: Integer; var UserQuota: Integer; var UserCount: Integer)
    var
        Quota: Codeunit "Message Quota ori";
    begin
        CompanyQuota := Quota.GetCompanyMonthlyQuota();
        InitialQuota := Quota.GetInitialUserMonthlyQuota();
        CompanyCount := Quota.GetCompanyChargeableThisMonth();
        if not HasUser then
            exit;
        UserQuota := Quota.GetUserMonthlyQuota(UserSid);
        UserCount := Quota.GetUserChargeableThisMonth(UserSid);
    end;

    local procedure UserExists(UserSid: Guid): Boolean
    var
        User: Record User;
    begin
        exit(User.Get(UserSid));
    end;
}

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Automation;
using System.Environment;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Security.User;
using System.Threading;

/// <summary>
/// CSP.Offboarding.Check (CSP#18). Reads the offboarding checklist for one user: active sessions, job queue entries,
/// approval setups, open approval entries, notification setups and the last SUPER user. The call reads only.
/// </summary>
codeunit 73741129 "CSP Offboarding Check ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions =
        tabledata "Active Session" = r,
        tabledata "Job Queue Entry" = r,
        tabledata "User Setup" = r,
        tabledata "Approval Entry" = r,
        tabledata "Notification Setup" = r,
        tabledata "Access Control" = r,
        tabledata User = r;

    var
        BlockerTok: Label 'blocker', Locked = true;
        WarningTok: Label 'warning', Locked = true;
        InfoTok: Label 'info', Locked = true;
        InvalidInputErr: Label 'The value of %1 is invalid.', Comment = '%1 = request parameter||is-IS=Gildi %1 er ógilt.';
        UnknownKeyErr: Label 'Parameter ''%1'' is not declared by this message type. Nothing was read.', Comment = '%1 = parameter name||is-IS=Færibreytan ''%1'' er ekki skilgreind fyrir þessa skilaboðagerð. Ekkert var lesið.';
        ExpectedTxt: Label 'An existing user, given by userSecurityId, userName or the subject.', Comment = 'is-IS=Notandi sem er til, gefinn með userSecurityId, userName eða viðfangi (subject).';
        NextStepTxt: Label 'Correct the named parameter and repeat the check. Use Help.Implementation.Get for CSP.Offboarding.Check.', Comment = 'is-IS=Leiðréttu tilgreinda færibreytu og endurtaktu athugunina. Notaðu Help.Implementation.Get fyrir CSP.Offboarding.Check.';
        NotFoundErr: Label 'The requested user does not exist.', Comment = 'is-IS=Umbeðinn notandi er ekki til.';
        MissingUserErr: Label 'Specify a user name or user security ID.', Comment = 'is-IS=Tilgreindu notandanafn eða öryggisauðkenni notanda.';
        SessionMsg: Label 'The user has an active session (%1).', Comment = '%1 = client type||is-IS=Notandinn er með virka setu (%1).';
        JobQueueMsg: Label 'Job queue entry %1 runs as this user (status %2).', Comment = '%1 = description, %2 = status||is-IS=Verkraðarfærsla %1 keyrir sem þessi notandi (staða %2).';
        ApproverMsg: Label 'User %1 has this user as approver.', Comment = '%1 = user ID||is-IS=Notandinn %1 er með þennan notanda sem samþykkjanda.';
        SubstituteMsg: Label 'User %1 has this user as substitute approver.', Comment = '%1 = user ID||is-IS=Notandinn %1 er með þennan notanda sem staðgengil samþykkjanda.';
        OpenApprovalMsg: Label 'Approval entry %1 is open and waits for this user.', Comment = '%1 = entry number||is-IS=Samþykktarfærsla %1 er opin og bíður eftir þessum notanda.';
        NotificationMsg: Label 'A notification setup (%1) is tied to this user.', Comment = '%1 = notification type||is-IS=Tilkynningauppsetning (%1) er tengd þessum notanda.';
        LastSuperMsg: Label 'The user is the only enabled user with SUPER for all companies.', Comment = 'is-IS=Notandinn er eini virki notandinn með SUPER fyrir öll fyrirtæki.';
        DisabledMsg: Label 'The user is already disabled.', Comment = 'is-IS=Notandinn er þegar óvirkur.';
        SessionFixTxt: Label 'Ask the user to sign out, or end the session in the admin center, before disabling the user.', Comment = 'is-IS=Biddu notandann að skrá sig út, eða ljúktu setunni í stjórnborðinu, áður en notandinn er gerður óvirkur.';
        JobQueueFixTxt: Label 'Reassign the job queue entry to another user (CSP.JobQueue.Prepare) or put it on hold.', Comment = 'is-IS=Úthlutaðu verkraðarfærslunni á annan notanda (CSP.JobQueue.Prepare) eða settu hana í bið.';
        ApprovalFixTxt: Label 'Set another approver or substitute in User Setup.', Comment = 'is-IS=Settu annan samþykkjanda eða staðgengil í Notandauppsetningu.';
        OpenApprovalFixTxt: Label 'Delegate the open approval entry before offboarding.', Comment = 'is-IS=Framseldu opnu samþykktarfærsluna áður en notandinn hættir.';
        NotificationFixTxt: Label 'Remove or move the notification setup.', Comment = 'is-IS=Fjarlægðu eða færðu tilkynningauppsetninguna.';
        LastSuperFixTxt: Label 'Assign SUPER for all companies to another enabled user first (CSP.AccessControl.Prepare).', Comment = 'is-IS=Úthlutaðu fyrst SUPER fyrir öll fyrirtæki á annan virkan notanda (CSP.AccessControl.Prepare).';

    /// <summary>Hides the type unless the current user passes the shared CSP gate.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
    end;

    /// <summary>This read does not accept a Foundation table filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized catalogue description.</summary>
    procedure GetDescription(): Text[250]
    var
        DescriptionTxt: Label 'Check what usually breaks when a user leaves: sessions, job queue entries, approvals, notifications and the last SUPER user.', Comment = 'is-IS=Athuga hvað fer oft úrskeiðis þegar notandi hættir: setur, verkraðarfærslur, samþykktir, tilkynningar og síðasta SUPER-notandann.';
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>Declares an outbound read.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Outbound);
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

    /// <summary>Validates the request and returns the checklist findings for the user.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        TargetUser: Record User;
        Gate: Codeunit "CSP Gate ori";
        Request: JsonObject;
        Result: JsonObject;
        Summary: JsonObject;
        Findings: JsonArray;
        Blockers: Integer;
        Warnings: Integer;
        Infos: Integer;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        Request := Argument.GetRequestJson();
        if not RefuseUnknownKeys(Request, Argument) then
            exit;
        if not ResolveUser(Request, Argument, TargetUser) then
            exit;
        CollectFindings(TargetUser, Findings);
        CountSeverities(Findings, Blockers, Warnings, Infos);
        Summary.Add('blockers', Blockers);
        Summary.Add('warnings', Warnings);
        Summary.Add('info', Infos);
        Result.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Result.Add('userName', TargetUser."User Name");
        Result.Add('userState', Format(TargetUser.State, 0, 9));
        Result.Add('companyName', CompanyName());
        Result.Add('readyToOffboard', Blockers = 0);
        Result.Add('summary', Summary);
        Result.Add('count', Findings.Count());
        Result.Add('findings', Findings);
        Argument.SetResponseJson(Result);
    end;

    /// <summary>Builds every checklist finding for the user. Also usable by Offboarding.Prepare validation.</summary>
    /// <param name="TargetUser">The user to check.</param>
    /// <param name="Findings">Receives one JSON object per finding.</param>
    internal procedure CollectFindings(TargetUser: Record User; var Findings: JsonArray)
    begin
        if TargetUser.State = TargetUser.State::Disabled then
            AddFinding(Findings, 'userDisabled', InfoTok, DisabledMsg, 'User', Format(TargetUser."User Security ID", 0, 4), '');
        AddSessions(TargetUser, Findings);
        AddJobQueueEntries(TargetUser, Findings);
        AddApprovalSetups(TargetUser, Findings);
        AddOpenApprovals(TargetUser, Findings);
        AddNotificationSetups(TargetUser, Findings);
        AddLastSuper(TargetUser, Findings);
    end;

    local procedure AddSessions(TargetUser: Record User; var Findings: JsonArray)
    var
        ActiveSession: Record "Active Session";
    begin
        ActiveSession.SetRange("User SID", TargetUser."User Security ID");
        ActiveSession.SetLoadFields("Session ID", "Client Type", "User SID");
        if ActiveSession.FindSet() then
            repeat
                AddFinding(Findings, 'activeSession', WarningTok, StrSubstNo(SessionMsg, Format(ActiveSession."Client Type")), 'Active Session', Format(ActiveSession."Session ID", 0, 9), SessionFixTxt);
            until ActiveSession.Next() = 0;
    end;

    local procedure AddJobQueueEntries(TargetUser: Record User; var Findings: JsonArray)
    var
        JobQueueEntry: Record "Job Queue Entry";
        Finding: JsonObject;
        Severity: Text;
    begin
        JobQueueEntry.SetRange("User ID", TargetUser."User Name");
        if JobQueueEntry.FindSet() then
            repeat
                Severity := WarningTok;
                if JobQueueEntry.Status in [JobQueueEntry.Status::Ready, JobQueueEntry.Status::"In Process"] then
                    Severity := BlockerTok;
                Finding := NewFinding('jobQueueEntry', Severity, StrSubstNo(JobQueueMsg, JobQueueEntry.Description, Format(JobQueueEntry.Status)), 'Job Queue Entry', Format(JobQueueEntry.ID, 0, 4), JobQueueFixTxt);
                Finding.Add('status', Format(JobQueueEntry.Status, 0, 9));
                Finding.Add('objectTypeToRun', Format(JobQueueEntry."Object Type to Run", 0, 9));
                Finding.Add('objectIdToRun', JobQueueEntry."Object ID to Run");
                if JobQueueEntry."Earliest Start Date/Time" <> 0DT then
                    Finding.Add('nextRun', JobQueueEntry."Earliest Start Date/Time")
                else
                    Finding.Add('nextRun', '');
                Findings.Add(Finding);
            until JobQueueEntry.Next() = 0;
    end;

    local procedure AddApprovalSetups(TargetUser: Record User; var Findings: JsonArray)
    var
        UserSetup: Record "User Setup";
    begin
        UserSetup.SetRange("Approver ID", TargetUser."User Name");
        if UserSetup.FindSet() then
            repeat
                AddFinding(Findings, 'approverOf', BlockerTok, StrSubstNo(ApproverMsg, UserSetup."User ID"), 'User Setup', UserSetup."User ID", ApprovalFixTxt);
            until UserSetup.Next() = 0;
        UserSetup.Reset();
        UserSetup.SetRange(Substitute, TargetUser."User Name");
        if UserSetup.FindSet() then
            repeat
                AddFinding(Findings, 'substituteOf', WarningTok, StrSubstNo(SubstituteMsg, UserSetup."User ID"), 'User Setup', UserSetup."User ID", ApprovalFixTxt);
            until UserSetup.Next() = 0;
    end;

    local procedure AddOpenApprovals(TargetUser: Record User; var Findings: JsonArray)
    var
        ApprovalEntry: Record "Approval Entry";
    begin
        ApprovalEntry.SetRange("Approver ID", TargetUser."User Name");
        ApprovalEntry.SetRange(Status, ApprovalEntry.Status::Open);
        if ApprovalEntry.FindSet() then
            repeat
                AddFinding(Findings, 'openApproval', BlockerTok, StrSubstNo(OpenApprovalMsg, ApprovalEntry."Entry No."), 'Approval Entry', Format(ApprovalEntry."Entry No.", 0, 9), OpenApprovalFixTxt);
            until ApprovalEntry.Next() = 0;
    end;

    local procedure AddNotificationSetups(TargetUser: Record User; var Findings: JsonArray)
    var
        NotificationSetup: Record "Notification Setup";
    begin
        NotificationSetup.SetRange("User ID", TargetUser."User Name");
        if NotificationSetup.FindSet() then
            repeat
                AddFinding(Findings, 'notificationSetup', InfoTok, StrSubstNo(NotificationMsg, Format(NotificationSetup."Notification Type")), 'Notification Setup', Format(NotificationSetup."Notification Type", 0, 9), NotificationFixTxt);
            until NotificationSetup.Next() = 0;
    end;

    local procedure AddLastSuper(TargetUser: Record User; var Findings: JsonArray)
    var
        UserHelper: Codeunit "CSP User Helper ori";
    begin
        if not UserHelper.IsSuperUser(TargetUser."User Security ID") then
            exit;
        if UserHelper.CountOtherEnabledSupers(TargetUser."User Security ID") > 0 then
            exit;
        AddFinding(Findings, 'lastSuper', BlockerTok, LastSuperMsg, 'Access Control', Format(TargetUser."User Security ID", 0, 4), LastSuperFixTxt);
    end;

    local procedure AddFinding(var Findings: JsonArray; Code: Text; Severity: Text; Message: Text; SourceTable: Text; SourceKey: Text; SuggestedFix: Text)
    begin
        Findings.Add(NewFinding(Code, Severity, Message, SourceTable, SourceKey, SuggestedFix));
    end;

    local procedure NewFinding(Code: Text; Severity: Text; Message: Text; SourceTable: Text; SourceKey: Text; SuggestedFix: Text) Finding: JsonObject
    begin
        Finding.Add('code', Code);
        Finding.Add('severity', Severity);
        Finding.Add('message', Message);
        Finding.Add('sourceTable', SourceTable);
        Finding.Add('sourceKey', SourceKey);
        Finding.Add('suggestedFix', SuggestedFix);
    end;

    local procedure CountSeverities(Findings: JsonArray; var Blockers: Integer; var Warnings: Integer; var Infos: Integer)
    var
        Token: JsonToken;
        SeverityToken: JsonToken;
    begin
        foreach Token in Findings do
            if Token.AsObject().Get('severity', SeverityToken) then
                case SeverityToken.AsValue().AsText() of
                    BlockerTok:
                        Blockers += 1;
                    WarningTok:
                        Warnings += 1;
                    else
                        Infos += 1;
                end;
    end;

    local procedure RefuseUnknownKeys(Request: JsonObject; var Argument: Record "Message Argument ori"): Boolean
    var
        KeyName: Text;
    begin
        foreach KeyName in Request.Keys() do
            if not (KeyName in ['userSecurityId', 'userName']) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::UnknownParameter, StrSubstNo(UnknownKeyErr, KeyName), KeyName, '', ExpectedTxt, NextStepTxt);
                exit(false);
            end;
        exit(true);
    end;

    local procedure ResolveUser(Request: JsonObject; var Argument: Record "Message Argument ori"; var TargetUser: Record User): Boolean
    var
        Identifier: Text;
        SecurityId: Guid;
    begin
        if Request.Contains('userSecurityId') then begin
            if not Argument.TryReadSystemId(Request, 'userSecurityId', true, SecurityId) then
                exit(false);
            if TargetUser.Get(SecurityId) then
                exit(true);
        end else begin
            if not ReadText(Request, 'userName', Identifier, Argument) then
                exit(false);
            if not Request.Contains('userName') then
                Identifier := Argument.Subject;
            if Identifier = '' then begin
                Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, MissingUserErr, 'userName', '', ExpectedTxt, NextStepTxt);
                exit(false);
            end;
            if Evaluate(SecurityId, Identifier) then begin
                if TargetUser.Get(SecurityId) then
                    exit(true);
            end else begin
                TargetUser.SetRange("User Name", Identifier);
                if TargetUser.FindFirst() then
                    exit(true);
            end;
        end;
        Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundErr, 'userName', '', ExpectedTxt, NextStepTxt);
        exit(false);
    end;

    local procedure ReadText(Request: JsonObject; ParameterName: Text; var Value: Text; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Serialized: Text;
    begin
        if not Request.Get(ParameterName, Token) then
            exit(true);
        Token.WriteTo(Serialized);
        if not Serialized.StartsWith('"') then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameterFormat, StrSubstNo(InvalidInputErr, ParameterName), ParameterName, '', ExpectedTxt, NextStepTxt);
            exit(false);
        end;
        Value := Token.AsValue().AsText();
        exit(true);
    end;

    /// <summary>Declares version 1.0, JSON and the optional subject identifier.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    begin
        Envelope.ReadFrom('{"subject":{"use":"optional","forms":["userName","guid"],"description":"User name or security ID of the user to check when data does not identify the user."},"dataRequired":false,"version":"1.0","contentType":"text/json"}');
        exit(true);
    end;

    /// <summary>Documents identifier precedence.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    begin
        Target.ReadFrom('[{"source":"data.userSecurityId","form":"guid","description":"Exact User Security ID; takes precedence."},{"source":"data.userName","form":"string","description":"Exact user name; used when userSecurityId is absent."},{"source":"subject","form":"string","description":"User name or security ID; used when data has neither key."}]');
        exit(true);
    end;

    /// <summary>Declares every accepted request parameter.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Parameter: JsonObject;
    begin
        Parameter := ContractMgt.Parameter('userSecurityId', 'string', false, 'Exact security ID of the user to check; required if neither userName nor subject identifies a user.');
        Parameter.Add('format', 'guid');
        Parameters.Add(Parameter);
        Parameters.Add(ContractMgt.Parameter('userName', 'string', false, 'Exact user name; used only without userSecurityId.'));
        exit(true);
    end;

    /// <summary>Describes the checklist result and one finding.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        Fields: JsonArray;
    begin
        Fields.Add(ContractMgt.ResponseField('userSecurityId', 'string', 'Resolved user security ID.'));
        Fields.Add(ContractMgt.ResponseField('userName', 'string', 'Resolved user name.'));
        Fields.Add(ContractMgt.ResponseField('userState', 'integer', 'User state: 0 Enabled, 1 Disabled.'));
        Fields.Add(ContractMgt.ResponseField('companyName', 'string', 'Company checked for job queue entries, approvals and notification setups.'));
        Fields.Add(ContractMgt.ResponseField('readyToOffboard', 'boolean', 'True when no finding has severity blocker.'));
        Fields.Add(ContractMgt.ResponseField('summary', 'object', 'Counts per severity: blockers, warnings, info.'));
        Fields.Add(ContractMgt.ResponseField('count', 'integer', 'Number of findings.'));
        Fields.Add(ContractMgt.ResponseField('findings', 'array', 'One entry per finding: code (activeSession, jobQueueEntry, approverOf, substituteOf, openApproval, notificationSetup, lastSuper, userDisabled), severity (blocker, warning, info), message, sourceTable, sourceKey and suggestedFix. jobQueueEntry adds status, objectTypeToRun, objectIdToRun and nextRun.'));
        Response.Add('contentType', 'text/json');
        Response.Add('fields', Fields);
        exit(true);
    end;

    /// <summary>Documents validation and authorization failures.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::PermissionDenied, 'The caller is not a Support/CSP user.', 'Assign BIFROST CSP ori, BIFROST CSPFull ori or SUPER (for all companies).'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::UnknownParameter, 'The request contains a key other than userSecurityId or userName.', 'Remove the key.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::MissingParameter, 'Neither data nor subject identifies a user.', 'Send userSecurityId, userName or a subject.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::InvalidParameterFormat, 'userSecurityId is not a GUID, or userName is not a string.', 'Send a GUID or a string.'));
        Errors.Add(ContractMgt.ErrorEntry("Bifrost Error Code ori"::RecordNotFound, 'No user matches the identifier.', 'Check the user name or security ID.'));
        exit(true);
    end;

    /// <summary>Declares a read without changes.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    begin
        Effect.ReadFrom('{"effect":"read","changes":"None. The check never disables a user, changes a job queue entry or writes a change request.","idempotent":true,"permissionSet":"BIFROST CSP ori or BIFROST CSPFull ori or SUPER (for all companies)"}');
        exit(true);
    end;

    /// <summary>No app-specific meters supplement Foundation metering.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    begin
        exit(false);
    end;

    /// <summary>Points to the reads and staged writes that fix the findings.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
    begin
        Related.Add(ContractMgt.RelatedEntry('CSP.Sessions.Get', 'Read every active session, not only the sessions of one user.'));
        Related.Add(ContractMgt.RelatedEntry('CSP.JobQueue.List', 'List all job queue entries with their run diagnostics.'));
        Related.Add(ContractMgt.RelatedEntry('CSP.Users.Prepare', 'Stage disabling the user after the blockers are cleared.'));
        Related.Add(ContractMgt.RelatedEntry('CSP.AccessControl.Prepare', 'Stage SUPER for another user, or remove a permission set.'));
        exit(true);
    end;

    /// <summary>Describes the offboarding workflow.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    begin
        Workflow.ReadFrom('{"steps":[{"messageType":"CSP.Offboarding.Check","purpose":"Read the findings for the leaving user."},{"messageType":"CSP.Users.Prepare","purpose":"When readyToOffboard is true, stage disabling the user; a person applies it on the CSP Change Confirmation page."}],"text":"Clear every blocker first. Warnings and info findings are reported for review."}');
        exit(true);
    end;

    /// <summary>Shows an exact request with representative output.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    begin
        Examples.ReadFrom('[{"title":"Check a demo user before offboarding","request":{"type":"CSP.Offboarding.Check","version":"1.0","subject":"CSP-DEMO","data":{}},"response":{"userName":"CSP-DEMO","userState":0,"companyName":"CRONUS International Ltd.","readyToOffboard":false,"summary":{"blockers":1,"warnings":0,"info":0},"count":1,"findings":[{"code":"jobQueueEntry","severity":"blocker","message":"Job queue entry Post batch runs as this user (status 0).","sourceTable":"Job Queue Entry","sourceKey":"00000000-0000-0000-0000-000000000001","suggestedFix":"Reassign the job queue entry to another user (CSP.JobQueue.Prepare) or put it on hold.","status":"0","objectTypeToRun":"5","objectIdToRun":50000,"nextRun":""}]}}]');
        exit(true);
    end;

    /// <summary>Explains the checklist.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    begin
        Overview := 'Read the offboarding checklist for one user. It lists active sessions, job queue entries that run as the user, users that have the user as approver or substitute in User Setup, open approval entries that wait for the user, notification setups of the user, and whether the user is the only enabled user with SUPER for all companies. Each finding has a severity (blocker, warning or info) and a suggested fix. readyToOffboard is true when there is no blocker. The check writes nothing.';
        exit(true);
    end;

    /// <summary>Explains severities and limits.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    begin
        Notes := 'Blockers: a job queue entry with status Ready or In Process, a user that has this user as approver, an open approval entry and the last SUPER user. Warnings: an active session, a job queue entry in another status and a substitute approver. Info: a notification setup and an already disabled user. Job queue entries, approvals and notification setups are read in the company of the call; repeat the call in each company. Sessions and SUPER are tenant wide. Codes, severities and table names are invariant English tokens; message and suggestedFix follow the call language. Licenses and email accounts are not checked in this version. The caller must pass CSP Gate ori.';
        exit(true);
    end;
}

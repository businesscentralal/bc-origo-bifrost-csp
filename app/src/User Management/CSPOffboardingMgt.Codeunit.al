namespace Origo.Bifrost.CSP;

using System.Automation;
using System.Security.AccessControl;
using System.Security.Encryption;
using System.Threading;

/// <summary>Builds and applies a reviewed local offboarding plan using the existing user, permission and job appliers.</summary>
codeunit 73741161 "CSP Offboarding Mgt ori" implements "CSP Change Applier ori"
{
    Access = Internal;

    var
        Helper: Codeunit "CSP User Helper ori";
        Bulk: Codeunit "CSP User Bulk Applier ori";
        BadInputErr: Label 'Invalid offboarding parameter: %1.', Comment = '%1 = parameter name, is-IS=Ógild færibreyta við starfslok: %1.';
        TooManyErr: Label 'Offboarding needs more than 50 steps. Split the permission cleanup before preparing again.', Comment = 'is-IS=Starfslok þurfa fleiri en 50 skref. Skiptu hreinsun heimilda áður en þú undirbýrð aftur.';
        BlockedErr: Label 'Offboarding has blockers. Clear them or choose Override Blockers and enter an audit note as the applier.', Comment = 'is-IS=Hindranir eru við starfslok. Leystu þær eða veldu Hnekkja hindrunum og skráðu athugasemd sem framkvæmdaraðili.';
        LastSuperErr: Label 'The last enabled SUPER user cannot be offboarded. This safeguard cannot be overridden.', Comment = 'is-IS=Ekki er hægt að ljúka starfslokum síðasta virka SUPER-notanda. Ekki er hægt að hnekkja þessari vörn.';
        NoteRequiredErr: Label 'Enter an audit note between 1 and 250 characters.', Comment = 'is-IS=Skráðu athugasemd sem er á bilinu 1 til 250 stafir.';
        NotOpenErr: Label 'Only an open offboarding request can be overridden.', Comment = 'is-IS=Aðeins er hægt að hnekkja opinni starfslokabeiðni.';
        ManualLbl: Label 'Manual review: external security-group membership, licenses and email accounts', Comment = 'is-IS=Handvirk yfirferð: aðild að ytri öryggishópum, leyfi og tölvupóstreikningar';
        ManualAfterLbl: Label 'Review separately; this request changes local Business Central records only.', Comment = 'is-IS=Yfirfarðu sérstaklega; þessi beiðni breytir aðeins staðbundnum færslum í Business Central.';
        OverrideLbl: Label 'Blocker override note', Comment = 'is-IS=Athugasemd við hnekkingu hindrana';

    /// <summary>Builds the immutable plan and fingerprints without writing target or staging records.</summary>
    /// <param name="Input">Validated public Prepare parameters.</param>
    /// <param name="FourEyes">True when removing SUPER or SECURITY.</param>
    /// <returns>The staging payload.</returns>
    internal procedure BuildPlan(Input: JsonObject; var FourEyes: Boolean) Plan: JsonObject
    var
        Target: Record User;
        Replacement: Record User;
        Assignment: Record "Access Control";
        Job: Record "Job Queue Entry";
        StepPayload: JsonObject;
        Steps: JsonArray;
        KeyName: Text;
        TargetSid: Guid;
        ReplacementSid: Guid;
        Acknowledge: JsonToken;
        AcknowledgeText: Text;
    begin
        foreach KeyName in Input.Keys() do
            if not (KeyName in ['userSecurityId', 'reassignJobsToUserSecurityId', 'substituteUserSecurityId', 'acknowledgeSelf']) then
                Error(BadInputErr, KeyName);
        TargetSid := Helper.GetUserSid(Input, 'userSecurityId');
        Target.Get(TargetSid);
        Assignment.ReadIsolation := IsolationLevel::ReadCommitted;
        Assignment.SetLoadFields("User Security ID", "Role ID", "Company Name", "App ID", Scope);
        Assignment.SetRange("User Security ID", TargetSid);
        if Assignment.FindSet() then
            repeat
                Clear(StepPayload);
                StepPayload.Add('userSecurityId', Format(TargetSid, 0, 4));
                StepPayload.Add('action', 'Remove');
                StepPayload.Add('roleId', Assignment."Role ID");
                StepPayload.Add('companyName', Assignment."Company Name");
                StepPayload.Add('appId', Format(Assignment."App ID", 0, 4));
                if Assignment.Scope = Assignment.Scope::Tenant then
                    StepPayload.Add('scope', 'Tenant')
                else
                    StepPayload.Add('scope', 'System');
                FourEyes := FourEyes or Helper.IsPrivileged(Assignment."Role ID");
                AddStep(Steps, "CSP Change Type ori"::AccessControl, StepPayload);
            until Assignment.Next() = 0;
        if Input.Contains('reassignJobsToUserSecurityId') then begin
            ReplacementSid := Helper.GetUserSid(Input, 'reassignJobsToUserSecurityId');
            Replacement.Get(ReplacementSid);
            if (ReplacementSid = TargetSid) or (Replacement.State <> Replacement.State::Enabled) then
                Error(BadInputErr, 'reassignJobsToUserSecurityId');
            Job.ReadIsolation := IsolationLevel::ReadCommitted;
            Job.SetLoadFields(ID, "User ID");
            Job.SetRange("User ID", Target."User Name");
            if Job.FindSet() then
                repeat
                    Clear(StepPayload);
                    StepPayload.Add('entryId', Format(Job.ID, 0, 4));
                    StepPayload.Add('userId', Replacement."User Name");
                    StepPayload.Add('userSecurityId', Format(TargetSid, 0, 4));
                    AddStep(Steps, "CSP Change Type ori"::JobQueueReassign, StepPayload);
                until Job.Next() = 0;
        end;
        if Input.Contains('substituteUserSecurityId') then begin
            ReplacementSid := Helper.GetUserSid(Input, 'substituteUserSecurityId');
            if (ReplacementSid = TargetSid) or not Helper.IsEnabled(ReplacementSid) then
                Error(BadInputErr, 'substituteUserSecurityId');
            Clear(StepPayload);
            StepPayload.Add('userSecurityId', Format(TargetSid, 0, 4));
            StepPayload.Add('substituteUserSecurityId', Format(ReplacementSid, 0, 4));
            AddStep(Steps, "CSP Change Type ori"::ApprovalSubstitute, StepPayload);
        end;
        if Target.State = Target.State::Enabled then begin
            Clear(StepPayload);
            StepPayload.Add('userSecurityId', Format(TargetSid, 0, 4));
            StepPayload.Add('state', 'Disabled');
            if Input.Get('acknowledgeSelf', Acknowledge) then begin
                if not Acknowledge.IsValue() then
                    Error(BadInputErr, 'acknowledgeSelf');
                Acknowledge.WriteTo(AcknowledgeText);
                if not (AcknowledgeText in ['true', 'false']) then
                    Error(BadInputErr, 'acknowledgeSelf');
                StepPayload.Add('acknowledgeSelf', Acknowledge);
            end;
            AddStep(Steps, "CSP Change Type ori"::UserState, StepPayload);
        end;
        if Steps.Count() = 0 then
            Error(BadInputErr, 'empty plan');
        Plan.Add('userSecurityId', Format(TargetSid, 0, 4));
        Plan.Add('steps', Steps);
    end;

    local procedure AddStep(var Steps: JsonArray; ChangeType: Enum "CSP Change Type ori"; Payload: JsonObject)
    var
        TempProbe: Record "CSP Change Request ori" temporary;
        Crypto: Codeunit "Cryptography Management";
        Applier: Interface "CSP Change Applier ori";
        Step: JsonObject;
    begin
        if Steps.Count() >= Bulk.GetMaxSteps() then
            Error(TooManyErr);
        TempProbe.Id := CreateGuid();
        TempProbe.Type := ChangeType;
        TempProbe.SetPayload(Payload);
        TempProbe.Insert();
        Applier := ChangeType;
        Applier.Validate(TempProbe);
        Step.Add('changeType', ChangeType.Names().Get(ChangeType.Ordinals().IndexOf(ChangeType.AsInteger())));
        Step.Add('payload', Payload);
        if ChangeType <> ChangeType::UserState then
            Step.Add('fingerprint', Crypto.GenerateHash(Applier.Fingerprint(TempProbe), 2));
        Steps.Add(Step);
    end;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    begin
        Helper.GetUserSid(Request.GetPayload(), 'userSecurityId');
        Bulk.Validate(Request);
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        Findings: JsonArray;
        Finding: JsonToken;
        Value: JsonToken;
        Blocked: Boolean;
        CurrentBlockers: Text;
    begin
        Bulk.CheckConfirmer(Request);
        Collect(Request, Findings);
        foreach Finding in Findings do begin
            Finding.AsObject().Get('code', Value);
            if Value.AsValue().AsText() = 'lastSuper' then
                Error(LastSuperErr);
            Finding.AsObject().Get('severity', Value);
            Blocked := Blocked or (Value.AsValue().AsText() = 'blocker');
        end;
        CurrentBlockers := BlockerFingerprint(Request);
        if Blocked and ((Request."Offboarding Override Note" = '') or (Request."Override User Security ID" <> UserSecurityId()) or (Request."Override Findings Hash" <> CurrentBlockers)) then
            Error(BlockedErr);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        Assignment: Record "Access Control";
        Target: Record User;
        Crypto: Codeunit "Cryptography Management";
        Canonical: Text;
    begin
        Target.Get(Helper.GetUserSid(Request.GetPayload(), 'userSecurityId'));
        Canonical := Target."User Name" + '|' + Format(Target.State, 0, 9);
        Assignment.ReadIsolation := IsolationLevel::ReadCommitted;
        Assignment.SetLoadFields("User Security ID", "Role ID", "Company Name", "App ID", Scope);
        Assignment.SetRange("User Security ID", Target."User Security ID");
        if Assignment.FindSet() then
            repeat
                Canonical += '|' + Assignment."Role ID" + '|' + Assignment."Company Name" + '|' + Format(Assignment.Scope, 0, 9) + '|' + Format(Assignment."App ID", 0, 4);
            until Assignment.Next() = 0;
        // Inventory drift invalidates the whole plan. Individual job/substitute drift is recorded per step.
        exit(Crypto.GenerateHash(Canonical, 2));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Findings: JsonArray;
        Finding: JsonToken;
        MessageToken: JsonToken;
        FixToken: JsonToken;
    begin
        Bulk.Describe(Request, Lines);
        Collect(Request, Findings);
        foreach Finding in Findings do begin
            Finding.AsObject().Get('message', MessageToken);
            Finding.AsObject().Get('suggestedFix', FixToken);
            Lines.AddLine(MessageToken.AsValue().AsText(), '', FixToken.AsValue().AsText(), true);
        end;
        Lines.AddLine(ManualLbl, '', ManualAfterLbl, true);
        if Request."Offboarding Override Note" <> '' then
            Lines.AddLine(OverrideLbl, '', Request."Offboarding Override Note", true);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    begin
        Bulk.Apply(Request);
    end;

    local procedure Collect(var Request: Record "CSP Change Request ori"; var Findings: JsonArray)
    var
        Target: Record User;
        Check: Codeunit "CSP Offboarding Check ori";
    begin
        Target.Get(Helper.GetUserSid(Request.GetPayload(), 'userSecurityId'));
        Check.CollectFindings(Target, Findings);
    end;

    local procedure BlockerFingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        Crypto: Codeunit "Cryptography Management";
        Findings: JsonArray;
        Finding: JsonToken;
        Severity: JsonToken;
        CodeToken: JsonToken;
        KeyToken: JsonToken;
        Canonical: Text;
    begin
        Collect(Request, Findings);
        foreach Finding in Findings do begin
            Finding.AsObject().Get('severity', Severity);
            if Severity.AsValue().AsText() = 'blocker' then begin
                Finding.AsObject().Get('code', CodeToken);
                Finding.AsObject().Get('sourceKey', KeyToken);
                Canonical += CodeToken.AsValue().AsText() + '|' + KeyToken.AsValue().AsText() + ';';
            end;
        end;
        exit(Crypto.GenerateHash(Canonical, 2));
    end;

    /// <summary>Prompts the person applying a request for the blocker audit note.</summary>
    /// <param name="RequestId">The request being reviewed in the Web Client.</param>
    internal procedure PromptOverride(RequestId: Guid)
    var
        Dialog: Page "CSP Offboarding Override ori";
    begin
        if Dialog.RunModal() = Action::OK then
            OverrideBlockers(RequestId, Dialog.GetNote());
    end;

    /// <summary>Records an explicit override by this applier; no target records change.</summary>
    /// <param name="RequestId">The open offboarding request.</param>
    /// <param name="Note">The required audit note, at most 250 characters.</param>
    internal procedure OverrideBlockers(RequestId: Guid; Note: Text)
    var
        Request: Record "CSP Change Request ori";
        Audit: Record "CSP Change Audit ori";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        Gate: Codeunit "CSP Gate ori";
    begin
        Note := Note.Trim();
        if (Note = '') or (StrLen(Note) > 250) then
            Error(NoteRequiredErr);
        Request.Get(RequestId);
        if (Request.Type <> Request.Type::Offboarding) or not Mgt.IsOpen(Request) or (CurrentDateTime() > Request."Expires At") then
            Error(NotOpenErr);
        if Request."Require Different Confirmer" and (UpperCase(Request."Requested By") = UpperCase(UserId())) then
            Error(BlockedErr);
        Bulk.CheckConfirmer(Request);
        Request."Offboarding Override Note" := CopyStr(Note, 1, 250);
        Request."Override User Security ID" := UserSecurityId();
        Request."Override Findings Hash" := CopyStr(BlockerFingerprint(Request), 1, MaxStrLen(Request."Override Findings Hash"));
        Request.Modify();
        Audit."Request Id" := Request.Id;
        Audit."Audit Event" := Audit."Audit Event"::BlockersOverridden;
        Audit."User Id" := CopyStr(UserId(), 1, MaxStrLen(Audit."User Id"));
        Audit."Logged At" := CurrentDateTime();
        Audit.Detail := CopyStr(Note, 1, MaxStrLen(Audit.Detail));
        Audit."Gate Route" := Gate.GetRoute();
        Audit.Insert();
    end;
}

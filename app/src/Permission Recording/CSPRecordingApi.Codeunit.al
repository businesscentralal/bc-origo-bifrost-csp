namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Security.AccessControl;

/// <summary>Validates the three approved recording contracts before any data access.</summary>
codeunit 73741188 "CSP Recording API ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Recording ori" = r;
    var
        StateErr: Label 'Only a completed recording can be analysed.', Comment = 'is-IS=Aðeins er hægt að greina lokið upptöku.';
        RecordingNotFoundErr: Label 'Recording %1 was not found.', Comment = '%1 = recording id; is-IS=Upptaka %1 fannst ekki.';
        RecordingExpectedTxt: Label 'A recordingId returned by CSP.PermissionRecording.Prepare.', Comment = 'is-IS=recordingId sem CSP.PermissionRecording.Prepare skilaði.';
        RecordingNextTxt: Label 'Call CSP.PermissionRecording.Get without recordingId to list recordings, then repeat the request with an existing recordingId.', Comment = 'is-IS=Kallaðu á CSP.PermissionRecording.Get án recordingId til að birta upptökur og endurtaktu svo beiðnina með recordingId sem er til.';
        StateNextTxt: Label 'The requested user must start and stop the task recording first.', Comment = 'is-IS=Umbeðinn notandi þarf fyrst að hefja og stöðva upptöku verkefnisins.';
    /// <summary>Runs Prepare, Get or Analyse behind the CSP gate.</summary>
    internal procedure Execute(MessageType: Enum "Message Type ori"; var Argument: Record "Message Argument ori")
    var
        Recording: Record "CSP Recording ori";
        Contract: Codeunit "CSP Recording Contract ori";
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        Analyzer: Codeunit "CSP Recording Analysis ori";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        Recordings: JsonArray;
        RecordingId: Guid;
        Limit: Integer;
        Offset: Integer;
        Position: Integer;
        ParameterName: Text;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument, GateSession.Get()) then
            exit;
        if MessageType <> MessageType::"CSP.PermissionRecording.Prepare" then begin
            Contract.GetParameters(MessageType, DeclaredParameters);
            if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
                exit;
        end;
        Request := Argument.GetRequestJson();
        if MessageType = MessageType::"CSP.PermissionRecording.Prepare" then begin
            foreach ParameterName in Request.Keys() do
                if not AllowedPrepareParameter(ParameterName) then begin
                    Helper.Invalid(ParameterName, Argument);
                    exit;
                end;
            Prepare(Request, Argument);
            exit;
        end;
        if not Helper.ReadGuid(Request, 'recordingId', RecordingId, Argument) then
            exit;
        if Request.Contains('recordingId') then begin
            if not Recording.Get(RecordingId) then begin
                Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, StrSubstNo(RecordingNotFoundErr, Format(RecordingId, 0, 4)), 'recordingId', Format(RecordingId, 0, 4), RecordingExpectedTxt, RecordingNextTxt);
                exit;
            end;
            if MessageType = MessageType::"CSP.PermissionRecording.Analyse" then begin
                if Recording.Status <> Recording.Status::Recorded then begin
                    Argument.RespondWithError("Bifrost Error Code ori"::PreconditionFailed, StateErr, 'recordingId', Format(Recording.Id, 0, 4), StateErr, StateNextTxt);
                    exit;
                end;
                Result := Analyzer.Analyse(Recording);
            end else
                Result := Mgt.Describe(Recording, true);
            Argument.SetResponseJson(Result);
            exit;
        end;
        if MessageType = MessageType::"CSP.PermissionRecording.Analyse" then begin
            Helper.Invalid('recordingId', Argument);
            exit;
        end;
        if not Helper.ReadPaging(Request, Limit, Offset, Argument) then
            exit;
        Position := 0;
        Recording.ReadIsolation := IsolationLevel::ReadCommitted;
        if Recording.FindSet() then
            repeat
                if (Position >= Offset) and (Recordings.Count() < Limit) then
                    Recordings.Add(Mgt.Describe(Recording, false));
                Position += 1;
            until Recording.Next() = 0;
        Result.Add('recordings', Recordings);
        Result.Add('totalCount', Position);
        Result.Add('count', Recordings.Count());
        Result.Add('hasMore', Position > Offset + Recordings.Count());
        Argument.SetResponseJson(Result);
    end;

    local procedure Prepare(Request: JsonObject; var Argument: Record "Message Argument ori")
    var
        TargetUser: Record User;
        Recording: Record "CSP Recording ori";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Mgt: Codeunit "CSP Recording Mgt ori";
        RecordingAccess: Codeunit "CSP Recording Access ori";
        Warnings: JsonArray;
        Result: JsonObject;
        RequestedCompany: Text;
        TaskDescription: Text;
        UserResult: Integer;
    begin
        if Request.Contains('userSecurityId') and Request.Contains('userName') then begin
            Helper.Invalid('userSecurityId', Argument);
            exit;
        end;
        UserResult := Helper.ResolveUser(Request, Argument, 'userSecurityId', 'userName', false, TargetUser);
        if UserResult = -1 then
            exit;
        if UserResult = 0 then begin
            Helper.MissingUser('userSecurityId', Argument);
            exit;
        end;
        RequestedCompany := CompanyName();
        if not Helper.ReadText(Request, 'companyName', RequestedCompany, Argument) then
            exit;
        if not Helper.ValidateCompany(RequestedCompany, Argument) then
            exit;
        if not Helper.ReadText(Request, 'task', TaskDescription, Argument) then
            exit;
        if (StrLen(RequestedCompany) > 30) or (StrLen(TaskDescription) > 250) or (TaskDescription.Trim() = '') then begin
            Helper.Invalid('task', Argument);
            exit;
        end;
        Warnings := RecordingAccess.CheckUser(TargetUser."User Security ID", CopyStr(RequestedCompany, 1, 30), UserParameter(Request));
        Mgt.Prepare(TargetUser, CopyStr(RequestedCompany, 1, 30), CopyStr(TaskDescription, 1, 250), Recording);
        Result := Mgt.Describe(Recording, false);
        if Warnings.Count() > 0 then
            Result.Add('warnings', Warnings);
        Argument.SetResponseJson(Result);
    end;

    local procedure UserParameter(Request: JsonObject): Text
    begin
        if Request.Contains('userName') then
            exit('userName');
        exit('userSecurityId');
    end;

    local procedure AllowedPrepareParameter(ParameterName: Text): Boolean
    begin
        exit(ParameterName in ['userSecurityId', 'userName', 'companyName', 'task']);
    end;
}

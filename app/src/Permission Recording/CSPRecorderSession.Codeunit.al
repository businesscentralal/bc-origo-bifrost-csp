namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>Owns the native recorder in the current session and prevents cross-request capture.</summary>
codeunit 73741186 "CSP Recorder Session ori"
{
    Access = Internal;
    SingleInstance = true;
    var
        NativeRecorder: Codeunit "Log Activity Permissions";
        ActiveRecording: Guid;
        ActiveErr: Label 'Finish the current CSP recording before starting another recording.', Comment = 'is-IS=Ljúktu núverandi CSP upptöku áður en þú byrjar aðra upptöku.';
        SessionErr: Label 'Stop the recording in the same session that started it.', Comment = 'is-IS=Stöðvaðu upptökuna í sömu setu og hóf hana.';

    /// <summary>Starts the platform recorder for this session only.</summary>
    internal procedure Start(RecordingId: Guid)
    begin
        AssertCanStart();
        NativeRecorder.Start();
        ActiveRecording := RecordingId;
    end;

    /// <summary>Stops only the recording owned by this session.</summary>
    internal procedure Stop(RecordingId: Guid; var Entries: Record "Tenant Permission" temporary)
    begin
        if IsNullGuid(ActiveRecording) or (ActiveRecording <> RecordingId) then
            Error(SessionErr);
        NativeRecorder.Stop(Entries);
        Clear(ActiveRecording);
    end;

    /// <summary>Refuses a second recorder, including the standard permission-set page.</summary>
    internal procedure AssertCanStart()
    begin
        if not IsNullGuid(ActiveRecording) then
            Error(ActiveErr);
    end;
}

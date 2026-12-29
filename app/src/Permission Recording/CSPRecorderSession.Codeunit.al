namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>Owns the native recorder in the current session and prevents cross-request capture.</summary>
codeunit 73741186 "CSP Recorder Session ori"
{
    Access = Internal;
    SingleInstance = true;
    var
        TempCaptured: Record "Tenant Permission" temporary;
        NativeRecorder: Codeunit "Log Activity Permissions";
        ActiveRecording: Guid;
        HasCaptured: Boolean;
        ActiveErr: Label 'Finish the current CSP recording before starting another recording.', Comment = 'is-IS=Ljúktu núverandi CSP upptöku áður en þú byrjar aðra upptöku.';
        SessionErr: Label 'Stop the recording in the same session that started it.', Comment = 'is-IS=Stöðvaðu upptökuna í sömu setu og hóf hana.';

    /// <summary>Starts the platform recorder for this session only.</summary>
    internal procedure Start(RecordingId: Guid)
    begin
        AssertCanStart();
        NativeRecorder.Start();
        ActiveRecording := RecordingId;
        ClearCaptured();
    end;

    /// <summary>
    /// Stops only the recording owned by this session and returns the captured entries. The entries stay in the session
    /// until Release is called, so a second call after a failed save returns the same entries without a new capture.
    /// </summary>
    internal procedure Stop(RecordingId: Guid; var Entries: Record "Tenant Permission" temporary)
    begin
        if IsNullGuid(ActiveRecording) or (ActiveRecording <> RecordingId) then
            Error(SessionErr);
        if not HasCaptured then begin
            NativeRecorder.Stop(TempCaptured);
            HasCaptured := true;
        end;
        Entries.Copy(TempCaptured, true);
    end;

    /// <summary>Drops the captured entries and frees the session for another recording. Call it only when the save is committed or the capture is refused.</summary>
    internal procedure Release()
    begin
        Clear(ActiveRecording);
        ClearCaptured();
    end;

    /// <summary>Refuses a second recorder, including the standard permission-set page.</summary>
    internal procedure AssertCanStart()
    begin
        if not IsNullGuid(ActiveRecording) then
            Error(ActiveErr);
    end;

    local procedure ClearCaptured()
    begin
        TempCaptured.Reset();
        TempCaptured.DeleteAll();
        HasCaptured := false;
    end;
}

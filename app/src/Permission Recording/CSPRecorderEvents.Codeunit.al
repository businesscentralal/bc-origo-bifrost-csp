namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>Protects an active CSP recording from a competing native recording in the same session.</summary>
codeunit 73741187 "CSP Recorder Events ori"
{
    Access = Internal;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Log Activity Permissions", 'OnBeforeStart', '', false, false)]
    local procedure BeforeNativeStart(var SessionId: Integer)
    var
        RecorderSession: Codeunit "CSP Recorder Session ori";
    begin
        RecorderSession.AssertCanStart();
    end;
}

namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;

/// <summary>Registers the probe type that stands in for a CSP message type in the gate tests, and the probe that runs CSP.ChangeRequest.Get for a chosen user.</summary>
enumextension 98403 "CSP Test Message Type ori" extends "Message Type ori"
{
    value(98403; "Test.CSP.Probe")
    {
        Caption = 'Test.CSP.Probe', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Test Probe Impl ori";
    }

    value(98410; "Test.CSP.ChangeRequest.Get")
    {
        Caption = 'Test.CSP.ChangeRequest.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Test Request Get Probe ori";
    }
}

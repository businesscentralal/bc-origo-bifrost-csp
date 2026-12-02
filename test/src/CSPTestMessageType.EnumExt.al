namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;

/// <summary>Registers the probe type that stands in for a CSP message type in the gate tests.</summary>
enumextension 98403 "CSP Test Message Type ori" extends "Message Type ori"
{
    value(98403; "Test.CSP.Probe")
    {
        Caption = 'Test.CSP.Probe', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Test Probe Impl ori";
    }
}

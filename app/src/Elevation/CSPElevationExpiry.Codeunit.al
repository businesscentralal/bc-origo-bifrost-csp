namespace Origo.Bifrost.CSP;

using System.Threading;

/// <summary>Job queue entry point: applies the pre-approved auto-revoke of elevated access that has reached its end time.</summary>
codeunit 73741116 "CSP Elevation Expiry ori"
{
    Access = Public;
    TableNo = "Job Queue Entry";

    trigger OnRun()
    var
        ElevationMgt: Codeunit "CSP Elevation Mgt ori";
    begin
        ElevationMgt.ExpireDue();
    end;
}

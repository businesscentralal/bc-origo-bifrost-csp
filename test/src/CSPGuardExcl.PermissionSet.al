namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>
/// CSP#180: the execute rights that CSP Guard Caller ori leaves out: the staging write guard, and a test codeunit that
/// proves that Business Central enforces the exclusion.
/// </summary>
permissionset 98475 "CSP Guard Excl ori"
{
    Assignable = false;
    Caption = 'Guard rights left out', Locked = true;
    Permissions =
        codeunit "CSP Staging Write Guard ori" = X,
        codeunit "CSP No Right Probe ori" = X;
}

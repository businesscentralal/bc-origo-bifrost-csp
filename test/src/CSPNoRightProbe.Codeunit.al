namespace Origo.Bifrost.CSP.Test;

/// <summary>
/// CSP#180: a codeunit without inherent execute that CSP Guard Caller ori excludes. Running it must fail for that user.
/// </summary>
codeunit 98476 "CSP No Right Probe ori"
{
    Access = Internal;

    trigger OnRun()
    begin
    end;
}

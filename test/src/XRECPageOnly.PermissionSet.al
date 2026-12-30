namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>
/// Opens the recording page without the rights to record (#187). The page cannot run the recording codeunit.
/// The rights to the recording table are here because Permissions Mock leaves out the inherent rights of the owner check; the Web Client does not need it.
/// </summary>
permissionset 98478 "XREC Page Only ori"
{
    Assignable = true;
    Caption = 'XREC Page Only', MaxLength = 30, Locked = true;
    Permissions =
        codeunit "CSP Recording Access Tst ori" = X,
        table "CSP Recording ori" = X,
        tabledata "CSP Recording ori" = r,
        page "CSP Recording ori" = X,
        page "CSP Recording Entries ori" = X;
}

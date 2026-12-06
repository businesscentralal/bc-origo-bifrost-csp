namespace Origo.Bifrost.CSP;

/// <summary>Supported SaaS, user-count and customer wizard operations; tests replace all provider paths.</summary>
interface "CSP M365 Sync Seam ori"
{
    /// <summary>Whether Microsoft 365 user updates are supported here.</summary>
    procedure IsSaaS(): Boolean;
    /// <summary>Reads total and enabled users, or returns a readable failure.</summary>
    procedure TryGetUserCounts(var Total: Integer; var Enabled: Integer; var ErrorText: Text): Boolean;
    /// <summary>Runs the standard customer-side wizard, retaining its permission checks.</summary>
    procedure TryRunUpdateWizard(var ErrorText: Text): Boolean;
}

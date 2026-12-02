namespace Origo.Bifrost.CSP;

/// <summary>
/// Implemented by each CSP change type. The request management codeunit calls it to check, describe and apply a change.
/// Apply runs in the confirming user's own session, so Business Central enforces that user's permissions.
/// </summary>
interface "CSP Change Applier ori"
{
    /// <summary>Raises an error when the payload is invalid or the change can no longer be made.</summary>
    /// <param name="Request">The change request.</param>
    procedure Validate(var Request: Record "CSP Change Request ori");

    /// <summary>Raises an error when the signed-in user may not confirm this change.</summary>
    /// <param name="Request">The change request.</param>
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori");

    /// <summary>Returns a text that changes whenever the state the change depends on changes.</summary>
    /// <param name="Request">The change request.</param>
    /// <returns>The fingerprint of the current state.</returns>
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text;

    /// <summary>Fills the before and after lines shown to the confirming person.</summary>
    /// <param name="Request">The change request.</param>
    /// <param name="Lines">The temporary lines to fill.</param>
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary);

    /// <summary>Makes the change. Called only after every check in the request management codeunit has passed.</summary>
    /// <param name="Request">The change request.</param>
    procedure Apply(var Request: Record "CSP Change Request ori");
}

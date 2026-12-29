namespace Origo.Bifrost.CSP;

/// <summary>
/// The language-neutral kind of a change request's Result text. The kind and its arguments are stored with the request
/// and rendered in the reader's language. The blank value marks a request without a result, or one from 28.0.1 or earlier.
/// </summary>
enum 73741111 "CSP Result Kind ori"
{
    Access = Internal;
    Extensible = false;

    /// <summary>No result, or a result stored by 28.0.1 or earlier.</summary>
    value(0; " ")
    {
    }
    /// <summary>A text that Business Central or a provider returned, with the bundle step if there is one: the stored Result Text is shown as it is. No arguments.</summary>
    value(1; Received)
    {
    }
    /// <summary>The change was applied. No arguments.</summary>
    value(2; Applied)
    {
    }
    /// <summary>The request was rejected. No arguments.</summary>
    value(3; Rejected)
    {
    }
    /// <summary>The request was cancelled. No arguments.</summary>
    value(4; Cancelled)
    {
    }
    /// <summary>The request expired. No arguments: the time is Expires At on the request.</summary>
    value(5; Expired)
    {
    }
    /// <summary>The state changed after the request was prepared. No arguments.</summary>
    value(6; Changed)
    {
    }
    /// <summary>The dry-run passed. Arguments: number of lines, number of warnings.</summary>
    value(7; Validated)
    {
    }
    /// <summary>Summary of an applied user bulk change. Arguments: applied, total and failed steps.</summary>
    value(8; BulkSummary)
    {
    }
    /// <summary>The Microsoft 365 request expired. No arguments: the time is Expires At on the request.</summary>
    value(9; M365Expired)
    {
    }
    /// <summary>User counts could not be read before the wizard. Argument: the error as received.</summary>
    value(10; M365BeforeError)
    {
    }
    /// <summary>The Microsoft 365 wizard stopped. Argument: the error as received.</summary>
    value(11; M365WizardError)
    {
    }
    /// <summary>User counts could not be read after the wizard. Argument: the error as received.</summary>
    value(12; M365AfterError)
    {
    }
    /// <summary>The Microsoft 365 wizard changed no user counts. No arguments.</summary>
    value(13; M365NoChange)
    {
    }
    /// <summary>The Microsoft 365 wizard completed. No arguments.</summary>
    value(14; M365Applied)
    {
    }
}

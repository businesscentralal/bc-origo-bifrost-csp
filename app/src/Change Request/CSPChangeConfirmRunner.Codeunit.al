namespace Origo.Bifrost.CSP;

/// <summary>Runs one confirmation so that an error in the apply can be caught and recorded. Used by request management.</summary>
codeunit 73741117 "CSP Change Confirm Runner ori"
{
    Access = Internal;

    var
        RequestId: Guid;
        ResultText: Text;
        Applied: Boolean;

    trigger OnRun()
    var
        Mgt: Codeunit "CSP Change Request Mgt ori";
    begin
        Applied := Mgt.Confirm(RequestId, ResultText);
    end;

    /// <summary>Sets the request to confirm.</summary>
    /// <param name="NewRequestId">The request id.</param>
    procedure SetRequestId(NewRequestId: Guid)
    begin
        RequestId := NewRequestId;
    end;

    /// <summary>Gets the outcome text.</summary>
    /// <returns>The text.</returns>
    procedure GetResultText(): Text
    begin
        exit(ResultText);
    end;

    /// <summary>Whether the change was applied.</summary>
    /// <returns>True when applied.</returns>
    procedure GetApplied(): Boolean
    begin
        exit(Applied);
    end;
}

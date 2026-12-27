namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Closes the staging tables to the generic Data.Records write and insert paths. Change requests, their audit and their
/// step outcomes change only through the CSP staging lifecycle (confirmation page and the CSP.ChangeRequest message
/// types). Reads through the generic Data types stay open.
/// Foundation raises these events in the session of the calling user, who may have no permission set of this app. The
/// inherent execute right lets the guard run for every user; it gives no right to read or write data (CSP#180).
/// </summary>
codeunit 73741178 "CSP Staging Write Guard ori"
{
    Access = Internal;
    InherentPermissions = X;
    InherentEntitlements = X;

    /// <summary>Whether the generic Data.Records types may not write the table.</summary>
    /// <param name="TableNo">The table number.</param>
    /// <returns>True for the CSP change request, audit and change step tables.</returns>
    internal procedure IsStagingTable(TableNo: Integer): Boolean
    begin
        exit(TableNo in [Database::"CSP Change Request ori", Database::"CSP Change Audit ori", Database::"CSP Change Step ori"]);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Message Argument ori", 'OnAfterIsTableWriteRestrictedForDataRecords', '', false, false)]
    local procedure RestrictStagingWrite(TableNo: Integer; Force: Boolean; var IsRestricted: Boolean)
    begin
        // Force never opens the staging tables: their only writers are the staging lifecycle and its appliers.
        if IsStagingTable(TableNo) then
            IsRestricted := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"Message Argument ori", 'OnAfterIsTableInsertRestrictedForDataRecords', '', false, false)]
    local procedure RestrictStagingInsert(TableNo: Integer; RecRef: RecordRef; Force: Boolean; IdentityInsert: Boolean; var IsRestricted: Boolean)
    begin
        if IsStagingTable(TableNo) then
            IsRestricted := true;
    end;
}

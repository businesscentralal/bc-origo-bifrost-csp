namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers approved Bifrost CSP message contracts with Foundation. Every value is gated by CSP Gate ori.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    /// <summary>Prepares a permission set add or remove as a change request (CSP#3).</summary>
    value(73741121; "CSP.AccessControl.Prepare")
    {
        Caption = 'CSP.AccessControl.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP AccessCtrl Prepare ori",
                         "Msg Discovery ori" = "CSP AccessCtrl Prepare ori",
                         "Msg Contract ori" = "CSP AccessCtrl Prepare ori";
    }

    /// <summary>Reads the status of one prepared CSP change request.</summary>
    value(73741118; "CSP.ChangeRequest.Get")
    {
        Caption = 'CSP.ChangeRequest.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Request Get Impl ori",
                         "Msg Discovery ori" = "CSP Request Get Impl ori",
                         "Msg Contract ori" = "CSP Request Get Impl ori";
    }

    /// <summary>Reads active sessions. It does not stop a session.</summary>
    value(73741119; "CSP.Sessions.Get")
    {
        Caption = 'CSP.Sessions.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Sessions Get Impl ori",
                          "Msg Discovery ori" = "CSP Sessions Get Impl ori",
                          "Msg Contract ori" = "CSP Sessions Get Impl ori";
    }

    value(73741142; "CSP.Users.Prepare")
    {
        Caption = 'CSP.Users.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Msg Users Prepare ori", "Msg Contract ori" = "CSP Msg Users Prepare ori";
    }

    /// <summary>Reads effective permissions and their sources without changing access.</summary>
    value(73741130; "CSP.UserPermissions.Get")
    {
        Caption = 'CSP.UserPermissions.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP User Permissions Get ori",
                          "Msg Discovery ori" = "CSP User Permissions Get ori",
                          "Msg Contract ori" = "CSP User Permissions Get ori";
    }
    /// <summary>Reads the SQL missing-index suggestions (story #7).</summary>
    value(73741138; "CSP.MissingIndexes.Get")
    {
        Caption = 'CSP.MissingIndexes.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Missing Indexes Get ori",
                         "Msg Discovery ori" = "CSP Missing Indexes Get ori",
                         "Msg Contract ori" = "CSP Missing Indexes Get ori";
    }

    /// <summary>Reads a bounded snapshot of current database locks.</summary>
    value(73741139; "CSP.DatabaseLocks.Get")
    {
        Caption = 'CSP.DatabaseLocks.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Database Locks Impl ori",
                         "Msg Discovery ori" = "CSP Database Locks Impl ori",
                         "Msg Contract ori" = "CSP Database Locks Impl ori";
    }
}

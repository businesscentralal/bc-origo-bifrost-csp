namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Registers approved Bifrost CSP message contracts with Foundation. Every value is gated by CSP Gate ori.
/// </summary>
enumextension 73741106 "CSP Message Type ori" extends "Message Type ori"
{
    /// <summary>Stages the approved local offboarding plan for human review (#18).</summary>
    value(73741160; "CSP.Offboarding.Prepare")
    {
        Caption = 'CSP.Offboarding.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Offboarding Prepare ori",
                         "Msg Discovery ori" = "CSP Offboarding Prepare ori",
                         "Msg Contract ori" = "CSP Offboarding Prepare ori";
    }

    /// <summary>Finds permission sets for an object access requirement.</summary>
    value(73741106; "CSP.PermissionSets.Find")
    {
        Caption = 'CSP.PermissionSets.Find', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Permission Find Impl ori",
                         "Msg Discovery ori" = "CSP Permission Find Impl ori",
                         "Msg Contract ori" = "CSP Permission Find Impl ori";
    }

    /// <summary>Approved read-only user management contract (#16).</summary>
    value(73741103; "CSP.DormantUsers.Get")
    {
        Caption = 'CSP.DormantUsers.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Dormant Users Impl ori",
                         "Msg Discovery ori" = "CSP Dormant Users Impl ori",
                         "Msg Contract ori" = "CSP Dormant Users Impl ori";
    }

    /// <summary>Approved read-only user management contract (#16).</summary>
    value(73741102; "CSP.Users.Get")
    {
        Caption = 'CSP.Users.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Users Get Impl ori",
                         "Msg Discovery ori" = "CSP Users Get Impl ori",
                         "Msg Contract ori" = "CSP Users Get Impl ori";
    }

    /// <summary>Approved read-only user management contract (#16).</summary>
    value(73741101; "CSP.Users.List")
    {
        Caption = 'CSP.Users.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Users List Impl ori",
                         "Msg Discovery ori" = "CSP Users List Impl ori",
                         "Msg Contract ori" = "CSP Users List Impl ori";
    }

    /// <summary>Prepares a permission set add or remove as a change request (CSP#3).</summary>
    value(73741121; "CSP.AccessControl.Prepare")
    {
        Caption = 'CSP.AccessControl.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP AccessCtrl Prepare ori",
                         "Msg Discovery ori" = "CSP AccessCtrl Prepare ori",
                         "Msg Contract ori" = "CSP AccessCtrl Prepare ori";
    }

    value(73741144; "CSP.Environment.Get")
    {
        Caption = 'CSP.Environment.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Environment Impl ori",
                         "Msg Discovery ori" = "CSP Environment Impl ori",
                         "Msg Contract ori" = "CSP Environment Impl ori";
    }

    value(73741131; "CSP.Apps.List")
    {
        Caption = 'CSP.Apps.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Apps Impl ori",
                         "Msg Discovery ori" = "CSP Apps Impl ori",
                         "Msg Contract ori" = "CSP Apps Impl ori";
    }

    value(73741132; "CSP.Companies.List")
    {
        Caption = 'CSP.Companies.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Companies Impl ori",
                         "Msg Discovery ori" = "CSP Companies Impl ori",
                         "Msg Contract ori" = "CSP Companies Impl ori";
    }

    value(73741133; "CSP.JobQueue.List")
    {
        Caption = 'CSP.JobQueue.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Job Queue Impl ori",
                         "Msg Discovery ori" = "CSP Job Queue Impl ori",
                         "Msg Contract ori" = "CSP Job Queue Impl ori";
    }

    value(73741134; "CSP.JobQueueLog.Get")
    {
        Caption = 'CSP.JobQueueLog.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Job Queue Log Impl ori",
                         "Msg Discovery ori" = "CSP Job Queue Log Impl ori",
                         "Msg Contract ori" = "CSP Job Queue Log Impl ori";
    }

    value(73741135; "CSP.Features.List")
    {
        Caption = 'CSP.Features.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Features Impl ori",
                         "Msg Discovery ori" = "CSP Features Impl ori",
                         "Msg Contract ori" = "CSP Features Impl ori";
    }

    value(73741136; "CSP.RetentionPolicies.List")
    {
        Caption = 'CSP.RetentionPolicies.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Retention Impl ori",
                         "Msg Discovery ori" = "CSP Retention Impl ori",
                         "Msg Contract ori" = "CSP Retention Impl ori";
    }

    value(73741137; "CSP.TableSizes.Get")
    {
        Caption = 'CSP.TableSizes.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Table Sizes Impl ori",
                         "Msg Discovery ori" = "CSP Table Sizes Impl ori",
                         "Msg Contract ori" = "CSP Table Sizes Impl ori";
    }

    value(73741120; "CSP.License.Get")
    {
        Caption = 'CSP.License.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP License Impl ori",
                         "Msg Discovery ori" = "CSP License Impl ori",
                         "Msg Contract ori" = "CSP License Impl ori";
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

    /// <summary>Prepares a job queue change (hold, ready, restart, reassign) as a change request.</summary>
    value(73741128; "CSP.JobQueue.Prepare")
    {
        Caption = 'CSP.JobQueue.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Msg JobQueue Prepare ori", "Msg Contract ori" = "CSP Msg JobQueue Prepare ori";
    }

    /// <summary>Prepares a maintenance setup change (retention policy, feature toggle) as a change request.</summary>
    value(73741124; "CSP.Maintenance.Prepare")
    {
        Caption = 'CSP.Maintenance.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Maintenance Prepare ori", "Msg Contract ori" = "CSP Maintenance Prepare ori";
    }

    /// <summary>Reads the offboarding checklist for one user (CSP#18).</summary>
    value(73741129; "CSP.Offboarding.Check")
    {
        Caption = 'CSP.Offboarding.Check', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Offboarding Check ori",
                         "Msg Discovery ori" = "CSP Offboarding Check ori",
                         "Msg Contract ori" = "CSP Offboarding Check ori";
    }

    /// <summary>Explains why a user can or cannot use one object (CSP#19).</summary>
    value(73741126; "CSP.EffectivePermissions.Check")
    {
        Caption = 'CSP.EffectivePermissions.Check', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Eff Perm Check ori",
                         "Msg Discovery ori" = "CSP Eff Perm Check ori",
                         "Msg Contract ori" = "CSP Eff Perm Check ori";
    }

    /// <summary>Audits SUPER and SECURITY holders, direct and through security groups (CSP#19).</summary>
    value(73741125; "CSP.SuperUsers.Get")
    {
        Caption = 'CSP.SuperUsers.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Super Users Get ori",
                         "Msg Discovery ori" = "CSP Super Users Get ori",
                         "Msg Contract ori" = "CSP Super Users Get ori";
    }

    /// <summary>Lists active and expiring time-bound elevated access records (CSP#21).</summary>
    value(73741149; "CSP.ElevatedAccess.List")
    {
        Caption = 'CSP.ElevatedAccess.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Msg ElevAccess List ori",
                         "Msg Discovery ori" = "CSP Msg ElevAccess List ori",
                         "Msg Contract ori" = "CSP Msg ElevAccess List ori";
    }

    /// <summary>Approved read-only permission read (#52, from #19).</summary>
    value(73741171; "CSP.PermissionSets.List")
    {
        Caption = 'CSP.PermissionSets.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Perm Sets List ori",
                         "Msg Discovery ori" = "CSP Perm Sets List ori",
                         "Msg Contract ori" = "CSP Perm Sets List ori";
    }

    /// <summary>Approved read-only permission read (#52, from #19).</summary>
    value(73741172; "CSP.PermissionSetAssignments.List")
    {
        Caption = 'CSP.PermissionSetAssignments.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Perm Assign List ori",
                         "Msg Discovery ori" = "CSP Perm Assign List ori",
                         "Msg Contract ori" = "CSP Perm Assign List ori";
    }

    /// <summary>Approved read-only permission read (#52, from #19).</summary>
    value(73741173; "CSP.PermissionDiff.Get")
    {
        Caption = 'CSP.PermissionDiff.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Perm Diff Get ori",
                         "Msg Discovery ori" = "CSP Perm Diff Get ori",
                         "Msg Contract ori" = "CSP Perm Diff Get ori";
    }

    /// <summary>Prepares a tenant permission set create, clone or edit as a change request.</summary>
    value(73741156; "CSP.PermissionSets.Prepare")
    {
        Caption = 'CSP.PermissionSets.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Msg PermSets Prepare ori", "Msg Contract ori" = "CSP Msg PermSets Prepare ori";
    }
    /// <summary>Approved permission recording prepare contract (CSP#38).</summary>
    value(73741180; "CSP.PermissionRecording.Prepare")
    {
        Caption = 'CSP.PermissionRecording.Prepare', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Recording Prepare ori",
                         "Msg Discovery ori" = "CSP Recording Prepare ori",
                         "Msg Contract ori" = "CSP Recording Prepare ori";
    }
    /// <summary>Approved permission recording get contract (CSP#38).</summary>
    value(73741181; "CSP.PermissionRecording.Get")
    {
        Caption = 'CSP.PermissionRecording.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Recording Get ori",
                         "Msg Discovery ori" = "CSP Recording Get ori",
                         "Msg Contract ori" = "CSP Recording Get ori";
    }
    /// <summary>Approved permission recording analyse contract (CSP#38).</summary>
    value(73741182; "CSP.PermissionRecording.Analyse")
    {
        Caption = 'CSP.PermissionRecording.Analyse', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Recording Analyse ori",
                         "Msg Discovery ori" = "CSP Recording Analyse ori",
                         "Msg Contract ori" = "CSP Recording Analyse ori";
    }

    /// <summary>Lists prepared CSP change requests. It writes nothing.</summary>
    value(73741174; "CSP.ChangeRequests.List")
    {
        Caption = 'CSP.ChangeRequests.List', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Requests List Impl ori",
                         "Msg Discovery ori" = "CSP Requests List Impl ori",
                         "Msg Contract ori" = "CSP Requests List Impl ori";
    }

    /// <summary>Runs the dry run of one open change request. It writes only the request status and one audit row.</summary>
    value(73741175; "CSP.ChangeRequest.Preview")
    {
        Caption = 'CSP.ChangeRequest.Preview', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Request Preview Impl ori",
                         "Msg Discovery ori" = "CSP Request Preview Impl ori",
                         "Msg Contract ori" = "CSP Request Preview Impl ori";
    }

    /// <summary>Cancels one open change request the caller prepared.</summary>
    value(73741176; "CSP.ChangeRequest.Cancel")
    {
        Caption = 'CSP.ChangeRequest.Cancel', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Request Cancel Impl ori",
                         "Msg Discovery ori" = "CSP Request Cancel Impl ori",
                         "Msg Contract ori" = "CSP Request Cancel Impl ori";
    }

    /// <summary>Reads the audit rows of one change request. It writes nothing.</summary>
    value(73741177; "CSP.ChangeAudit.Get")
    {
        Caption = 'CSP.ChangeAudit.Get', Locked = true;
        Implementation = "Msg Interface ori" = "CSP Audit Get Impl ori",
                         "Msg Discovery ori" = "CSP Audit Get Impl ori",
                         "Msg Contract ori" = "CSP Audit Get Impl ori";
    }
    /// <summary>Stages the approved customer-side Microsoft 365 user update.</summary>
    value(73741165; "CSP.Users.SyncFromM365")
    {
        Caption = 'CSP.Users.SyncFromM365', Locked = true;
        Implementation = "Msg Interface ori" = "CSP M365 Sync Prepare ori",
                         "Msg Discovery ori" = "CSP M365 Sync Prepare ori",
                         "Msg Contract ori" = "CSP M365 Sync Prepare ori";
    }
}

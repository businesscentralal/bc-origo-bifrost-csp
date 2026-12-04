namespace Origo.Bifrost.CSP.Test;

/// <summary>Allows the Dispatcher and installed test subscribers to execute while preserving the caller's restricted table-data permissions.</summary>
permissionset 98416 "CSP User Exec ori"
{
    Assignable = true;
    Caption = 'User read test execution', Locked = true;
    Permissions = codeunit * = X;
}

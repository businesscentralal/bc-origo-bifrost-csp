namespace Origo.Bifrost.CSP.Test;

using Microsoft.Sales.Reminder;

/// <summary>Installed metadata fixture for permission-set lookup through MCP; removed with the test app.</summary>
permissionset 98441 "XPF Narrow ori"
{
    Assignable = true;
    Caption = 'XPF Narrow ori', Locked = true;
    Permissions = tabledata "CSP Test Target Tst ori" = R,
                  tabledata "Reminder Level" = I;
}

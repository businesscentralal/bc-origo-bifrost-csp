namespace Origo.Bifrost.CSP.Test;

using System.Security.AccessControl;

/// <summary>Adds only the base User read to the partial-access fixture; optional source permissions remain denied.</summary>
permissionset 98417 "CSP User Read ori"
{
    Assignable = true;
    Caption = 'Partial user source read', Locked = true;
    Permissions = tabledata User = R;
}

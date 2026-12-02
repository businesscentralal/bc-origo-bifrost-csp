namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;

/// <summary>Adds the test change type so the interface can be proven from the test app.</summary>
enumextension 98402 "CSP Test Change Type Tst ori" extends "CSP Change Type ori"
{
    /// <summary>The test change type.</summary>
    value(98400; TestChange)
    {
        Caption = 'Test change', Locked = true;
        Implementation = "CSP Change Applier ori" = "CSP Test Applier Tst ori";
    }
}

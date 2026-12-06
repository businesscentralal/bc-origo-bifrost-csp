namespace Origo.Bifrost.CSP;

/// <summary>Session-local seam override available only to this app and its test app.</summary>
codeunit 73741168 "CSP M365 Sync Session ori"
{
    Access = Internal;
    SingleInstance = true;
    var
        OverrideSeam: Interface "CSP M365 Sync Seam ori";
        MockInstalled: Boolean;

    /// <summary>Installs the current session's test implementation.</summary>
    internal procedure Set(Seam: Interface "CSP M365 Sync Seam ori")
    begin
        OverrideSeam := Seam;
        MockInstalled := true;
    end;

    /// <summary>Restores the production implementation.</summary>
    internal procedure Reset()
    begin
        Clear(OverrideSeam);
        MockInstalled := false;
    end;

    /// <summary>Checks that a UI test cannot reach the production wizard.</summary>
    internal procedure IsMockInstalled(): Boolean
    begin
        exit(MockInstalled);
    end;

    /// <summary>Resolves the session override or the supported implementation.</summary>
    internal procedure Get(): Interface "CSP M365 Sync Seam ori"
    var
        DefaultSeam: Codeunit "CSP M365 Sync Impl ori";
    begin
        if MockInstalled then
            exit(OverrideSeam);
        exit(DefaultSeam);
    end;
}

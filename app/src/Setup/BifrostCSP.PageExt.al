namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Adds the CSP lists to the Bifröst page: a CSP group under Apps, and the same group in the menu bar.
/// CSP Elevated Access and CSP Role Templates are not in search, so this is where users open them (#195).
/// </summary>
pageextension 73741100 "Bifrost CSP ori" extends "Bifrost ori"
{
    actions
    {
        addlast(Apps)
        {
            group(CSP)
            {
                Caption = 'CSP', Comment = 'is-IS=CSP';
                Image = Permission;

                action(CSPChangeRequests)
                {
                    ApplicationArea = All;
                    AccessByPermission = page "CSP Change Requests ori" = X;
                    Caption = 'CSP Change Requests', Comment = 'is-IS=CSP breytingarbeiðnir';
                    ToolTip = 'View the changes that support users have prepared. A user with the right permissions can validate, apply or reject a request.', Comment = 'is-IS=Skoða breytingar sem þjónustuaðilar hafa undirbúið. Notandi með réttar heimildir getur sannreynt, framkvæmt eða hafnað beiðni.';
                    Image = Approvals;
                    RunObject = page "CSP Change Requests ori";
                }
                action(CSPElevatedAccess)
                {
                    ApplicationArea = All;
                    AccessByPermission = page "CSP Elevated Access ori" = X;
                    Caption = 'CSP Elevated Access', Comment = 'is-IS=CSP hækkaður aðgangur';
                    ToolTip = 'View who holds a permission set for a limited time, why, and when the access ends.', Comment = 'is-IS=Skoða hver er með heimildasamstæðu í takmarkaðan tíma, hvers vegna og hvenær aðgangurinn endar.';
                    Image = Timeline;
                    RunObject = page "CSP Elevated Access ori";
                }
                action(CSPRoleTemplates)
                {
                    ApplicationArea = All;
                    AccessByPermission = page "CSP Role Templates ori" = X;
                    Caption = 'CSP Role Templates', Comment = 'is-IS=CSP hlutverkasniðmát';
                    ToolTip = 'View the role templates: named lists of permission sets that can be assigned to users with a change request.', Comment = 'is-IS=Skoða hlutverkasniðmát: nefnda lista yfir heimildasamstæður sem hægt er að úthluta notendum með breytingarbeiðni.';
                    Image = Template;
                    RunObject = page "CSP Role Templates ori";
                }
            }
        }
        addafter(Category_Apps)
        {
            group(Category_CSP)
            {
                Caption = 'CSP', Comment = 'is-IS=CSP';

                actionref(CSPChangeRequests_Promoted; CSPChangeRequests)
                {
                }
                actionref(CSPElevatedAccess_Promoted; CSPElevatedAccess)
                {
                }
                actionref(CSPRoleTemplates_Promoted; CSPRoleTemplates)
                {
                }
            }
        }
    }
}

namespace Origo.Bifrost.CSP;

/// <summary>Role templates: named, versioned lists of permission sets that CSP.PermissionSets.Prepare applies to users.</summary>
page 73741156 "CSP Role Templates ori"
{
    Caption = 'CSP Role Templates', Comment = 'is-IS=CSP hlutverkasniðmát';
    PageType = List;
    ContextSensitiveHelpPage = 'role-templates';
    SourceTable = "CSP Role Template ori";
    ApplicationArea = All;
    UsageCategory = Administration;

    layout
    {
        area(Content)
        {
            repeater(Templates)
            {
                field("Code"; Rec.Code) { }
                field(Description; Rec.Description) { }
                field(Version; Rec.Version) { }
            }
            part(Lines; "CSP Role Template Lines ori")
            {
                Caption = 'Permission Sets', Comment = 'is-IS=Heimildasamstæður';
                SubPageLink = "Template Code" = field(Code);
            }
        }
    }
}

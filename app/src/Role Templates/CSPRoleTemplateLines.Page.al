namespace Origo.Bifrost.CSP;

/// <summary>The permission sets of a role template.</summary>
page 73741157 "CSP Role Template Lines ori"
{
    Caption = 'Role Template Lines', Comment = 'is-IS=Línur hlutverkasniðmáts';
    PageType = ListPart;
    ContextSensitiveHelpPage = 'role-template-lines';
    SourceTable = "CSP Role Template Line ori";
    AutoSplitKey = true;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Role ID"; Rec."Role ID") { }
                field(Scope; Rec.Scope) { }
                field("Company Name"; Rec."Company Name") { }
            }
        }
    }
}

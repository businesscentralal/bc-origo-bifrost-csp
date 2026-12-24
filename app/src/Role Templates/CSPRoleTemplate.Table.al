namespace Origo.Bifrost.CSP;

/// <summary>
/// A named, versioned role template: a list of permission sets (per scope and company) that is applied to one or many
/// users in one change request, for example "Sales role" or "Finance read-only".
/// </summary>
table 73741156 "CSP Role Template ori"
{
    Caption = 'CSP Role Template', Comment = 'is-IS=CSP hlutverkasniðmát';
    DataClassification = CustomerContent;
    LookupPageId = "CSP Role Templates ori";
    DrillDownPageId = "CSP Role Templates ori";

    fields
    {
        field(1; "Code"; Code[20])
        {
            Caption = 'Code', Comment = 'is-IS=Kóði';
            NotBlank = true;
            ToolTip = 'Specifies the code of the role template.', Comment = 'is-IS=Tilgreinir kóða hlutverkasniðmátsins.';
        }
        field(2; Description; Text[100])
        {
            Caption = 'Description', Comment = 'is-IS=Lýsing';
            ToolTip = 'Specifies what the role template is for.', Comment = 'is-IS=Tilgreinir til hvers hlutverkasniðmátið er.';
        }
        field(3; Version; Integer)
        {
            Caption = 'Version', Comment = 'is-IS=Útgáfa';
            Editable = false;
            InitValue = 1;
            ToolTip = 'Specifies the version of the role template. It goes up by one each time its permission sets change.', Comment = 'is-IS=Tilgreinir útgáfu hlutverkasniðmátsins. Hún hækkar um einn í hvert sinn sem heimildasamstæðum þess er breytt.';
        }
    }

    keys
    {
        key(PK; "Code")
        {
            Clustered = true;
        }
    }

    trigger OnDelete()
    var
        RoleTemplateLine: Record "CSP Role Template Line ori";
    begin
        RoleTemplateLine.SetRange("Template Code", Rec.Code);
        RoleTemplateLine.DeleteAll();
    end;

    /// <summary>Raises the version by one. Called when a permission set line of the template changes.</summary>
    procedure BumpVersion()
    begin
        Rec.Version += 1;
        Rec.Modify();
    end;
}

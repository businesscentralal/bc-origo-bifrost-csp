namespace Origo.Bifrost.CSP;

using System.Environment;
using System.Security.AccessControl;

/// <summary>A permission set of a role template, with its scope and an optional company (empty means all companies).</summary>
table 73741157 "CSP Role Template Line ori"
{
    Caption = 'CSP Role Template Line', Comment = 'is-IS=CSP lína hlutverkasniðmáts';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Template Code"; Code[20])
        {
            Caption = 'Template Code', Comment = 'is-IS=Kóði sniðmáts';
            TableRelation = "CSP Role Template ori".Code;
            ToolTip = 'Specifies the role template.', Comment = 'is-IS=Tilgreinir hlutverkasniðmátið.';
        }
        field(2; "Line No."; Integer)
        {
            Caption = 'Line No.', Comment = 'is-IS=Línunr.';
            ToolTip = 'Specifies the line number.', Comment = 'is-IS=Tilgreinir línunúmerið.';
        }
        field(3; "Role ID"; Code[20])
        {
            Caption = 'Permission Set', Comment = 'is-IS=Heimildasamstæða';
            NotBlank = true;
            TableRelation = "Aggregate Permission Set"."Role ID";
            ValidateTableRelation = false;
            ToolTip = 'Specifies the permission set that the template assigns.', Comment = 'is-IS=Tilgreinir heimildasamstæðuna sem sniðmátið úthlutar.';

            trigger OnValidate()
            var
                AggregatePermissionSet: Record "Aggregate Permission Set";
            begin
                AggregatePermissionSet.SetRange("Role ID", Rec."Role ID");
                if AggregatePermissionSet.FindFirst() then begin
                    Rec."App ID" := AggregatePermissionSet."App ID";
                    Rec.Scope := AggregatePermissionSet.Scope;
                end;
            end;
        }
        field(4; "App ID"; Guid)
        {
            Caption = 'App ID', Comment = 'is-IS=Auðkenni forrits';
            ToolTip = 'Specifies the app that defines the permission set.', Comment = 'is-IS=Tilgreinir forritið sem skilgreinir heimildasamstæðuna.';
        }
        field(5; Scope; Option)
        {
            Caption = 'Scope', Comment = 'is-IS=Umfang';
            OptionMembers = System,Tenant;
            OptionCaption = 'System,Tenant', Comment = 'is-IS=Kerfi,Leigjandi';
            ToolTip = 'Specifies whether the permission set is a system or a tenant permission set.', Comment = 'is-IS=Tilgreinir hvort heimildasamstæðan er kerfis- eða leigjandaheimildasamstæða.';
        }
        field(6; "Company Name"; Text[30])
        {
            Caption = 'Company', Comment = 'is-IS=Fyrirtæki';
            TableRelation = Company.Name;
            ToolTip = 'Specifies the company the permission set is assigned in. Leave it empty for all companies.', Comment = 'is-IS=Tilgreinir fyrirtækið sem heimildasamstæðunni er úthlutað í. Skildu eftir autt fyrir öll fyrirtæki.';
        }
    }

    keys
    {
        key(PK; "Template Code", "Line No.")
        {
            Clustered = true;
        }
    }

    trigger OnInsert()
    begin
        BumpTemplateVersion();
    end;

    trigger OnModify()
    begin
        BumpTemplateVersion();
    end;

    trigger OnDelete()
    begin
        BumpTemplateVersion();
    end;

    local procedure BumpTemplateVersion()
    var
        RoleTemplate: Record "CSP Role Template ori";
    begin
        if RoleTemplate.Get(Rec."Template Code") then
            RoleTemplate.BumpVersion();
    end;
}

namespace Origo.Bifrost.CSP;

/// <summary>Read-only list of time-bound elevated access records, soonest end time first.</summary>
page 73741100 "CSP Elevated Access ori"
{
    Caption = 'CSP Elevated Access', Comment = 'is-IS=CSP hækkaður aðgangur';
    PageType = List;
    ContextSensitiveHelpPage = 'elevated-access';
    SourceTable = "CSP Elevated Access ori";
    SourceTableView = sorting(Status, "Expires At");
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    UsageCategory = Lists;
    ApplicationArea = All;
    AboutTitle = 'Time-bound elevated access', Comment = 'is-IS=Tímabundinn hækkaður aðgangur';
    AboutText = 'Shows who holds a permission set for a limited time, why, and when it ends. The access is removed automatically at the end time because the approver of the grant also approved the scheduled revoke.', Comment = 'is-IS=Sýnir hver er með heimildasamstæðu í takmarkaðan tíma, hvers vegna og hvenær það endar. Aðgangurinn er fjarlægður sjálfkrafa á lokatíma því samþykkjandi veitingarinnar samþykkti einnig fyrirhugaða afturköllun.';

    layout
    {
        area(Content)
        {
            repeater(Records)
            {
                field(Status; Rec.Status)
                {
                }
                field("User Security ID"; Rec."User Security ID")
                {
                    Visible = false;
                }
                field("Role ID"; Rec."Role ID")
                {
                }
                field("Company Name"; Rec."Company Name")
                {
                }
                field("Expires At"; Rec."Expires At")
                {
                }
                field(Reason; Rec.Reason)
                {
                }
                field("Ticket Reference"; Rec."Ticket Reference")
                {
                }
                field("Granted By"; Rec."Granted By")
                {
                }
                field("Granted At"; Rec."Granted At")
                {
                }
                field("First Granted At"; Rec."First Granted At")
                {
                }
                field("Reminder Minutes"; Rec."Reminder Minutes")
                {
                }
                field("Auto Revoke Approved"; Rec."Auto Revoke Approved")
                {
                }
                field("Closed By"; Rec."Closed By")
                {
                }
                field(Finding; Rec.Finding)
                {
                    StyleExpr = 'Unfavorable';
                }
            }
        }
    }
}

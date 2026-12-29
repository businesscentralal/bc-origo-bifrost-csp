namespace Origo.Bifrost.CSP.Test;

/// <summary>Task page for the recording test with a real second user in the Web Client (CSP#185). No permission set covers it.</summary>
page 98465 "XREC Fallback Tst ori"
{
    PageType = List;
    SourceTable = "XREC Fallback Tst ori";
    Caption = 'XREC Fallback', Locked = true;
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Entry No."; Rec."Entry No.")
                {
                    ToolTip = 'Specifies the number of the test entry.', Locked = true;
                }
            }
        }
    }
}

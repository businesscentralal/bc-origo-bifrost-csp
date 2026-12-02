namespace Origo.Bifrost.CSP;

/// <summary>
/// The outcome of one step of a bulk change request: what was done, or why the step was skipped.
/// </summary>
table 73741140 "CSP Change Step ori"
{
    Caption = 'CSP Change Step', Comment = 'is-IS=CSP breytingarskref';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Request Id"; Guid)
        {
            Caption = 'Request Id', Comment = 'is-IS=Auðkenni beiðni';
            ToolTip = 'Specifies the bulk request the step belongs to.', Comment = 'is-IS=Tilgreinir magnbeiðnina sem skrefið tilheyrir.';
        }
        field(2; "Step No."; Integer)
        {
            Caption = 'Step No.', Comment = 'is-IS=Skrefsnúmer';
            ToolTip = 'Specifies the position of the step in the request.', Comment = 'is-IS=Tilgreinir stöðu skrefsins í beiðninni.';
        }
        field(3; "Change Type"; Text[50])
        {
            Caption = 'Change Type', Comment = 'is-IS=Tegund breytingar';
            ToolTip = 'Specifies the change type of the step.', Comment = 'is-IS=Tilgreinir tegund breytingar skrefsins.';
        }
        field(4; Target; Text[250])
        {
            Caption = 'Target', Comment = 'is-IS=Viðfang';
            ToolTip = 'Specifies what the step changes.', Comment = 'is-IS=Tilgreinir hverju skrefið breytir.';
        }
        field(5; Status; Option)
        {
            Caption = 'Status', Comment = 'is-IS=Staða';
            ToolTip = 'Specifies whether the step was applied or skipped.', Comment = 'is-IS=Tilgreinir hvort skrefið var framkvæmt eða sleppt.';
            OptionMembers = Applied,Failed;
            OptionCaption = 'Applied,Failed', Comment = 'is-IS=Framkvæmt,Mistókst';
        }
        field(6; "Result Text"; Text[250])
        {
            Caption = 'Result', Comment = 'is-IS=Niðurstaða';
            ToolTip = 'Specifies the outcome of the step or the reason it was skipped.', Comment = 'is-IS=Tilgreinir niðurstöðu skrefsins eða ástæðu þess að því var sleppt.';
        }
    }

    keys
    {
        key(PK; "Request Id", "Step No.")
        {
            Clustered = true;
        }
    }
}

namespace Origo.Bifrost.CSP;

/// <summary>Immutable object-level recorder evidence. Rights are 0 none, 1 direct, 2 indirect; no record values are stored.</summary>
table 73741181 "CSP Recording Entry ori"
{
    Access = Internal;
    DataPerCompany = false;
    DataClassification = SystemMetadata;
    Caption = 'CSP Recorded Permission', Comment = 'is-IS=CSP skráð heimild';
    fields
    {
        field(1; "Recording ID"; Guid)
        {
            Caption = 'Recording ID', Comment = 'is-IS=Auðkenni upptöku';
            ToolTip = 'Specifies recording id for this recording.', Comment = 'is-IS=Tilgreinir auðkenni upptöku fyrir þessa upptöku.';
        }
        field(2; "Object Type"; Integer)
        {
            Caption = 'Object Type', Comment = 'is-IS=Hlutategund';
            ToolTip = 'Specifies object type for this recording.', Comment = 'is-IS=Tilgreinir hlutategund fyrir þessa upptöku.';
        }
        field(3; "Object ID"; Integer)
        {
            Caption = 'Object ID', Comment = 'is-IS=Auðkenni hlutar';
            ToolTip = 'Specifies object id for this recording.', Comment = 'is-IS=Tilgreinir auðkenni hlutar fyrir þessa upptöku.';
        }
        field(4; "Read Permission"; Option)
        {
            OptionMembers = None,Direct,Indirect;
            OptionCaption = 'None,Direct,Indirect', Comment = 'is-IS=Engin,Bein,Óbein';
            Caption = 'Read Permission', Comment = 'is-IS=Lesheimild';
            ToolTip = 'Specifies read permission for this recording.', Comment = 'is-IS=Tilgreinir lesheimild fyrir þessa upptöku.';
        }
        field(5; "Insert Permission"; Option)
        {
            OptionMembers = None,Direct,Indirect;
            OptionCaption = 'None,Direct,Indirect', Comment = 'is-IS=Engin,Bein,Óbein';
            Caption = 'Insert Permission', Comment = 'is-IS=Innsetningarheimild';
            ToolTip = 'Specifies insert permission for this recording.', Comment = 'is-IS=Tilgreinir innsetningarheimild fyrir þessa upptöku.';
        }
        field(6; "Modify Permission"; Option)
        {
            OptionMembers = None,Direct,Indirect;
            OptionCaption = 'None,Direct,Indirect', Comment = 'is-IS=Engin,Bein,Óbein';
            Caption = 'Modify Permission', Comment = 'is-IS=Breytingarheimild';
            ToolTip = 'Specifies modify permission for this recording.', Comment = 'is-IS=Tilgreinir breytingarheimild fyrir þessa upptöku.';
        }
        field(7; "Delete Permission"; Option)
        {
            OptionMembers = None,Direct,Indirect;
            OptionCaption = 'None,Direct,Indirect', Comment = 'is-IS=Engin,Bein,Óbein';
            Caption = 'Delete Permission', Comment = 'is-IS=Eyðingarheimild';
            ToolTip = 'Specifies delete permission for this recording.', Comment = 'is-IS=Tilgreinir eyðingarheimild fyrir þessa upptöku.';
        }
        field(8; "Execute Permission"; Option)
        {
            OptionMembers = None,Direct,Indirect;
            OptionCaption = 'None,Direct,Indirect', Comment = 'is-IS=Engin,Bein,Óbein';
            Caption = 'Execute Permission', Comment = 'is-IS=Keyrsluheimild';
            ToolTip = 'Specifies execute permission for this recording.', Comment = 'is-IS=Tilgreinir keyrsluheimild fyrir þessa upptöku.';
        }
        field(9; "Recording User Security ID"; Guid)
        {
            Caption = 'Recording User Security ID', Comment = 'is-IS=Öryggisauðkenni notanda upptöku';
            ToolTip = 'Specifies the user who the recording belongs to.', Comment = 'is-IS=Tilgreinir notandann sem upptakan tilheyrir.';
            FieldClass = FlowField;
            CalcFormula = lookup("CSP Recording ori"."User Security ID" where(Id = field("Recording ID")));
            Editable = false;
        }
    }
    keys
    {
        key(PK; "Recording ID", "Object Type", "Object ID") { Clustered = true; }
    }
}

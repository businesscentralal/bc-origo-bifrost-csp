namespace Origo.Bifrost.CSP;

/// <summary>A recording request and its state. The recorded objects and rights are in CSP Recording Entry ori; no permission set is created.</summary>
table 73741180 "CSP Recording ori"
{
    Access = Internal;
    DataPerCompany = false;
    DataClassification = CustomerContent;
    Caption = 'CSP Permission Recording', Comment = 'is-IS=CSP heimildaupptaka';
    LookupPageId = "CSP Recording ori";
    DrillDownPageId = "CSP Recording ori";
    fields
    {
        field(1; "Id"; Guid)
        {
            Caption = 'Id', Comment = 'is-IS=Auðkenni';
            ToolTip = 'Specifies id for this recording.', Comment = 'is-IS=Tilgreinir auðkenni fyrir þessa upptöku.';
        }
        field(2; "User Security ID"; Guid)
        {
            DataClassification = EndUserIdentifiableInformation;
            Caption = 'User Security ID', Comment = 'is-IS=Öryggisauðkenni notanda';
            ToolTip = 'Specifies user security id for this recording.', Comment = 'is-IS=Tilgreinir öryggisauðkenni notanda fyrir þessa upptöku.';
        }
        field(3; "Company Name"; Text[30])
        {
            Caption = 'Company', Comment = 'is-IS=Fyrirtæki';
            ToolTip = 'Specifies company for this recording.', Comment = 'is-IS=Tilgreinir fyrirtæki fyrir þessa upptöku.';
        }
        field(4; "Task Description"; Text[250])
        {
            Caption = 'Task', Comment = 'is-IS=Verkefni';
            ToolTip = 'Specifies the task to perform while recording.', Comment = 'is-IS=Tilgreinir verkefnið sem á að framkvæma meðan á upptöku stendur.';
        }
        field(5; "Status"; Enum "CSP Recording Status ori")
        {
            Caption = 'Status', Comment = 'is-IS=Staða';
            ToolTip = 'Specifies whether the task is requested, recording, recorded or discarded.', Comment = 'is-IS=Tilgreinir hvort beðið sé um verkefnið, upptaka standi yfir, því sé lokið eða hafnað.';
        }
        field(6; "Draft Role ID"; Code[20])
        {
            Caption = 'Proposed Permission Set ID', Comment = 'is-IS=Auðkenni heimildasamstæðu í tillögu';
            ToolTip = 'Specifies the preferred ID for the permission set in the proposal. The permission set is created only when an administrator applies the proposal.', Comment = 'is-IS=Tilgreinir það auðkenni sem helst er notað fyrir heimildasamstæðuna í tillögunni. Heimildasamstæðan er aðeins stofnuð þegar stjórnandi beitir tillögunni.';
        }
        field(7; "Requested At"; DateTime)
        {
            Caption = 'Requested At', Comment = 'is-IS=Beðið um þann';
            ToolTip = 'Specifies when support requested this recording.', Comment = 'is-IS=Tilgreinir hvenær stoðþjónusta óskaði eftir þessari upptöku.';
        }
        field(8; "Recorded At"; DateTime)
        {
            Caption = 'Recorded At', Comment = 'is-IS=Skráð þann';
            ToolTip = 'Specifies when the user stopped this recording.', Comment = 'is-IS=Tilgreinir hvenær notandinn stöðvaði þessa upptöku.';
        }
        field(9; "Change Request ID"; Guid)
        {
            Caption = 'Change Request', Comment = 'is-IS=Breytingarbeiðni';
            ToolTip = 'Specifies the separately reviewed proposal associated with this recording.', Comment = 'is-IS=Tilgreinir tillöguna sem tengist þessari upptöku og er yfirfarin sérstaklega.';
        }
        field(10; "Entry Count"; Integer)
        {
            Caption = 'Recorded Objects', Comment = 'is-IS=Skráðir hlutir';
            ToolTip = 'Specifies how many objects the native recorder observed.', Comment = 'is-IS=Tilgreinir hversu marga hluti innbyggða upptakan skráði.';
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(User; "User Security ID", "Requested At") { }
    }
}

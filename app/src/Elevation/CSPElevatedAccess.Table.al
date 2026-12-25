namespace Origo.Bifrost.CSP;

/// <summary>
/// One time-bound elevated access grant: who got which permission set until when, why, and how it ended.
/// Written only by the grant, extend, revoke and auto-revoke code of this app.
/// </summary>
table 73741100 "CSP Elevated Access ori"
{
    Caption = 'CSP Elevated Access', Comment = 'is-IS=CSP hækkaður aðgangur';
    DataClassification = CustomerContent;
    Access = Internal;
    LookupPageId = "CSP Elevated Access ori";
    DrillDownPageId = "CSP Elevated Access ori";

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.', Comment = 'is-IS=Færslunr.';
            ToolTip = 'Specifies the entry number.', Comment = 'is-IS=Tilgreinir færslunúmerið.';
            AutoIncrement = true;
        }
        field(2; "Grant Request Id"; Guid)
        {
            Caption = 'Grant Request Id', Comment = 'is-IS=Auðkenni beiðni';
            ToolTip = 'Specifies the change request that granted or extended the access and carried the approval of the auto-revoke.', Comment = 'is-IS=Tilgreinir breytingarbeiðnina sem veitti eða framlengdi aðganginn og samþykkti sjálfvirka afturköllun.';
        }
        field(3; "User Security ID"; Guid)
        {
            Caption = 'User Security ID', Comment = 'is-IS=Öryggisauðkenni notanda';
            ToolTip = 'Specifies the user who holds the elevated access.', Comment = 'is-IS=Tilgreinir notandann sem er með hækkaða aðganginn.';
        }
        field(4; "Role ID"; Code[20])
        {
            Caption = 'Role ID', Comment = 'is-IS=Auðkenni hlutverks';
            ToolTip = 'Specifies the permission set that was granted.', Comment = 'is-IS=Tilgreinir heimildasamstæðuna sem var veitt.';
        }
        field(5; "App ID"; Guid)
        {
            Caption = 'App ID', Comment = 'is-IS=Auðkenni forrits';
            ToolTip = 'Specifies the app that ships the permission set.', Comment = 'is-IS=Tilgreinir forritið sem inniheldur heimildasamstæðuna.';
        }
        field(6; Scope; Option)
        {
            Caption = 'Scope', Comment = 'is-IS=Umfang';
            ToolTip = 'Specifies whether the permission set is a System or a Tenant permission set.', Comment = 'is-IS=Tilgreinir hvort heimildasamstæðan er kerfis- eða leigjandaheimildasamstæða.';
            OptionMembers = System,Tenant;
            OptionCaption = 'System,Tenant', Comment = 'is-IS=Kerfi,Leigjandi';
        }
        field(7; "Company Name"; Text[30])
        {
            Caption = 'Company Name', Comment = 'is-IS=Heiti fyrirtækis';
            ToolTip = 'Specifies the company the access is limited to; blank means all companies.', Comment = 'is-IS=Tilgreinir fyrirtækið sem aðgangurinn takmarkast við; autt þýðir öll fyrirtæki.';
        }
        field(8; "Granted By"; Code[50])
        {
            Caption = 'Granted By', Comment = 'is-IS=Veitt af';
            ToolTip = 'Specifies who applied the grant.', Comment = 'is-IS=Tilgreinir hver framkvæmdi veitinguna.';
        }
        field(9; "Granted At"; DateTime)
        {
            Caption = 'Granted At', Comment = 'is-IS=Veitt kl.';
            ToolTip = 'Specifies when the grant was applied.', Comment = 'is-IS=Tilgreinir hvenær veitingin var framkvæmd.';
        }
        field(10; "Expires At"; DateTime)
        {
            Caption = 'Expires At', Comment = 'is-IS=Rennur út';
            ToolTip = 'Specifies when the access ends. The pre-approved auto-revoke removes it at or after this time.', Comment = 'is-IS=Tilgreinir hvenær aðgangurinn endar. Fyrirfram samþykkt sjálfvirk afturköllun fjarlægir hann á þessum tíma eða síðar.';
        }
        field(11; Reason; Text[250])
        {
            Caption = 'Reason', Comment = 'is-IS=Ástæða';
            ToolTip = 'Specifies why the elevated access was needed.', Comment = 'is-IS=Tilgreinir hvers vegna hækkaðs aðgangs var þörf.';
        }
        field(12; "Ticket Reference"; Text[50])
        {
            Caption = 'Ticket Reference', Comment = 'is-IS=Tilvísun í mál';
            ToolTip = 'Specifies the support ticket the access belongs to.', Comment = 'is-IS=Tilgreinir þjónustumálið sem aðgangurinn tilheyrir.';
        }
        field(13; "Reminder Minutes"; Integer)
        {
            Caption = 'Reminder Minutes', Comment = 'is-IS=Áminning (mínútur)';
            ToolTip = 'Specifies how many minutes before the end the access is flagged as expiring.', Comment = 'is-IS=Tilgreinir hversu mörgum mínútum fyrir lok aðgangurinn er merktur sem að renna út.';
        }
        field(14; "Auto Revoke Approved"; Boolean)
        {
            Caption = 'Auto Revoke Approved', Comment = 'is-IS=Sjálfvirk afturköllun samþykkt';
            ToolTip = 'Specifies that the approver of the grant also approved the scheduled removal.', Comment = 'is-IS=Tilgreinir að samþykkjandi veitingarinnar samþykkti einnig fyrirhugaða fjarlægingu.';
        }
        field(15; Status; Enum "CSP Elevation Status ori")
        {
            Caption = 'Status', Comment = 'is-IS=Staða';
            ToolTip = 'Specifies whether the access is active, expired, revoked or extended.', Comment = 'is-IS=Tilgreinir hvort aðgangurinn er virkur, útrunninn, afturkallaður eða framlengdur.';
        }
        field(16; "Closed At"; DateTime)
        {
            Caption = 'Closed At', Comment = 'is-IS=Lokað kl.';
            ToolTip = 'Specifies when the access ended.', Comment = 'is-IS=Tilgreinir hvenær aðgangurinn endaði.';
        }
        field(17; "Closed By"; Text[100])
        {
            Caption = 'Closed By', Comment = 'is-IS=Lokað af';
            ToolTip = 'Specifies who or what ended the access; auto-revoke by pre-approval for an expiry.', Comment = 'is-IS=Tilgreinir hver eða hvað lauk aðganginum; sjálfvirk afturköllun með fyrirfram samþykki fyrir útrunnið.';
        }
        field(18; Finding; Text[250])
        {
            Caption = 'Finding', Comment = 'is-IS=Athugasemd';
            ToolTip = 'Specifies why the auto-revoke did not remove the access, for example the last enabled SUPER user.', Comment = 'is-IS=Tilgreinir hvers vegna sjálfvirk afturköllun fjarlægði ekki aðganginn, til dæmis síðasti virki SUPER notandinn.';
        }
        field(19; "First Granted At"; DateTime)
        {
            Caption = 'First Granted At', Comment = 'is-IS=Fyrst veitt kl.';
            ToolTip = 'Specifies when the first grant of this access was applied. Extensions keep it; SUPER and SECURITY end at the latest 8 hours after it.', Comment = 'is-IS=Tilgreinir hvenær fyrsta veiting þessa aðgangs var framkvæmd. Framlengingar halda því; SUPER og SECURITY enda í síðasta lagi 8 klukkustundum eftir það.';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(StatusExpiry; Status, "Expires At")
        {
        }
        key(UserKey; "User Security ID", "Role ID")
        {
        }
    }
}

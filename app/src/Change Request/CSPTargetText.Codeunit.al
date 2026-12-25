namespace Origo.Bifrost.CSP;

/// <summary>
/// Renders the Target text of a change request from a language-neutral kind and its string arguments, in the language
/// of the calling session. Reads no table and writes nothing. The labels are the same texts the prepare codeunits used
/// when they stored the Target Summary.
/// </summary>
codeunit 73741155 "CSP Target Text ori"
{
    Access = Internal;

    var
        RetentionLbl: Label 'Retention policy for table %1', Comment = '%1 = the table number, is-IS=Varðveislustefna fyrir töflu %1';
        FeatureLbl: Label 'Feature %1', Comment = '%1 = the feature id, is-IS=Eiginleiki %1';
        AccessAddLbl: Label 'Add permission set %1 to user %2', Comment = '%1 = role id, %2 = user name, is-IS=Bæta heimildasamstæðunni %1 við notandann %2';
        AccessRemoveLbl: Label 'Remove permission set %1 from user %2', Comment = '%1 = role id, %2 = user name, is-IS=Fjarlægja heimildasamstæðuna %1 af notandanum %2';
        AccessExtendLbl: Label 'Extend permission set %1 for user %2 until %3', Comment = '%1 = role id, %2 = user name, %3 = new end time, is-IS=Framlengja heimildasamstæðuna %1 fyrir notandann %2 til %3';
        AccessAddDefaultLbl: Label 'Add permission set %1 to user %2 for 2 hours after Apply', Comment = '%1 = role id, %2 = user name, is-IS=Bæta heimildasamstæðunni %1 við notandann %2 í 2 klukkustundir eftir að beiðnin er framkvæmd';
        AccessAddUntilLbl: Label 'Add permission set %1 to user %2 until %3', Comment = '%1 = role id, %2 = user name, %3 = end time, is-IS=Bæta heimildasamstæðunni %1 við notandann %2 til %3';
        RoleTemplateLbl: Label 'Role template %1', Comment = '%1 = template code, is-IS=Hlutverkasniðmát %1';
        CleanupLbl: Label 'Permission clean-up', Comment = 'is-IS=Hreinsun heimilda';
        CompareLbl: Label 'Permission sets aligned with another user', Comment = 'is-IS=Heimildasamstæður samræmdar við annan notanda';
        TenantPermissionSetLbl: Label 'Tenant permission set %1', Comment = '%1 = role id, is-IS=Heimildasamstæða leigjanda %1';
        UsageLimitsLbl: Label 'Usage limits', Comment = 'is-IS=Notkunarmörk';
        M365SyncLbl: Label 'Stage a Microsoft 365 user update for review and application in Business Central.', Comment = 'is-IS=Undirbúa uppfærslu Microsoft 365 notenda til yfirferðar og framkvæmdar í Business Central.';
        UserStateTargetLbl: Label 'User state', Comment = 'is-IS=Staða notanda';
        UserSettingsTargetLbl: Label 'User settings', Comment = 'is-IS=Stillingar notanda';
        UserCopyTargetLbl: Label 'Copy from template user', Comment = 'is-IS=Afrita frá fyrirmyndarnotanda';
        UserBulkTargetLbl: Label 'User bulk change', Comment = 'is-IS=Magnbreyting notenda';

    /// <summary>
    /// The number of arguments a kind takes.
    /// </summary>
    /// <param name="Kind">The target kind.</param>
    /// <param name="Count">Returns the argument count.</param>
    /// <returns>False for the blank kind and for a value that is not a declared kind.</returns>
    procedure TryGetArgumentCount(Kind: Enum "CSP Target Kind ori"; var Count: Integer): Boolean
    begin
        case Kind of
            Kind::PermissionCleanup, Kind::PermissionCompare, Kind::UsageLimits, Kind::M365Sync,
            Kind::UserState, Kind::UserSettings, Kind::UserCopy, Kind::UserBulk:
                Count := 0;
            Kind::RetentionPolicy, Kind::Feature, Kind::RoleTemplate, Kind::TenantPermissionSet:
                Count := 1;
            Kind::AccessAdd, Kind::AccessRemove, Kind::AccessAddDefault:
                Count := 2;
            Kind::AccessExtend, Kind::AccessAddUntil:
                Count := 3;
            else
                exit(false);
        end;
        exit(true);
    end;

    /// <summary>
    /// Renders the target text in the language of this session. Never writes.
    /// </summary>
    /// <param name="Kind">The target kind.</param>
    /// <param name="ArgsJson">A JSON array of strings.</param>
    /// <param name="Result">Returns the text.</param>
    /// <returns>False for a blank or unknown kind, text that is not a JSON array of strings, or a wrong argument count.</returns>
    [TryFunction]
    procedure TryRender(Kind: Enum "CSP Target Kind ori"; ArgsJson: Text; var Result: Text)
    var
        Args: JsonArray;
        Token: JsonToken;
        Values: List of [Text];
        ExpectedCount: Integer;
        Index: Integer;
        Text: Text;
        Json: Text;
    begin
        if not TryGetArgumentCount(Kind, ExpectedCount) then
            Error('');
        if not Args.ReadFrom(ArgsJson) then
            Error('');
        if Args.Count() <> ExpectedCount then
            Error('');
        for Index := 0 to Args.Count() - 1 do begin
            Args.Get(Index, Token);
            if not Token.IsValue() then
                Error('');
            Token.WriteTo(Json);
            if not Json.StartsWith('"') then
                Error('');
            Values.Add(Token.AsValue().AsText());
        end;
        Text := Compose(Kind, Values);
        Result := Text;
    end;

    local procedure Compose(Kind: Enum "CSP Target Kind ori"; Values: List of [Text]): Text
    begin
        case Kind of
            Kind::RetentionPolicy:
                exit(StrSubstNo(RetentionLbl, Values.Get(1)));
            Kind::Feature:
                exit(StrSubstNo(FeatureLbl, Values.Get(1)));
            Kind::AccessAdd:
                exit(StrSubstNo(AccessAddLbl, Values.Get(1), Values.Get(2)));
            Kind::AccessRemove:
                exit(StrSubstNo(AccessRemoveLbl, Values.Get(1), Values.Get(2)));
            Kind::AccessExtend:
                exit(StrSubstNo(AccessExtendLbl, Values.Get(1), Values.Get(2), Values.Get(3)));
            Kind::AccessAddUntil:
                exit(StrSubstNo(AccessAddUntilLbl, Values.Get(1), Values.Get(2), Values.Get(3)));
            Kind::AccessAddDefault:
                exit(StrSubstNo(AccessAddDefaultLbl, Values.Get(1), Values.Get(2)));
            Kind::RoleTemplate:
                exit(StrSubstNo(RoleTemplateLbl, Values.Get(1)));
            Kind::PermissionCleanup:
                exit(CleanupLbl);
            Kind::PermissionCompare:
                exit(CompareLbl);
            Kind::TenantPermissionSet:
                exit(StrSubstNo(TenantPermissionSetLbl, Values.Get(1)));
            Kind::UsageLimits:
                exit(UsageLimitsLbl);
            Kind::M365Sync:
                exit(M365SyncLbl);
            Kind::UserState:
                exit(UserStateTargetLbl);
            Kind::UserSettings:
                exit(UserSettingsTargetLbl);
            Kind::UserCopy:
                exit(UserCopyTargetLbl);
            Kind::UserBulk:
                exit(UserBulkTargetLbl);
        end;
        Error('');
    end;
}

namespace Origo.Bifrost.CSP;

using System.Environment.Configuration;

/// <summary>
/// Change type FeatureToggle: enables or disables a feature in Feature Management for all users. Payload:
/// <c>featureId</c>, <c>enabled</c> (true or false) and an optional <c>validFrom</c>. Refused for a feature that needs a
/// data update (that update runs on the Feature Management page) and for switching off a one-way feature. A toggle of a
/// feature that is not one-way can be reversed by a new request.
/// </summary>
codeunit 73741126 "CSP Feature Applier ori" implements "CSP Change Applier ori"
{
    Access = Public;

    var
        Helper: Codeunit "CSP User Helper ori";
        Maintenance: Codeunit "CSP Maintenance Helper ori";
        NoFeatureErr: Label 'The feature %1 does not exist in Feature Management.', Comment = '%1 = the feature id, is-IS=Eiginleikinn %1 er ekki til í eiginleikastjórnun.';
        NeedsEnabledErr: Label 'The property enabled (true or false) is required.', Comment = 'is-IS=Eigindin enabled (true eða false) er nauðsynleg.';
        SameStateErr: Label 'The feature %1 is already %2.', Comment = '%1 = the feature id, %2 = the state, is-IS=Eiginleikinn %1 er þegar %2.';
        DataUpdateErr: Label 'The feature %1 needs a data update (status: %2) and cannot be switched by a request. Use the Feature Management page.', Comment = '%1 = the feature id, %2 = the data update status, is-IS=Eiginleikinn %1 þarfnast gagnauppfærslu (staða: %2) og ekki er hægt að breyta honum með beiðni. Notaðu síðuna Eiginleikastjórnun.';
        OneWayErr: Label 'The feature %1 cannot be switched off once it is on.', Comment = '%1 = the feature id, is-IS=Ekki er hægt að slökkva á eiginleikanum %1 eftir að kveikt hefur verið á honum.';
        NoPermissionErr: Label 'You need permission to change Feature Management.', Comment = 'is-IS=Þú þarft heimild til að breyta eiginleikastjórnun.';
        FeatureLbl: Label 'Feature', Comment = 'is-IS=Eiginleiki';
        EnabledForLbl: Label 'Enabled for', Comment = 'is-IS=Virkt fyrir';
        DataUpdateLbl: Label 'Data update', Comment = 'is-IS=Gagnauppfærsla';
        NotRequiredLbl: Label 'Not required', Comment = 'is-IS=Ekki nauðsynleg';
        ReversibleLbl: Label 'Reversible: a new request can switch the feature back.', Comment = 'is-IS=Afturkræft: ný beiðni getur breytt eiginleikanum til baka.';
        OneWayLbl: Label 'WARNING: this feature is one way. Once it is on it cannot be switched off.', Comment = 'is-IS=VIÐVÖRUN: þessi eiginleiki er einstefna. Þegar kveikt er á honum er ekki hægt að slökkva á honum.';
        FingerprintTok: Label 'Enabled=%1;DataUpdate=%2;OneWay=%3', Locked = true;

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        FeatureKey: Record "Feature Key";
        NewEnabled: Boolean;
    begin
        GetFeature(Request, FeatureKey);
        NewEnabled := GetNewEnabled(Request);
        if NewEnabled = IsOn(FeatureKey) then
            Error(SameStateErr, FeatureKey.ID, Format(FeatureKey.Enabled));
        if FeatureKey."Data Update Required" then
            Error(DataUpdateErr, FeatureKey.ID, GetDataUpdateStatus(FeatureKey));
        if FeatureKey."Is One Way" and not NewEnabled then
            Error(OneWayErr, FeatureKey.ID);
        Maintenance.ValidateWindow(Request);
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        FeatureKey: Record "Feature Key";
        FeatureDataUpdateStatus: Record "Feature Data Update Status";
    begin
        // Every user may write the Feature Key system table, so the applier must also be able to write the feature
        // data update status that the Feature Management page maintains.
        if not (FeatureKey.ReadPermission() and FeatureKey.WritePermission() and FeatureDataUpdateStatus.WritePermission()) then
            Error(NoPermissionErr);
        Maintenance.CheckWindow(Request);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        FeatureKey: Record "Feature Key";
    begin
        GetFeature(Request, FeatureKey);
        exit(StrSubstNo(FingerprintTok, Format(FeatureKey.Enabled, 0, 9), Format(FeatureKey."Data Update Required", 0, 9), Format(FeatureKey."Is One Way", 0, 9)));
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        FeatureKey: Record "Feature Key";
        NewFeatureKey: Record "Feature Key";
    begin
        GetFeature(Request, FeatureKey);
        NewFeatureKey := FeatureKey;
        if GetNewEnabled(Request) then
            NewFeatureKey.Enabled := NewFeatureKey.Enabled::"All Users"
        else
            NewFeatureKey.Enabled := NewFeatureKey.Enabled::None;
        Lines.AddLine(FeatureLbl, FeatureKey.ID, CopyStr(FeatureKey.Description, 1, 250), false);
        Lines.AddLine(EnabledForLbl, Format(FeatureKey.Enabled), Format(NewFeatureKey.Enabled), false);
        Lines.AddLine(DataUpdateLbl, GetDataUpdateStatus(FeatureKey), '', false);
        Maintenance.DescribeWindow(Request, Lines);
        if FeatureKey."Is One Way" then
            Lines.AddLine(OneWayLbl, '', '', true)
        else
            Lines.AddLine(ReversibleLbl, '', '', false);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        FeatureKey: Record "Feature Key";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        FeatureManagementFacade: Codeunit "Feature Management Facade";
        BeforeValue: Text;
    begin
        GetFeature(Request, FeatureKey);
        BeforeValue := Format(FeatureKey.Enabled);
        SetEnabled(FeatureKey, GetNewEnabled(Request));
        Mgt.LogChange(Request.Id, StrSubstNo('%1 %2', FeatureLbl, FeatureKey.ID), BeforeValue, Format(FeatureKey.Enabled), not FeatureKey."Is One Way", 0);
        FeatureManagementFacade.AfterValidateEnabled(FeatureKey);
        FeatureKey.Modify(true);
    end;

    local procedure GetFeature(var Request: Record "CSP Change Request ori"; var FeatureKey: Record "Feature Key")
    var
        FeatureId: Text;
    begin
        FeatureId := Helper.GetText(Request.GetPayload(), 'featureId');
        if StrLen(FeatureId) > MaxStrLen(FeatureKey.ID) then
            Error(NoFeatureErr, FeatureId);
        if not FeatureKey.Get(CopyStr(FeatureId, 1, MaxStrLen(FeatureKey.ID))) then
            Error(NoFeatureErr, FeatureId);
    end;

    local procedure GetNewEnabled(var Request: Record "CSP Change Request ori") NewEnabled: Boolean
    begin
        if not Maintenance.TryGetBool(Request.GetPayload(), 'enabled', NewEnabled) then
            Error(NeedsEnabledErr);
    end;

    local procedure IsOn(FeatureKey: Record "Feature Key"): Boolean
    begin
        exit(FeatureKey.Enabled = FeatureKey.Enabled::"All Users");
    end;

    local procedure SetEnabled(var FeatureKey: Record "Feature Key"; NewEnabled: Boolean)
    begin
        if NewEnabled then
            FeatureKey.Validate(Enabled, FeatureKey.Enabled::"All Users")
        else
            FeatureKey.Validate(Enabled, FeatureKey.Enabled::None);
    end;

    local procedure GetDataUpdateStatus(FeatureKey: Record "Feature Key"): Text
    var
        FeatureDataUpdateStatus: Record "Feature Data Update Status";
        FeatureManagementFacade: Codeunit "Feature Management Facade";
    begin
        if not FeatureKey."Data Update Required" then
            exit(NotRequiredLbl);
        FeatureManagementFacade.GetFeatureDataUpdateStatus(FeatureKey, FeatureDataUpdateStatus);
        exit(Format(FeatureDataUpdateStatus."Feature Status"));
    end;
}

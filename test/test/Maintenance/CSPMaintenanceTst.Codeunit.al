namespace Origo.Bifrost.CSP.Test;

using Microsoft.Warehouse.Activity.History;
using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.DataAdministration;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.TestLibraries.Security.AccessControl;
using System.TestLibraries.Utilities;

/// <summary>Tests of the maintenance change types (RetentionPolicy, FeatureToggle) and the CSP.Maintenance.Prepare message type.</summary>
codeunit 98440 "CSP Maintenance Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        LowerPermissions: Codeunit "Library - Lower Permissions";
        Mgt: Codeunit "CSP Change Request Mgt ori";
        PermissionsMock: Codeunit "Permissions Mock";
        CspRoleTok: Label 'BIFROST CSP ori', Locked = true;
        PolicyTableId: Integer;
        SeedNo: Integer;

    /// <summary>The preview counts the records the enabled policy would let the next run delete, and matches the platform count.</summary>
    [Test]
    procedure Scenario_AC01_Retention_Preview_CountsExpired()
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        Applier: Codeunit "CSP Retention Applier ori";
        RequestId: Guid;
        Seeded: Integer;
    begin
        Initialize();
        InitializePolicy();
        Seeded := SeedExpiredRecords(3);
        RequestId := PrepareRetention(true, YearPeriod());
        Request.Get(RequestId);
        Assert.AreEqual(PlatformExpiredCount(YearPeriod()), Applier.GetExpectedCount(Request), 'The preview must use the platform count.');
        Assert.IsTrue(Applier.GetExpectedCount(Request) >= Seeded, 'The preview must count the seeded expired records.');
        Assert.IsTrue(Applier.IsHighRisk(Request), 'Enabling a policy is high risk.');
        Mgt.Describe(Request, TempLines);
        TempLines.SetRange(Warning, true);
        Assert.IsTrue(TempLines.FindFirst(), 'A high-risk warning line is expected.');
        Assert.IsTrue(TempLines.Description.Contains(Format(PolicyTableId)), 'The warning names the text to type.');
        TempLines.SetRange(Warning, false);
        TempLines.SetFilter(Description, '@*' + Format(CalcDate('<-1Y>', Today()), 0, 9) + '*');
        Assert.IsTrue(TempLines.FindFirst(), 'The preview names the cutoff date.');
        Assert.AreEqual(Format(Applier.GetExpectedCount(Request)), TempLines.After, 'The preview line carries the count.');
        Assert.IsFalse(IsPolicyEnabled(), 'Nothing may be applied before the confirmation.');
    end;

    /// <summary>Apply enables the policy and writes the audit row with before, after, not reversible and the expected count.</summary>
    [Test]
    procedure Scenario_AC01_AC03_Retention_Apply_AuditsBeforeAfter()
    var
        Audit: Record "CSP Change Audit ori";
        Request: Record "CSP Change Request ori";
        Applier: Codeunit "CSP Retention Applier ori";
        RequestId: Guid;
        Expected: Integer;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        InitializePolicy();
        SeedExpiredRecords(2);
        RequestId := PrepareRetention(true, YearPeriod());
        Request.Get(RequestId);
        Expected := Applier.GetExpectedCount(Request);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The change must apply. ' + ResultText);
        Assert.IsTrue(IsPolicyEnabled(), 'The policy must be enabled.');
        Assert.AreEqual(YearPeriod(), GetPolicyPeriod(), 'The period must be set.');
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", Audit."Audit Event"::Changed);
        Assert.IsTrue(Audit.FindFirst(), 'An audit row of the change is expected.');
        Assert.AreEqual('Enabled=No;Period=', Audit."Before Value", 'Before value.');
        Assert.AreEqual(StrSubstNo('Enabled=Yes;Period=%1', YearPeriod()), Audit."After Value", 'After value.');
        Assert.IsFalse(Audit.Reversible, 'Enabling a policy cannot be reversed.');
        Assert.AreEqual(Expected, Audit."Expected Count", 'The audit row carries the expected count.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Disabling an enabled policy is reversible and deletes nothing.</summary>
    [Test]
    procedure Scenario_AC01_AC03_Retention_Disable_Reversible()
    var
        Audit: Record "CSP Change Audit ori";
        Request: Record "CSP Change Request ori";
        Applier: Codeunit "CSP Retention Applier ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        InitializePolicy();
        SetPolicy(true, YearPeriod());
        RequestId := PrepareRetention(false, '');
        Request.Get(RequestId);
        Assert.IsFalse(Applier.IsHighRisk(Request), 'Disabling is not high risk.');
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The change must apply. ' + ResultText);
        Assert.IsFalse(IsPolicyEnabled(), 'The policy must be disabled.');
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", Audit."Audit Event"::Changed);
        Audit.FindFirst();
        Assert.IsTrue(Audit.Reversible, 'Disabling can be reversed.');
        Assert.AreEqual(0, Audit."Expected Count", 'Nothing is deleted by a disabled policy.');
    end;

    /// <summary>A request whose policy changed after it was prepared is refused as stale and nothing is applied.</summary>
    [Test]
    procedure Scenario_AC01_Retention_StaleFingerprint_Refused()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        InitializePolicy();
        RequestId := PrepareRetention(true, YearPeriod());
        SetPolicy(false, MonthPeriod());
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A stale request must be refused.');
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'Status after a stale request.');
        Assert.IsFalse(IsPolicyEnabled(), 'Nothing may be applied.');
    end;

    /// <summary>An applier without permission to change retention policies is refused and nothing is applied.</summary>
    [Test]
    procedure Scenario_AC01_Retention_ApplierWithoutPermission_Refused()
    var
        RequestId: Guid;
        ResultText: Text;
    begin
        Initialize();
        InitializePolicy();
        RequestId := PrepareRetention(true, YearPeriod());
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'An applier without permission must be refused.');
        PermissionsMock.Set('SUPER');
        Assert.IsFalse(IsPolicyEnabled(), 'Nothing may be applied.');
    end;

    /// <summary>A request with an apply window is refused before validFrom and stays open; a window after the expiry is refused at prepare.</summary>
    [Test]
    procedure Scenario_AC01_Retention_ValidFrom_Window()
    var
        Request: Record "CSP Change Request ori";
        Payload: JsonObject;
        ConfirmUrl: Text;
        ResultText: Text;
        RequestId: Guid;
    begin
        Initialize();
        InitializePolicy();
        Payload := RetentionPayload(true, YearPeriod());
        Payload.Add('validFrom', CurrentDateTime() + 3600000);
        RequestId := Mgt.Create("CSP Change Type ori"::RetentionPolicy, Payload, 'x', ConfirmUrl);
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'An apply before the window must be refused.');
        Request.Get(RequestId);
        Assert.IsTrue(Mgt.IsOpen(Request), 'The request stays open until the window.');
        Assert.IsFalse(IsPolicyEnabled(), 'Nothing may be applied.');
        Request.Get(RequestId);
        Assert.AreEqual(1440, Mgt.GetExpiryMinutes(Request.Type), 'Maintenance requests expire after 24 hours.');
        Payload.Replace('validFrom', CurrentDateTime() + 25 * 3600000);
        asserterror Mgt.Create("CSP Change Type ori"::RetentionPolicy, Payload, 'x', ConfirmUrl);
        Assert.ExpectedError('validFrom');
    end;

    /// <summary>A request that would change nothing or names an unknown period is refused at prepare.</summary>
    [Test]
    procedure Scenario_AC01_Retention_InvalidInput_Refused()
    var
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        InitializePolicy();
        asserterror Mgt.Create("CSP Change Type ori"::RetentionPolicy, RetentionPayload(false, ''), 'x', ConfirmUrl);
        Assert.ExpectedError('Nothing would change');
        asserterror Mgt.Create("CSP Change Type ori"::RetentionPolicy, RetentionPayload(true, 'NO SUCH PERIOD'), 'x', ConfirmUrl);
        Assert.ExpectedError('NO SUCH PERIOD');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>A supported feature is toggled, audited as reversible, and switched back.</summary>
    [Test]
    procedure Scenario_AC02_AC03_Feature_Toggle_Applies()
    var
        Audit: Record "CSP Change Audit ori";
        FeatureKey: Record "Feature Key";
        RequestId: Guid;
        WasOn: Boolean;
        ResultText: Text;
    begin
        Initialize();
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        Assert.IsTrue(FeatureKey.FindFirst(), 'A toggleable feature is expected.');
        WasOn := FeatureKey.Enabled = FeatureKey.Enabled::"All Users";
        RequestId := PrepareFeature(FeatureKey.ID, not WasOn);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'The toggle must apply. ' + ResultText);
        FeatureKey.Get(FeatureKey.ID);
        Assert.AreEqual(not WasOn, FeatureKey.Enabled = FeatureKey.Enabled::"All Users", 'The feature must be switched.');
        Audit.SetRange("Request Id", RequestId);
        Audit.SetRange("Audit Event", Audit."Audit Event"::Changed);
        Assert.IsTrue(Audit.FindFirst(), 'An audit row of the change is expected.');
        Assert.AreNotEqual(Audit."Before Value", Audit."After Value", 'Before and after differ.');
        Assert.IsTrue(Audit.Reversible, 'A feature that is not one way can be switched back.');
        RestoreFeature(FeatureKey.ID, WasOn);
    end;

    /// <summary>A feature that needs a data update cannot be toggled by a request; the refusal shows the data update status.</summary>
    [Test]
    procedure Scenario_AC02_Feature_NonToggleable_Refused()
    var
        FeatureKey: Record "Feature Key";
        ConfirmUrl: Text;
        SavedLanguage: Integer;
    begin
        // CSP#102: English expectations belong to this scenario only.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1033);
        Initialize();
        FeatureKey.SetRange("Data Update Required", true);
        FeatureKey.SetRange(Enabled, FeatureKey.Enabled::None);
        Assert.IsTrue(FeatureKey.FindFirst(), 'A feature that needs a data update is expected.');
        asserterror Mgt.Create("CSP Change Type ori"::FeatureToggle, FeaturePayload(FeatureKey.ID, true), 'x', ConfirmUrl);
        Assert.ExpectedError('needs a data update');
        asserterror Mgt.Create("CSP Change Type ori"::FeatureToggle, FeaturePayload('NOSUCHFEATURE', true), 'x', ConfirmUrl);
        Assert.ExpectedError('does not exist');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>An applier without permission to change Feature Management is refused.</summary>
    [Test]
    procedure Scenario_AC02_Feature_ApplierWithoutPermission_Refused()
    var
        FeatureKey: Record "Feature Key";
        RequestId: Guid;
        WasOn: Boolean;
        ResultText: Text;
    begin
        Initialize();
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        FeatureKey.FindFirst();
        WasOn := FeatureKey.Enabled = FeatureKey.Enabled::"All Users";
        RequestId := PrepareFeature(FeatureKey.ID, not WasOn);
        LowerPermissions.SetExactPermissionSet('BIFROST CSPFull ori');
        LowerPermissions.AddPermissionSet('CSP Setup Test ori');
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'An applier without permission must be refused.');
        PermissionsMock.Set('SUPER');
        FeatureKey.Get(FeatureKey.ID);
        Assert.AreEqual(WasOn, FeatureKey.Enabled = FeatureKey.Enabled::"All Users", 'Nothing may be applied.');
    end;

    /// <summary>CSP#109: Icelandic retention requests preview and apply in English without a target change.</summary>
    [Test]
    procedure Scenario_AC01_Retention_Prepare1039_Apply1033()
    begin
        // Story #109, AC01 | Time: CurrentDateTime request expiry | Risk: None
        VerifyRetentionAcrossLanguages(1039, 1033);
    end;

    /// <summary>CSP#109: English retention requests preview and apply in Icelandic without a target change.</summary>
    [Test]
    procedure Scenario_AC02_Retention_Prepare1033_Apply1039()
    begin
        // Story #109, AC02 | Time: CurrentDateTime request expiry | Risk: None
        VerifyRetentionAcrossLanguages(1033, 1039);
    end;

    /// <summary>CSP#109: Icelandic feature requests apply in English.</summary>
    [Test]
    procedure Scenario_AC03_Feature_Prepare1039_Apply1033()
    begin
        // Story #109, AC03 | Time: CurrentDateTime request expiry | Risk: None
        VerifyFeatureAcrossLanguages(1039, 1033);
    end;

    /// <summary>CSP#109: English feature requests apply in Icelandic.</summary>
    [Test]
    procedure Scenario_AC04_Feature_Prepare1033_Apply1039()
    begin
        // Story #109, AC04 | Time: CurrentDateTime request expiry | Risk: None
        VerifyFeatureAcrossLanguages(1033, 1039);
    end;

    /// <summary>CSP#109: A real policy change still fails confirmation after switching languages.</summary>
    [Test]
    procedure Scenario_AC05_Retention_CrossLanguage_Changed_Failed()
    begin
        // Story #109, AC05 | Time: CurrentDateTime request expiry | Risk: None
        VerifyChangedRetentionAcrossLanguages();
    end;

    /// <summary>CSP#109: A stale cross-language request cannot overwrite the changed policy.</summary>
    [Test]
    procedure Scenario_AC06_Retention_CrossLanguage_Changed_NoWrite()
    begin
        // Story #109, AC06 | Time: CurrentDateTime request expiry | Risk: None
        VerifyChangedRetentionAcrossLanguages();
    end;

    local procedure VerifyRetentionAcrossLanguages(PrepareLanguage: Integer; ApplyLanguage: Integer)
    var
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        RequestId: Guid;
        ResultText: Text;
        Period: Code[20];
        SavedLanguage: Integer;
    begin
        // [GIVEN] An unchanged policy prepared in the first language. The runner rolls back the fixture.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(PrepareLanguage);
        Initialize();
        InitializePolicy();
        Period := YearPeriod();
        RequestId := PrepareRetention(true, Period);
        // [WHEN] Preview runs in the other language.
        GlobalLanguage(ApplyLanguage);
        Assert.IsTrue(Mgt.Validate(RequestId, TempLines, ResultText), 'Preview must validate. ' + ResultText);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Validated, Request.Status, 'Preview persists Validated.');
        Assert.IsFalse(IsPolicyEnabled(), 'Preview must not enable the policy.');
        Assert.AreEqual('', GetPolicyPeriod(), 'Preview must not change the period.');
        // [THEN] The same request applies, including its requested values.
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Cross-language confirmation must apply. ' + ResultText);
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'The request must be Applied.');
        Assert.IsTrue(IsPolicyEnabled(), 'The requested enabled value must be applied.');
        Assert.AreEqual(Period, GetPolicyPeriod(), 'The requested period must be applied.');
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyFeatureAcrossLanguages(PrepareLanguage: Integer; ApplyLanguage: Integer)
    var
        Request: Record "CSP Change Request ori";
        FeatureKey: Record "Feature Key";
        RequestId: Guid;
        WasOn: Boolean;
        ResultText: Text;
        SavedLanguage: Integer;
    begin
        // [GIVEN] A reversible feature, prepared in the first language.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(PrepareLanguage);
        Initialize();
        FeatureKey.SetRange("Data Update Required", false);
        FeatureKey.SetRange("Is One Way", false);
        Assert.IsTrue(FeatureKey.FindFirst(), 'A toggleable feature is expected.');
        WasOn := FeatureKey.Enabled = FeatureKey.Enabled::"All Users";
        RequestId := PrepareFeature(FeatureKey.ID, not WasOn);
        // [WHEN] Confirm runs in the other language.
        GlobalLanguage(ApplyLanguage);
        Assert.IsTrue(Mgt.Confirm(RequestId, ResultText), 'Cross-language feature confirmation must apply. ' + ResultText);
        // [THEN] The request is Applied and the value changed as requested.
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Applied, Request.Status, 'The request must be Applied.');
        FeatureKey.Get(FeatureKey.ID);
        Assert.AreEqual(not WasOn, FeatureKey.Enabled = FeatureKey.Enabled::"All Users", 'The feature must be switched.');
        RestoreFeature(FeatureKey.ID, WasOn);
        GlobalLanguage(SavedLanguage);
    end;

    local procedure VerifyChangedRetentionAcrossLanguages()
    var
        Request: Record "CSP Change Request ori";
        RequestId: Guid;
        ResultText: Text;
        ChangedPeriod: Code[20];
        SavedLanguage: Integer;
    begin
        // [GIVEN] A policy changes after preparation in Icelandic. The runner rolls back the fixture.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(1039);
        Initialize();
        InitializePolicy();
        RequestId := PrepareRetention(true, YearPeriod());
        ChangedPeriod := MonthPeriod();
        SetPolicy(false, ChangedPeriod);
        // [WHEN] Confirmation runs in English.
        GlobalLanguage(1033);
        Assert.IsFalse(Mgt.Confirm(RequestId, ResultText), 'A real state change must be refused.');
        // [THEN] The stale failure retains the intervening values.
        Request.Get(RequestId);
        Assert.AreEqual(Request.Status::Failed, Request.Status, 'A stale request must be Failed.');
        Assert.AreEqual('The state changed after the request was prepared. Prepare a new request.', Request."Result Text", 'The refusal must be ChangedTxt.');
        Assert.AreEqual(Request."Result Text", ResultText, 'The stored and returned refusal must agree.');
        Assert.IsFalse(IsPolicyEnabled(), 'The requested enabled value must not be written.');
        Assert.AreEqual(ChangedPeriod, GetPolicyPeriod(), 'The intervening period must be retained.');
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>CSP#131: English preview dates are ISO on both sides of day 12, including the dry-run path.</summary>
    [Test]
    procedure Scenario_AC01_AC05_ISODates_English()
    begin
        VerifyISOPreviewDates(1033, '<-CM-1Y>', 20250305D);
        VerifyISOPreviewDates(1033, '<CM-1Y>', 20250325D);
    end;

    /// <summary>CSP#131: Icelandic preview labels surround the same invariant ISO values.</summary>
    [Test]
    procedure Scenario_AC01_AC05_ISODates_Icelandic()
    begin
        VerifyISOPreviewDates(1039, '<-CM-1Y>', 20250305D);
        VerifyISOPreviewDates(1039, '<CM-1Y>', 20250325D);
    end;

    local procedure VerifyISOPreviewDates(LanguageId: Integer; Calculation: Text; WindowDate: Date)
    var
        Period: Record "Retention Period";
        Request: Record "CSP Change Request ori";
        TempLines: Record "CSP Change Line ori" temporary;
        TempValidatedLines: Record "CSP Change Line ori" temporary;
        Payload: JsonObject;
        RequestId: Guid;
        ValidFrom: DateTime;
        Cutoff: Date;
        ConfirmUrl: Text;
        ResultText: Text;
        ExpectedCutoff: Text;
        ExpectedWindow: Text;
        SavedLanguage: Integer;
    begin
        // Retention fixtures and requests never commit; the runner rolls them back after the codeunit.
        SavedLanguage := GlobalLanguage();
        GlobalLanguage(LanguageId);
        Initialize();
        InitializePolicy();
        Period.Init();
        Period.Code := CopyStr('XCSP131-' + Format(LanguageId, 0, 9) + '-' + Format(Date2DMY(WindowDate, 1), 0, 9), 1, MaxStrLen(Period.Code));
        Evaluate(Period."Ret. Period Calculation", Calculation);
        Period.Insert();
        Cutoff := CalcDate(Period."Ret. Period Calculation", Today());
        if Date2DMY(WindowDate, 1) < 13 then
            Assert.IsTrue(Date2DMY(Cutoff, 1) < 13, 'The first cutoff must have a day below 13.')
        else
            Assert.IsTrue(Date2DMY(Cutoff, 1) > 12, 'The second cutoff must have a day above 12.');
        ValidFrom := CreateDateTime(WindowDate, 080000T);
        Payload := RetentionPayload(true, Period.Code);
        Payload.Add('validFrom', Format(ValidFrom, 0, 9));
        RequestId := Mgt.Create("CSP Change Type ori"::RetentionPolicy, Payload, 'x', ConfirmUrl);
        Request.Get(RequestId);
        Mgt.Describe(Request, TempLines);
        Assert.IsTrue(Mgt.Validate(RequestId, TempValidatedLines, ResultText), 'The public preview must validate: ' + ResultText);
        if LanguageId = 1039 then begin
            ExpectedCutoff := StrSubstNo('Færslur dagsettar fyrir %1 sem næsta keyrsla stefnunnar myndi eyða (áætlun)', Format(Cutoff, 0, 9));
            ExpectedWindow := 'Framkvæmdagluggi hefst';
        end else begin
            ExpectedCutoff := StrSubstNo('Records dated before %1 that the next policy run would delete (estimate)', Format(Cutoff, 0, 9));
            ExpectedWindow := 'Apply window starts';
        end;
        AssertPreviewLine(TempLines, ExpectedCutoff, '');
        AssertPreviewLine(TempValidatedLines, ExpectedCutoff, '');
        AssertPreviewLine(TempLines, ExpectedWindow, Format(ValidFrom, 0, 9));
        AssertPreviewLine(TempValidatedLines, ExpectedWindow, Format(ValidFrom, 0, 9));
        Assert.IsFalse(IsPolicyEnabled(), 'Preview must not apply the policy.');
        GlobalLanguage(SavedLanguage);
    end;

    local procedure AssertPreviewLine(var TempLines: Record "CSP Change Line ori" temporary; ExpectedDescription: Text; ExpectedAfter: Text)
    begin
        TempLines.Reset();
        TempLines.SetRange(Description, ExpectedDescription);
        Assert.AreEqual(1, TempLines.Count(), 'Exactly one complete localized preview line is expected.');
        TempLines.FindFirst();
        if ExpectedAfter <> '' then
            Assert.AreEqual(ExpectedAfter, TempLines.After, 'The complete window value must use ISO 8601.');
        TempLines.Reset();
    end;

    local procedure Initialize()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", CspRoleTok);
        AccessControl.DeleteAll();
    end;

    /// <summary>Prepares the policy of table 5772 for a retention test. Retention tests never commit, so the runner rolls this back.</summary>
    local procedure InitializePolicy()
    var
        Setup: Record "Retention Policy Setup";
    begin
        PolicyTableId := Database::"Registered Whse. Activity Hdr.";
        if not Setup.Get(PolicyTableId) then begin
            Setup.Init();
            Setup.Validate("Table Id", PolicyTableId);
            Setup.Insert(true);
        end;
        SetPolicy(false, '');
    end;

    local procedure PrepareRetention(Enabled: Boolean; Period: Code[20]): Guid
    var
        ConfirmUrl: Text;
    begin
        exit(Mgt.Create("CSP Change Type ori"::RetentionPolicy, RetentionPayload(Enabled, Period), 'x', ConfirmUrl));
    end;

    local procedure PrepareFeature(FeatureId: Text; Enabled: Boolean): Guid
    var
        ConfirmUrl: Text;
    begin
        exit(Mgt.Create("CSP Change Type ori"::FeatureToggle, FeaturePayload(FeatureId, Enabled), 'x', ConfirmUrl));
    end;

    local procedure RetentionPayload(Enabled: Boolean; Period: Text) Result: JsonObject
    begin
        Result.Add('tableId', PolicyTableId);
        Result.Add('enabled', Enabled);
        if Period <> '' then
            Result.Add('retentionPeriod', Period);
    end;

    local procedure FeaturePayload(FeatureId: Text; Enabled: Boolean) Result: JsonObject
    begin
        Result.Add('featureId', FeatureId);
        Result.Add('enabled', Enabled);
    end;

    local procedure YearPeriod(): Code[20]
    var
        RetentionPolicySetupCU: Codeunit "Retention Policy Setup";
    begin
        exit(RetentionPolicySetupCU.FindOrCreateRetentionPeriod("Retention Period Enum"::"1 Year"));
    end;

    local procedure MonthPeriod(): Code[20]
    var
        RetentionPolicySetupCU: Codeunit "Retention Policy Setup";
    begin
        exit(RetentionPolicySetupCU.FindOrCreateRetentionPeriod("Retention Period Enum"::"1 Month"));
    end;

    local procedure SetPolicy(Enabled: Boolean; Period: Code[20])
    var
        Setup: Record "Retention Policy Setup";
    begin
        Setup.Get(PolicyTableId);
        Setup.Enabled := Enabled;
        Setup."Retention Period" := Period;
        Setup.Modify();
    end;

    local procedure IsPolicyEnabled(): Boolean
    var
        Setup: Record "Retention Policy Setup";
    begin
        Setup.Get(PolicyTableId);
        exit(Setup.Enabled);
    end;

    local procedure GetPolicyPeriod(): Code[20]
    var
        Setup: Record "Retention Policy Setup";
    begin
        Setup.Get(PolicyTableId);
        exit(Setup."Retention Period");
    end;

    local procedure PlatformExpiredCount(Period: Code[20]): Integer
    var
        Setup: Record "Retention Policy Setup";
        ApplyRetentionPolicy: Codeunit "Apply Retention Policy";
        Cutoff: Date;
    begin
        Setup.Get(PolicyTableId);
        Setup."Retention Period" := Period;
        Setup.Enabled := true;
        exit(ApplyRetentionPolicy.GetExpiredRecordCount(Setup, Cutoff));
    end;

    /// <summary>Inserts records dated two years back in the policy's date field; returns how many, or 0 when the date field is a system field.</summary>
    local procedure SeedExpiredRecords(Count: Integer): Integer
    var
        Setup: Record "Retention Policy Setup";
        RecRef: RecordRef;
        DateField: FieldRef;
        KeyField: FieldRef;
        Index: Integer;
    begin
        Setup.Get(PolicyTableId);
        if (Setup."Date Field No." = 0) or (Setup."Date Field No." >= 2000000000) then
            exit(0);
        for Index := 1 to Count do begin
            RecRef.Open(PolicyTableId);
            RecRef.Init();
            KeyField := RecRef.KeyIndex(1).FieldIndex(RecRef.KeyIndex(1).FieldCount());
            SeedNo += 1;
            KeyField.Value := StrSubstNo('XCSPM%1', SeedNo);
            DateField := RecRef.Field(Setup."Date Field No.");
            if DateField.Type = FieldType::DateTime then
                DateField.Value := CreateDateTime(CalcDate('<-2Y>', Today()), 0T)
            else
                DateField.Value := CalcDate('<-2Y>', Today());
            RecRef.Insert();
            RecRef.Close();
        end;
        exit(Count);
    end;

    local procedure RestoreFeature(FeatureId: Text[50]; WasOn: Boolean)
    var
        FeatureKey: Record "Feature Key";
    begin
        FeatureKey.Get(FeatureId);
        if WasOn then
            FeatureKey.Enabled := FeatureKey.Enabled::"All Users"
        else
            FeatureKey.Enabled := FeatureKey.Enabled::None;
        FeatureKey.Modify();
    end;
}

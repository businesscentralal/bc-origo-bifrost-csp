namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using Origo.Bifrost.CSP;
using System.Apps;
using System.DataAdministration;
using System.Environment;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Threading;
using System.TestLibraries.Utilities;
using System.TestLibraries.Security.AccessControl;
using System.Utilities;

/// <summary>Issue 22: environment reads, access control and paging through Dispatcher.</summary>
codeunit 98423 "CSP Environment Tst ori"
{
    Subtype = Test;
    TestPermissions = Restrictive;

    var
        Assert: Codeunit "Library Assert";
        PermissionsMock: Codeunit "Permissions Mock";

    /// <summary>CSP users can call all nine types in English.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1033()
    begin
        VerifyAllReads(1033);
    end;

    /// <summary>CSP users can call all nine types in Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_CspReads1039()
    begin
        VerifyAllReads(1039);
    end;

    /// <summary>Plain users are refused in English.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1033()
    begin
        VerifyAllRefused(1033);
    end;

    /// <summary>Plain users are refused in Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_PlainRefused1039()
    begin
        VerifyAllRefused(1039);
    end;

    /// <summary>All-companies SUPER is accepted through the shared gate (issue 14).</summary>
    [Test]
    procedure Scenario_AC02_SuperOnly1033()
    begin
        InitializeSuper();
        VerifyReads(1033);
    end;

    /// <summary>All-companies SUPER is accepted in Icelandic.</summary>
    [Test]
    procedure Scenario_AC02_SuperOnly1039()
    begin
        InitializeSuper();
        VerifyReads(1039);
    end;

    /// <summary>Contracts expose localized descriptions and complete read chapters.</summary>
    [Test]
    procedure Scenario_AC01_BilingualContracts()
    var
        Contract: Interface "Msg Contract ori";
        Discovery: Interface "Msg Discovery ori";
        Chapter: JsonObject;
        Parameters: JsonArray;
        English: Text;
        Icelandic: Text;
        SavedLanguage: Integer;
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
    begin
        SavedLanguage := GlobalLanguage();
        MessageTypes := EnvironmentMessageTypes();
        foreach MessageType in MessageTypes do begin
            Contract := MessageType;
            Discovery := MessageType;
            GlobalLanguage(1033);
            Assert.IsTrue(Contract.GetOverview(English), 'English overview must exist.');
            GlobalLanguage(1039);
            Assert.IsTrue(Contract.GetOverview(Icelandic), 'Icelandic overview must exist.');
            Assert.AreNotEqual(English, Icelandic, 'Both locales need their own help text.');
            Assert.AreNotEqual('', Discovery.GetKeywords(), 'Keywords must exist.');
            Clear(Chapter);
            Assert.IsTrue(Contract.GetEffect(Chapter), 'Effect chapter must exist.');
            Assert.AreEqual('read', TextAt(Chapter, 'effect'), 'All messages must be read-only.');
            Clear(Chapter);
            Assert.IsTrue(Contract.GetResponse(Chapter), 'Response chapter must exist.');
            Clear(Parameters);
            Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters must exist.');
            Assert.IsTrue(Parameters.Count() >= 4, 'Paging and filters must be documented.');
        end;
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Invalid paging, numeric types, company and GUID fail with a structured error.</summary>
    [Test]
    procedure Scenario_AC01_InvalidInput1033()
    begin
        VerifyInvalidInputs(1033);
    end;

    /// <summary>Invalid input is handled in Icelandic too.</summary>
    [Test]
    procedure Scenario_AC01_InvalidInput1039()
    begin
        VerifyInvalidInputs(1039);
    end;

    /// <summary>The refusal texts follow the call language while the refused key and value do not change.</summary>
    [Test]
    procedure Scenario_AC05_RefusalFollowsCallLanguage()
    var
        Request: JsonObject;
        English: JsonObject;
        Icelandic: JsonObject;
    begin
        InitializeCsp();
        Request.Add('top', 101);
        English := Call("Message Type ori"::"CSP.Apps.List", Request, 1033);
        Icelandic := Call("Message Type ori"::"CSP.Apps.List", Request, 1039);
        Assert.AreNotEqual(TextAt(English, 'error'), TextAt(Icelandic, 'error'), 'The error text must follow the call language.');
        Assert.AreNotEqual(TextAt(English, 'expected'), TextAt(Icelandic, 'expected'), 'The expected text must follow the call language.');
        Assert.AreNotEqual(TextAt(English, 'nextStep'), TextAt(Icelandic, 'nextStep'), 'The next step must follow the call language.');
        Assert.AreEqual(TextAt(English, 'parameter'), TextAt(Icelandic, 'parameter'), 'The refused key must not be translated.');
        Assert.AreEqual(TextAt(English, 'received'), TextAt(Icelandic, 'received'), 'The received value must not be translated.');
    end;

    /// <summary>Empty results are complete; the maximum supported page bounds are accepted.</summary>
    [Test]
    procedure Scenario_AC01_EmptyAndBounds()
    var
        Request: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
    begin
        InitializeCsp();
        Request.Add('nameFilter', 'X-CSP22-NOT-FOUND');
        Request.Add('top', 100);
        Request.Add('offset', 100000);
        Response := Call("Message Type ori"::"CSP.Companies.List", Request, 1039);
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Exact upper bounds must be accepted.');
        Assert.IsFalse(BooleanAt(Response, 'partial'), 'A readable empty source is not partial.');
        Response.Get('items', Token);
        Assert.AreEqual(0, Token.AsArray().Count(), 'An unmatched filter has no rows.');
    end;

    /// <summary>Issue 160: the four accepted keys do not change the environment answer, in English.</summary>
    [Test]
    procedure Scenario_Env160_KeysHaveNoEffect1033()
    begin
        VerifyKeysHaveNoEffect(1033);
    end;

    /// <summary>Issue 160: the four accepted keys do not change the environment answer, in Icelandic.</summary>
    [Test]
    procedure Scenario_Env160_KeysHaveNoEffect1039()
    begin
        VerifyKeysHaveNoEffect(1039);
    end;

    /// <summary>Issue 160: invalid values of the four keys are still refused.</summary>
    [Test]
    procedure Scenario_Env160_InvalidValuesRefused1033()
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.Environment.Get", 1033);
    end;

    /// <summary>Issue 160: invalid values of the four keys are still refused in Icelandic.</summary>
    [Test]
    procedure Scenario_Env160_InvalidValuesRefused1039()
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.Environment.Get", 1039);
    end;

    /// <summary>Issue 160: the help of CSP.Environment.Get says the keys have no effect; the paging and subject help of the other six reads is unchanged.</summary>
    [Test]
    procedure Scenario_Env160_HelpSaysNoEffect()
    var
        MessageType: Enum "Message Type ori";
        MessageTypes: List of [Enum "Message Type ori"];
        SavedLanguage: Integer;
        LanguageId: Integer;
        Languages: List of [Integer];
    begin
        SavedLanguage := GlobalLanguage();
        MessageTypes := EnvironmentMessageTypes();
        Languages.Add(1033);
        Languages.Add(1039);
        foreach LanguageId in Languages do begin
            GlobalLanguage(LanguageId);
            foreach MessageType in MessageTypes do
                VerifyParameterHelp(MessageType, MessageType = "Message Type ori"::"CSP.Environment.Get");
        end;
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Issue 171: the accepted keys without effect do not change the table size and license answers, in English.</summary>
    [Test]
    procedure Scenario_NoEffect171_SameAnswer1033()
    begin
        InitializeCsp();
        VerifyTableSizesAnswer(1033);
        VerifyLicenseCompany(1033);
    end;

    /// <summary>Issue 171: the accepted keys without effect do not change the table size and license answers, in Icelandic.</summary>
    [Test]
    procedure Scenario_NoEffect171_SameAnswer1039()
    begin
        InitializeCsp();
        VerifyTableSizesAnswer(1039);
        VerifyLicenseCompany(1039);
    end;

    /// <summary>Issue 171: invalid values are still refused.</summary>
    [Test]
    procedure Scenario_NoEffect171_InvalidValuesRefused1033()
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.TableSizes.Get", 1033);
        VerifyInvalidInputs("Message Type ori"::"CSP.License.Get", 1033);
    end;

    /// <summary>Issue 171: invalid values are still refused in Icelandic.</summary>
    [Test]
    procedure Scenario_NoEffect171_InvalidValuesRefused1039()
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.TableSizes.Get", 1039);
        VerifyInvalidInputs("Message Type ori"::"CSP.License.Get", 1039);
    end;

    /// <summary>Issue 171: the company help says "no effect" for the table sizes and the license, and never promises the current company.</summary>
    [Test]
    procedure Scenario_NoEffect171_CompanyHelp()
    var
        MessageType: Enum "Message Type ori";
        MessageTypes: List of [Enum "Message Type ori"];
        SavedLanguage: Integer;
        LanguageId: Integer;
        Languages: List of [Integer];
        NoEffectTok: Label 'Existing company name. Accepted, has no effect on this type. An invalid value is refused.', Locked = true;
    begin
        SavedLanguage := GlobalLanguage();
        MessageTypes := EnvironmentMessageTypes();
        Languages.Add(1033);
        Languages.Add(1039);
        foreach LanguageId in Languages do begin
            GlobalLanguage(LanguageId);
            foreach MessageType in MessageTypes do
                case MessageType of
                    "Message Type ori"::"CSP.TableSizes.Get", "Message Type ori"::"CSP.License.Get":
                        Assert.AreEqual(NoEffectTok, ParameterHelp(MessageType, 'company'), 'Company help of ' + Format(MessageType));
                    "Message Type ori"::"CSP.Environment.Get":
                        Assert.IsTrue(ParameterHelp(MessageType, 'company').Contains('the answer is for the current company'), 'The environment help is unchanged.');
                    else
                        Assert.IsFalse(ParameterHelp(MessageType, 'company').Contains('has no effect'), 'Company help of ' + Format(MessageType));
                end;
        end;
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Issue 166: the nameFilter help names the one filtered field per type and the filter syntax, in both languages.</summary>
    [Test]
    procedure Scenario_Filter166_HelpNamesField()
    var
        SavedLanguage: Integer;
        LanguageId: Integer;
        Languages: List of [Integer];
    begin
        SavedLanguage := GlobalLanguage();
        Languages.Add(1033);
        Languages.Add(1039);
        foreach LanguageId in Languages do begin
            GlobalLanguage(LanguageId);
            VerifyFilterHelp("Message Type ori"::"CSP.Apps.List", 'on the app name for items and on the description for operations');
            VerifyFilterHelp("Message Type ori"::"CSP.Companies.List", 'on the company name. The display name is returned but not searched');
            VerifyFilterHelp("Message Type ori"::"CSP.Features.List", 'on the feature ID. The description is returned but not searched');
            VerifyFilterHelp("Message Type ori"::"CSP.RetentionPolicies.List", 'on the table name. Logs are not filtered');
            VerifyFilterHelp("Message Type ori"::"CSP.License.Get", 'on the plan name');
            Assert.IsFalse(NameFilterHelp("Message Type ori"::"CSP.TableSizes.Get").Contains('Example:'), 'A filter without effect needs no syntax help.');
            Assert.IsFalse(NameFilterHelp("Message Type ori"::"CSP.Environment.Get").Contains('Example:'), 'The environment help is unchanged.');
        end;
        GlobalLanguage(SavedLanguage);
    end;

    /// <summary>Issue 166: CSP.Features.List filters the feature ID and not the description, in English.</summary>
    [Test]
    procedure Scenario_Filter166_FeatureIdOnly1033()
    begin
        InitializeCsp();
        VerifyFeatureFilter(1033, false);
    end;

    /// <summary>Issue 166: CSP.Features.List filters the feature ID and not the description, in Icelandic.</summary>
    [Test]
    procedure Scenario_Filter166_FeatureIdOnly1039()
    begin
        InitializeCsp();
        VerifyFeatureFilter(1039, false);
    end;

    /// <summary>Issue 166: the feature filter works for a caller with the CSP role and without SUPER.</summary>
    [Test]
    procedure Scenario_Filter166_RestrictedCaller()
    var
        AccessControl: Record "Access Control";
    begin
        InitializeCsp();
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('BIFROST CSP ori');
        PermissionsMock.Assign('BIFROST Full ori');
        PermissionsMock.Assign('CSP Setup Test ori');
        PermissionsMock.Assign('CSP User Exec ori');
        Assert.IsFalse(AccessControl.WritePermission(), 'The caller must not have SUPER rights.');
        VerifyFeatureFilter(1033, true);
        PermissionsMock.Stop();
    end;

    /// <summary>Issue 166: apps are filtered on the name and not on the publisher.</summary>
    [Test]
    procedure Scenario_Filter166_AppName()
    var
        MessageType: Enum "Message Type ori";
    begin
        InitializeCsp();
        MessageType := "Message Type ori"::"CSP.Apps.List";
        Assert.IsTrue(FilteredValues(MessageType, 'Bifrost CSP', 'name', 1033, false).Contains('Bifrost CSP'), 'The whole app name must match.');
        Assert.AreEqual(1, FilteredValues(MessageType, 'Bifrost CSP', 'name', 1033, false).Count(), 'Text without wildcards must match the whole name.');
        Assert.IsTrue(FilteredValues(MessageType, '@*bifrost csp*', 'name', 1039, false).Contains('Bifrost CSP'), 'A leading @ must ignore case.');
        Assert.AreEqual(0, FilteredValues(MessageType, 'Origo', 'name', 1033, false).Count(), 'The publisher is not searched.');
    end;

    /// <summary>Issue 166: companies are filtered on the name and not on the display name.</summary>
    [Test]
    procedure Scenario_Filter166_CompanyName()
    var
        Company: Record Company;
        MessageType: Enum "Message Type ori";
        DisplayName: Text[250];
    begin
        InitializeCsp();
        MessageType := "Message Type ori"::"CSP.Companies.List";
        Company.Get(CompanyName());
        DisplayName := Company."Display Name";
        Company."Display Name" := 'X-CSP166-DISPLAY';
        Company.Modify();
        Assert.IsTrue(FilteredValues(MessageType, Exact(CompanyName()), 'name', 1033, false).Contains(CompanyName()), 'The company name must match.');
        Assert.AreEqual(0, FilteredValues(MessageType, '@*x-csp166-display*', 'name', 1033, false).Count(), 'The display name is not searched.');
        Company.Get(CompanyName());
        Company."Display Name" := DisplayName;
        Company.Modify();
    end;

    /// <summary>Issue 166: retention policies are filtered on the table name.</summary>
    [Test]
    procedure Scenario_Filter166_RetentionTableName()
    var
        RetentionPolicySetup: Record "Retention Policy Setup";
        MessageType: Enum "Message Type ori";
        Values: List of [Text];
        Value: Text;
    begin
        InitializeCsp();
        MessageType := "Message Type ori"::"CSP.RetentionPolicies.List";
        RetentionPolicySetup.SetAutoCalcFields("Table Name");
        Assert.IsTrue(RetentionPolicySetup.FindFirst(), 'The platform must supply a retention policy.');
        Values := FilteredValues(MessageType, Exact(RetentionPolicySetup."Table Name"), 'tableName', 1033, false);
        Assert.IsTrue(Values.Count() > 0, 'The table name must match.');
        foreach Value in Values do
            Assert.AreEqual(RetentionPolicySetup."Table Name", Value, 'Only the named table may be returned.');
        Assert.AreEqual(0, FilteredValues(MessageType, Format(RetentionPolicySetup."Table Id", 0, 9), 'tableName', 1033, false).Count(), 'The table ID is not searched.');
    end;

    /// <summary>Issue 166: license plans are filtered on the plan name.</summary>
    [Test]
    procedure Scenario_Filter166_PlanName()
    var
        MessageType: Enum "Message Type ori";
        Names: List of [Text];
        Ids: List of [Text];
        Values: List of [Text];
        Value: Text;
    begin
        InitializeCsp();
        MessageType := "Message Type ori"::"CSP.License.Get";
        Names := FilteredValues(MessageType, '', 'name', 1033, false);
        Ids := FilteredValues(MessageType, '', 'id', 1033, false);
        Assert.IsTrue(Names.Count() > 0, 'The platform must supply a plan.');
        Values := FilteredValues(MessageType, Exact(Names.Get(1)), 'name', 1033, false);
        Assert.IsTrue(Values.Count() > 0, 'The plan name must match.');
        foreach Value in Values do
            Assert.AreEqual(Names.Get(1), Value, 'Only the named plan may be returned.');
        Assert.AreEqual(0, FilteredValues(MessageType, Exact(Ids.Get(1)), 'name', 1033, false).Count(), 'The plan ID is not searched.');
    end;

    /// <summary>Issue 166: an omitted filter and an empty filter return the same rows, within top and offset.</summary>
    [Test]
    procedure Scenario_Filter166_OmittedEqualsEmpty()
    var
        Omitted: JsonObject;
        Empty: JsonObject;
        MessageType: Enum "Message Type ori";
        MessageTypes: List of [Enum "Message Type ori"];
    begin
        InitializeCsp();
        Omitted.Add('top', 3);
        Omitted.Add('offset', 1);
        Empty.Add('top', 3);
        Empty.Add('offset', 1);
        Empty.Add('nameFilter', '');
        MessageTypes := EnvironmentMessageTypes();
        foreach MessageType in MessageTypes do
            if MessageType <> "Message Type ori"::"CSP.Environment.Get" then
                Assert.AreEqual(ItemsText(Call(MessageType, Omitted, 1033)), ItemsText(Call(MessageType, Empty, 1033)), 'An empty filter must return all rows: ' + Format(MessageType));
    end;

    /// <summary>Issue 206: the help of the five environment types names each answered field at its path. Language 1033.</summary>
    [Test]
    procedure Scenario_206_HelpMatches1033()
    begin
        VerifyHelpMatches(1033);
    end;

    /// <summary>Issue 206: the help of the five environment types names each answered field at its path. Language 1039.</summary>
    [Test]
    procedure Scenario_206_HelpMatches1039()
    begin
        VerifyHelpMatches(1039);
    end;

    /// <summary>Issue 206: an unreadable source gives an empty list and an entry in notAvailable that the help describes. Language 1033.</summary>
    [Test]
    procedure Scenario_206_RestrictedMatches1033()
    begin
        VerifyRestrictedMatches(1033);
    end;

    /// <summary>Issue 206: an unreadable source gives an empty list and an entry in notAvailable that the help describes. Language 1039.</summary>
    [Test]
    procedure Scenario_206_RestrictedMatches1039()
    begin
        VerifyRestrictedMatches(1039);
    end;

    local procedure VerifyFilterHelp(MessageType: Enum "Message Type ori"; FieldText: Text)
    var
        Description: Text;
    begin
        Description := NameFilterHelp(MessageType);
        Assert.IsTrue(Description.Contains(FieldText), 'Filtered field of ' + Format(MessageType) + ': ' + Description);
        Assert.IsTrue(Description.Contains('Omitted or empty returns all rows'), 'Omitted and empty: ' + Format(MessageType));
        Assert.IsTrue(Description.Contains('Text without wildcards must match the whole value'), 'Whole value: ' + Format(MessageType));
        Assert.IsTrue(Description.Contains('* matches any text'), 'Wildcard: ' + Format(MessageType));
        Assert.IsTrue(Description.Contains('Upper and lower case can matter; a leading @ ignores case'), 'Case: ' + Format(MessageType));
        Assert.IsTrue(Description.Contains('@*accel*'), 'Example: ' + Format(MessageType));
    end;

    local procedure NameFilterHelp(MessageType: Enum "Message Type ori"): Text
    begin
        exit(ParameterHelp(MessageType, 'nameFilter'));
    end;

    local procedure ParameterHelp(MessageType: Enum "Message Type ori"; ParameterName: Text): Text
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Parameter: JsonToken;
    begin
        Contract := MessageType;
        Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters must exist.');
        foreach Parameter in Parameters do
            if TextAt(Parameter.AsObject(), 'name') = ParameterName then
                exit(TextAt(Parameter.AsObject(), 'description'));
        Assert.Fail(ParameterName + ' must be declared: ' + Format(MessageType));
    end;

    local procedure VerifyFeatureFilter(LanguageId: Integer; NoCommit: Boolean)
    var
        MessageType: Enum "Message Type ori";
        FeatureId: Text;
        IdPart: Text;
        DescriptionPart: Text;
        All: List of [Text];
        Others: List of [Text];
    begin
        MessageType := "Message Type ori"::"CSP.Features.List";
        FindFeature(FeatureId, IdPart, DescriptionPart);
        All := FilteredValues(MessageType, '', 'id', LanguageId, NoCommit);
        Assert.IsTrue(All.Contains(FeatureId), 'An empty filter returns every feature.');
        Assert.IsTrue(FilteredValues(MessageType, FeatureId, 'id', LanguageId, NoCommit).Contains(FeatureId), 'The whole ID must match.');
        Assert.IsFalse(FilteredValues(MessageType, IdPart, 'id', LanguageId, NoCommit).Contains(FeatureId), 'Text without wildcards must not match a part.');
        Assert.IsTrue(FilteredValues(MessageType, '*' + IdPart + '*', 'id', LanguageId, NoCommit).Contains(FeatureId), 'Wildcards must match a part of the ID.');
        Assert.IsTrue(FilteredValues(MessageType, '@*' + IdPart.ToLower() + '*', 'id', LanguageId, NoCommit).Contains(FeatureId), 'A leading @ must ignore lower case.');
        Assert.IsTrue(FilteredValues(MessageType, '@*' + IdPart.ToUpper() + '*', 'id', LanguageId, NoCommit).Contains(FeatureId), 'A leading @ must ignore upper case.');
        Assert.IsFalse(FilteredValues(MessageType, '*' + DescriptionPart + '*', 'id', LanguageId, NoCommit).Contains(FeatureId), 'The description is not searched.');
        Others := FilteredValues(MessageType, '<>' + FeatureId, 'id', LanguageId, NoCommit);
        Assert.IsFalse(Others.Contains(FeatureId), 'An exclusion filter leaves the feature out.');
        Assert.AreEqual(All.Count() - 1, Others.Count(), 'An exclusion filter keeps all other features.');
    end;

    /// <summary>Takes a feature from the platform table: the set of features differs between versions.</summary>
    local procedure FindFeature(var FeatureId: Text; var IdPart: Text; var DescriptionPart: Text)
    var
        FeatureKey: Record "Feature Key";
    begin
        if FeatureKey.FindSet() then
            repeat
                FeatureId := FeatureKey.ID;
                IdPart := CopyStr(FeatureId, 1, 5);
                DescriptionPart := CopyStr(FeatureKey.Description, 1, 10);
                if (StrLen(FeatureId) > 5) and (StrLen(DescriptionPart) = 10) and
                   (DelChr(FeatureId + DescriptionPart, '=', '*?@<>=|&()''".') = FeatureId + DescriptionPart) and
                   (IdPart.ToLower() <> IdPart.ToUpper()) and
                   (not FeatureId.ToLower().Contains(DescriptionPart.ToLower()))
                then
                    exit;
            until FeatureKey.Next() = 0;
        Assert.Fail('The platform must supply a feature whose description differs from its ID.');
    end;

    /// <summary>Reads every page and returns one field of the items.</summary>
    local procedure FilteredValues(MessageType: Enum "Message Type ori"; NameFilter: Text; FieldName: Text; LanguageId: Integer; NoCommit: Boolean) Values: List of [Text]
    var
        Request: JsonObject;
        Response: JsonObject;
        Items: JsonToken;
        Item: JsonToken;
        Offset: Integer;
    begin
        Offset := 0;
        repeat
            Clear(Request);
            Request.Add('top', 100);
            Request.Add('offset', Offset);
            Request.Add('nameFilter', NameFilter);
            Response := Call(MessageType, Request, LanguageId, NoCommit);
            Assert.AreEqual('Success', TextAt(Response, 'status'), 'The filter must be accepted: ' + NameFilter);
            Response.Get('items', Items);
            foreach Item in Items.AsArray() do
                Values.Add(TextAt(Item.AsObject(), FieldName));
            Offset += 100;
        until (not BooleanAt(Response, 'hasMore')) or (Offset > 1000);
    end;

    local procedure ItemsText(Response: JsonObject) Result: Text
    var
        Items: JsonToken;
    begin
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'The read must succeed.');
        Response.Get('items', Items);
        Items.WriteTo(Result);
    end;

    local procedure Exact(Value: Text): Text
    begin
        exit('''' + Value.Replace('''', '''''') + '''');
    end;

    local procedure VerifyTableSizesAnswer(LanguageId: Integer)
    var
        Requests: List of [Text];
        RequestText: Text;
    begin
        AddNoEffectRequests(Requests);
        foreach RequestText in Requests do
            VerifyTableSizesAnswer(RequestText, LanguageId);
    end;

    local procedure VerifyTableSizesAnswer(RequestText: Text; LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        Token: JsonToken;
        Unavailable: Text;
    begin
        Request.ReadFrom(RequestText);
        Response := Call("Message Type ori"::"CSP.TableSizes.Get", Request, LanguageId);
        Assert.AreEqual('[]', ItemsText(Response), 'The list must be empty for: ' + RequestText);
        Assert.IsTrue(BooleanAt(Response, 'partial'), 'The empty list must be marked as partial for: ' + RequestText);
        Assert.IsFalse(BooleanAt(Response, 'hasMore'), 'An empty list has no next page: ' + RequestText);
        Response.Get('notAvailable', Token);
        Token.WriteTo(Unavailable);
        Assert.IsTrue(Unavailable.Contains('NotExposedToCloudAL'), 'The reason must be returned for: ' + RequestText);
        Assert.AreEqual(1, Token.AsArray().Count(), 'There is one reason for: ' + RequestText);
    end;

    local procedure VerifyLicenseCompany(LanguageId: Integer)
    var
        Request: JsonObject;
        AllPlans: Text;
    begin
        Request.Add('top', 100);
        AllPlans := ItemsText(Call("Message Type ori"::"CSP.License.Get", Request, LanguageId));
        Assert.AreNotEqual('[]', AllPlans, 'The platform must supply a plan.');
        Request.Add('company', CompanyName());
        Assert.AreEqual(AllPlans, ItemsText(Call("Message Type ori"::"CSP.License.Get", Request, LanguageId)), 'The current company does not change the plans.');
        Request.Replace('company', OtherCompanyName());
        Assert.AreEqual(AllPlans, ItemsText(Call("Message Type ori"::"CSP.License.Get", Request, LanguageId)), 'Another company does not change the plans.');
    end;

    local procedure AddNoEffectRequests(var Requests: List of [Text])
    var
        Request: JsonObject;
        RequestText: Text;
    begin
        Requests.Add('{}');
        Requests.Add('{"top":1}');
        Requests.Add('{"top":100}');
        Requests.Add('{"offset":0}');
        Requests.Add('{"offset":100000}');
        Requests.Add('{"nameFilter":""}');
        Requests.Add('{"nameFilter":"zzqq"}');
        Request.Add('company', OtherCompanyName());
        Request.WriteTo(RequestText);
        Requests.Add(RequestText);
        Request.Add('top', 1);
        Request.Add('offset', 5);
        Request.Add('nameFilter', 'zzqq');
        Request.WriteTo(RequestText);
        Requests.Add(RequestText);
    end;

    /// <summary>Returns another company, or the current one when the database has no other.</summary>
    local procedure OtherCompanyName(): Text
    var
        Company: Record Company;
    begin
        Company.SetFilter(Name, '<>%1', CompanyName());
        if Company.FindFirst() then
            exit(Company.Name);
        exit(CompanyName());
    end;

    local procedure VerifyParameterHelp(MessageType: Enum "Message Type ori"; NoEffect: Boolean)
    var
        Contract: Interface "Msg Contract ori";
        Parameters: JsonArray;
        Examples: JsonArray;
        Envelope: JsonObject;
        ResponseChapter: JsonObject;
        Parameter: JsonToken;
        Example: JsonToken;
        Token: JsonToken;
        ChapterText: Text;
        ExampleRequest: JsonObject;
    begin
        Contract := MessageType;
        Assert.IsTrue(Contract.GetParameters(Parameters), 'Parameters must exist.');
        Assert.AreEqual(4, Parameters.Count(), 'The released keys stay declared.');
        foreach Parameter in Parameters do
            Assert.AreEqual(
                NoEffect or (MessageType = "Message Type ori"::"CSP.TableSizes.Get") or
                ((MessageType = "Message Type ori"::"CSP.License.Get") and (TextAt(Parameter.AsObject(), 'name') = 'company')),
                TextAt(Parameter.AsObject(), 'description').Contains('has no effect on this type'), Format(MessageType) + ' ' + TextAt(Parameter.AsObject(), 'name'));

        Assert.IsTrue(Contract.GetExamples(Examples), 'Examples must exist.');
        Examples.Get(0, Example);
        Example.AsObject().Get('request', Token);
        ExampleRequest := Token.AsObject();
        Assert.AreEqual(not (NoEffect or (MessageType = "Message Type ori"::"CSP.TableSizes.Get")), ExampleRequest.Contains('data'), 'Example data of ' + Format(MessageType));

        Assert.IsTrue(Contract.GetEnvelope(Envelope), 'Envelope must exist.');
        Envelope.WriteTo(ChapterText);
        Assert.AreEqual(NoEffect, ChapterText.Contains('takes no filters'), 'Subject text of ' + Format(MessageType));

        Assert.IsTrue(Contract.GetResponse(ResponseChapter), 'Response chapter must exist.');
        ResponseChapter.WriteTo(ChapterText);
        Assert.AreEqual(NoEffect, ChapterText.Contains('Does not apply to a single object'), 'Paging fields of ' + Format(MessageType));
    end;

    local procedure VerifyKeysHaveNoEffect(LanguageId: Integer)
    var
        Company: Record Company;
        Request: JsonObject;
        Requests: List of [Text];
        RequestText: Text;
        Expected: Text;
        OtherCompany: Text;
    begin
        InitializeCsp();
        Expected := EnvironmentText('{}', LanguageId);
        OtherCompany := CompanyName();
        Company.SetFilter(Name, '<>%1', CompanyName());
        if Company.FindFirst() then
            OtherCompany := Company.Name;

        Requests.Add('');
        Requests.Add('{"top":1}');
        Requests.Add('{"top":100}');
        Requests.Add('{"offset":0}');
        Requests.Add('{"offset":100000}');
        Requests.Add('{"nameFilter":""}');
        Requests.Add('{"nameFilter":"zzqq"}');
        Request.Add('company', OtherCompany);
        Request.WriteTo(RequestText);
        Requests.Add(RequestText);
        Request.Add('top', 1);
        Request.Add('offset', 5);
        Request.Add('nameFilter', 'zzqq');
        Request.WriteTo(RequestText);
        Requests.Add(RequestText);

        foreach RequestText in Requests do
            Assert.AreEqual(Expected, EnvironmentText(RequestText, LanguageId), 'Same environment as {} for: ' + RequestText);
    end;

    local procedure EnvironmentText(RequestText: Text; LanguageId: Integer) Result: Text
    var
        Dispatcher: Codeunit "Dispatcher ori";
        RequestContent: BigText;
        ResponseContent: BigText;
        Response: JsonObject;
        Environment: JsonToken;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        ResponseText: Text;
    begin
        RequestContent.AddText(RequestText);
        Dispatcher.EnqueueAndProcess("Message Type ori"::"CSP.Environment.Get", "Message Version ori"::"1.0", 'X-CSP160-test', '', '',
            RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON.');
        Assert.AreEqual('Success', TextAt(Response, 'status'), 'Accepted request: ' + RequestText);
        Assert.IsFalse(BooleanAt(Response, 'hasMore'), 'A single object has no next page.');
        Assert.IsTrue(Response.Get('environment', Environment), 'The environment object must be returned.');
        Environment.WriteTo(Result);
    end;

    local procedure VerifyAllReads(LanguageId: Integer)
    begin
        InitializeCsp();
        VerifyReads(LanguageId);
    end;

    local procedure VerifyReads(LanguageId: Integer)
    var
        Request: JsonObject;
        Response: JsonObject;
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        ResponseText: Text;
    begin
        Request.Add('top', 1);
        MessageTypes := EnvironmentMessageTypes();
        foreach MessageType in MessageTypes do begin
            Response := Call(MessageType, Request, LanguageId);
            Assert.AreEqual('Success', TextAt(Response, 'status'), 'The gated read must succeed: ' + Format(MessageType));
            Assert.IsTrue(Response.Contains('partial'), 'Availability must be explicit.');
            Assert.IsTrue(Response.Contains('notAvailable'), 'Availability reasons must be explicit.');
            Assert.IsTrue(Response.Contains('observedAt'), 'Observation time must be explicit.');
            Response.WriteTo(ResponseText);
            Assert.IsFalse(ResponseText.Contains('SourceReadFailed'), 'Readable sources must not fail: ' + Format(MessageType));
        end;
    end;

    local procedure EnvironmentMessageTypes() MessageTypes: List of [Enum "Message Type ori"]
    begin
        MessageTypes.Add("Message Type ori"::"CSP.Environment.Get");
        MessageTypes.Add("Message Type ori"::"CSP.Apps.List");
        MessageTypes.Add("Message Type ori"::"CSP.Companies.List");
        MessageTypes.Add("Message Type ori"::"CSP.Features.List");
        MessageTypes.Add("Message Type ori"::"CSP.RetentionPolicies.List");
        MessageTypes.Add("Message Type ori"::"CSP.TableSizes.Get");
        MessageTypes.Add("Message Type ori"::"CSP.License.Get");
    end;

    local procedure VerifyAllRefused(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        SecurityAccessControl: Record "Access Control";
        TempAssignments: Record "Access Control" temporary;
        CspGate: Codeunit "CSP Gate ori";
        MessageHandler: Interface "Msg Interface ori";
        Request: JsonObject;
        Response: JsonObject;
        MessageTypes: List of [Enum "Message Type ori"];
        MessageType: Enum "Message Type ori";
        SecurityCreated: Boolean;
    begin
        PermissionsMock.Set('SUPER');
        // SECURITY permits restoring assignments but does not pass the CSP gate.
        SecurityAccessControl.SetRange("User Security ID", UserSecurityId());
        SecurityAccessControl.SetRange("Role ID", 'SECURITY');
        SecurityAccessControl.SetRange("Company Name", '');
        SecurityAccessControl.SetRange(Scope, SecurityAccessControl.Scope::System);
        SecurityCreated := SecurityAccessControl.IsEmpty();
        if SecurityCreated then begin
            SecurityAccessControl.Init();
            SecurityAccessControl."User Security ID" := UserSecurityId();
            SecurityAccessControl."Role ID" := 'SECURITY';
            SecurityAccessControl.Scope := SecurityAccessControl.Scope::System;
            SecurityAccessControl.Insert();
        end;
        // Keep these changes inside the test transaction and restore before it ends.
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", 'BIFROST CSP ori|BIFROST CSPFull ori|SUPER');
        if AccessControl.FindSet() then
            repeat
                TempAssignments := AccessControl;
                TempAssignments.Insert();
            until AccessControl.Next() = 0;
        AccessControl.DeleteAll();
        Assert.AreEqual('', CspGate.GetRoute(), 'The caller must have neither a CSP nor a SUPER gate route.');
        MessageTypes := EnvironmentMessageTypes();
        foreach MessageType in MessageTypes do begin
            MessageHandler := MessageType;
            Assert.IsFalse(MessageHandler.IsEnabled(), 'A refused caller must not discover ' + Format(MessageType));
            Response := Call(MessageType, Request, LanguageId, true);
            Assert.AreEqual('Error', TextAt(Response, 'status'), 'The gate must return a structured error.');
            Assert.AreEqual('PermissionDenied', TextAt(Response, 'code'), 'Plain users must be refused.');
            Assert.IsFalse(Response.Contains('items'), 'No source rows may leak on a refusal.');
            Assert.IsFalse(Response.Contains('environment'), 'No environment data may leak on a refusal.');
            if LanguageId = 1039 then
                Assert.IsTrue(TextAt(Response, 'error').Contains('CSP-notendur'), 'The refusal must be Icelandic.')
            else
                Assert.IsTrue(TextAt(Response, 'error').Contains('Support/CSP users'), 'The refusal must be English.');
        end;
        if TempAssignments.FindSet() then
            repeat
                AccessControl := TempAssignments;
                AccessControl.Insert();
            until TempAssignments.Next() = 0;
        if SecurityCreated then
            SecurityAccessControl.Delete();
    end;

    local procedure VerifyInvalidInputs(LanguageId: Integer)
    begin
        InitializeCsp();
        VerifyInvalidInputs("Message Type ori"::"CSP.Apps.List", LanguageId);
        VerifyInvalidInputs("Message Type ori"::"CSP.Companies.List", LanguageId);
    end;

    local procedure VerifyInvalidInputs(MessageType: Enum "Message Type ori"; LanguageId: Integer)
    begin
        VerifyRefused(MessageType, '{"top":0}', LanguageId, 'top', '0');
        VerifyRefused(MessageType, '{"top":101}', LanguageId, 'top', '101');
        VerifyRefused(MessageType, '{"top":1.5}', LanguageId, 'top', '1.5');
        VerifyRefused(MessageType, '{"top":"2"}', LanguageId, 'top', '2');
        VerifyRefused(MessageType, '{"top":null}', LanguageId, 'top', 'null');
        VerifyRefused(MessageType, '{"top":[1]}', LanguageId, 'top', '[1]');
        VerifyRefused(MessageType, '{"offset":-1}', LanguageId, 'offset', '-1');
        VerifyRefused(MessageType, '{"offset":100001}', LanguageId, 'offset', '100001');
        VerifyRefused(MessageType, '{"nameFilter":5}', LanguageId, 'nameFilter', '5');
        VerifyRefused(MessageType, '{"nameFilter":"' + PadStr('', 251, 'X') + '"}', LanguageId, 'nameFilter', PadStr('', 250, 'X'));
        VerifyRefused(MessageType, '{"nameFilter":"("}', LanguageId, 'nameFilter', '(');
        VerifyRefused(MessageType, '{"company":5}', LanguageId, 'company', '5');
        VerifyRefused(MessageType, '{"company":""}', LanguageId, 'company', '');
        VerifyRefused(MessageType, '{"company":"X-NONEXISTENT-CSP22"}', LanguageId, 'company', 'X-NONEXISTENT-CSP22');
        // Only the first refused key is reported, in the fixed validation order.
        VerifyRefused(MessageType, '{"offset":-1,"top":0}', LanguageId, 'top', '0');
        VerifyRefused(MessageType, '{"nameFilter":"(","company":"X-NONEXISTENT-CSP22"}', LanguageId, 'company', 'X-NONEXISTENT-CSP22');
    end;

    local procedure VerifyRefused(MessageType: Enum "Message Type ori"; Input: Text; LanguageId: Integer; ExpectedParameter: Text; ExpectedReceived: Text)
    var
        Request: JsonObject;
        Response: JsonObject;
    begin
        Request.ReadFrom(Input);
        Response := Call(MessageType, Request, LanguageId);
        Assert.AreEqual('InvalidParameter', TextAt(Response, 'code'), 'Invalid input: ' + Input);
        Assert.AreEqual(ExpectedParameter, TextAt(Response, 'parameter'), 'The refused key must be named: ' + Input);
        Assert.AreEqual(ExpectedReceived, OptionalTextAt(Response, 'received'), 'The sent value must be returned: ' + Input);
        Assert.AreNotEqual('', TextAt(Response, 'nextStep'), 'Errors must explain the next step.');
    end;

    local procedure InitializeCsp()
    var
        AccessControl: Record "Access Control";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetRange("Role ID", 'BIFROST CSP ori');
        AccessControl.DeleteAll();
        AssignRole('BIFROST CSP ori');
    end;

    local procedure InitializeSuper()
    var
        AccessControl: Record "Access Control";
        CspGate: Codeunit "CSP Gate ori";
    begin
        PermissionsMock.Set('SUPER');
        AccessControl.SetRange("User Security ID", UserSecurityId());
        AccessControl.SetFilter("Role ID", 'BIFROST CSP ori|BIFROST CSPFull ori');
        AccessControl.DeleteAll();
        AccessControl.SetRange("Role ID", 'SUPER');
        AccessControl.SetRange("Company Name", '');
        AccessControl.SetRange(Scope, AccessControl.Scope::System);
        if AccessControl.IsEmpty() then
            AssignRole('SUPER');
        Assert.AreEqual('SUPER', CspGate.GetRoute(), 'The real caller must use only the SUPER gate route.');
    end;

    local procedure AssignRole(RoleId: Code[20])
    var
        AccessControl: Record "Access Control";
    begin
        AccessControl.Init();
        AccessControl."User Security ID" := UserSecurityId();
        AccessControl."Role ID" := RoleId;
        if RoleId <> 'SUPER' then
            Evaluate(AccessControl."App ID", '{8f42bceb-ae75-4611-b786-3775d870a86c}');
        AccessControl.Scope := AccessControl.Scope::System;
        AccessControl.Insert();
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer): JsonObject
    begin
        exit(Call(MessageType, Request, LanguageId, false));
    end;

    local procedure Call(MessageType: Enum "Message Type ori"; Request: JsonObject; LanguageId: Integer; GateRefusal: Boolean) Response: JsonObject
    var
        Dispatcher: Codeunit "Dispatcher ori";
        ResponseTempBlob: Codeunit "Temp Blob";
        RequestContent: BigText;
        ResponseContent: BigText;
        ResponseInStream: InStream;
        ResponseContentType: Text[100];
        ResponseTime: Duration;
        TaskId: Guid;
        MessageId: Guid;
        RequestText: Text;
        ResponseText: Text;
    begin
        Request.WriteTo(RequestText);
        RequestContent.AddText(RequestText);
        if GateRefusal then begin
            // Use the real Dispatcher without committing the temporary gate assignments.
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'X-CSP22-test', '', '',
                RequestContent, TaskId, LanguageId, MessageId, ResponseTempBlob, ResponseContentType, ResponseTime, true);
            ResponseTempBlob.CreateInStream(ResponseInStream, TextEncoding::UTF8);
            ResponseContent.Read(ResponseInStream);
        end else
            Dispatcher.EnqueueAndProcess(MessageType, "Message Version ori"::"1.0", 'X-CSP22-test', '', '',
                RequestContent, TaskId, LanguageId, MessageId, ResponseContent, ResponseContentType, ResponseTime);
        ResponseContent.GetSubText(ResponseText, 1);
        Assert.IsTrue(Response.ReadFrom(ResponseText), 'Dispatcher must return JSON.');
    end;

    local procedure TextAt(Value: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsText());
    end;

    local procedure OptionalTextAt(Value: JsonObject; Name: Text): Text
    begin
        if not Value.Contains(Name) then
            exit('');
        exit(TextAt(Value, Name));
    end;

    local procedure BooleanAt(Value: JsonObject; Name: Text): Boolean
    var
        Token: JsonToken;
    begin
        Assert.IsTrue(Value.Get(Name, Token), 'Missing field: ' + Name);
        exit(Token.AsValue().AsBoolean());
    end;

    local procedure VerifyHelpMatches(LanguageId: Integer)
    var
        HelpCompare: Codeunit "CSP Help Compare ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        InitializeCsp();
        // [WHEN] The environment is read [THEN] the answer has every documented field.
        HelpCompare.Load("Message Type ori"::"CSP.Environment.Get", LanguageId);
        HelpCompare.CompareAnswer(Call("Message Type ori"::"CSP.Environment.Get", Request, LanguageId));
        HelpCompare.AssertEveryFieldSeen('');

        // [WHEN] License plans are read one by one [THEN] the answer has every documented field and another page.
        Request.Add('top', 1);
        HelpCompare.Load("Message Type ori"::"CSP.License.Get", LanguageId);
        Response := Call("Message Type ori"::"CSP.License.Get", Request, LanguageId);
        Assert.IsTrue(BooleanAt(Response, 'hasMore'), 'The platform supplies more than one plan.');
        HelpCompare.CompareAnswer(Response);
        HelpCompare.AssertEveryFieldSeen('');

        // [WHEN] Retention policies are read [THEN] only the fields of a log entry are never returned.
        HelpCompare.Load("Message Type ori"::"CSP.RetentionPolicies.List", LanguageId);
        Response := Call("Message Type ori"::"CSP.RetentionPolicies.List", Request, LanguageId);
        HelpCompare.CompareAnswer(Response);
        // CSP Environment Reader ori.Read always adds an empty logs array: the log is not exposed to Cloud AL.
        Assert.AreEqual(0, Response.GetArray('logs').Count(), 'logs is always empty.');
        Assert.IsTrue(HasUnavailable(Response, 'logs', 'NotExposedToCloudAL'), 'The empty logs are explained.');
        HelpCompare.AssertEveryFieldSeen('logs.entryNo,logs.message,logs.createdAt,logs.messageType');

        // [WHEN] Table sizes are read [THEN] the list is empty, explained, and its documented fields are not returned.
        HelpCompare.Load("Message Type ori"::"CSP.TableSizes.Get", LanguageId);
        Response := Call("Message Type ori"::"CSP.TableSizes.Get", Request, LanguageId);
        HelpCompare.CompareAnswer(Response);
        // CSP Environment Reader ori.ReadSizes never adds a row: table sizes are not exposed to Cloud AL.
        Assert.AreEqual(0, Response.GetArray('items').Count(), 'items is always empty.');
        Assert.IsTrue(HasUnavailable(Response, 'items', 'NotExposedToCloudAL'), 'The empty items are explained.');
        HelpCompare.AssertEveryFieldSeen('items.company,items.tableId,items.tableName,items.sizeKB,items.recordCount');

        // [WHEN] This app, which has dependencies and a dependent, is read.
        Clear(Request);
        Request.Add('nameFilter', 'Bifrost CSP');
        HelpCompare.Load("Message Type ori"::"CSP.Apps.List", LanguageId);
        Response := Call("Message Type ori"::"CSP.Apps.List", Request, LanguageId);
        // [THEN] The answer has every documented field, except those of an operation: the platform table behind
        // Extension Management.GetAllExtensionDeploymentStatusEntries has OnPrem scope, so a Cloud test cannot add a row.
        HelpCompare.CompareAnswer(Response);
        Assert.AreEqual(0, Response.GetArray('operations').Count(), 'No deployment operation matches the name of this app.');
        HelpCompare.AssertEveryFieldSeen('operations.id,operations.startedOn,operations.operationType,operations.status,operations.description');
    end;

    local procedure VerifyRestrictedMatches(LanguageId: Integer)
    var
        AccessControl: Record "Access Control";
        HelpCompare: Codeunit "CSP Help Compare ori";
        Request: JsonObject;
        Response: JsonObject;
    begin
        InitializeCsp();
        HelpCompare.Load("Message Type ori"::"CSP.Apps.List", LanguageId);
        // [GIVEN] A caller with the CSP role who cannot read installed apps.
        if not PermissionsMock.IsStarted() then
            PermissionsMock.Start();
        PermissionsMock.Set('BIFROST CSP ori');
        PermissionsMock.Assign('BIFROST Full ori');
        PermissionsMock.Assign('CSP Setup Test ori');
        PermissionsMock.Assign('CSP User Exec ori');
        Assert.IsFalse(AccessControl.WritePermission(), 'The caller must not have SUPER rights.');
        // [WHEN] The apps are read [THEN] items is empty and notAvailable names the source table by its number.
        Response := Call("Message Type ori"::"CSP.Apps.List", Request, LanguageId, true);
        HelpCompare.CompareAnswer(Response);
        Assert.AreEqual(0, Response.GetArray('items').Count(), 'No app is returned.');
        Assert.IsTrue(HasUnavailable(Response, Format(Database::"NAV App Installed App", 0, 9), 'PermissionDenied'), 'The unreadable table is named.');
        PermissionsMock.Stop();
    end;

    local procedure HasUnavailable(Response: JsonObject; Path: Text; Reason: Text): Boolean
    var
        Entry: JsonToken;
    begin
        foreach Entry in Response.GetArray('notAvailable') do
            if (TextAt(Entry.AsObject(), 'path') = Path) and (TextAt(Entry.AsObject(), 'reason') = Reason) then
                exit(true);
        exit(false);
    end;
}

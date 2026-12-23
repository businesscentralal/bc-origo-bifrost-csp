namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Apps;
using System.DataAdministration;
using System.Environment;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Azure.Identity;
using System.Threading;

/// <summary>Reads environment diagnostics without elevated table permissions or target-table writes.</summary>
codeunit 73741148 "CSP Environment Reader ori"
{
    Access = Internal;

    var
        PageSize: Integer;
        Offset: Integer;
        NameFilter: Text;
        SelectedCompany: Text[30];
        ObservedAt: DateTime;
        Unavailable: JsonArray;
        HasMore: Boolean;
        InvalidInputErr: Label 'The read parameters are invalid.', Comment = 'is-IS=Færibreytur lestrarkalls eru ógildar.';
        ExpectedTxt: Label 'top: integer 1..100; offset: integer 0..100000; nameFilter: text; company: existing company name.', Comment = 'is-IS=top: heiltala 1..100; offset: heiltala 0..100000; nameFilter: texti; company: heiti fyrirtækis sem er til.';
        CorrectInputTxt: Label 'Correct the parameters using this message type''s help and repeat the call.', Comment = 'is-IS=Leiðréttu færibreytur samkvæmt hjálp skilaboðagerðarinnar og endurtaktu kallið.';

    /// <summary>Validates a request after the shared gate, then reads through the caller's permissions.</summary>
    procedure Execute(MessageType: Enum "Message Type ori"; var Argument: Record "Message Argument ori")
    var
        Contract: Codeunit "CSP Environment Contract ori";
        Gate: Codeunit "CSP Gate ori";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        ParameterName: Text;
        ReceivedValue: Text;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        Contract.GetParameters(MessageType, DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Clear(Unavailable);
        HasMore := false;
        ObservedAt := CurrentDateTime();
        if not TryRequestJson(Argument, Request) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, InvalidInputErr, '', '', ExpectedTxt, CorrectInputTxt);
            exit;
        end;
        if not ParseRequest(Request, ParameterName, ReceivedValue) then begin
            Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, InvalidInputErr, ParameterName, ReceivedValue, ExpectedTxt, CorrectInputTxt);
            exit;
        end;
        Read(MessageType, Result);
        Result.Add('partial', Unavailable.Count() > 0);
        Result.Add('notAvailable', Unavailable);
        Result.Add('observedAt', ObservedAt);
        Result.Add('hasMore', HasMore);
        Result.Add('offset', Offset);
        Result.Add('top', PageSize);
        Argument.SetResponseJson(Result);
    end;

    [TryFunction]
    local procedure TryRequestJson(var Argument: Record "Message Argument ori"; var Request: JsonObject)
    begin
        Request := Argument.GetRequestJson();
    end;

    /// <summary>Validates the request keys in a fixed order. On failure ParameterName and ReceivedValue describe the first refused key.</summary>
    [TryFunction]
    local procedure ParseRequest(Request: JsonObject; var ParameterName: Text; var ReceivedValue: Text)
    var
        Company: Record Company;
        Token: JsonToken;
    begin
        PageSize := ReadInteger(Request, 'top', 20, 1, 100, ParameterName, ReceivedValue);
        Offset := ReadInteger(Request, 'offset', 0, 0, 100000, ParameterName, ReceivedValue);
        NameFilter := ReadText(Request, 'nameFilter', '', 250, ParameterName, ReceivedValue);
        SelectedCompany := CopyStr(ReadText(Request, 'company', CompanyName(), MaxStrLen(SelectedCompany), ParameterName, ReceivedValue), 1, MaxStrLen(SelectedCompany));
        if Company.ReadPermission() then
            if not Company.Get(SelectedCompany) then
                Error(InvalidInputErr);
        // Validate the BC filter grammar before opening any source.
        ParameterName := 'nameFilter';
        ReceivedValue := NameFilter;
        Company.SetFilter("Display Name", NameFilter);
        if Request.Get('company', Token) then
            if SelectedCompany = '' then begin
                ParameterName := 'company';
                ReceivedValue := '';
                Error(InvalidInputErr);
            end;
    end;

    local procedure ReadInteger(Request: JsonObject; Name: Text; DefaultValue: Integer; Minimum: Integer; Maximum: Integer; var ParameterName: Text; var ReceivedValue: Text): Integer
    var
        Token: JsonToken;
        Number: Decimal;
        Raw: Text;
    begin
        ParameterName := Name;
        ReceivedValue := '';
        if not Request.Get(Name, Token) then
            exit(DefaultValue);
        Token.WriteTo(Raw);
        ReceivedValue := ReceivedText(Token, Raw);
        if (Raw = '') or (CopyStr(Raw, 1, 1) = '"') then
            Error(InvalidInputErr);
        Number := Token.AsValue().AsDecimal();
        if (Number <> Round(Number, 1, '=')) or (Number < Minimum) or (Number > Maximum) then
            Error(InvalidInputErr);
        exit(Number);
    end;

    local procedure ReadText(Request: JsonObject; Name: Text; DefaultValue: Text; MaximumLength: Integer; var ParameterName: Text; var ReceivedValue: Text): Text
    var
        Token: JsonToken;
        Value: Text;
        Raw: Text;
    begin
        ParameterName := Name;
        ReceivedValue := '';
        if not Request.Get(Name, Token) then
            exit(DefaultValue);
        Token.WriteTo(Raw);
        ReceivedValue := ReceivedText(Token, Raw);
        if CopyStr(Raw, 1, 1) <> '"' then
            Error(InvalidInputErr);
        Value := Token.AsValue().AsText();
        if StrLen(Value) > MaximumLength then
            Error(InvalidInputErr);
        exit(Value);
    end;

    local procedure ReceivedText(Token: JsonToken; Raw: Text): Text
    begin
        // A JSON string is reported without its quotes; every other value is reported as its JSON text.
        if CopyStr(Raw, 1, 1) = '"' then
            exit(Token.AsValue().AsText());
        exit(Raw);
    end;

    local procedure Read(MessageType: Enum "Message Type ori"; var Result: JsonObject)
    var
        Items: JsonArray;
    begin
        case MessageType of
            "Message Type ori"::"CSP.Environment.Get":
                ReadEnvironment(Result);
            "Message Type ori"::"CSP.Apps.List":
                begin
                    ReadRows(Database::"NAV App Installed App", '1=id;2=packageId;3=name;4=publisher;5=versionMajor;6=versionMinor;7=versionBuild;8=versionRevision;16=scope', 3, Items);
                    NotAvailable('publishedUninstalledApps', 'NotExposedToCloudAL');
                    Result.Add('items', Items);
                    Clear(Items);
                    ReadOperations(Items);
                    Result.Add('operations', Items);
                end;
            "Message Type ori"::"CSP.Companies.List":
                begin
                    ReadRows(Database::Company, '1=name;2=evaluation;3=displayName;8000=id', 1, Items);
                    Result.Add('items', Items);
                end;
            "Message Type ori"::"CSP.Features.List":
                begin
                    ReadRows(Database::"Feature Key", '1=id;2=enabled;3=description;8=dataUpdateRequired', 1, Items);
                    Result.Add('items', Items);
                end;
            "Message Type ori"::"CSP.RetentionPolicies.List":
                begin
                    ReadRows(Database::"Retention Policy Setup", '1=tableId;2=tableName;4=period;5=enabled;6=allRecords;10=manual', 2, Items);
                    Result.Add('items', Items);
                    Clear(Items);
                    NotAvailable('logs', 'NotExposedToCloudAL');
                    Result.Add('logs', Items);
                    NotAvailable('items.lastRun', 'NoStructuredPolicyRunTimestamp');
                end;
            "Message Type ori"::"CSP.TableSizes.Get":
                begin
                    ReadSizes(Items);
                    Result.Add('items', Items);
                end;
            "Message Type ori"::"CSP.License.Get":
                begin
                    ReadPlans(Items);
                    Result.Add('items', Items);
                    NotAvailable('licenseLimits', 'NotExposedByAL');
                end;
        end;
    end;

    local procedure ReadEnvironment(var Result: JsonObject)
    var
        Environment: Codeunit "Environment Information";
        Constants: Codeunit "Application System Constants";
        Settings: SessionSettings;
        Details: JsonObject;
    begin
        Settings.Init();
        Details.Add('name', Environment.GetEnvironmentName());
        Details.Add('production', Environment.IsProduction());
        Details.Add('sandbox', Environment.IsSandbox());
        Details.Add('saas', Environment.IsSaaS());
        Details.Add('tenantId', TenantId());
        Details.Add('applicationVersion', Constants.ApplicationVersion());
        Details.Add('platformVersion', Constants.PlatformProductVersion());
        Details.Add('timeZone', Settings.TimeZone());
        Details.Add('localeId', Settings.LocaleId());
        Details.Add('company', CompanyName());
        Result.Add('environment', Details);
        NotAvailable('environment.region', 'AdminCenterOutsideScope');
        NotAvailable('environment.tenantName', 'AdminCenterOutsideScope');
        NotAvailable('environment.localization', 'NotExposedByAL');
        NotAvailable('environment.databaseSize', 'AdminCenterOutsideScope');
    end;

    local procedure ReadRows(TableId: Integer; Mapping: Text; FilterField: Integer; var Items: JsonArray)
    begin
        if not TryReadRows(TableId, Mapping, FilterField, Items) then begin
            Clear(Items);
            NotAvailable(Format(TableId, 0, 9), 'SourceReadFailed');
        end;
    end;

    [TryFunction]
    local procedure TryReadRows(TableId: Integer; Mapping: Text; FilterField: Integer; var Items: JsonArray)
    var
        Source: RecordRef;
        Filter: FieldRef;
        Item: JsonObject;
        Seen: Integer;
    begin
        Seen := 0;
        Source.Open(TableId, false, SelectedCompany);
        if not Source.ReadPermission() then begin
            NotAvailable(Format(TableId, 0, 9), 'PermissionDenied');
            exit;
        end;
        if TableId < 2000000000 then
            Source.ReadIsolation := IsolationLevel::ReadCommitted;
        if TableId = Database::"Retention Policy Setup" then
            Source.SetAutoCalcFields(2);
        if (FilterField <> 0) and (NameFilter <> '') then begin
            Filter := Source.Field(FilterField);
            Filter.SetFilter(NameFilter);
        end;
        if Source.FindSet() then
            repeat
                if Seen >= Offset then
                    if Items.Count() < PageSize then begin
                        Clear(Item);
                        AddFields(Source, Mapping, Item);
                        Enrich(Source, Item);
                        Items.Add(Item);
                    end else begin
                        HasMore := true;
                        break;
                    end;
                Seen += 1;
            until Source.Next() = 0;
        Source.Close();
    end;

    local procedure AddFields(Source: RecordRef; Mapping: Text; var Item: JsonObject)
    var
        Field: FieldRef;
        Parts: List of [Text];
        Pair: List of [Text];
        Part: Text;
        FieldNo: Integer;
        IntegerValue: BigInteger;
        BooleanValue: Boolean;
        DecimalValue: Decimal;
        DateTimeValue: DateTime;
        GuidValue: Guid;
        TextValue: Text;
    begin
        Parts := Mapping.Split(';');
        foreach Part in Parts do begin
            Pair := Part.Split('=');
            Evaluate(FieldNo, Pair.Get(1), 9);
            Field := Source.Field(FieldNo);
            case Field.Type() of
                FieldType::Integer, FieldType::BigInteger:
                    begin
                        IntegerValue := Field.Value();
                        Item.Add(Pair.Get(2), IntegerValue);
                    end;
                FieldType::Boolean:
                    begin
                        BooleanValue := Field.Value();
                        Item.Add(Pair.Get(2), BooleanValue);
                    end;
                FieldType::Decimal:
                    begin
                        DecimalValue := Field.Value();
                        Item.Add(Pair.Get(2), DecimalValue);
                    end;
                FieldType::DateTime:
                    begin
                        DateTimeValue := Field.Value();
                        Item.Add(Pair.Get(2), DateTimeValue);
                    end;
                FieldType::Guid:
                    begin
                        GuidValue := Field.Value();
                        Item.Add(Pair.Get(2), Format(GuidValue, 0, 4));
                    end;
                FieldType::Option:
                    begin
                        IntegerValue := Field.Value();
                        Item.Add(Pair.Get(2), SelectStr(IntegerValue + 1, Field.OptionMembers()));
                    end;
                else begin
                    TextValue := Field.Value();
                    Item.Add(Pair.Get(2), TextValue);
                end;
            end;
        end;
    end;

    local procedure Enrich(Source: RecordRef; var Item: JsonObject)
    var
        Feature: Record "Feature Key";
        FeatureUpdate: Record "Feature Data Update Status";
        InstalledApp: Record "NAV App Installed App";
    begin
        case Source.Number() of
            Database::"Feature Key":
                begin
                    Source.SetTable(Feature);
                    FeatureUpdate.ChangeCompany(SelectedCompany);
                    if FeatureUpdate.ReadPermission() then begin
                        FeatureUpdate.SetRange("Feature Key", Feature.ID);
                        FeatureUpdate.SetRange("Company Name", SelectedCompany);
                        if FeatureUpdate.FindFirst() then
                            Item.Add('dataUpdateStatus', FeatureUpdate."Feature Status".Names().Get(FeatureUpdate."Feature Status".Ordinals().IndexOf(FeatureUpdate."Feature Status".AsInteger())));
                    end else
                        NotAvailable('items.dataUpdateStatus', 'PermissionDenied');
                end;
            Database::"NAV App Installed App":
                begin
                    Source.SetTable(InstalledApp);
                    Item.Add('installed', true);
                    AddDependencies(InstalledApp."App ID", Item);
                end;
        end;
    end;

    local procedure AddDependencies(AppId: Guid; var Item: JsonObject)
    var
        InstalledApp: Record "NAV App Installed App";
        Info: ModuleInfo;
        Dependency: ModuleDependencyInfo;
        Dependencies: JsonArray;
        Dependents: JsonArray;
        Entry: JsonObject;
    begin
        if not NavApp.GetModuleInfo(AppId, Info) then begin
            NotAvailable('items.dependencies', 'ModuleInformationUnavailable');
            exit;
        end;
        foreach Dependency in Info.Dependencies() do begin
            Clear(Entry);
            Entry.Add('id', Format(Dependency.Id(), 0, 4));
            Entry.Add('name', Dependency.Name());
            Entry.Add('publisher', Dependency.Publisher());
            Dependencies.Add(Entry);
        end;
        if InstalledApp.FindSet() then
            repeat
                if NavApp.GetModuleInfo(InstalledApp."App ID", Info) then
                    foreach Dependency in Info.Dependencies() do
                        if Dependency.Id() = AppId then begin
                            Clear(Entry);
                            Entry.Add('id', Format(InstalledApp."App ID", 0, 4));
                            Entry.Add('name', InstalledApp.Name);
                            Dependents.Add(Entry);
                        end;
            until InstalledApp.Next() = 0;
        Item.Add('dependencies', Dependencies);
        Item.Add('dependents', Dependents);
    end;

    local procedure ReadSizes(var Items: JsonArray)
    begin
        Clear(Items);
        NotAvailable('items', 'NotExposedToCloudAL');
    end;

    local procedure ReadPlans(var Items: JsonArray)
    begin
        if not TryReadPlans(Items) then begin
            Clear(Items);
            NotAvailable('items', 'SourceReadFailed');
        end;
    end;

    [TryFunction]
    local procedure TryReadPlans(var Items: JsonArray)
    var
        Plans: Query Plan;
        UsersInPlans: Query "Users in Plans";
        Counts: Dictionary of [Guid, Integer];
        Item: JsonObject;
        UserCount: Integer;
        Seen: Integer;
    begin
        Seen := 0;
        UsersInPlans.Open();
        while UsersInPlans.Read() do begin
            UserCount := 0;
            if Counts.Get(UsersInPlans.Plan_ID, UserCount) then
                Counts.Set(UsersInPlans.Plan_ID, UserCount + 1)
            else
                Counts.Add(UsersInPlans.Plan_ID, 1);
        end;
        UsersInPlans.Close();
        if NameFilter <> '' then
            Plans.SetFilter(Plan_Name, NameFilter);
        Plans.Open();
        while Plans.Read() do begin
            if Seen >= Offset then
                if Items.Count() < PageSize then begin
                    Clear(Item);
                    Item.Add('id', Format(Plans.Plan_ID, 0, 4));
                    Item.Add('name', Plans.Plan_Name);
                    UserCount := 0;
                    if not Counts.Get(Plans.Plan_ID, UserCount) then
                        UserCount := 0;
                    Item.Add('userCount', UserCount);
                    Items.Add(Item);
                end else begin
                    HasMore := true;
                    break;
                end;
            Seen += 1;
        end;
        Plans.Close();
    end;

    local procedure ReadOperations(var Items: JsonArray)
    begin
        if not TryReadOperations(Items) then begin
            Clear(Items);
            NotAvailable('operations', 'SourceReadFailed');
        end;
    end;

    [TryFunction]
    local procedure TryReadOperations(var Items: JsonArray)
    var
        TempStatus: Record "Extension Deployment Status" temporary;
        Management: Codeunit "Extension Management";
        Item: JsonObject;
        Seen: Integer;
    begin
        Seen := 0;
        Management.GetAllExtensionDeploymentStatusEntries(TempStatus);
        if NameFilter <> '' then
            TempStatus.SetFilter(Description, NameFilter);
        if TempStatus.FindSet() then
            repeat
                if Seen >= Offset then
                    if Items.Count() < PageSize then begin
                        Clear(Item);
                        Item.Add('id', Format(TempStatus."Operation ID", 0, 4));
                        Item.Add('startedOn', TempStatus."Started On");
                        Item.Add('status', SelectStr(TempStatus.Status + 1, 'Unknown,InProgress,Failed,Completed,NotFound'));
                        Item.Add('operationType', SelectStr(TempStatus."Operation Type" + 1, 'DeployTarget,DeployPackage'));
                        Item.Add('description', TempStatus.Description);
                        Items.Add(Item);
                    end else begin
                        HasMore := true;
                        break;
                    end;
                Seen += 1;
            until TempStatus.Next() = 0;
    end;

    local procedure NotAvailable(Path: Text; Reason: Text)
    var
        Entry: JsonObject;
    begin
        Entry.Add('path', Path);
        Entry.Add('reason', Reason);
        Unavailable.Add(Entry);
    end;
}

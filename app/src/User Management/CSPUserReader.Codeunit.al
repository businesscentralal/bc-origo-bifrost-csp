namespace Origo.Bifrost.CSP;

using Origo.Bifrost;
using System.Environment;
using System.Environment.Configuration;
using System.Security.AccessControl;
using System.Security.User;
using System.Azure.Identity;
using System.Threading;

/// <summary>Permission-preserving local user reads. No identity provider is contacted.</summary>
codeunit 73741104 "CSP User Reader ori"
{
    Access = Internal;

    var
        InvalidTxt: Label 'A user query parameter is invalid.', Comment = 'is-IS=Færibreyta í notandafyrirspurn er ógild.';
        ExpectedTxt: Label 'Use the documented parameter names, JSON types and bounds.', Comment = 'is-IS=Notaðu skráð færibreytuheiti, JSON-gerðir og mörk.';
        ExpectedIntegerTxt: Label 'An integer from %1 to %2.', Comment = '%1 = lowest allowed value, %2 = highest allowed value. is-IS=Heiltala frá %1 til %2.';
        ExpectedBooleanTxt: Label 'A boolean, true or false.', Comment = 'is-IS=Rökgildi, true eða false.';
        ExpectedLengthTxt: Label 'Text of at most %1 characters.', Comment = '%1 = maximum number of characters. is-IS=Texti sem er mest %1 stafir.';
        NextTxt: Label 'Correct the parameter and repeat the read.', Comment = 'is-IS=Leiðréttu færibreytuna og endurtaktu lesturinn.';
        MissingUserTxt: Label 'Neither userName nor userSecurityId was sent. One of them is required.', Comment = 'is-IS=Hvorki userName né userSecurityId var sent. Annað þeirra er áskilið.';
        ExpectedUserTxt: Label 'userName (text of at most 50 characters) or userSecurityId (a GUID).', Comment = 'is-IS=userName (texti sem er mest 50 stafir) eða userSecurityId (GUID-auðkenni).';
        NextUserTxt: Label 'Send userName or userSecurityId and repeat the read.', Comment = 'is-IS=Sendu userName eða userSecurityId og endurtaktu lesturinn.';
        NotFoundTxt: Label 'No user matches the selector and the other filters sent.', Comment = 'is-IS=Enginn notandi passar við notandavalið og hinar síurnar sem voru sendar.';
        NextNotFoundTxt: Label 'Check the selector and the filters, for example with CSP.Users.List, and repeat the read.', Comment = 'is-IS=Athugaðu notandavalið og síurnar, til dæmis með CSP.Users.List, og endurtaktu lesturinn.';

    /// <summary>Dispatches one of the three approved reads after validating all input.</summary>
    procedure Execute(MessageType: Enum "Message Type ori"; var Argument: Record "Message Argument ori")
    var
        TargetUser: Record User;
        Company: Record Company;
        UserContract: Codeunit "CSP User Contract ori";
        Gate: Codeunit "CSP Gate ori";
        DeclaredParameters: JsonArray;
        Request: JsonObject;
        Result: JsonObject;
        Items: JsonArray;
        Missing: JsonArray;
        Entry: JsonObject;
        Search: Text;
        UserName: Text;
        FullName: Text;
        AuthEmail: Text;
        State: Text;
        LicenseType: Text;
        Plan: Text;
        CompanyFilter: Text;
        Cursor: Text;
        NextCursor: Text;
        CursorSid: Guid;
        PlanSid: Guid;
        UserSid: Guid;
        PageSize: Integer;
        Days: Integer;
        SuperFilter: Boolean;
        HasMore: Boolean;
        Match: Boolean;
        UserDormant: Boolean;
        Undecided: Boolean;
    begin
        Argument.AssertIsLicensed();
        Argument.AssertVersion1();
        if Gate.RefuseIfNotCsp(Argument) then
            exit;
        UserContract.GetParameters(MessageType, DeclaredParameters);
        if Gate.RefuseUnknownParameter(Argument, DeclaredParameters) then
            exit;
        Request := Argument.GetRequestJson();
        PageSize := 50;
        Days := 90;
        // One check per key: the first refused key is reported, in this fixed order.
        if not ReadText(Request, 'search', Search, 250, Argument) then
            exit;
        if not ReadText(Request, 'userName', UserName, 50, Argument) then
            exit;
        if not ReadText(Request, 'fullName', FullName, 80, Argument) then
            exit;
        if not ReadText(Request, 'authenticationEmail', AuthEmail, 250, Argument) then
            exit;
        if not ReadText(Request, 'state', State, 10, Argument) then
            exit;
        if not ReadText(Request, 'licenseType', LicenseType, 30, Argument) then
            exit;
        if not ReadText(Request, 'plan', Plan, 50, Argument) then
            exit;
        if not ReadText(Request, 'company', CompanyFilter, 30, Argument) then
            exit;
        if not ReadText(Request, 'cursor', Cursor, 36, Argument) then
            exit;
        if not ReadInteger(Request, 'top', PageSize, 1, 200, Argument) then
            exit;
        if not ReadInteger(Request, 'days', Days, 1, 36500, Argument) then
            exit;
        if not ReadBoolean(Request, 'isSuper', SuperFilter, Argument) then
            exit;
        if not (State in ['', 'Enabled', 'Disabled']) then begin
            Invalid('state', State, ExpectedTxt, Argument);
            exit;
        end;
        if (LicenseType <> '') and not ValidLicenseType(LicenseType) then begin
            Invalid('licenseType', LicenseType, ExpectedTxt, Argument);
            exit;
        end;
        if CompanyFilter <> '' then
            if not Company.ReadPermission() then
                AddMissing(Missing, 'company', 'PermissionDenied')
            else
                if not Company.Get(CompanyFilter) then begin
                    Invalid('company', CompanyFilter, ExpectedTxt, Argument);
                    exit;
                end;
        if Plan <> '' then
            if not Argument.TryReadSystemId(Request, 'plan', true, PlanSid) then
                exit;
        if Cursor <> '' then
            if not Argument.TryReadSystemId(Request, 'cursor', true, CursorSid) then
                exit;
        if Request.Contains('userSecurityId') then
            if not Argument.TryReadSystemId(Request, 'userSecurityId', true, UserSid) then
                exit;
        if MessageType = "Message Type ori"::"CSP.Users.Get" then
            if (UserName = '') and IsNullGuid(UserSid) then begin
                // A selector that was sent without a usable value is invalid; only absent selectors are missing.
                if Request.Contains('userName') or Request.Contains('userSecurityId') then
                    Invalid('userName', '', ExpectedTxt, Argument)
                else
                    Argument.RespondWithError("Bifrost Error Code ori"::MissingParameter, MissingUserTxt, 'userName', '', ExpectedUserTxt, NextUserTxt);
                exit;
            end;
        if not TargetUser.ReadPermission() then begin
            AddMissing(Missing, 'users', 'PermissionDenied');
            Undecided := true;
        end else begin
            TargetUser.ReadIsolation := IsolationLevel::ReadCommitted;
            TargetUser.SetCurrentKey("User Security ID");
            if UserName <> '' then
                TargetUser.SetRange("User Name", UserName);
            if not IsNullGuid(UserSid) then
                TargetUser.SetRange("User Security ID", UserSid);
            if Cursor <> '' then begin
                TargetUser.FilterGroup(2);
                TargetUser.SetFilter("User Security ID", '>%1', CursorSid);
                TargetUser.FilterGroup(0);
            end;
            if State = 'Enabled' then
                TargetUser.SetRange(State, TargetUser.State::Enabled);
            if State = 'Disabled' then
                TargetUser.SetRange(State, TargetUser.State::Disabled);
            if TargetUser.FindSet() then
                repeat
                    Match := MatchesText(TargetUser, Search, FullName, AuthEmail, LicenseType);
                    if MessageType = "Message Type ori"::"CSP.DormantUsers.Get" then
                        Match := Match and IsHuman(TargetUser);
                    if Match then begin
                        Clear(Entry);
                        ReadUser(TargetUser, Entry, Missing, MessageType <> "Message Type ori"::"CSP.Users.List", Days, UserDormant);
                        Match := MatchesOptional(TargetUser, Entry, Missing, CompanyFilter, Plan, Request.Contains('isSuper'), SuperFilter,
                            MessageType = "Message Type ori"::"CSP.Users.Get", Undecided);
                        if MessageType = "Message Type ori"::"CSP.DormantUsers.Get" then
                            Match := Match and UserDormant;
                        if Match then
                            if Items.Count() = PageSize then
                                HasMore := true
                            else begin
                                Items.Add(Entry);
                                NextCursor := Format(TargetUser."User Security ID", 0, 4);
                            end;
                    end;
                until (TargetUser.Next() = 0) or HasMore or ((MessageType = "Message Type ori"::"CSP.Users.Get") and (Items.Count() > 0));
        end;
        // An unrelated unavailable source never hides the refusal: only an unreadable User table or sent filter leaves the result open.
        if (MessageType = "Message Type ori"::"CSP.Users.Get") and (Items.Count() = 0) and not Undecided then begin
            Argument.RespondWithError("Bifrost Error Code ori"::RecordNotFound, NotFoundTxt, 'userName', '', ExpectedTxt, NextNotFoundTxt);
            exit;
        end;
        Result.Add('items', Items);
        Result.Add('count', Items.Count());
        Result.Add('partial', Missing.Count() > 0);
        Result.Add('notAvailable', Missing);
        Result.Add('hasMore', HasMore);
        if HasMore then
            Result.Add('nextCursor', NextCursor);
        Result.Add('observedAt', CurrentDateTime());
        Result.Add('company', CompanyName());
        if MessageType = "Message Type ori"::"CSP.DormantUsers.Get" then
            Result.Add('days', Days);
        Argument.SetResponseJson(Result);
    end;

    local procedure ReadUser(TargetUser: Record User; var Entry: JsonObject; var Missing: JsonArray; Detail: Boolean; Days: Integer; var Dormant: Boolean)
    var
        Plans: JsonArray;
        LastLogin: DateTime;
    begin
        Entry.Add('userSecurityId', Format(TargetUser."User Security ID", 0, 4));
        Entry.Add('userName', TargetUser."User Name");
        Entry.Add('fullName', TargetUser."Full Name");
        Entry.Add('contactEmail', TargetUser."Contact Email");
        Entry.Add('authenticationEmail', TargetUser."Authentication Email");
        if TargetUser.State = TargetUser.State::Enabled then
            Entry.Add('state', 'Enabled')
        else
            Entry.Add('state', 'Disabled');
        Entry.Add('licenseType', LicenseName(TargetUser));
        Entry.Add('serviceOrSystem', not IsHuman(TargetUser));
        ReadAssignments(TargetUser, Entry, Missing);
        if not TryReadPlans(TargetUser."User Security ID", Plans) then
            AddMissing(Missing, 'plans', 'SourceReadFailed');
        Entry.Add('plans', Plans);
        AddMissing(Missing, 'planNamesAndOtherPlans', 'NotExposedToCloudAL');
        Dormant := false;
        if not Detail then
            exit;
        ReadSettings(TargetUser, Entry, Missing);
        ReadActivity(TargetUser, Entry, Missing);
        // Same per-company login source as CSP.SuperUsers.Get (issue 72): the previous recorded sign-in.
        if ReadLastLogin(TargetUser."User Security ID", LastLogin) then begin
            if LastLogin <> 0DT then
                Entry.Add('lastLoginDateTime', LastLogin);
            Entry.Add('loginHistoryKnown', true);
            Dormant := IsDormant(LastLogin, Days);
        end else begin
            // An unreadable login date is never evidence of dormancy.
            AddMissing(Missing, 'lastLogin', 'SourceReadFailed');
            Entry.Add('loginHistoryKnown', false);
        end;
        AddMissing(Missing, 'securityGroups', 'ExternalLookupExcluded');
        Entry.Add('licenseCostHint', 'ReviewAssignedPlansNoPriceEstimate');
    end;

    /// <summary>Reads the per-company previous sign-in shared by CSP.SuperUsers.Get and CSP.DormantUsers.Get. 0DT = no previous recorded sign-in. Inserts no settings rows.</summary>
    [TryFunction]
    procedure ReadLastLogin(UserSid: Guid; var LastLogin: DateTime)
    var
        LoginTracker: Codeunit "User Login Time Tracker";
    begin
        LastLogin := 0DT;
        if not LoginTracker.IsFirstLogin(UserSid) then
            LastLogin := LoginTracker.GetPenultimateLoginDateTime(UserSid);
        OnAfterReadLastLogin(UserSid, LastLogin);
    end;

    /// <returns>True when no previous sign-in is recorded or it is older than the threshold.</returns>
    procedure IsDormant(LastLogin: DateTime; Days: Integer): Boolean
    begin
        if LastLogin = 0DT then
            exit(true);
        exit(LastLogin < CurrentDateTime() - Days * 86400000L);
    end;

    [InternalEvent(false)]
    local procedure OnAfterReadLastLogin(UserSid: Guid; var LastLogin: DateTime)
    begin
    end;

    local procedure ReadAssignments(TargetUser: Record User; var Entry: JsonObject; var Missing: JsonArray)
    var
        AccessControl: Record "Access Control";
        Assignments: JsonArray;
        Assignment: JsonObject;
        Super: Boolean;
    begin
        if not AccessControl.ReadPermission() then begin
            AddMissing(Missing, 'permissionSets', 'PermissionDenied');
            exit;
        end;
        AccessControl.ReadIsolation := IsolationLevel::ReadCommitted;
        AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
        if AccessControl.FindSet() then
            repeat
                Clear(Assignment);
                Assignment.Add('roleId', AccessControl."Role ID");
                Assignment.Add('company', AccessControl."Company Name");
                Assignment.Add('appId', Format(AccessControl."App ID", 0, 4));
                Assignment.Add('scope', Format(AccessControl.Scope, 0, 9));
                Assignments.Add(Assignment);
                if (AccessControl."Role ID" = 'SUPER') and (AccessControl."Company Name" = '') and (AccessControl.Scope = AccessControl.Scope::System) then
                    Super := true;
            until AccessControl.Next() = 0;
        Entry.Add('permissionSets', Assignments);
        Entry.Add('isSuper', Super);
    end;

    [TryFunction]
    local procedure TryReadPlans(UserSid: Guid; var Plans: JsonArray)
    var
        AzureADPlan: Codeunit "Azure AD Plan";
        PlanIds: Codeunit "Plan Ids";
        Candidates: List of [Guid];
        PlanId: Guid;
    begin
        // Public Cloud APIs check local User Plan assignments; no refresh or identity-provider calls.
        Candidates.Add(PlanIds.GetEssentialPlanId());
        Candidates.Add(PlanIds.GetPremiumPlanId());
        Candidates.Add(PlanIds.GetTeamMemberPlanId());
        Candidates.Add(PlanIds.GetDevicePlanId());
        Candidates.Add(PlanIds.GetExternalAccountantPlanId());
        Candidates.Add(PlanIds.GetDelegatedAdminPlanId());
        Candidates.Add(PlanIds.GetBCAdminPlanId());
        Candidates.Add(PlanIds.GetGlobalAdminPlanId());
        Candidates.Add(PlanIds.GetMicrosoft365PlanId());
        foreach PlanId in Candidates do
            if AzureADPlan.IsPlanAssignedToUser(PlanId, UserSid) then
                Plans.Add(Format(PlanId, 0, 4));
    end;

    [TryFunction]
    local procedure TryMatchPlan(UserSid: Guid; PlanId: Guid; var Matches: Boolean)
    var
        AzureADPlan: Codeunit "Azure AD Plan";
    begin
        Matches := AzureADPlan.IsPlanAssignedToUser(PlanId, UserSid);
        OnAfterMatchPlan(UserSid, PlanId, Matches);
    end;

    [InternalEvent(false)]
    local procedure OnAfterMatchPlan(UserSid: Guid; PlanId: Guid; var Matches: Boolean)
    begin
    end;

    local procedure ReadSettings(TargetUser: Record User; var Entry: JsonObject; var Missing: JsonArray)
    var
        Personalization: Record "User Personalization";
        Settings: JsonObject;
    begin
        if not Personalization.ReadPermission() then begin
            AddMissing(Missing, 'settings', 'PermissionDenied');
            exit;
        end;
        if Personalization.Get(TargetUser."User Security ID") then begin
            Settings.Add('languageId', Personalization."Language ID");
            Settings.Add('localeId', Personalization."Locale ID");
            Settings.Add('timeZone', Personalization."Time Zone");
            Settings.Add('profileId', Personalization."Profile ID");
            Settings.Add('profileAppId', Format(Personalization."App ID", 0, 4));
            Settings.Add('company', Personalization.Company);
        end;
        Entry.Add('settings', Settings);
    end;

    local procedure ReadActivity(TargetUser: Record User; var Entry: JsonObject; var Missing: JsonArray)
    var
        ActiveSession: Record "Active Session";
        UserSetup: Record "User Setup";
        Approval: JsonObject;
    begin
        if ActiveSession.ReadPermission() then begin
            ActiveSession.SetRange("User SID", TargetUser."User Security ID");
            Entry.Add('currentSessionsCount', ActiveSession.Count());
        end else
            AddMissing(Missing, 'currentSessionsCount', 'PermissionDenied');
        if UserSetup.ReadPermission() then begin
            if UserSetup.Get(TargetUser."User Name") then begin
                Approval.Add('approverId', UserSetup."Approver ID");
                Approval.Add('substitute', UserSetup.Substitute);
                Approval.Add('approvalAdministrator', UserSetup."Approval Administrator");
            end;
            Entry.Add('approvalSetup', Approval);
        end else
            AddMissing(Missing, 'approvalSetup', 'PermissionDenied');
    end;

    /// <summary>Checks the isSuper, company and plan filters that were sent.</summary>
    /// <param name="EvaluateAll">True: check every filter, so that one definite mismatch wins over an unreadable source. False: stop at the first filter that does not match or cannot be read.</param>
    /// <param name="Undecided">True when a filter could not be read and no checked filter definitely mismatches.</param>
    /// <returns>True when every sent filter was read and matches.</returns>
    local procedure MatchesOptional(TargetUser: Record User; Entry: JsonObject; var Missing: JsonArray; CompanyFilter: Text; PlanFilter: Text; HasSuper: Boolean; SuperFilter: Boolean; EvaluateAll: Boolean; var Undecided: Boolean): Boolean
    var
        AccessControl: Record "Access Control";
        Token: JsonToken;
        PlanId: Guid;
        PlanFound: Boolean;
        Unreadable: Boolean;
    begin
        Undecided := false;
        if HasSuper then
            if Entry.Get('isSuper', Token) then begin
                if Token.AsValue().AsBoolean() <> SuperFilter then
                    exit(false);
            end else
                // ReadAssignments has already listed permissionSets as unavailable.
                Unreadable := true;
        if (CompanyFilter <> '') and (EvaluateAll or not Unreadable) then
            if AccessControl.ReadPermission() then begin
                AccessControl.ReadIsolation := IsolationLevel::ReadCommitted;
                AccessControl.SetRange("User Security ID", TargetUser."User Security ID");
                AccessControl.SetFilter("Company Name", '%1|%2', '', CompanyFilter);
                if AccessControl.IsEmpty() then
                    exit(false);
            end else begin
                AddMissing(Missing, 'company', 'PermissionDenied');
                Unreadable := true;
            end;
        if (PlanFilter <> '') and (EvaluateAll or not Unreadable) then begin
            Evaluate(PlanId, PlanFilter);
            if TryMatchPlan(TargetUser."User Security ID", PlanId, PlanFound) then begin
                if not PlanFound then
                    exit(false);
            end else begin
                AddMissing(Missing, 'planFilter', 'SourceReadFailed');
                Unreadable := true;
            end;
        end;
        Undecided := Unreadable;
        exit(not Unreadable);
    end;

    local procedure MatchesText(TargetUser: Record User; Search: Text; FullName: Text; AuthEmail: Text; LicenseType: Text): Boolean
    begin
        if (Search <> '') and not (LowerCase(TargetUser."User Name").Contains(LowerCase(Search)) or
            LowerCase(TargetUser."Full Name").Contains(LowerCase(Search)) or LowerCase(TargetUser."Authentication Email").Contains(LowerCase(Search))) then
            exit(false);
        if (FullName <> '') and not LowerCase(TargetUser."Full Name").Contains(LowerCase(FullName)) then
            exit(false);
        if (AuthEmail <> '') and (LowerCase(TargetUser."Authentication Email") <> LowerCase(AuthEmail)) then
            exit(false);
        exit((LicenseType = '') or (LicenseType = LicenseName(TargetUser)));
    end;

    local procedure IsHuman(TargetUser: Record User): Boolean
    begin
        exit((TargetUser."User Name" <> '') and (TargetUser."User Name" <> 'SYSTEM') and
            (StrPos(TargetUser."User Name", 'NT AUTHORITY\') <> 1) and
            (TargetUser."License Type" in [TargetUser."License Type"::"Full User", TargetUser."License Type"::"Limited User",
                TargetUser."License Type"::"External User", TargetUser."License Type"::"External Administrator", TargetUser."License Type"::"External Accountant"]));
    end;

    local procedure LicenseName(TargetUser: Record User): Text
    var
        Names: List of [Text];
    begin
        Names := 'Full User,Limited User,Device Only User,Windows Group,External User,External Administrator,External Accountant,Application,AAD Group,Agent'.Split(',');
        if (TargetUser."License Type" < 0) or (TargetUser."License Type" >= Names.Count()) then
            exit('Unknown');
        exit(Names.Get(TargetUser."License Type" + 1));
    end;

    local procedure ValidLicenseType(Value: Text): Boolean
    begin
        exit('Full User,Limited User,Device Only User,Windows Group,External User,External Administrator,External Accountant,Application,AAD Group,Agent'.Split(',').Contains(Value));
    end;

    local procedure ReadText(Request: JsonObject; KeyName: Text; var Value: Text; MaxLength: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
    begin
        if not Request.Get(KeyName, Token) then
            exit(true);
        if IsJsonString(Token) then begin
            Value := Token.AsValue().AsText();
            if StrLen(Value) <= MaxLength then
                exit(true);
        end;
        Invalid(KeyName, ReceivedText(Token), StrSubstNo(ExpectedLengthTxt, Format(MaxLength, 0, 9)), Argument);
        exit(false);
    end;

    local procedure ReadInteger(Request: JsonObject; KeyName: Text; var Value: Integer; Minimum: Integer; Maximum: Integer; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Encoded: Text;
    begin
        if not Request.Get(KeyName, Token) then
            exit(true);
        Token.WriteTo(Encoded);
        if Evaluate(Value, Encoded, 9) then
            if (Value >= Minimum) and (Value <= Maximum) then
                exit(true);
        Invalid(KeyName, ReceivedText(Token), StrSubstNo(ExpectedIntegerTxt, Format(Minimum, 0, 9), Format(Maximum, 0, 9)), Argument);
        exit(false);
    end;

    local procedure ReadBoolean(Request: JsonObject; KeyName: Text; var Value: Boolean; var Argument: Record "Message Argument ori"): Boolean
    var
        Token: JsonToken;
        Encoded: Text;
    begin
        if not Request.Get(KeyName, Token) then
            exit(true);
        Token.WriteTo(Encoded);
        if not (Encoded in ['true', 'false']) then begin
            Invalid(KeyName, ReceivedText(Token), ExpectedBooleanTxt, Argument);
            exit(false);
        end;
        Value := Encoded = 'true';
        exit(true);
    end;

    local procedure IsJsonString(Token: JsonToken): Boolean
    var
        Encoded: Text;
    begin
        if not Token.IsValue() then
            exit(false);
        Token.WriteTo(Encoded);
        exit(Encoded.StartsWith('"'));
    end;

    local procedure ReceivedText(Token: JsonToken) Received: Text
    begin
        // A JSON string is reported without its quotes; every other value is reported as its JSON text.
        if IsJsonString(Token) then
            exit(Token.AsValue().AsText());
        Token.WriteTo(Received);
    end;

    local procedure AddMissing(var Missing: JsonArray; SourceArea: Text; Reason: Text)
    var
        Entry: JsonObject;
        Existing: JsonToken;
        AreaToken: JsonToken;
    begin
        foreach Existing in Missing do begin
            Existing.AsObject().Get('area', AreaToken);
            if AreaToken.AsValue().AsText() = SourceArea then
                exit;
        end;
        Entry.Add('area', SourceArea);
        Entry.Add('reason', Reason);
        Missing.Add(Entry);
    end;

    local procedure Invalid(KeyName: Text; Received: Text; Expected: Text; var Argument: Record "Message Argument ori")
    begin
        Argument.RespondWithError("Bifrost Error Code ori"::InvalidParameter, InvalidTxt, KeyName, Received, Expected, NextTxt);
    end;
}

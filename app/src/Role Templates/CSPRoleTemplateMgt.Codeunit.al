namespace Origo.Bifrost.CSP;

/// <summary>
/// Turns a role template and a list of users into the steps of one UserBulk change request: one AccessControl Add per
/// user and permission set. A step that is not valid when the request is confirmed (for example the user already has
/// the set) is skipped and recorded as failed; the other steps are applied.
/// </summary>
codeunit 73741158 "CSP Role Template Mgt ori"
{
    Access = Internal;
    Permissions = tabledata "CSP Role Template ori" = r,
                  tabledata "CSP Role Template Line ori" = r;

    var
        NoTemplateErr: Label 'The role template %1 does not exist.', Comment = '%1 = template code, is-IS=Hlutverkasniðmátið %1 er ekki til.';
        NoLinesErr: Label 'The role template %1 has no permission sets.', Comment = '%1 = template code, is-IS=Hlutverkasniðmátið %1 hefur engar heimildasamstæður.';
        NoUsersErr: Label 'The payload must contain userSecurityIds with 1 to %1 users.', Comment = '%1 = the maximum number of users, is-IS=Gögnin verða að innihalda userSecurityIds með 1 til %1 notendum.';
        TooManyErr: Label 'The template and users make %1 steps; at most %2 are allowed in one request.', Comment = '%1 = the number of steps, %2 = the maximum, is-IS=Sniðmátið og notendurnir mynda %1 skref; í mesta lagi %2 eru leyfð í einni beiðni.';
        SuperTok: Label 'SUPER', Locked = true;
        SecurityTok: Label 'SECURITY', Locked = true;

    /// <summary>Builds the UserBulk payload for a template applied to users.</summary>
    /// <param name="TemplateCode">The role template.</param>
    /// <param name="UserSids">The user security ids as a JSON array of texts.</param>
    /// <returns>The payload with the steps array.</returns>
    procedure BuildBulkPayload(TemplateCode: Text; UserSids: JsonArray) Result: JsonObject
    var
        RoleTemplateLine: Record "CSP Role Template Line ori";
        Steps: JsonArray;
        Step: JsonObject;
        StepPayload: JsonObject;
        UserToken: JsonToken;
        Index: Integer;
    begin
        FilterLines(RoleTemplateLine, TemplateCode);
        if (UserSids.Count() < 1) or (UserSids.Count() > MaxSteps()) then
            Error(NoUsersErr, MaxSteps());
        if UserSids.Count() * RoleTemplateLine.Count() > MaxSteps() then
            Error(TooManyErr, UserSids.Count() * RoleTemplateLine.Count(), MaxSteps());
        for Index := 0 to UserSids.Count() - 1 do begin
            UserSids.Get(Index, UserToken);
            RoleTemplateLine.FindSet();
            repeat
                Clear(StepPayload);
                Clear(Step);
                StepPayload.Add('action', 'Add');
                StepPayload.Add('userSecurityId', UserToken.AsValue().AsText());
                StepPayload.Add('roleId', RoleTemplateLine."Role ID");
                if not IsNullGuid(RoleTemplateLine."App ID") then
                    StepPayload.Add('appId', Format(RoleTemplateLine."App ID", 0, 4));
                StepPayload.Add('scope', Format(RoleTemplateLine.Scope, 0, 9));
                if RoleTemplateLine."Company Name" <> '' then
                    StepPayload.Add('companyName', RoleTemplateLine."Company Name");
                Step.Add('changeType', 'AccessControl');
                Step.Add('payload', StepPayload);
                Steps.Add(Step);
            until RoleTemplateLine.Next() = 0;
        end;
        Result.Add('steps', Steps);
        Result.Add('roleTemplate', TemplateCode);
        Result.Add('roleTemplateVersion', GetVersion(TemplateCode));
    end;

    /// <summary>True when the template assigns SUPER or SECURITY.</summary>
    /// <param name="TemplateCode">The role template.</param>
    /// <returns>True when a second person must confirm.</returns>
    procedure GrantsPrivileged(TemplateCode: Text): Boolean
    var
        RoleTemplateLine: Record "CSP Role Template Line ori";
    begin
        RoleTemplateLine.SetRange("Template Code", CopyStr(TemplateCode, 1, MaxStrLen(RoleTemplateLine."Template Code")));
        RoleTemplateLine.SetFilter("Role ID", '%1|%2', SuperTok, SecurityTok);
        exit(not RoleTemplateLine.IsEmpty());
    end;

    local procedure FilterLines(var RoleTemplateLine: Record "CSP Role Template Line ori"; TemplateCode: Text)
    var
        RoleTemplate: Record "CSP Role Template ori";
    begin
        if (StrLen(TemplateCode) > MaxStrLen(RoleTemplate.Code)) or not RoleTemplate.Get(CopyStr(TemplateCode, 1, MaxStrLen(RoleTemplate.Code))) then
            Error(NoTemplateErr, TemplateCode);
        RoleTemplateLine.SetRange("Template Code", RoleTemplate.Code);
        if RoleTemplateLine.IsEmpty() then
            Error(NoLinesErr, TemplateCode);
    end;

    local procedure GetVersion(TemplateCode: Text): Integer
    var
        RoleTemplate: Record "CSP Role Template ori";
    begin
        RoleTemplate.Get(CopyStr(TemplateCode, 1, MaxStrLen(RoleTemplate.Code)));
        exit(RoleTemplate.Version);
    end;

    local procedure MaxSteps(): Integer
    begin
        exit(50);
    end;
}

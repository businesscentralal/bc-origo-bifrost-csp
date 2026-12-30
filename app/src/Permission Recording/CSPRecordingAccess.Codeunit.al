namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;

/// <summary>
/// Tells whether a user has the rights that BIFROST CSPRec ori gives, and names that permission set when they are missing.
/// The rights are read as effective rights, so it does not matter which permission set or security group they come from.
/// </summary>
codeunit 73741193 "CSP Recording Access ori"
{
    Access = Internal;
    // The requested user may lack every right to this app except the page.
    InherentPermissions = X;
    InherentEntitlements = X;
    Permissions = tabledata "CSP Recording ori" = r;

    var
        RoleIdTok: Label 'BIFROST CSPRec ori', Locked = true;
        MissingMsg: Label 'The user cannot record in the company %1 because one or more of the rights in the permission set %2 are missing.', Comment = '%1 = company name, %2 = permission set ID||is-IS=Notandinn getur ekki tekið upp í fyrirtækinu %1 vegna þess að eina eða fleiri af heimildunum í heimildasamstæðunni %2 vantar.';
        MissingNextStepTxt: Label 'Add the permission set with CSP.AccessControl.Prepare: action Add, the same user, companyName "%2", roleId %1 and scope System.', Comment = '%1 = permission set ID, %2 = company name||is-IS=Bættu heimildasamstæðunni við með CSP.AccessControl.Prepare: action Add, sami notandi, companyName „%2“, roleId %1 og scope System.';
        NotCheckedMsg: Label 'It was not possible to check whether the user has the rights to record in the company "%1".', Comment = '%1 = company name||is-IS=Ekki var hægt að athuga hvort notandinn hafi heimildir til að taka upp í fyrirtækinu „%1“.';
        NotCheckedNextStepTxt: Label 'Make sure that the user has the permission set %1 in the company. If it is missing, add it with CSP.AccessControl.Prepare: action Add, the same user, companyName "%2", roleId %1 and scope System.', Comment = '%1 = permission set ID, %2 = company name||is-IS=Gakktu úr skugga um að notandinn hafi heimildasamstæðuna %1 í fyrirtækinu. Ef hana vantar skaltu bæta henni við með CSP.AccessControl.Prepare: action Add, sami notandi, companyName „%2“, roleId %1 og scope System.';
        LicenceMsg: Label 'The user cannot record in the company %1 because the licence of the user limits the rights that the permission sets give.', Comment = '%1 = company name||is-IS=Notandinn getur ekki tekið upp í fyrirtækinu %1 vegna þess að leyfi notandans takmarkar heimildirnar sem heimildasamstæðurnar veita.';
        LicenceNextStepTxt: Label 'Check the licence of the user. It must allow the user to open the page CSP Permission Recording.', Comment = 'is-IS=Athugaðu leyfi notandans. Það þarf að heimila notandanum að opna síðuna CSP heimildaupptaka.';
        OwnerRightsErr: Label 'You cannot record this task yet. In the company %2 you need the permission set %1. Ask your administrator to add it.', Comment = '%1 = permission set ID, %2 = company name||is-IS=Þú getur ekki tekið upp þetta verkefni enn. Í fyrirtækinu %2 þarftu heimildasamstæðuna %1. Biddu kerfisstjóra um að bæta henni við.';

    /// <summary>Checks the rights of the requested user before a recording is created. Never fails: when the rights cannot be read, the warning says so.</summary>
    /// <param name="UserSid">The user who is to record.</param>
    /// <param name="RequestedCompany">The company of the recording.</param>
    /// <param name="ParameterName">The parameter that named the user in the request.</param>
    /// <returns>The warnings; empty when the user can record.</returns>
    internal procedure CheckUser(UserSid: Guid; RequestedCompany: Text[30]; ParameterName: Text): JsonArray
    var
        RightsMissing: Boolean;
        LicenceLimited: Boolean;
    begin
        if not TryReadGaps(UserSid, RequestedCompany, RightsMissing, LicenceLimited) then
            exit(NotCheckedWarning(RequestedCompany, ParameterName));
        exit(GapWarnings(RightsMissing, LicenceLimited, RequestedCompany, ParameterName));
    end;

    /// <summary>One warning for missing rights and one for a licence that limits assigned rights.</summary>
    internal procedure GapWarnings(RightsMissing: Boolean; LicenceLimited: Boolean; RequestedCompany: Text[30]; ParameterName: Text) Warnings: JsonArray
    begin
        if RightsMissing then
            AddWarning(Warnings, 'RecordingPermissionMissing', StrSubstNo(MissingMsg, RequestedCompany, RoleIdTok), ParameterName, StrSubstNo(MissingNextStepTxt, RoleIdTok, RequestedCompany));
        if LicenceLimited then
            AddWarning(Warnings, 'RecordingLicenceLimited', StrSubstNo(LicenceMsg, RequestedCompany), ParameterName, LicenceNextStepTxt);
    end;

    /// <summary>Compares one needed right with the effective right and with the strongest right that the assigned sets give. Values: 0 None, 1 Yes, 2 Indirect.</summary>
    internal procedure CompareRight(NeededRight: Integer; EffectiveRight: Integer; AssignedRight: Integer; var RightsMissing: Boolean; var LicenceLimited: Boolean)
    begin
        if Covers(EffectiveRight, NeededRight) then
            exit;
        if Covers(AssignedRight, NeededRight) then
            LicenceLimited := true
        else
            RightsMissing := true;
    end;

    /// <summary>The rights in BIFROST CSPRec ori. A test compares this list with the permission set.</summary>
    /// <param name="TempNeeded">Receives one row for each object.</param>
    internal procedure NeededRights(var TempNeeded: Record "Tenant Permission" temporary)
    begin
        TempNeeded.Reset();
        TempNeeded.DeleteAll();
        AddTableData(TempNeeded, Database::"CSP Recording ori", 2, 2);
        AddTableData(TempNeeded, Database::"CSP Recording Entry ori", 2, 0);
        AddTableData(TempNeeded, Database::"Tenant Permission Set", 0, 0);
        AddTableData(TempNeeded, Database::"Tenant Permission", 0, 0);
        AddTableData(TempNeeded, Database::"Access Control", 0, 0);
        AddTableData(TempNeeded, Database::User, 0, 0);
        AddExecute(TempNeeded, TempNeeded."Object Type"::Table, Database::"CSP Recording ori");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Table, Database::"CSP Recording Entry ori");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Codeunit, Codeunit::"CSP Recording Mgt ori");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Codeunit, Codeunit::"CSP Gate Session ori");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Codeunit, Codeunit::"CSP Recorder Session ori");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Codeunit, Codeunit::"CSP Recorder Events ori");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Codeunit, Codeunit::"Log Activity Permissions");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Page, Page::"CSP Recording ori");
        AddExecute(TempNeeded, TempNeeded."Object Type"::Page, Page::"CSP Recording Entries ori");
    end;

    /// <summary>
    /// Refuses with the name of the permission set when the signed-in user is the owner of the recording.
    /// For another user's recording, and for one that does not exist, nothing happens and the caller goes on to the usual error.
    /// </summary>
    internal procedure RefuseOwnerWithoutRights(RecordingId: Guid)
    begin
        if IsOwner(RecordingId) then
            Error(OwnerRightsErr, RoleIdTok, CompanyName());
    end;

    /// <summary>Refuses with the name of the permission set when a right is missing. When the rights cannot be read, the usual error follows.</summary>
    internal procedure AssertCanRecord(UserSid: Guid)
    var
        RightsMissing: Boolean;
        LicenceLimited: Boolean;
    begin
        if TryReadGaps(UserSid, CopyStr(CompanyName(), 1, 30), RightsMissing, LicenceLimited) then
            if RightsMissing then
                Error(OwnerRightsErr, RoleIdTok, CompanyName());
    end;

    /// <summary>Tells only whether the signed-in user is the owner of the recording, also for a user without rights to the table.</summary>
    /// <param name="RecordingId">The recording.</param>
    /// <returns>False for another user's recording and for one that does not exist.</returns>
    [InherentPermissions(PermissionObjectType::TableData, Database::"CSP Recording ori", 'r')]
    internal procedure IsOwner(RecordingId: Guid): Boolean
    var
        Recording: Record "CSP Recording ori";
    begin
        if IsNullGuid(RecordingId) then
            exit(false);
        Recording.SetRange(Id, RecordingId);
        Recording.SetRange("User Security ID", UserSecurityId());
        exit(not Recording.IsEmpty());
    end;

    [TryFunction]
    local procedure TryReadGaps(UserSid: Guid; RequestedCompany: Text[30]; var RightsMissing: Boolean; var LicenceLimited: Boolean)
    var
        TempNeeded: Record "Tenant Permission" temporary;
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        Helper: Codeunit "CSP Perm Read Helper ori";
        Needed: array[5] of Integer;
        Effective: array[5] of Integer;
        Assigned: array[5] of Integer;
        Index: Integer;
    begin
        EffectivePermissionsMgt.DisallowViewingEffectivePermissionsForNonAdminUsers(UserSid);
        NeededRights(TempNeeded);
        TempNeeded.FindSet();
        repeat
            RightsOf(TempNeeded, Needed);
            Clear(Effective);
            Helper.EffectiveRights(UserSid, RequestedCompany, TempNeeded."Object Type", TempNeeded."Object ID", Effective);
            if not CoversAll(Effective, Needed) then begin
                AssignedRights(UserSid, RequestedCompany, TempNeeded."Object Type", TempNeeded."Object ID", Assigned);
                for Index := 1 to 5 do
                    CompareRight(Needed[Index], Effective[Index], Assigned[Index], RightsMissing, LicenceLimited);
            end;
        until TempNeeded.Next() = 0;
    end;

    /// <summary>The strongest rights that the user's permission sets and security groups give, before the licence limits them.</summary>
    local procedure AssignedRights(UserSid: Guid; RequestedCompany: Text[50]; ObjectType: Integer; ObjectId: Integer; var Assigned: array[5] of Integer)
    var
        TempBuffer: Record "Permission Buffer" temporary;
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
    begin
        Clear(Assigned);
        EffectivePermissionsMgt.PopulatePermissionBuffer(TempBuffer, UserSid, RequestedCompany, ObjectType, ObjectId);
        TempBuffer.SetFilter(Source, '%1|%2', TempBuffer.Source::Normal, TempBuffer.Source::"Security Group");
        if TempBuffer.FindSet() then
            repeat
                KeepStronger(Assigned[1], TempBuffer."Read Permission");
                KeepStronger(Assigned[2], TempBuffer."Insert Permission");
                KeepStronger(Assigned[3], TempBuffer."Modify Permission");
                KeepStronger(Assigned[4], TempBuffer."Delete Permission");
                KeepStronger(Assigned[5], TempBuffer."Execute Permission");
            until TempBuffer.Next() = 0;
    end;

    local procedure KeepStronger(var Strongest: Integer; Right: Integer)
    begin
        if not Covers(Strongest, Right) then
            Strongest := Right;
    end;

    local procedure CoversAll(Effective: array[5] of Integer; Needed: array[5] of Integer): Boolean
    var
        Index: Integer;
    begin
        for Index := 1 to 5 do
            if not Covers(Effective[Index], Needed[Index]) then
                exit(false);
        exit(true);
    end;

    // 0 None, 1 Yes, 2 Indirect. Yes covers Indirect.
    local procedure Covers(Right: Integer; NeededRight: Integer): Boolean
    begin
        exit((NeededRight = 0) or (Right = 1) or (Right = NeededRight));
    end;

    local procedure RightsOf(TempNeeded: Record "Tenant Permission" temporary; var Rights: array[5] of Integer)
    begin
        Rights[1] := TempNeeded."Read Permission";
        Rights[2] := TempNeeded."Insert Permission";
        Rights[3] := TempNeeded."Modify Permission";
        Rights[4] := TempNeeded."Delete Permission";
        Rights[5] := TempNeeded."Execute Permission";
    end;

    local procedure AddTableData(var TempNeeded: Record "Tenant Permission" temporary; TableId: Integer; InsertRight: Integer; ModifyRight: Integer)
    begin
        TempNeeded.Init();
        TempNeeded."Object Type" := TempNeeded."Object Type"::"Table Data";
        TempNeeded."Object ID" := TableId;
        TempNeeded."Read Permission" := TempNeeded."Read Permission"::Indirect;
        TempNeeded."Insert Permission" := InsertRight;
        TempNeeded."Modify Permission" := ModifyRight;
        TempNeeded."Execute Permission" := TempNeeded."Execute Permission"::" ";
        TempNeeded."Delete Permission" := TempNeeded."Delete Permission"::" ";
        TempNeeded.Insert();
    end;

    local procedure AddExecute(var TempNeeded: Record "Tenant Permission" temporary; ObjectType: Integer; ObjectId: Integer)
    begin
        TempNeeded.Init();
        TempNeeded."Object Type" := ObjectType;
        TempNeeded."Object ID" := ObjectId;
        TempNeeded."Read Permission" := TempNeeded."Read Permission"::" ";
        TempNeeded."Insert Permission" := TempNeeded."Insert Permission"::" ";
        TempNeeded."Modify Permission" := TempNeeded."Modify Permission"::" ";
        TempNeeded."Delete Permission" := TempNeeded."Delete Permission"::" ";
        TempNeeded."Execute Permission" := TempNeeded."Execute Permission"::Yes;
        TempNeeded.Insert();
    end;

    local procedure NotCheckedWarning(RequestedCompany: Text[30]; ParameterName: Text) Warnings: JsonArray
    begin
        AddWarning(Warnings, 'RecordingPermissionNotChecked', StrSubstNo(NotCheckedMsg, RequestedCompany), ParameterName, StrSubstNo(NotCheckedNextStepTxt, RoleIdTok, RequestedCompany));
    end;

    // The fields of a Foundation warning. Code and parameter are the same in all languages.
    local procedure AddWarning(var Warnings: JsonArray; WarningCode: Text; MessageText: Text; ParameterName: Text; NextStep: Text)
    var
        Warning: JsonObject;
    begin
        Warning.Add('code', WarningCode);
        Warning.Add('message', MessageText);
        Warning.Add('parameter', ParameterName);
        Warning.Add('nextStep', NextStep);
        Warnings.Add(Warning);
    end;
}

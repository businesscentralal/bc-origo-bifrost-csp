namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;
using System.Threading;

/// <summary>
/// Shared logic of the job queue change types: reads the entry ids of a payload, fingerprints the entries, flags
/// system-critical jobs and checks the effective permissions of a new job owner.
/// </summary>
codeunit 73741105 "CSP JobQ Helper ori"
{
    Access = Public;

    var
        Helper: Codeunit "CSP User Helper ori";
        MissingIdsErr: Label 'The payload must contain entryId or entryIds (1 to 50 job queue entry ids).', Comment = 'is-IS=Gögnin verða að innihalda entryId eða entryIds (1 til 50 auðkenni verkraðarfærslna).';
        BadIdErr: Label '%1 is not a valid job queue entry id.', Comment = '%1 = the value, is-IS=%1 er ekki gilt auðkenni verkraðarfærslu.';
        NoEntryErr: Label 'Job queue entry %1 does not exist.', Comment = '%1 = the id, is-IS=Verkraðarfærsla %1 er ekki til.';
        TooManyErr: Label 'A request can change at most 50 job queue entries.', Comment = 'is-IS=Beiðni getur breytt í mesta lagi 50 verkraðarfærslum.';
        DuplicateErr: Label 'Job queue entry %1 is listed more than once.', Comment = '%1 = the id, is-IS=Verkraðarfærsla %1 er oftar en einu sinni á listanum.';
        NoPermissionErr: Label 'You need permission to modify job queue entries.', Comment = 'is-IS=Þú þarft heimild til að breyta verkraðarfærslum.';
        FingerprintTok: Label '%1:%2:%3:%4:%5:%6:%7;', Locked = true;
        EntryLbl: Label 'Job %1', Comment = '%1 = description, is-IS=Verk %1';
        StatusLbl: Label 'Status of %1', Comment = '%1 = description, is-IS=Staða %1';
        UserLbl: Label 'User of %1', Comment = '%1 = description, is-IS=Notandi %1';
        CriticalLbl: Label 'WARNING: "%1" is a system-critical job (posting, Bifrost or integration).', Comment = '%1 = description, is-IS=VIÐVÖRUN: "%1" er mikilvægt kerfisverk (bókun, Bifröst eða samþætting).';

    /// <summary>Reads the job queue entry ids of a payload: entryId or entryIds.</summary>
    /// <param name="Payload">The payload.</param>
    /// <param name="Ids">Receives the ids.</param>
    procedure GetIds(Payload: JsonObject; var Ids: List of [Guid])
    var
        Token: JsonToken;
        Item: JsonToken;
        IdArray: JsonArray;
        Id: Guid;
        Index: Integer;
    begin
        Clear(Ids);
        if Payload.Get('entryIds', Token) and Token.IsArray() then begin
            IdArray := Token.AsArray();
            if IdArray.Count() > 50 then
                Error(TooManyErr);
            for Index := 0 to IdArray.Count() - 1 do begin
                IdArray.Get(Index, Item);
                AddId(Ids, ReadValue(Item));
            end;
        end else
            if Payload.Get('entryId', Token) then
                AddId(Ids, ReadValue(Token));
        if Ids.Count() = 0 then
            Error(MissingIdsErr);
    end;

    /// <summary>Gets one job queue entry.</summary>
    /// <param name="Id">The entry id.</param>
    /// <param name="Entry">Receives the entry.</param>
    procedure GetEntry(Id: Guid; var Entry: Record "Job Queue Entry")
    begin
        if not Entry.Get(Id) then
            Error(NoEntryErr, Format(Id, 0, 4));
    end;

    /// <summary>Raises an error when the signed-in user may not modify job queue entries.</summary>
    procedure CheckCanModify()
    var
        Entry: Record "Job Queue Entry";
    begin
        if not (Entry.ReadPermission() and Entry.WritePermission()) then
            Error(NoPermissionErr);
    end;

    /// <summary>Returns a text that changes when the status, last run, user or schedule of an entry changes.</summary>
    /// <param name="Payload">The payload.</param>
    /// <returns>The fingerprint.</returns>
    procedure Fingerprint(Payload: JsonObject): Text
    var
        Entry: Record "Job Queue Entry";
        Ids: List of [Guid];
        Id: Guid;
        Result: Text;
    begin
        GetIds(Payload, Ids);
        foreach Id in Ids do
            if Entry.Get(Id) then
                Result += StrSubstNo(FingerprintTok, Format(Id, 0, 4), Format(Entry.Status, 0, 2), Format(Entry."Last Ready State", 0, 9), Entry."User ID", Format(Entry."Earliest Start Date/Time", 0, 9), Format(Entry."Recurring Job", 0, 2), Format(Entry."No. of Attempts to Run"))
            else
                Result += Format(Id, 0, 4) + ':gone;';
        exit(Result);
    end;

    /// <summary>Adds the job line and the status line of an entry, and a warning for a critical job.</summary>
    /// <param name="Entry">The entry.</param>
    /// <param name="NewStatus">The status after the change.</param>
    /// <param name="Lines">The lines to fill.</param>
    procedure DescribeStatus(Entry: Record "Job Queue Entry"; NewStatus: Text; var Lines: Record "CSP Change Line ori" temporary)
    begin
        Lines.AddLine(StrSubstNo(EntryLbl, Entry.Description), Format(Entry."Object Type to Run") + ' ' + Format(Entry."Object ID to Run"), Format(Entry."Object Type to Run") + ' ' + Format(Entry."Object ID to Run"), false);
        Lines.AddLine(StrSubstNo(StatusLbl, Entry.Description), Format(Entry.Status), NewStatus, false);
        AddCriticalWarning(Entry, Lines);
    end;

    /// <summary>Adds the user line of an entry and the warnings of a reassignment.</summary>
    /// <param name="Entry">The entry.</param>
    /// <param name="NewUserId">The new job queue user.</param>
    /// <param name="Lines">The lines to fill.</param>
    procedure DescribeReassign(Entry: Record "Job Queue Entry"; NewUserId: Text; var Lines: Record "CSP Change Line ori" temporary)
    var
        NoRightLbl: Label 'WARNING: %1 has no permission to run %2 %3.', Comment = '%1 = user, %2 = object type, %3 = object id, is-IS=VIÐVÖRUN: %1 hefur ekki heimild til að keyra %2 %3.';
    begin
        Lines.AddLine(StrSubstNo(EntryLbl, Entry.Description), Format(Entry."Object Type to Run") + ' ' + Format(Entry."Object ID to Run"), Format(Entry."Object Type to Run") + ' ' + Format(Entry."Object ID to Run"), false);
        Lines.AddLine(StrSubstNo(UserLbl, Entry.Description), Entry."User ID", NewUserId, false);
        if not CanRun(NewUserId, Entry) then
            Lines.AddLine(StrSubstNo(NoRightLbl, NewUserId, Format(Entry."Object Type to Run"), Entry."Object ID to Run"), '', '', true);
        AddCriticalWarning(Entry, Lines);
    end;

    /// <summary>True when the entry is a system-critical job: posting, Bifrost or integration.</summary>
    /// <param name="Entry">The entry.</param>
    /// <returns>True when critical.</returns>
    procedure IsCritical(Entry: Record "Job Queue Entry"): Boolean
    var
        Category: Text;
    begin
        Category := UpperCase(Entry."Job Queue Category Code");
        if (StrPos(Category, 'POST') > 0) or (StrPos(Category, 'BIFROST') > 0) or (StrPos(Category, 'ORIGO') > 0) or (StrPos(Category, 'INTEG') > 0) then
            exit(true);
        if Entry."Object Type to Run" <> Entry."Object Type to Run"::Codeunit then
            exit(false);
        exit(((Entry."Object ID to Run" >= 73740000) and (Entry."Object ID to Run" <= 73749999)) or (Entry."Object ID to Run" in [88, 98]));
    end;

    /// <summary>True when the user holds the Execute right on the object the entry runs.</summary>
    /// <param name="NewUserId">The user name.</param>
    /// <param name="Entry">The entry.</param>
    /// <returns>True when the user may run the object.</returns>
    procedure CanRun(NewUserId: Text; Entry: Record "Job Queue Entry"): Boolean
    var
        User: Record User;
        EffectivePermissionsMgt: Codeunit "Effective Permissions Mgt.";
        PermissionRef: RecordRef;
        PermissionValue: Variant;
        ObjectType: Integer;
        ExecuteRight: Integer;
    begin
        User.SetRange("User Name", NewUserId);
        if not User.FindFirst() then
            exit(false);
        if Entry."Object Type to Run" = Entry."Object Type to Run"::Report then
            ObjectType := 3
        else
            ObjectType := 5;
        PermissionRef.Open(2000000005, true);
        PermissionValue := PermissionRef;
        PermissionRef.SetTable(PermissionValue);
        EffectivePermissionsMgt.PopulatePermissionRecordWithEffectivePermissionsForObject(PermissionValue, User."User Security ID", CopyStr(CompanyName(), 1, 30), ObjectType, Entry."Object ID to Run");
        PermissionRef.GetTable(PermissionValue);
        ExecuteRight := PermissionRef.Field(10).Value();
        PermissionRef.Close();
        exit(ExecuteRight <> 0);
    end;

    /// <summary>Reads the user of a reassign payload and checks that the user exists.</summary>
    /// <param name="Payload">The payload.</param>
    /// <returns>The user name.</returns>
    procedure GetNewUser(Payload: JsonObject): Text
    var
        User: Record User;
        UserName: Text;
        NoUserErr: Label 'The user %1 does not exist.', Comment = '%1 = the user name, is-IS=Notandinn %1 er ekki til.';
    begin
        UserName := Helper.GetText(Payload, 'userId');
        User.SetRange("User Name", UserName);
        if not User.FindFirst() then
            Error(NoUserErr, UserName);
        exit(User."User Name");
    end;

    local procedure AddCriticalWarning(Entry: Record "Job Queue Entry"; var Lines: Record "CSP Change Line ori" temporary)
    begin
        if IsCritical(Entry) then
            Lines.AddLine(StrSubstNo(CriticalLbl, Entry.Description), '', '', true);
    end;

    local procedure ReadValue(Token: JsonToken): Text
    begin
        if Token.IsValue() then
            if not Token.AsValue().IsNull() then
                exit(Token.AsValue().AsText());
    end;

    local procedure AddId(var Ids: List of [Guid]; Value: Text)
    var
        Id: Guid;
    begin
        if not Evaluate(Id, Value) or IsNullGuid(Id) then
            Error(BadIdErr, Value);
        if Ids.Contains(Id) then
            Error(DuplicateErr, Value);
        Ids.Add(Id);
    end;
}

namespace Origo.Bifrost.CSP;

using System.Security.AccessControl;
using System.Security.User;

/// <summary>Sets the leaving user's approval substitute in User Setup; no approval entry is automatically delegated.</summary>
codeunit 73741162 "CSP Approval Sub Applier ori" implements "CSP Change Applier ori"
{
    Access = Internal;
    var
        Helper: Codeunit "CSP User Helper ori";
        InvalidErr: Label 'The substitute must be a different enabled user with User Setup. The leaving user must also have User Setup.', Comment = 'is-IS=Staðgengill verður að vera annar virkur notandi með notandauppsetningu. Notandinn sem hættir verður einnig að vera með notandauppsetningu.';
        PermissionErr: Label 'You need permission to change User Setup.', Comment = 'is-IS=Þú þarft heimild til að breyta notandauppsetningu.';
        SubstituteLbl: Label 'Approval substitute for %1', Comment = '%1 = user name, is-IS=Staðgengill samþykkjanda fyrir %1';

    /// <inheritdoc />
    procedure Validate(var Request: Record "CSP Change Request ori")
    var
        Setup: Record "User Setup";
        SubstituteSetup: Record "User Setup";
        Target: Guid;
        Substitute: Guid;
    begin
        Target := Helper.GetUserSid(Request.GetPayload(), 'userSecurityId');
        Substitute := Helper.GetUserSid(Request.GetPayload(), 'substituteUserSecurityId');
        if (Target = Substitute) or not Helper.IsEnabled(Substitute) then
            Error(InvalidErr);
        if not Setup.Get(Helper.GetUserName(Target)) or not SubstituteSetup.Get(Helper.GetUserName(Substitute)) then
            Error(InvalidErr);
    end;

    /// <inheritdoc />
    procedure CheckConfirmer(var Request: Record "CSP Change Request ori")
    var
        Setup: Record "User Setup";
    begin
        if not (Setup.ReadPermission() and Setup.WritePermission()) then
            Error(PermissionErr);
    end;

    /// <inheritdoc />
    procedure Fingerprint(var Request: Record "CSP Change Request ori"): Text
    var
        Setup: Record "User Setup";
    begin
        Setup.Get(Helper.GetUserName(Helper.GetUserSid(Request.GetPayload(), 'userSecurityId')));
        exit(Setup.Substitute);
    end;

    /// <inheritdoc />
    procedure Describe(var Request: Record "CSP Change Request ori"; var Lines: Record "CSP Change Line ori" temporary)
    var
        Setup: Record "User Setup";
    begin
        Setup.Get(Helper.GetUserName(Helper.GetUserSid(Request.GetPayload(), 'userSecurityId')));
        Lines.AddLine(StrSubstNo(SubstituteLbl, Setup."User ID"), Setup.Substitute, Helper.GetUserName(Helper.GetUserSid(Request.GetPayload(), 'substituteUserSecurityId')), false);
    end;

    /// <inheritdoc />
    procedure Apply(var Request: Record "CSP Change Request ori")
    var
        Setup: Record "User Setup";
    begin
        Setup.Get(Helper.GetUserName(Helper.GetUserSid(Request.GetPayload(), 'userSecurityId')));
        Setup.Validate(Substitute, CopyStr(Helper.GetUserName(Helper.GetUserSid(Request.GetPayload(), 'substituteUserSecurityId')), 1, MaxStrLen(Setup.Substitute)));
        Setup.Modify(true);
    end;
}

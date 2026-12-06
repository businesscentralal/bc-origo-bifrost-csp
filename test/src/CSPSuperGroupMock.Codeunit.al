namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost.CSP;
using System.Security.AccessControl;

/// <summary>Supplies isolated security group membership without calling a directory provider.</summary>
codeunit 98444 "CSP Super Group Mock ori"
{
    Access = Internal;
    EventSubscriberInstance = Manual;

    var
        MemberSid: Guid;
        GroupSid: Guid;

    /// <summary>Selects the demo group and its member for the bound subscription.</summary>
    procedure Set(MemberSecurityId: Guid; GroupSecurityId: Guid)
    begin
        MemberSid := MemberSecurityId;
        GroupSid := GroupSecurityId;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CSP Super Users Get ori", OnReadSecurityGroups, '', false, false)]
    local procedure ReadGroups(var TempGroup: Record "Security Group Buffer" temporary; var TempMember: Record "Security Group Member Buffer" temporary; var Handled: Boolean)
    begin
        TempGroup.Init();
        TempGroup.Code := 'CSP-TEST-SUPER';
        TempGroup."Group User SID" := GroupSid;
        TempGroup.Insert();
        TempMember.Init();
        TempMember."Security Group Code" := TempGroup.Code;
        TempMember."User Security ID" := MemberSid;
        TempMember.Insert();
        Handled := true;
    end;
}

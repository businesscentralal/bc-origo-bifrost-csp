namespace Origo.Bifrost.CSP.Test;

using Origo.Bifrost;
using System.TestLibraries.Utilities;

/// <summary>
/// Issue #63: staging mutations are advertised as writes, while their neighbouring reads remain read-only.
/// </summary>
codeunit 98465 "CSP Write Direction Tst ori"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "Library Assert";

    /// <summary>English discovery and contracts classify both staging mutations as non-idempotent writes.</summary>
    [Test]
    procedure Writes_1033()
    begin
        VerifyWrites(1033);
    end;

    /// <summary>Icelandic discovery and contracts classify both staging mutations as non-idempotent writes.</summary>
    [Test]
    procedure Writes_1039()
    begin
        VerifyWrites(1039);
    end;

    /// <summary>The neighbouring request and audit readers retain Outbound discovery in English.</summary>
    [Test]
    procedure Reads_1033()
    begin
        VerifyReads(1033);
    end;

    /// <summary>The neighbouring request and audit readers retain Outbound discovery in Icelandic.</summary>
    [Test]
    procedure Reads_1039()
    begin
        VerifyReads(1039);
    end;

    local procedure VerifyWrites(LanguageId: Integer)
    var
        SavedLanguageId: Integer;
    begin
        SavedLanguageId := GlobalLanguage();
        GlobalLanguage(LanguageId);
        VerifyType("Message Type ori"::"CSP.ChangeRequest.Preview", "Msg Direction ori"::Inbound, 'write');
        VerifyType("Message Type ori"::"CSP.ChangeRequest.Cancel", "Msg Direction ori"::Inbound, 'write');
        GlobalLanguage(SavedLanguageId);
    end;

    local procedure VerifyReads(LanguageId: Integer)
    var
        SavedLanguageId: Integer;
    begin
        SavedLanguageId := GlobalLanguage();
        GlobalLanguage(LanguageId);
        VerifyType("Message Type ori"::"CSP.ChangeRequest.Get", "Msg Direction ori"::Outbound, 'read');
        VerifyType("Message Type ori"::"CSP.ChangeRequests.List", "Msg Direction ori"::Outbound, 'read');
        VerifyType("Message Type ori"::"CSP.ChangeAudit.Get", "Msg Direction ori"::Outbound, 'read');
        GlobalLanguage(SavedLanguageId);
    end;

    local procedure VerifyType(MessageType: Enum "Message Type ori"; ExpectedDirection: Enum "Msg Direction ori"; ExpectedEffect: Text)
    var
        ContractMgt: Codeunit "Msg Contract Mgt ori";
        MessageInterface: Interface "Msg Interface ori";
        Contract: JsonObject;
        Effect: JsonToken;
        EffectValue: JsonToken;
        Idempotent: JsonToken;
    begin
        // [GIVEN] The registered message implementation used by discovery and read/write routing.
        MessageInterface := MessageType;
        // [WHEN] Discovery and the complete public help contract are read.
        Assert.AreEqual(ExpectedDirection, MessageInterface.GetMessageDirection(), 'Discovery must match the actual effect.');
        Assert.IsTrue(ContractMgt.GetContract(MessageType, Contract), 'The full help contract must assemble.');
        Assert.IsTrue(Contract.Get('effect', Effect), 'Help must declare the effect.');
        Assert.IsTrue(Effect.AsObject().Get('effect', EffectValue), 'The effect kind must be declared.');
        // [THEN] Staging writes cannot be mistaken for reads; repeating a write is not advertised as idempotent.
        Assert.AreEqual(ExpectedEffect, EffectValue.AsValue().AsText(), 'Help and discovery must agree.');
        if ExpectedDirection = "Msg Direction ori"::Inbound then begin
            Assert.IsTrue(Effect.AsObject().Get('idempotent', Idempotent), 'Idempotency must be declared.');
            Assert.IsFalse(Idempotent.AsValue().AsBoolean(), 'Each call changes staging or is refused after the first call.');
        end;
    end;
}

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Prepare a user-owned permission recording request.</summary>
codeunit 73741180 "CSP Recording Prepare ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;

    var
        DescriptionTxt: Label 'Prepare a user-owned permission recording request.', Comment = 'is-IS=Undirbúa heimildaupptöku fyrir notanda.';
        KeywordsTxt: Label 'permissions, access denied, permission sets, recording', Comment = 'is-IS=heimildir, aðgangi hafnað, heimildasamstæður, upptaka';

    /// <summary>Uses the shared CSP access gate for discovery.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
        GateSession: Codeunit "CSP Gate Session ori";
    begin
        exit(Gate.IsEnabled(GateSession.Get()));
    end;

    /// <summary>Parameters are documented in the contract; no implicit table filter.</summary>
    procedure GetFilterTableNo(): Integer
    begin
        exit(0);
    end;

    /// <summary>Returns the localized description.</summary>
    procedure GetDescription(): Text[250]
    begin
        exit(DescriptionTxt);
    end;

    /// <summary>This message reads data.</summary>
    procedure GetMessageDirection(): Enum "Msg Direction ori"
    begin
        exit("Msg Direction ori"::Inbound);
    end;

    /// <summary>Runs the gated read using the caller's permissions.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Reader: Codeunit "CSP Recording API ori";
    begin
        Reader.Execute("Message Type ori"::"CSP.PermissionRecording.Prepare", Argument);
    end;

    /// <summary>Returns localized discovery keywords.</summary>
    procedure GetKeywords(): Text
    begin
        exit(KeywordsTxt);
    end;

    /// <summary>Returns the distinguishing description.</summary>
    procedure GetSelectionDescription(): Text
    begin
        exit(GetDescription());
    end;

    /// <summary>Returns the envelope contract chapter.</summary>
    procedure GetEnvelope(var Envelope: JsonObject): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetEnvelope("Message Type ori"::"CSP.PermissionRecording.Prepare", Envelope));
    end;

    /// <summary>Returns the target contract chapter.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetTarget("Message Type ori"::"CSP.PermissionRecording.Prepare", Target));
    end;

    /// <summary>Returns the parameters contract chapter.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetParameters("Message Type ori"::"CSP.PermissionRecording.Prepare", Parameters));
    end;

    /// <summary>Returns the response contract chapter.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetResponse("Message Type ori"::"CSP.PermissionRecording.Prepare", Response));
    end;

    /// <summary>Returns the errors contract chapter.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetErrors("Message Type ori"::"CSP.PermissionRecording.Prepare", Errors));
    end;

    /// <summary>Returns the effect contract chapter.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetEffect("Message Type ori"::"CSP.PermissionRecording.Prepare", Effect));
    end;

    /// <summary>Returns the metering contract chapter.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetMetering("Message Type ori"::"CSP.PermissionRecording.Prepare", Metering));
    end;

    /// <summary>Returns the related contract chapter.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetRelated("Message Type ori"::"CSP.PermissionRecording.Prepare", Related));
    end;

    /// <summary>Returns the workflow contract chapter.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetWorkflow("Message Type ori"::"CSP.PermissionRecording.Prepare", Workflow));
    end;

    /// <summary>Returns the examples contract chapter.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetExamples("Message Type ori"::"CSP.PermissionRecording.Prepare", Examples));
    end;

    /// <summary>Returns the overview contract chapter.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetOverview("Message Type ori"::"CSP.PermissionRecording.Prepare", Overview));
    end;

    /// <summary>Returns the notes contract chapter.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    var
        Contract: Codeunit "CSP Recording Contract ori";
    begin
        exit(Contract.GetNotes("Message Type ori"::"CSP.PermissionRecording.Prepare", Notes));
    end;
}

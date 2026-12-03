namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>Search and page users, state, plans and administrator assignments.</summary>
codeunit 73741101 "CSP Users List Impl ori" implements "Msg Interface ori", "Msg Discovery ori", "Msg Contract ori"
{
    Access = Internal;

    var
        DescriptionTxt: Label 'Search and page users, state, plans and administrator assignments.', Comment = 'is-IS=Leita og fletta notendum, stöðu, áskriftum og stjórnandaúthlutunum.';
        KeywordsTxt: Label 'support, users, activity, dormant users', Comment = 'is-IS=stoðþjónusta, notendur, virkni, óvirkir notendur';

    /// <summary>Uses the shared CSP access gate for discovery.</summary>
    procedure IsEnabled(): Boolean
    var
        Gate: Codeunit "CSP Gate ori";
    begin
        exit(Gate.IsEnabled());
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
        exit("Msg Direction ori"::Outbound);
    end;

    /// <summary>Runs the gated read using the caller's permissions.</summary>
    procedure ExecuteBifrostTask(var Argument: Record "Message Argument ori")
    var
        Reader: Codeunit "CSP User Reader ori";
    begin
        Reader.Execute("Message Type ori"::"CSP.Users.List", Argument);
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
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetEnvelope("Message Type ori"::"CSP.Users.List", Envelope));
    end;

    /// <summary>Returns the target contract chapter.</summary>
    procedure GetTarget(var Target: JsonArray): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetTarget("Message Type ori"::"CSP.Users.List", Target));
    end;

    /// <summary>Returns the parameters contract chapter.</summary>
    procedure GetParameters(var Parameters: JsonArray): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetParameters("Message Type ori"::"CSP.Users.List", Parameters));
    end;

    /// <summary>Returns the response contract chapter.</summary>
    procedure GetResponse(var Response: JsonObject): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetResponse("Message Type ori"::"CSP.Users.List", Response));
    end;

    /// <summary>Returns the errors contract chapter.</summary>
    procedure GetErrors(var Errors: JsonArray): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetErrors("Message Type ori"::"CSP.Users.List", Errors));
    end;

    /// <summary>Returns the effect contract chapter.</summary>
    procedure GetEffect(var Effect: JsonObject): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetEffect("Message Type ori"::"CSP.Users.List", Effect));
    end;

    /// <summary>Returns the metering contract chapter.</summary>
    procedure GetMetering(var Metering: JsonObject): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetMetering("Message Type ori"::"CSP.Users.List", Metering));
    end;

    /// <summary>Returns the related contract chapter.</summary>
    procedure GetRelated(var Related: JsonArray): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetRelated("Message Type ori"::"CSP.Users.List", Related));
    end;

    /// <summary>Returns the workflow contract chapter.</summary>
    procedure GetWorkflow(var Workflow: JsonObject): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetWorkflow("Message Type ori"::"CSP.Users.List", Workflow));
    end;

    /// <summary>Returns the examples contract chapter.</summary>
    procedure GetExamples(var Examples: JsonArray): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetExamples("Message Type ori"::"CSP.Users.List", Examples));
    end;

    /// <summary>Returns the overview contract chapter.</summary>
    procedure GetOverview(var Overview: Text): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetOverview("Message Type ori"::"CSP.Users.List", Overview));
    end;

    /// <summary>Returns the notes contract chapter.</summary>
    procedure GetNotes(var Notes: Text): Boolean
    var
        Contract: Codeunit "CSP User Contract ori";
    begin
        exit(Contract.GetNotes("Message Type ori"::"CSP.Users.List", Notes));
    end;
}

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Gives the Foundation full role execute on the CSP staging message types and the staging write guard. Codeunit
/// execute only: no table data and no CSP permission set, so a holder of BIFROST Full ori is still refused by
/// CSP Gate ori unless the user also holds BIFROST CSP ori or BIFROST CSPFull ori.
/// </summary>
permissionsetextension 73741175 "CSP Stg Full ori" extends "BIFROST Full ori"
{
    Permissions =
        codeunit "CSP Target Text ori" = X,
        codeunit "CSP Result Text ori" = X,
        codeunit "CSP Requests List Impl ori" = X,
        codeunit "CSP Request Preview Impl ori" = X,
        codeunit "CSP Request Cancel Impl ori" = X,
        codeunit "CSP Audit Get Impl ori" = X,
        codeunit "CSP Request Get Impl ori" = X,
        codeunit "CSP Staging Write Guard ori" = X;
}

namespace Origo.Bifrost.CSP;

using Origo.Bifrost;

/// <summary>
/// Gives the Foundation read role execute on the CSP staging reads and the staging write guard. Codeunit execute only:
/// no table data and no CSP permission set, so a holder of BIFROST Read ori is still refused by CSP Gate ori unless the
/// user also holds BIFROST CSP ori or BIFROST CSPFull ori.
/// </summary>
permissionsetextension 73741174 "CSP Stg Read ori" extends "BIFROST Read ori"
{
    Permissions =
        codeunit "CSP Target Text ori" = X,
        codeunit "CSP Result Text ori" = X,
        codeunit "CSP Requests List Impl ori" = X,
        codeunit "CSP Audit Get Impl ori" = X,
        codeunit "CSP Request Get Impl ori" = X,
        codeunit "CSP Staging Write Guard ori" = X;
}

<#
    .SYNOPSIS
        Imports the required Pester and PSScriptAnalyzer modules with specified
        versions.

    .DESCRIPTION
        This function ensures that the required versions of the Pester and
        PSScriptAnalyzer modules are imported into the current session.

    .EXAMPLE
        PS C:\> Import-IBHDependency -PesterVersion '6' -ScriptAnalyzerVersion '1.24.0'

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>
function Import-IBHDependency
{
    [CmdletBinding()]
    param
    (
        # Version of the required Pester module (major version).
        [Parameter(Mandatory = $true)]
        [System.String]
        $PesterVersion,

        # Version of the required PSScriptAnalyzer module (full version).
        [Parameter(Mandatory = $true)]
        [System.String]
        $ScriptAnalyzerVersion
    )

    # Pester
    $PesterVersion = $PesterVersion.Split('.')[0]
    $pesterModule = Get-Module -Name 'Pester'
    if ($null -eq $pesterModule)
    {
        try
        {
            switch ($PesterVersion)
            {
                '4'
                {
                    Import-Module -Name 'Pester' -MaximumVersion '4.99.99' -Global
                }
                '5'
                {
                    Import-Module -Name 'Pester' -MinimumVersion '5.0.0' -MaximumVersion '5.99.99' -Global
                }
                '6'
                {
                    Import-Module -Name 'Pester' -MinimumVersion '6.0.0' -MaximumVersion '6.99.99' -Global
                }
                default
                {
                    throw "The Pester module version '$PesterVersion.x.x' is not a valid InvokeBuildHelper Pester version, please use an approved version: '4.x.x', '5.x.x', '6.x.x'."
                }
            }
        }
        catch
        {
            throw "Failed to import the Pester module: $_"
        }
    }
    else
    {
        if ($pesterModule.Version.Major.ToString() -ne $PesterVersion)
        {
            throw "The loaded Pester module version '$($pesterModule.Version)' does not match the required version '$PesterVersion.x.x'."
        }
    }

    # PSScriptAnalyzer
    $psScriptAnalyzerModule = Get-Module -Name 'PSScriptAnalyzer'
    if ($null -eq $psScriptAnalyzerModule)
    {
        try
        {
            Import-Module -Name 'PSScriptAnalyzer' -RequiredVersion $ScriptAnalyzerVersion -Global
        }
        catch
        {
            throw "Failed to import the PSScriptAnalyzer module: $_"
        }
    }
    else
    {
        if ($psScriptAnalyzerModule.Version.ToString() -ne $ScriptAnalyzerVersion)
        {
            throw "The loaded PSScriptAnalyzer module version '$($psScriptAnalyzerModule.Version)' does not match the required version '$ScriptAnalyzerVersion'."
        }
    }
}

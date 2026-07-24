<#
    .SYNOPSIS
        Invoke the Script Analyzer tests.

    .DESCRIPTION
        Invoke the Script Analyzer tests and show the result as Pester output.
        For every issue a failed test will be shown. If a rule passes for all
        files, one passing test will be shown.

    .OUTPUTS
        System.Management.Automation.PSCustomObject. Pester result object.

    .EXAMPLE
        PS C:\> Invoke-IBHScriptAnalyzerTest -BuildRoot 'C:\GitHub\InvokeBuildHelper' -ModuleName 'InvokeBuildHelper' -OutputPath 'C:\TestResults'
        Invoke the script analyzer tests for the InvokeBuildHelper module.

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelperer
#>
function Invoke-IBHScriptAnalyzerTest
{
    [CmdletBinding()]
    param
    (
        # Root path of the project.
        [Parameter(Mandatory = $true)]
        [System.String]
        $BuildRoot,

        # Name of the module.
        [Parameter(Mandatory = $true)]
        [System.String]
        $ModuleName,

        # Script analyzer rules to test.
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Object[]]
        $Rule,

        # List of paths to exclude.
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.String[]]
        $ExcludePath,

        # Output folder for the NUnitXml file.
        [Parameter(Mandatory = $true)]
        [System.String]
        $OutputPath
    )

    # Patch the rules if they are empty. Empty rules means that all rules are
    # enabled. This is the default behavior of the script analyzer.
    if ($Rule.Count -eq 0)
    {
        $Rule = Get-ScriptAnalyzerRule
    }

    # Path to the script analyzer tests stored in this module
    $scriptAnalyzerTestFile = Resolve-Path -Path "$Script:PsModulePath\Scripts\ScriptAnalyzerTests.ps1" | Select-Object -ExpandProperty 'Path'

    # Create output folder and define the output schema file
    $OutputPath = New-Item -Path (Join-Path -Path $BuildRoot -ChildPath $OutputPath) -ItemType 'Directory' -Force | Select-Object -ExpandProperty 'FullName'
    $pesterNUnitOutputPath = Join-Path -Path $OutputPath -ChildPath 'TestResult.ScriptAnalyzer.xml'

    if ((Get-Module -Name 'Pester').Version.Major -ge 5)
    {
        $invokePesterSplat = @{
            Container = New-PesterContainer -Path $scriptAnalyzerTestFile -Data @{
                BuildRoot    = $BuildRoot
                ModuleName   = $ModuleName
                Rule         = $Rule
                ExcludePath  = $ExcludePath
            }
            Output    = 'Detailed'
            PassThru  = $true
        }
        $pesterResult = Invoke-Pester @invokePesterSplat

        # Export NUnit report with a separate command, as this is not build-in
        # into Invoke-Pester starting with v5.
        $pesterResult | ConvertTo-NUnitReport -AsString | Set-Content -Path $pesterNUnitOutputPath -Encoding 'UTF8'
    }
    else
    {
        $invokePesterSplat = @{
            Script       = @{
                Path         = $scriptAnalyzerTestFile
                Parameters   = @{
                    BuildRoot    = $BuildRoot
                    ModuleName   = $ModuleName
                    Rule         = $Rule
                    ExcludePath  = $ExcludePath
                }
            }
            OutputFile   = $pesterNUnitOutputPath
            OutputFormat = 'NUnitXml'
            PassThru     = $true
        }
        $pesterResult = Invoke-Pester @invokePesterSplat
    }

    Write-Output $pesterResult
}

<#
    .SYNOPSIS
        The script analyzer test definition.

    .DESCRIPTION
        Invoke the Script Analyzer tests and show the result as Pester output.
        For every issue a failed test will be shown. If a rule passes for all
        files, one passing test will be shown.
#>
[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', 'ExcludePath', Justification = 'False negative')]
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
    [System.Object[]]
    $Rule,

    # List of paths to exclude.
    [Parameter(Mandatory = $true)]
    [System.String[]]
    [AllowEmptyCollection()]
    $ExcludePath
)

# Invoke the script analyzer
$issues = Invoke-ScriptAnalyzer -Path "$BuildRoot\$ModuleName" -IncludeRule $Rule -Recurse

Describe 'Script Analyzer' {

    foreach ($currentRule in $rule)
    {
        Context "$($currentRule.RuleName) ($($currentRule.Severity))" {

            $currentIssues =
                $issues |
                    Where-Object { $_.RuleName -eq $currentRule.RuleName } |
                        ForEach-Object { @{ RelativePath = '\' + $_.ScriptPath.Replace($BuildRoot, '').TrimStart('\'); Line = $_.Line; Column = $_.Column; Message = $_.Message } } |
                            Where-Object { $relativePath = $_.RelativePath; @($ExcludePath | Where-Object { $relativePath -like $_ }).Count -eq 0 }

            if (@($currentIssues).Count -eq 0)
            {
                It 'Should pass the rule for all files' {

                    0 | Should -Be 0
                }
            }
            else
            {
                It 'Should pass the rule for <RelativePath>:<Line>,<Column>' -TestCases $currentIssues {

                    param ($Message)

                    # Assert
                    throw $Message
                }
            }

            # $currentIssueCount = @($currentIssues).Count

            # if ($currentIssueCount -eq 0)
            # {
            #     It 'Should pass the rule for all files' {

            #         0 | Should -Be 0
            #     }
            # }
            # else
            # {
            #     foreach ($currentIssue in $currentIssues)
            #     {
            #         It ('Should pass the rule for {0}:{1},{2}' -f $currentIssue.RelativePath, $currentIssue.Line, $currentIssue.Column) {

            #         }
            #     }
            # }
        }
    }
}

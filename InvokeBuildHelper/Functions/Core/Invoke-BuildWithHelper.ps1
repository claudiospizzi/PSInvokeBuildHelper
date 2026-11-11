<#
    .SYNOPSIS
        Invoke a build by calling the Invoke-Build in an isolated process.

    .DESCRIPTION
        This command will invoke a new powershell.exe process and pass the task
        specified into the child process. It ensures, the process working
        directory matches the current process. This is usefull for building
        modules using .NET class libraries, because the can only imported once
        into a PowerShell process. Updating .NET class libraries is not
        possible, so the test would always run on the initial imported version.

    .INPUTS
        None.

    .OUTPUTS
        None.

    .EXAMPLE
        PS C:\> Invoke-BuildWithHelper -Task 'Release'
        Invoke the release task isolated.

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>
function Invoke-BuildWithHelper
{
    [CmdletBinding()]
    [Alias('ib', 'Invoke-BuildIsolated')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingWriteHost', '', Justification = 'The function uses Write-Host to indicate the isolated build environment with the same style as the Invoke-Build output.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingCmdletAliases', '', Justification = 'The function was renamed from Invoke-BuildIsolated to Invoke-BuildWithHelper')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '', Justification = 'The $isIsolated variable is used to determine if the build should be invoked in an isolated process.')]
    param
    (
        # Specify the task to execute. Default task by default.
        [Parameter(Mandatory = $false)]
        [System.String]
        $Task = '.',

        # Specify if the build should be invoked in an isolated process.
        [Parameter(Mandatory = $false)]
        [Switch]
        $Isolated
    )

    $isIsolated = $Isolated.IsPresent

    # Check if there is a solution file in the current directory and set
    # isolation accordingly
    Get-ChildItem -Path $PWD.Path -Directory |
        Where-Object { Test-Path -Path ('{0}/{1}.sln'-f $_.FullName, $_.Name) } |
            ForEach-Object { $isIsolated = $true }

    # Check if there are .cs source files in the project which are loaded during
    # the module import
    Get-ChildItem -Path $PWD.Path -Directory |
        Get-ChildItem -Filter 'Sources' -Directory |
            Get-ChildItem -Filter '*.cs' -File |
                ForEach-Object { $isIsolated = $true }

    if ($isIsolated)
    {
        Write-Host "Isolated Build Environment: Enabled" -ForegroundColor 'Cyan'

        $commandPath = Get-Process -Id $PID | Select-Object -ExpandProperty 'Path'
        & $commandPath -NoLogo -NoProfile -ExecutionPolicy 'Bypass' -Command "Set-Location -Path '$($pwd.ProviderPath)'; Invoke-Build -Task '$Task'"
    }
    else
    {
        Invoke-Build -Task $Task
    }
}

# Register the argument completer for the Invoke-Build command
Register-ArgumentCompleter -CommandName 'Invoke-BuildWithHelper' -ParameterName 'Task' -ScriptBlock {
    $taskNames = $Script:INVOKE_BUILD_HELPER_TASK_NAMES
    foreach ($taskName in $taskNames)
    {
        [System.Management.Automation.CompletionResult]::new($taskName, $taskName, 'ParameterValue', $taskName)
    }
}

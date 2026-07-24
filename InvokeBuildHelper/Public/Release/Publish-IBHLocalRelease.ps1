<#
    .SYNOPSIS
        Publish the module to the local module path.

    .DESCRIPTION
        This will copy the module to the local module path with a newer revision
        number. This is useful for testing the module before publishing it to
        the PowerShell Gallery or to a repository.

    .EXAMPLE
        PS C:\> Publish-IBHLocalRelease -BuildRoot 'C:\GitHub\InvokeBuildHelper' -ModuleName 'InvokeBuildHelper' -OutputPath 'C:\Program Files\PowerShell\Modules', 'C:\Program Files\WindowsPowerShell\Modules'
        Publish the module InvokeBuildHelper to the local module paths.

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>
function Publish-IBHLocalRelease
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

        # Output paths of the local module repository.
        [Parameter(Mandatory = $true)]
        [System.String[]]
        $OutputPath
    )

    $Host.UI.WriteLine()

    # The version to publish must be in the PowerShell module definition file
    # directly in the Version property.
    $moduleVersion = Get-IBHModuleVersion -BuildRoot $BuildRoot -ModuleName $ModuleName

    # The the currently installed latest module version in the local module
    # repository. The revision number will be increased by one for the new
    # release.
    $targetVersion =
        Get-ChildItem -Path $OutputPath -Directory |
            Where-Object { $_.Name -eq $ModuleName } |
                Get-ChildItem -Directory |
                    ForEach-Object { [System.Version] $_.Name } |
                        Sort-Object -Descending |
                            Select-Object -First 1
    if ([System.String]::IsNullOrEmpty($targetVersion))
    {
        $targetVersion = [System.Version] '0.0.0'
    }

    # Increase the revision by one
    $targetVersion = [System.Version] ('{0}.{1}.{2}.{3}' -f $targetVersion.Major, $targetVersion.Minor, $targetVersion.Build, ($targetVersion.Revision + 1))

    foreach ($currentOutputPath in $OutputPath)
    {
        $sourcePath = '{0}\{1}\*' -f $BuildRoot, $ModuleName
        $targetPath = '{0}\{1}\{2}' -f $currentOutputPath, $ModuleName, $targetVersion
        $targetFile = '{0}\{1}.psd1' -f $targetPath, $ModuleName

        $Host.UI.WriteLine(('  {0} {1} -> {2}' -f $ModuleName, $targetVersion, $targetPath))

        # Create the output folder
        New-Item -Path $targetPath -ItemType 'Directory' -Force | Out-Null

        # Deploy the module with recursive copy
        Copy-Item -Path $sourcePath -Destination $targetPath -Recurse -Force

        # Path the module definition
        $definition = Get-Content -Path $targetFile
        $definition = $definition -replace "ModuleVersion = '$moduleVersion'", "ModuleVersion = '$targetVersion'"
        $definition | Set-Content -Path $targetFile -Encoding 'UTF8'
    }

    $Host.UI.WriteLine()
}

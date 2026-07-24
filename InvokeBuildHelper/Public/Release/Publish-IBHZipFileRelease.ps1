<#
    .SYNOPSIS
        Publish the module to the local file system as zip file.

    .DESCRIPTION
        Use the built-in Compress-Archive cmdlet to create a zip file and
        release it in the bin folder in the local file system.

    .EXAMPLE
        PS C:\> Publish-IBHZipFileRelease -BuildRoot 'C:\GitHub\InvokeBuildHelper' -ModuleName 'InvokeBuildHelper' -OutputPath 'bin'
        Publish the module InvokeBuildHelper as ZIP file to the bin folder.

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>
function Publish-IBHZipFileRelease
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

        # Output path of the zip file.
        [Parameter(Mandatory = $true)]
        [System.String]
        $OutputPath
    )

    $Host.UI.WriteLine()

    # Create output folder
    $OutputPath = New-Item -Path (Join-Path -Path $BuildRoot -ChildPath $OutputPath) -ItemType 'Directory' -Force | Select-Object -ExpandProperty 'FullName'

    # The version to publish must be in the PowerShell module definition file
    # directly in the Version property.
    $moduleVersion = Get-IBHModuleVersion -BuildRoot $BuildRoot -ModuleName $ModuleName

    $Host.UI.WriteLine(('  {0} {1} -> {2}\{3}-{4}.zip' -f $ModuleName, $moduleVersion, $OutputPath, $ModuleName, $moduleVersion))

    # ZIP the module folder and create the zip file in the output folder.
    Compress-Archive -Path "$BuildRoot\$ModuleName\*" -DestinationPath "$OutputPath\$ModuleName-$moduleVersion.zip" -Force

    $Host.UI.WriteLine()
}

<#
    .SYNOPSIS
        Publish the module to the PowerShell Gallery.

    .DESCRIPTION
        Use the default Publish-Module command to publish a new module version
        including the release notes.

    .EXAMPLE
        PS C:\> Publish-IBHGalleryRelease -BuildRoot 'C:\GitHub\InvokeBuildHelper' -ModuleName 'InvokeBuildHelper' -GalleryName 'PSGallery' -GalleryToken $token
        Publish the module InvokeBuildHelper version 1.0.0 to the PSGallery.

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>
function Publish-IBHGalleryRelease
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

        # Gallery name.
        [Parameter(Mandatory = $true)]
        [System.String]
        $GalleryName,

        # Gallery token.
        [Parameter(Mandatory = $true)]
        [System.Security.SecureString]
        $GalleryToken
    )

    $Host.UI.WriteLine()

    # The version to publish must be in the PowerShell module definition file
    # directly in the Version property.
    $moduleVersion = Get-IBHModuleVersion -BuildRoot $BuildRoot -ModuleName $ModuleName

    # The CHANGELOG.md file must contain the release notes for the module
    # version to publish.
    $releaseNotes = Get-IBHModuleReleaseNote -BuildRoot $BuildRoot -ModuleVersion $moduleVersion

    $Host.UI.WriteLine(('  {0} {1} -> {2}' -f $ModuleName, $moduleVersion, (Get-PSRepository -Name $GalleryName -ErrorAction 'SilentlyContinue').SourceLocation))

    # Publish to the specified PowerShell Gallery.
    $galleryTokenPlain = [System.Management.Automation.PSCredential]::new('Token', $GalleryToken).GetNetworkCredential().Password
    Publish-Module -Path "$BuildRoot\$ModuleName" -Repository $GalleryName -NuGetApiKey $galleryTokenPlain -ReleaseNotes $releaseNotes -Force

    $Host.UI.WriteLine()
}

<#
    .SYNOPSIS
        Publish the module to the repository releases.

    .DESCRIPTION
        Use REST API calls to the GitHub api to create a new release based on
        the tag and upload the module ZIP as artifact.

    .EXAMPLE
        PS C:\> Publish-IBHRepositoryRelease -BuildRoot 'C:\GitHub\InvokeBuildHelper' -ModuleName 'InvokeBuildHelper' -RepositoryType 'GitHub' -RepositoryUser 'claudiospizzi' -RepositoryName 'InvokeBuildHelper' -RepositoryToken $token
        Publish the module InvokeBuildHelper version 1.0.0 to the GitHub
        releases.

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>
function Publish-IBHRepositoryRelease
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

        # Repository type.
        [Parameter(Mandatory = $true)]
        [System.String]
        $RepositoryType,

        # Repository user.
        [Parameter(Mandatory = $true)]
        [System.String]
        $RepositoryUser,

        # Repository name.
        [Parameter(Mandatory = $true)]
        [System.String]
        $RepositoryName,

        # Repository token.
        [Parameter(Mandatory = $true)]
        [System.Security.SecureString]
        $RepositoryToken
    )

    $Host.UI.WriteLine()

    # The version to publish must be in the PowerShell module definition file
    # directly in the Version property.
    $moduleVersion = Get-IBHModuleVersion -BuildRoot $BuildRoot -ModuleName $ModuleName

    # The CHANGELOG.md file must contain the release notes for the module
    # version to publish.
    $releaseNotes = Get-IBHModuleReleaseNote -BuildRoot $BuildRoot -ModuleVersion $moduleVersion

    # Create the artifact name and path for the module ZIP file to upload to the
    # repository and create the ZIP file in the temporary folder.
    $artifactName = '{0}-{1}.zip' -f $ModuleName, $moduleVersion
    $artifactPath = '{0}\{1}-{2}.zip' -f $Env:Temp, $ModuleName, $moduleVersion
    Compress-Archive -Path "$BuildRoot\$ModuleName" -DestinationPath $artifactPath -Verbose:$VerbosePreference -Force

    if ($RepositoryType -eq 'GitHub')
    {
        $Host.UI.WriteLine(('  {0} {1} -> https://github.com/{2}/{3}/releases' -f $ModuleName, $moduleVersion, $RepositoryUser, $RepositoryName))

        # Publish the actual release to the GitHub repository.
        $publishGitHubReleaseSplat = @{
            RepositoryUser = $RepositoryUser
            RepositoryName = $RepositoryName
            Token          = $RepositoryToken
            ModuleName     = $ModuleName
            ModuleVersion  = $moduleVersion
            ReleaseNote    = $releaseNotes
        }
        $release = Publish-IBHGitHubRelease @publishGitHubReleaseSplat

        # Add the ZIP file as artifact to the GitHub release.s
        $publishGitHubArtifactSplat = @{
            RepositoryUser = $RepositoryUser
            RepositoryName = $RepositoryName
            Token          = $RepositoryToken
            ReleaseId      = $release.Id
            Name           = $artifactName
            Path           = $artifactPath
        }
        Publish-IBHGitHubArtifact @publishGitHubArtifactSplat | Out-Null
    }
    else
    {
        Write-Warning "Repository type '$RepositoryType' not supported, skip repository publish!"
    }

    $Host.UI.WriteLine()
}

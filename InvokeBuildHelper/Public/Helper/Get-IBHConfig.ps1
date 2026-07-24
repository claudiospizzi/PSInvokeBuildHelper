<#
    .SYNOPSIS
        Get the build configuration.

    .DESCRIPTION
        Return the build configuration object with default properties. Some
        properties are calculated based on the module structure.

    .OUTPUTS
        InvokeBuildHelper.Config. Invoke build helper configuration object.

    .EXAMPLE
        PS C:\> Get-IBHConfig -BuildRoot 'C:\GitHub\InvokeBuildHelper'
        Get the build configuration.

    .LINK
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>
function Get-IBHConfig
{
    [CmdletBinding()]
    param
    (
        # Root path of the build script.
        [Parameter(Mandatory = $true)]
        [System.String]
        $BuildRoot
    )

    $config = [PSCustomObject] @{
        PSTypeName = 'InvokeBuildHelper.Config'

        # Basis Config
        BuildRoot  = $BuildRoot
        ModuleName = Get-BuildModuleName -BuildRoot $BuildRoot

        # Task: Verify
        VerifyTask = [PSCustomObject] @{
            Enabled                     = $true
            InvokeBuildVersion          = '5.14.23'
            InvokeBuildHelperVersionUrl = "https://www.powershellgallery.com/api/v2/FindPackagesById()?id='InvokeBuildHelper'"
            PesterVersion               = '6.0.0'
            ScriptAnalyzerVersion       = '1.24.0'
        }

        # Task: SchemaTest
        SchemaTestTask = [PSCustomObject] @{
            TextFileExtension = @('.gitignore', '.gitattributes', '.ps1', '.psm1', '.psd1', '.ps1xml', '.txt', '.xml', '.cmd', '.json', '.md')
            ExcludePath       = @()
        }

        # Task: ScriptAnalyzerTest
        ScriptAnalyzerTestTask = [PSCustomObject] @{
            ScriptAnalyzerRules = @() # Having an empty array means that all rules are enabled.
            ExcludePath         = @()
        }

        # Task: ApproveForRelease
        ApproveForReleaseTask= [PSCustomObject] @{
            Enabled    = $true
            BranchName = 'main'
        }

        # Task: RepositoryRelease
        RepositoryReleaseTask = [PSCustomObject] @{
            Enabled       = $true
            Type          = 'GitHub'
            User          = Get-IBHGitHubUser
            Name          = Get-IBHGitHubRepo
            Token         = $null
            TokenCallback = $null
        }

        # Task: GalleryRelease
        GalleryReleaseTask = [PSCustomObject] @{
            Enabled       = $true
            Name          = 'PSGallery'
            Token         = $null
            TokenCallback = $null
        }

        # Task: ZipFile
        ZipFileReleaseTask = [PSCustomObject] @{
            Enabled    = $true
            OutputPath = 'bin'
        }

        # Task: LocalRelease
        LocalReleaseTask = [PSCustomObject] @{
            Enabled    = $true
            OutputPath = @('PowerShell', 'WindowsPowerShell') | ForEach-Object { '{0}\{1}\Modules' -f [System.Environment]::GetFolderPath('MyDocuments'), $_ } | Where-Object { Test-Path -Path $_ }
        }

        # Compatibility with old configurations
        GalleryTask = [PSCustomObject] @{
            TokenCallback = $null
        }
        RepositoryTask = [PSCustomObject] @{
            TokenCallback = $null
        }
    }

    return $config
}

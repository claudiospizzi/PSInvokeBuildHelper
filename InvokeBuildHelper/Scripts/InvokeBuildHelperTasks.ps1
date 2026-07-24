<#
    .SYNOPSIS
        Common build tasks for a PowerShell module.

    .DESCRIPTION
        Script with the common build tasks definition. The configuration will be
        stored in the $IBHConfig variable.

    .LINK
        https://github.com/nightroman/Invoke-Build
        https://github.com/claudiospizzi/PSInvokeBuildHelper
#>

[CmdletBinding()]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingCmdletAliases', '')]
param ()

# Load the build configuration
$IBHConfig = Get-IBHConfig -BuildRoot $BuildRoot

# Stop this build if we try to release the module itself. This is not supported at all.
if ($null -ne (Get-PSCallStack | Where-Object { $_.Command -eq 'Invoke-Build.ps1' -and $_.Arguments -like '*Task=Release*' }) -and $IBHConfig.ModuleName -eq 'InvokeBuildHelper')
{
    throw 'Release task is not supported for the module InvokeBuildHelper itself! Please use the sub-tasks Gallery and Repository.'
}

# Compatibility with old configurations
if ($null -ne $IBHConfig.RepositoryTask.TokenCallback -and $null -eq $IBHConfig.RepositoryReleaseTask.TokenCallback)
{
    Write-Warning 'The variable $IBHConfig.RepositoryTask.TokenCallback is deprecated, please use $IBHConfig.RepositoryReleaseTask.TokenCallback instead!'
    $IBHConfig.RepositoryReleaseTask.TokenCallback = $IBHConfig.RepositoryTask.TokenCallback
}
if ($null -ne $IBHConfig.GalleryTask.TokenCallback -and $null -eq $IBHConfig.GalleryReleaseTask.TokenCallback)
{
    Write-Warning 'The variable $IBHConfig.GalleryTask.TokenCallback is deprecated, please use $IBHConfig.GalleryReleaseTask.TokenCallback instead!'
    $IBHConfig.GalleryReleaseTask.TokenCallback = $IBHConfig.GalleryTask.TokenCallback
}

## DEFAULT
# The default task will verify and test the module. This task is intended to be
# used during the development of the target module.
task . Default
task Default Verify, Test

## RELEASE
# Release the module to the repository and the gallery. This task is used to
# publish a new module version.
task Release Verify, Test, RepositoryRelease, GalleryRelease

## TEST
# Test the module with pester and script analyzer. This includes schema tests,
# module unit tests and script analyzer rules.
task Test UnitTest, SchemaTest, ScriptAnalyzerTest

## VERIFY
# Verify the build system itself, like the InvokeBuild and InvokeBuildHelper
# module version. This helps using the latest version of the build system and
# avoid problems with outdated modules.
task Verify {

    if ($IBHConfig.VerifyTask.Enabled)
    {
        # Module Version Dependency: InvokeBuild
        $ibActualVersion   = Get-Module -Name 'InvokeBuild' | Select-Object -ExpandProperty 'Version'
        $ibRequiredVersion = [System.Version] $IBHConfig.VerifyTask.InvokeBuildVersion
        assert ($ibActualVersion -ge $ibRequiredVersion) "The InvokeBuild module version $ibActualVersion is outdated, please update to $ibRequiredVersion or later!"

        # Module Version Dependency: InvokeBuildHelper
        $ibhActualVersion   = Get-Module -Name 'InvokeBuildHelper' | Select-Object -ExpandProperty 'Version'
        $ibhRequiredVersion = Invoke-RestMethod -Uri $IBHConfig.VerifyTask.InvokeBuildHelperVersionUrl -TimeoutSec 5 | Select-Object -Last 1 | ForEach-Object { [System.Version] $_.properties.version }
        assert ($ibhActualVersion -ge $ibhRequiredVersion) "The InvokeBuildHelper module version $ibhActualVersion is outdated, please update to $ibhRequiredVersion or later!"

        # Module Version Dependency: Pester
        $pActualVersion   = Get-Module -Name 'Pester' | Select-Object -ExpandProperty 'Version'
        $pRequiredVersion = [System.Version] $IBHConfig.VerifyTask.PesterVersion
        assert ($pActualVersion -ge $pRequiredVersion) "The Pester module version $pActualVersion is outdated, please update to $pRequiredVersion or later!"

        # Module Version Dependency: PSScriptAnalyzer
        $saActualVersion   = Get-Module -Name 'PSScriptAnalyzer' | Select-Object -ExpandProperty 'Version'
        $saRequiredVersion = [System.Version] $IBHConfig.VerifyTask.ScriptAnalyzerVersion
        assert ($saActualVersion -ge $saRequiredVersion) "The PSScriptAnalyzer module version $saActualVersion is outdated, please update to $saRequiredVersion or later!"
    }
    else
    {
        Write-Warning 'Verify task is disabled, no meta tests before build!'
    }
}

## UNIT TEST
# Run all pester unit tests for the PowerShell module.
task Unit UnitTest
task UnitTest {

    $Host.UI.WriteLine()

    # Invoke the Pester unit tests
    $result = Invoke-IBHPesterUnitTest -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -OutputPath 'out'

    $Host.UI.WriteLine()

    assert ($result.FailedCount -eq 0) ('{0} failure(s) in Pester Unit tests' -f $result.FailedCount)
}

## INTEGRATION TEST
# Run all pester integration tests for the PowerShell module.
task Integration IntegrationTest
task IntegrationTest {

    $Host.UI.WriteLine()

    # Invoke the Pester integration tests
    $result = Invoke-IBHPesterIntegrationTest -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -OutputPath 'out'

    $Host.UI.WriteLine()

    assert ($result.FailedCount -eq 0) ('{0} failure(s) in Pester Integration tests' -f $result.FailedCount)
}

## SCHEMA TEST
# Test the PowerShell module schema.
task Schema SchemaTest
task SchemaTest {

    $Host.UI.WriteLine()

    # Invoke the module schema tests
    $result = Invoke-IBHModuleSchemaTest -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -TextFileExtension $IBHConfig.SchemaTestTask.TextFileExtension -ExcludePath $IBHConfig.SchemaTestTask.ExcludePath -OutputPath 'out'

    $Host.UI.WriteLine()

    assert ($result.FailedCount -eq 0) ('{0} failure(s) in Module Schema tests' -f $result.FailedCount)
}

## SCRIPT ANALYZER TEST
# Invoke the script analyzer for the PowerShell module.
task ScriptAnalyzer ScriptAnalyzerTest
task ScriptAnalyzerTest {

    $Host.UI.WriteLine()

    # Invoke the script analyzer, run all defined rules
    $result = Invoke-IBHScriptAnalyzerTest -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -Rule $IBHConfig.ScriptAnalyzerTestTask.ScriptAnalyzerRules -ExcludePath $IBHConfig.ScriptAnalyzerTestTask.ExcludePath -OutputPath 'out'

    $Host.UI.WriteLine()

    assert ($result.FailedCount -eq 0) ('{0} failure(s) in Script Analyzer tests' -f $result.FailedCount)
}

## APPROVE FOR RELEASE
# Verify if the module is ready to be released. It ensures that the module
# release notes are available, the git branch is clean and up-to-date. It also
# checks if the module version is set in the module definition.
task ApproveForRelease {

    if ($IBHConfig.ApproveForReleaseTask.Enabled)
    {
        $moduleVersion = Get-IBHModuleVersion -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName

        # Only verify the git status if we locally release the module. On a
        # CI/CD system this is not required and skipped.
        if ($Env:CI -ne 'true')
        {
            $gitPendingFile = Get-IBHGitPendingFile
            assert ($gitPendingFile -eq 0) ('Module is not ready to release, {0} pending file(s) are present in the repo!' -f $gitPendingFile)

            $gitBranch = Get-IBHGitBranch
            assert ($gitBranch -eq $IBHConfig.ApproveForReleaseTask.BranchName) ('Module is not ready to release, git branch should be on {0} but is {1}!  (git checkout {0})' -f $IBHConfig.ApproveForReleaseTask.BranchName, $gitBranch)

            $gitBehindBy = Get-IBHGitBehindBy
            assert ($gitBehindBy -eq 0) ('Module is not ready to release, git branch is behind by {0}!  (git pull)' -f $gitBehindBy)

            $gitAheadBy = Get-IBHGitAheadBy
            assert ($gitAheadBy -eq 0) ('Module is not ready to release, git branch is ahead by {0}!  (git push)' -f $gitAheadBy)

            $gitLocalTag = Test-IBHGitLocalTag -ModuleVersion $moduleVersion
            assert $gitLocalTag ('Module is not ready to release, tag {0} does not exist or is not on the last commit!  (git tag {0})' -f $moduleVersion)

            $gitRemoteTag = Test-IBHGitRemoteTag -ModuleVersion $moduleVersion
            assert $gitRemoteTag ('Module is not ready to release, tag {0} does not exist on origin!  (git push --tag)' -f $moduleVersion)
        }

        $changeLogVersion = Test-IBHChangeLogVersion -BuildRoot $IBHConfig.BuildRoot -ModuleVersion $moduleVersion
        assert $changeLogVersion ('Module is not ready to release, CHANGELOG.md does not contain the current version (and optionally date)!  (## {0})' -f $moduleVersion)

        if ($IBHConfig.GalleryReleaseTask.Enabled)
        {
            $galleryNames = Get-PSRepository | Select-Object -ExpandProperty 'Name'
            assert ($galleryNames -contains $IBHConfig.GalleryReleaseTask.Name) ('Module is not ready to release, PowerShell Gallery {0} is not registered!  (Register-PSRepository -Name "{0}" ...)' -f $IBHConfig.GalleryReleaseTask.Name)
        }
    }
    else
    {
        Write-Warning 'ApproveForRelease task is disabled, no approval tests before release!'
    }
}

## REPOSITORY RELEASE
# Release the module to the source code repository. For example to the GitHub
# Releases page.
task RepositoryRelease Verify, ApproveForRelease, {

    if ($IBHConfig.RepositoryReleaseTask.Enabled)
    {
        # Ensure the token is available, either directly or via a callback
        # function. It should be a SecureString.
        $token = $null
        if ($null -ne $IBHConfig.RepositoryReleaseTask.Token)
        {
            $token = $IBHConfig.RepositoryReleaseTask.Token
        }
        elseif ($null -ne $IBHConfig.RepositoryReleaseTask.TokenCallback)
        {
            $token = & $IBHConfig.RepositoryReleaseTask.TokenCallback
        }

        assert (-not [System.String]::IsNullOrWhiteSpace($IBHConfig.RepositoryReleaseTask.Type)) 'The repository type is missing, please set the variable $IBHConfig.RepositoryReleaseTask.Type'
        assert (-not [System.String]::IsNullOrWhiteSpace($IBHConfig.RepositoryReleaseTask.User)) 'The repository user is missing, please set the variable $IBHConfig.RepositoryReleaseTask.User'
        assert (-not [System.String]::IsNullOrWhiteSpace($IBHConfig.RepositoryReleaseTask.Name)) 'The repository name is missing, please set the variable $IBHConfig.RepositoryReleaseTask.Name'
        assert ($null -ne $token -and $token -is [System.Security.SecureString]) 'The repository token is missing, please set one of the following variables: $IBHConfig.RepositoryReleaseTask.Token or $IBHConfig.RepositoryReleaseTask.TokenCallback'

        Publish-IBHRepository -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -RepositoryType $IBHConfig.RepositoryReleaseTask.Type -RepositoryUser $IBHConfig.RepositoryReleaseTask.User -RepositoryName $IBHConfig.RepositoryReleaseTask.Name -RepositoryToken $token
    }
    else
    {
        Write-Warning 'RepositoryRelease task is disabled, no release to the repository!'
    }
}

## GALLERY RELEASE
# Release the module to the PowerShell Gallery. Normally this is the public
# PowerShell Gallery, but it can also be a private gallery.
task GalleryRelease Verify, ApproveForRelease, {

    if ($IBHConfig.GalleryReleaseTask.Enabled)
    {
        # Ensure the token is available, either directly or via a callback
        # function. It should be a SecureString.
        $token = $null
        if ($null -ne $IBHConfig.GalleryReleaseTask.Token)
        {
            $token = $IBHConfig.GalleryReleaseTask.Token
        }
        elseif ($null -ne $IBHConfig.GalleryReleaseTask.TokenCallback)
        {
            $token = & $IBHConfig.GalleryReleaseTask.TokenCallback
        }

        assert (-not [System.String]::IsNullOrWhiteSpace($IBHConfig.GalleryReleaseTask.Name)) 'The gallery name is missing, please set the variable $IBHConfig.GalleryReleaseTask.Name'
        assert ($null -ne $token -and $token -is [System.Security.SecureString]) 'The gallery token is missing, please set one of the following variables: $IBHConfig.GalleryReleaseTask.Token or $IBHConfig.GalleryReleaseTask.TokenCallback'

        Publish-IBHGalleryRelease -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -GalleryName $IBHConfig.GalleryReleaseTask.Name -GalleryToken $token
    }
    else
    {
        Write-Warning 'GalleryRelease task is disabled, no release to the gallery!'
    }
}

## ZIP FILE RELEASE
# Release the module to the local file system as zip file.
task ZipFileRelease {

    if ($IBHConfig.ZipFileReleaseTask.Enabled)
    {
        assert (-not [System.String]::IsNullOrWhiteSpace($IBHConfig.ZipFileReleaseTask.OutputPath)) 'The output path is missing, please set the variable $IBHConfig.ZipFileReleaseTask.OutputPath'

        Publish-IBHZipFileRelease -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -OutputPath $IBHConfig.ZipFileReleaseTask.OutputPath
    }
    else
    {
        Write-Warning 'ZipFileRelease task is disabled, no release to the local file system!'
    }
}

## LOCAL RELEASE
# Deploy a beta version as revision to the local module repository. For backward
# compatibility, the task name Deploy is also available, but it is deprecated
# and will be removed in future versions.
task Deploy LocalRelease
task LocalRelease {

    if ($IBHConfig.LocalReleaseTask.Enabled)
    {
        assert (-not [System.String]::IsNullOrWhiteSpace($IBHConfig.LocalReleaseTask.OutputPath)) 'The output path is missing, please set the variable $IBHConfig.LocalReleaseTask.OutputPath'

        Publish-IBHLocalRelease -BuildRoot $IBHConfig.BuildRoot -ModuleName $IBHConfig.ModuleName -OutputPath $IBHConfig.LocalReleaseTask.OutputPath
    }
    else
    {
        Write-Warning 'LocalRelease task is disabled, no release to the local module path!'
    }
}

#!/usr/bin/env pwsh
#Requires -Version 7.0
[CmdletBinding()]
param(
    [string[]]$Agent,
    [ValidateSet('global', 'local', 'both')]
    [string]$Scope = 'both',
    [string[]]$GlobalAgent,
    [string[]]$LocalAgent,
    [string]$Project,
    [switch]$DryRun,
    [switch]$Force,
    [Alias('h')]
    [switch]$Help
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$AdaptersDir = Join-Path $RepoRoot 'adapters'
$AssetsManifest = Join-Path $RepoRoot 'manifest' 'assets.json'
$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

$HelpText = @'
Portable agent ecosystem installer for Windows (PowerShell 7.x, dry-run safe)

Usage:
  pwsh -File scripts/install.ps1 -Help
  pwsh -File scripts/install.ps1 -DryRun -Agent all -Scope global
  pwsh -File scripts/install.ps1 -DryRun -Agent all -Scope local -Project ./example-project
  pwsh -File scripts/install.ps1 -DryRun -GlobalAgent opencode,codex -LocalAgent cursor,antigravity -Project ./example-project

Parameters:
  -Agent <ids|all>            Select agents for the requested scope(s).
  -Scope <global|local|both>  Install scope; default is both.
  -GlobalAgent <ids|all>      Explicit global-scope agent selection.
  -LocalAgent <ids|all>       Explicit local-scope agent selection.
  -Project <path>             Project root for local scope; default is current directory.
  -DryRun                     Print the plan only; never write or back up.
  -Force                      Back up and overwrite changed existing files; unchanged files are skipped.
  -Help                       Show this message.

With no selection parameters and an interactive terminal, a chooser is shown.
Existing changed files are skipped by default without writing backups; use
-Force to back up and overwrite them. Credential-bearing service configuration
and package directories are excluded before any source read, scan, log, output,
or copy. DCM is copied directly from the canonical source tree; no package
manager or runtime download is performed.
'@

function Fail-Installer {
    param([string]$Message)
    throw [System.InvalidOperationException]::new($Message)
}

function Parse-IdList {
    param([string[]]$Values)
    $result = [System.Collections.Generic.List[string]]::new()
    if (-not $Values) { return $result.ToArray() }
    foreach ($entry in $Values) {
        if ([string]::IsNullOrWhiteSpace($entry)) { continue }
        foreach ($part in ($entry -split ',')) {
            $trimmed = $part.Trim().ToLowerInvariant()
            if ($trimmed) { $result.Add($trimmed) }
        }
    }
    return $result.ToArray()
}

function Expand-Selection {
    param(
        [string[]]$Values,
        [string[]]$Available,
        [string]$Label
    )
    $requested = @(Parse-IdList -Values $Values)
    if ($requested -contains 'all') { return @($Available) }
    $unknown = @($requested | Where-Object { $Available -notcontains $_ })
    if ($unknown.Count -gt 0) {
        Fail-Installer "Unknown ${Label}: $($unknown -join ', ')"
    }
    return $requested
}

function Test-Excluded {
    param(
        [string]$LogicalPath,
        [string[]]$Patterns
    )
    $normalized = $LogicalPath.Replace('\', '/').ToLowerInvariant()
    foreach ($pattern in $Patterns) {
        try {
            if ([regex]::IsMatch($normalized, $pattern, [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)) {
                return $true
            }
        } catch {
            continue
        }
    }
    return $false
}

function Assert-Inside {
    param(
        [string]$Parent,
        [string]$Child,
        [string]$Label,
        [switch]$AllowEqual
    )
    $parentFull = [System.IO.Path]::GetFullPath($Parent)
    $childFull = [System.IO.Path]::GetFullPath($Child)
    $rel = [System.IO.Path]::GetRelativePath($parentFull, $childFull)
    if ($rel -eq '.') {
        if ($AllowEqual) { return }
        Fail-Installer "$Label escapes its allowed root."
    }
    if ($rel.StartsWith('..') -or [System.IO.Path]::IsPathRooted($rel)) {
        Fail-Installer "$Label escapes its allowed root."
    }
}

function Get-UserHome {
    return [Environment]::GetFolderPath([Environment+SpecialFolder]::UserProfile)
}

function Resolve-FullPathFromCwd {
    param([string]$InputPath)
    if ([System.IO.Path]::IsPathRooted($InputPath)) {
        return [System.IO.Path]::GetFullPath($InputPath)
    }
    return [System.IO.Path]::GetFullPath((Join-Path (Get-Location).Path $InputPath))
}

function Resolve-AdapterRoot {
    param(
        [pscustomobject]$Root,
        [string]$ProjectRoot
    )
    $userHome = Get-UserHome
    if ($Root.PSObject.Properties['variable'] -and $Root.variable) {
        $varName = [string]$Root.variable
        $envValue = [Environment]::GetEnvironmentVariable($varName)
        if (-not [string]::IsNullOrWhiteSpace($envValue)) {
            return [pscustomobject]@{
                Path  = (Resolve-FullPathFromCwd -InputPath $envValue)
                Label = "<$varName>"
            }
        }
        if ($varName -eq 'OPENCODE_CONFIG_HOME') {
            $xdg = [Environment]::GetEnvironmentVariable('XDG_CONFIG_HOME')
            if (-not [string]::IsNullOrWhiteSpace($xdg)) {
                return [pscustomobject]@{
                    Path  = (Resolve-FullPathFromCwd -InputPath (Join-Path $xdg 'opencode'))
                    Label = '<XDG_CONFIG_HOME>/opencode'
                }
            }
        }
        $parts = @($Root.fallback | ForEach-Object { if ($_ -eq 'HOME') { $userHome } else { [string]$_ } })
        $resolved = $parts[0]
        for ($i = 1; $i -lt $parts.Count; $i++) {
            $resolved = Join-Path $resolved $parts[$i]
        }
        return [pscustomobject]@{
            Path  = [System.IO.Path]::GetFullPath($resolved)
            Label = "<$varName>"
        }
    }
    if ($Root.PSObject.Properties['homeRelative'] -and $Root.homeRelative) {
        $parts = @($Root.homeRelative | ForEach-Object { [string]$_ })
        $resolved = $userHome
        foreach ($part in $parts) { $resolved = Join-Path $resolved $part }
        return [pscustomobject]@{
            Path  = [System.IO.Path]::GetFullPath($resolved)
            Label = "<HOME>/$($parts -join '/')"
        }
    }
    if ($Root.PSObject.Properties['projectRelative'] -and $null -ne $Root.projectRelative) {
        $parts = @(([string]$Root.projectRelative -split '/') | Where-Object { $_ -and $_ -ne '.' })
        $resolved = $ProjectRoot
        foreach ($part in $parts) { $resolved = Join-Path $resolved $part }
        $label = if ($parts.Count -gt 0) { "<PROJECT_ROOT>/$($parts -join '/')" } else { '<PROJECT_ROOT>' }
        return [pscustomobject]@{
            Path  = [System.IO.Path]::GetFullPath($resolved)
            Label = $label
        }
    }
    Fail-Installer 'Adapter root descriptor is unsupported.'
}

function Load-Adapters {
    $result = [ordered]@{}
    $dirs = Get-ChildItem -LiteralPath $AdaptersDir -Directory | Sort-Object Name
    foreach ($dir in $dirs) {
        $manifestPath = Join-Path $dir.FullName 'manifest.json'
        if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { continue }
        try {
            $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding utf8 | ConvertFrom-Json
            if ($manifest.id -and $manifest.scopes) {
                $result[[string]$manifest.id] = $manifest
            }
        } catch {
            continue
        }
    }
    return $result
}

function Get-SourceList {
    param($Source)
    if ($Source -is [System.Array]) {
        return @($Source | ForEach-Object { [string]$_ })
    }
    return @([string]$Source)
}

function Collect-SourceFiles {
    param(
        [string]$LogicalSource,
        [string[]]$Patterns,
        [System.Collections.Generic.List[string]]$Excluded
    )
    if (Test-Excluded -LogicalPath $LogicalSource -Patterns $Patterns) {
        $Excluded.Add($LogicalSource)
        return @()
    }
    $sourcePath = [System.IO.Path]::GetFullPath((Join-Path $RepoRoot $LogicalSource))
    Assert-Inside -Parent $RepoRoot -Child $sourcePath -Label "Source $LogicalSource"
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        Fail-Installer "Source path not found: $LogicalSource"
    }
    $item = Get-Item -LiteralPath $sourcePath -Force
    if (-not $item.PSIsContainer) {
        return @([pscustomobject]@{ Absolute = $item.FullName; Relative = '' })
    }

    $files = [System.Collections.Generic.List[pscustomobject]]::new()
    function Visit-Dir {
        param([string]$Directory, [string]$Prefix)
        $entries = Get-ChildItem -LiteralPath $Directory -Force | Sort-Object Name
        foreach ($entry in $entries) {
            if ($entry.Name -eq '.gitkeep') { continue }
            $logical = if ($Prefix) { "$Prefix/$($entry.Name)" } else { $entry.Name }
            $fullLogical = "$LogicalSource/$logical"
            if (Test-Excluded -LogicalPath $fullLogical -Patterns $Patterns) {
                $Excluded.Add($fullLogical)
                continue
            }
            if ($entry.PSIsContainer) {
                Visit-Dir -Directory $entry.FullName -Prefix $logical
            } else {
                $files.Add([pscustomobject]@{ Absolute = $entry.FullName; Relative = $logical })
            }
        }
    }
    Visit-Dir -Directory $sourcePath -Prefix ''
    return $files.ToArray()
}

function Collect-AllSourceFiles {
    param(
        [string[]]$Sources,
        [string[]]$Patterns,
        [System.Collections.Generic.List[string]]$Excluded
    )
    $collected = [System.Collections.Generic.List[pscustomobject]]::new()
    foreach ($src in $Sources) {
        foreach ($item in (Collect-SourceFiles -LogicalSource $src -Patterns $Patterns -Excluded $Excluded)) {
            $collected.Add([pscustomobject]@{
                Absolute    = $item.Absolute
                Relative    = $item.Relative
                LogicalBase = $src
            })
        }
    }
    return $collected.ToArray()
}

function Render-CombinedInstructions {
    param(
        [string[]]$Sources,
        [string[]]$Patterns,
        [string]$Style,
        [string]$Trigger,
        [System.Collections.Generic.List[string]]$Excluded
    )
    $sections = [System.Collections.Generic.List[string]]::new()
    foreach ($src in $Sources) {
        $files = @(Collect-SourceFiles -LogicalSource $src -Patterns $Patterns -Excluded $Excluded |
            Where-Object {
                $name = if ($_.Relative) { $_.Relative } else { $_.Absolute }
                $name.ToLowerInvariant().EndsWith('.md')
            } |
            Sort-Object { $_.Relative })
        foreach ($file in $files) {
            $text = [System.IO.File]::ReadAllText($file.Absolute, $Utf8NoBom).Replace("`r`n", "`n").Trim()
            if ($text) { $sections.Add($text) }
        }
    }
    if ($sections.Count -eq 0) { return $null }

    $body = $sections -join "`n`n"
    if ($Style -eq 'cursor') {
        return "---`ndescription: Portable agent ecosystem instructions`nalwaysApply: true`n---`n`n$body`n"
    }
    if ($Style -eq 'antigravity') {
        $ruleTrigger = if ($Trigger) { $Trigger } else { 'always_on' }
        return "---`ntrigger: $ruleTrigger`ndescription: Portable agent ecosystem instructions`n---`n`n$body`n"
    }
    return "# Portable Agent Ecosystem Instructions`n`n$body`n"
}

function Render-OpenCodeConfig {
    param(
        [string]$SourcePath,
        [hashtable]$Variables
    )
    $content = [System.IO.File]::ReadAllText($SourcePath, $Utf8NoBom)
    foreach ($key in $Variables.Keys) {
        $normalized = ([string]$Variables[$key]).Replace('\', '/')
        $content = $content.Replace("{{$key}}", $normalized)
    }
    return $content
}

function Render-SkillName {
    param(
        [string]$SourcePath,
        [string]$RelativePath
    )
    $content = [System.IO.File]::ReadAllText($SourcePath, $Utf8NoBom)
    $segments = @($RelativePath -split '[\\/]+')
    if ($segments[-1].ToLowerInvariant() -ne 'skill.md') {
        return $content
    }
    if ($segments.Count -lt 2 -or [string]::IsNullOrEmpty($segments[-2])) {
        Fail-Installer "Skill has no parent directory: $RelativePath"
    }
    $skillId = $segments[-2]
    $match = [regex]::Match($content, '^(---\r?\n)([\s\S]*?)(\r?\n---(?:\r?\n|$))')
    if (-not $match.Success) {
        Fail-Installer "Skill frontmatter is missing: $RelativePath"
    }
    $prefix = $match.Groups[1].Value
    $body = $match.Groups[2].Value
    if (-not [regex]::IsMatch($body, '^[ \t]*name:[ \t]*', [System.Text.RegularExpressions.RegexOptions]::Multiline)) {
        Fail-Installer "Skill name field is missing: $RelativePath"
    }
    $updatedBody = [regex]::Replace(
        $body,
        '^([ \t]*name:[ \t]*)[^\r\n]*',
        "`${1}$skillId",
        [System.Text.RegularExpressions.RegexOptions]::Multiline
    )
    return $content.Substring(0, $prefix.Length) + $updatedBody + $content.Substring($prefix.Length + $body.Length)
}

function Render-PortableAgent {
    param(
        [string]$SourcePath,
        [string]$RelativePath
    )
    $content = [System.IO.File]::ReadAllText($SourcePath, $Utf8NoBom).Replace("`r`n", "`n")
    $filename = if ($RelativePath) { ($RelativePath -split '[\\/]+')[-1] } else { [System.IO.Path]::GetFileName($SourcePath) }
    $agentId = [regex]::Replace($filename, '\.md$', '', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    $match = [regex]::Match($content, '^---\n([\s\S]*?)\n---\n?([\s\S]*)$')
    if (-not $match.Success) { return $content }
    $fm = $match.Groups[1].Value
    $body = $match.Groups[2].Value.TrimStart("`n")
    $descMatch = [regex]::Match($fm, '^[ \t]*description:[ \t]*(.+)$', [System.Text.RegularExpressions.RegexOptions]::Multiline)
    $description = if ($descMatch.Success) { $descMatch.Groups[1].Value.Trim() } else { "$agentId agent" }
    return "---`nname: $agentId`ndescription: $description`n---`n`n$body"
}

function Render-CopilotPrompt {
    param([string]$SourcePath)
    $content = [System.IO.File]::ReadAllText($SourcePath, $Utf8NoBom).Replace("`r`n", "`n")
    $match = [regex]::Match($content, '^---\n([\s\S]*?)\n---\n?([\s\S]*)$')
    if (-not $match.Success) { return $content }
    $keptLines = @($match.Groups[1].Value -split "`n" | Where-Object { $_ -notmatch '^[ \t]*agent:' })
    $body = $match.Groups[2].Value.TrimStart("`n")
    if ($keptLines.Count -gt 0) {
        return "---`n$($keptLines -join "`n")`n---`n`n$body"
    }
    return $body
}

function Test-DestinationMatches {
    param(
        [string]$Path,
        [pscustomobject]$Item
    )
    try {
        if ($null -ne $Item.Content) {
            $existing = [System.IO.File]::ReadAllText($Path, $Utf8NoBom)
            return ($existing -ceq $Item.Content)
        }
        if ($Item.Absolute) {
            $installedBytes = [System.IO.File]::ReadAllBytes($Path)
            $sourceBytes = [System.IO.File]::ReadAllBytes($Item.Absolute)
            if ($installedBytes.Length -ne $sourceBytes.Length) { return $false }
            for ($i = 0; $i -lt $installedBytes.Length; $i++) {
                if ($installedBytes[$i] -ne $sourceBytes[$i]) { return $false }
            }
            return $true
        }
    } catch {
        return $false
    }
    return $false
}

function Backup-ExistingFile {
    param([string]$Path)
    $stamp = [DateTime]::UtcNow.ToString('yyyy-MM-ddTHH-mm-ss-fffZ')
    $candidate = "$Path.agent-ecosystem.bak-$stamp"
    $counter = 1
    while (Test-Path -LiteralPath $candidate) {
        $candidate = "$Path.agent-ecosystem.bak-$stamp-$counter"
        $counter++
    }
    [System.IO.File]::Copy($Path, $candidate, $false)
    return $candidate
}

try {
    if ($Help) {
        Write-Output $HelpText
        exit 0
    }

    $hasAgent = $PSBoundParameters.ContainsKey('Agent')
    $hasGlobalAgent = $PSBoundParameters.ContainsKey('GlobalAgent')
    $hasLocalAgent = $PSBoundParameters.ContainsKey('LocalAgent')
    $scopeExplicit = $PSBoundParameters.ContainsKey('Scope')

    if ($hasAgent -and ($hasGlobalAgent -or $hasLocalAgent)) {
        Fail-Installer 'Do not combine -Agent with -GlobalAgent or -LocalAgent.'
    }

    $assetManifest = Get-Content -LiteralPath $AssetsManifest -Raw -Encoding utf8 | ConvertFrom-Json
    $patterns = @($assetManifest.exclusions | ForEach-Object { [string]$_.pattern })

    $adapters = Load-Adapters
    $available = @($adapters.Keys | Sort-Object)

    $selectedInteractiveAgents = @()
    $selectedInteractiveScope = $Scope
    if (-not $hasAgent -and -not $hasGlobalAgent -and -not $hasLocalAgent) {
        if ([Console]::IsInputRedirected) {
            Fail-Installer 'No agent selection was supplied and the terminal is not interactive. Use -Agent, -GlobalAgent, or -LocalAgent.'
        }
        $rawAgents = Read-Host "Agents ($($available -join ', ') or all)"
        $selectedInteractiveAgents = @(Parse-IdList -Values @($rawAgents))
        if (-not $scopeExplicit) {
            $rawScope = ("$(Read-Host 'Scope (global/local/both)')").Trim().ToLowerInvariant()
            if ($rawScope -notin @('global', 'local', 'both')) {
                Fail-Installer 'Interactive scope must be global, local, or both.'
            }
            $selectedInteractiveScope = $rawScope
        }
    }

    $projectRoot = if ($Project) { Resolve-FullPathFromCwd -InputPath $Project } else { (Get-Location).Path }
    $openCodeHome = (Resolve-AdapterRoot -Root ([pscustomobject]@{
        variable = 'OPENCODE_CONFIG_HOME'
        fallback = @('HOME', '.config', 'opencode')
    }) -ProjectRoot $projectRoot).Path
    $templateVariables = @{
        OPENCODE_CONFIG_HOME = $openCodeHome
        HOME                 = (Get-UserHome)
        PROJECT_ROOT         = $projectRoot
    }

    $scopeAgents = @{ global = @(); local = @() }
    if ($hasGlobalAgent) {
        $scopeAgents['global'] = @(Expand-Selection -Values $GlobalAgent -Available $available -Label 'global agent')
    }
    if ($hasLocalAgent) {
        $scopeAgents['local'] = @(Expand-Selection -Values $LocalAgent -Available $available -Label 'local agent')
    }
    if (-not $hasGlobalAgent -and -not $hasLocalAgent) {
        $ids = @(if ($hasAgent) {
            Expand-Selection -Values $Agent -Available $available -Label 'agent'
        } elseif ($selectedInteractiveAgents.Count -gt 0) {
            Expand-Selection -Values $selectedInteractiveAgents -Available $available -Label 'agent'
        })
        $wantedScopes = if ($selectedInteractiveScope -eq 'both') { @('global', 'local') } else { @($selectedInteractiveScope) }
        foreach ($sc in $wantedScopes) { $scopeAgents[$sc] = @($ids) }
    }

    if (@($scopeAgents['global']).Count -eq 0 -and @($scopeAgents['local']).Count -eq 0) {
        Fail-Installer 'No agents were selected.'
    }

    $plan = [System.Collections.Generic.List[pscustomobject]]::new()
    $excluded = [System.Collections.Generic.List[string]]::new()
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $agentSurfaces = [ordered]@{}

    foreach ($sc in @('global', 'local')) {
        foreach ($agentId in $scopeAgents[$sc]) {
            $manifest = $adapters[$agentId]
            if (-not $manifest.scopes.PSObject.Properties[$sc]) { continue }
            $scopeConfig = $manifest.scopes.$sc
            if (-not $scopeConfig) { continue }
            $agentSurfaces[$agentId] = @($manifest.surfaces)
            $root = Resolve-AdapterRoot -Root $scopeConfig.root -ProjectRoot $projectRoot

            foreach ($component in $scopeConfig.components) {
                $allowedSources = [System.Collections.Generic.List[string]]::new()
                foreach ($src in (Get-SourceList -Source $component.source)) {
                    if (Test-Excluded -LogicalPath $src -Patterns $patterns) {
                        $excluded.Add($src)
                    } else {
                        $allowedSources.Add($src)
                    }
                }
                if ($allowedSources.Count -eq 0) { continue }
                if (Test-Excluded -LogicalPath ([string]$component.destination) -Patterns $patterns) {
                    $excluded.Add([string]$component.destination)
                    continue
                }

                $destination = [System.IO.Path]::GetFullPath((Join-Path $root.Path ([string]$component.destination)))
                Assert-Inside -Parent $root.Path -Child $destination -Label "$agentId $sc destination" -AllowEqual

                $transform = if ($component.PSObject.Properties['transform'] -and $component.transform) { [string]$component.transform } else { 'copy' }
                $trigger = if ($component.PSObject.Properties['trigger']) { [string]$component.trigger } else { '' }
                $files = [System.Collections.Generic.List[pscustomobject]]::new()

                if ($transform -in @('agents-md', 'cursor-rule', 'antigravity-rule')) {
                    Assert-Inside -Parent $root.Path -Child $destination -Label "$agentId $sc destination"
                    $style = switch ($transform) {
                        'cursor-rule'      { 'cursor' }
                        'antigravity-rule' { 'antigravity' }
                        default            { 'plain' }
                    }
                    $content = Render-CombinedInstructions -Sources $allowedSources.ToArray() -Patterns $patterns -Style $style -Trigger $trigger -Excluded $excluded
                    if ($null -ne $content) {
                        $files.Add([pscustomobject]@{
                            Absolute      = $null
                            Destination   = $destination
                            Content       = $content
                            LogicalSource = ($allowedSources.ToArray() -join ' + ')
                        })
                    }
                } elseif ($transform -eq 'opencode-config') {
                    foreach ($src in (Collect-AllSourceFiles -Sources $allowedSources.ToArray() -Patterns $patterns -Excluded $excluded)) {
                        $target = if ($src.Relative) { Join-Path $destination $src.Relative } else { $destination }
                        $target = [System.IO.Path]::GetFullPath($target)
                        Assert-Inside -Parent $root.Path -Child $target -Label "$agentId $sc destination"
                        $files.Add([pscustomobject]@{
                            Absolute      = $null
                            Destination   = $target
                            Content       = (Render-OpenCodeConfig -SourcePath $src.Absolute -Variables $templateVariables)
                            LogicalSource = if ($src.Relative) { "$($src.LogicalBase)/$($src.Relative)" } else { $src.LogicalBase }
                        })
                    }
                } elseif ($transform -eq 'skill-name') {
                    foreach ($src in (Collect-AllSourceFiles -Sources $allowedSources.ToArray() -Patterns $patterns -Excluded $excluded)) {
                        $target = if ($src.Relative) { Join-Path $destination $src.Relative } else { $destination }
                        $target = [System.IO.Path]::GetFullPath($target)
                        Assert-Inside -Parent $root.Path -Child $target -Label "$agentId $sc destination"
                        $files.Add([pscustomobject]@{
                            Absolute      = $null
                            Destination   = $target
                            Content       = (Render-SkillName -SourcePath $src.Absolute -RelativePath $src.Relative)
                            LogicalSource = if ($src.Relative) { "$($src.LogicalBase)/$($src.Relative)" } else { $src.LogicalBase }
                        })
                    }
                } elseif ($transform -in @('agent-file', 'copilot-agent')) {
                    foreach ($src in (Collect-AllSourceFiles -Sources $allowedSources.ToArray() -Patterns $patterns -Excluded $excluded)) {
                        $rel = $src.Relative
                        if ($transform -eq 'copilot-agent' -and $rel) {
                            $rel = [regex]::Replace($rel, '\.md$', '.agent.md', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                        }
                        $target = if ($rel) { Join-Path $destination $rel } else { $destination }
                        $target = [System.IO.Path]::GetFullPath($target)
                        Assert-Inside -Parent $root.Path -Child $target -Label "$agentId $sc destination"
                        $files.Add([pscustomobject]@{
                            Absolute      = $null
                            Destination   = $target
                            Content       = (Render-PortableAgent -SourcePath $src.Absolute -RelativePath $src.Relative)
                            LogicalSource = if ($src.Relative) { "$($src.LogicalBase)/$($src.Relative)" } else { $src.LogicalBase }
                        })
                    }
                } elseif ($transform -eq 'copilot-prompt') {
                    foreach ($src in (Collect-AllSourceFiles -Sources $allowedSources.ToArray() -Patterns $patterns -Excluded $excluded)) {
                        $rel = $src.Relative
                        if ($rel) {
                            $rel = [regex]::Replace($rel, '\.md$', '.prompt.md', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                        }
                        $target = if ($rel) { Join-Path $destination $rel } else { $destination }
                        $target = [System.IO.Path]::GetFullPath($target)
                        Assert-Inside -Parent $root.Path -Child $target -Label "$agentId $sc destination"
                        $files.Add([pscustomobject]@{
                            Absolute      = $null
                            Destination   = $target
                            Content       = (Render-CopilotPrompt -SourcePath $src.Absolute)
                            LogicalSource = if ($src.Relative) { "$($src.LogicalBase)/$($src.Relative)" } else { $src.LogicalBase }
                        })
                    }
                } else {
                    foreach ($src in (Collect-AllSourceFiles -Sources $allowedSources.ToArray() -Patterns $patterns -Excluded $excluded)) {
                        $target = if ($src.Relative) { Join-Path $destination $src.Relative } else { $destination }
                        $target = [System.IO.Path]::GetFullPath($target)
                        Assert-Inside -Parent $root.Path -Child $target -Label "$agentId $sc destination"
                        $files.Add([pscustomobject]@{
                            Absolute      = $src.Absolute
                            Destination   = $target
                            Content       = $null
                            LogicalSource = if ($src.Relative) { "$($src.LogicalBase)/$($src.Relative)" } else { $src.LogicalBase }
                        })
                    }
                }

                foreach ($file in $files) {
                    $key = "$sc|$($file.Destination)"
                    if (-not $seen.Add($key)) { continue }

                    if (Test-Path -LiteralPath $file.Destination -PathType Container) {
                        Fail-Installer "Destination exists as a directory: $($file.Destination)"
                    }
                    $exists = Test-Path -LiteralPath $file.Destination -PathType Leaf
                    $unchanged = $exists -and (Test-DestinationMatches -Path $file.Destination -Item $file)
                    $action = if ($unchanged) {
                        'unchanged'
                    } elseif ($exists) {
                        if ($Force) { 'backup+overwrite' } else { 'skip' }
                    } else {
                        'create'
                    }
                    $destRel = [System.IO.Path]::GetRelativePath($root.Path, $file.Destination).Replace('\', '/')
                    $plan.Add([pscustomobject]@{
                        Agent         = $agentId
                        Scope         = $sc
                        Transform     = $transform
                        LogicalSource = $file.LogicalSource
                        Destination   = $file.Destination
                        Label         = "$($root.Label)/$destRel"
                        Content       = $file.Content
                        Absolute      = $file.Absolute
                        Exists        = $exists
                        Action        = $action
                    })
                }
            }
        }
    }

    $prefix = if ($DryRun) { '[dry-run]' } else { '[install]' }
    if ($agentSurfaces.Count -gt 0) {
        $surfaceSummary = ($agentSurfaces.Keys | ForEach-Object { "$_ ($($agentSurfaces[$_] -join ', '))" }) -join '; '
        Write-Output "$prefix surfaces: $surfaceSummary"
    }
    foreach ($item in $plan) {
        Write-Output "$prefix $($item.Agent)/$($item.Scope): $($item.LogicalSource) -> $($item.Label) ($($item.Transform), $($item.Action))"
    }
    if ($excluded.Count -gt 0) {
        Write-Output "$prefix excluded (never read): $($excluded.Count) path(s): $($excluded -join ', ')"
    }
    Write-Output "$prefix $($plan.Count) planned destination(s)."

    if ($DryRun) {
        Write-Output '[dry-run] No files were written or backed up.'
    } else {
        foreach ($item in $plan) {
            if (Test-Excluded -LogicalPath $item.LogicalSource -Patterns $patterns) { continue }
            if ($item.Action -in @('unchanged', 'skip')) { continue }
            if ($item.Exists) {
                $null = Backup-ExistingFile -Path $item.Destination
            }
            $parentDir = [System.IO.Path]::GetDirectoryName($item.Destination)
            if ($parentDir -and -not (Test-Path -LiteralPath $parentDir)) {
                $null = [System.IO.Directory]::CreateDirectory($parentDir)
            }
            if ($null -ne $item.Content) {
                $temp = "$($item.Destination).installer.tmp-$PID-$([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())"
                try {
                    [System.IO.File]::WriteAllText($temp, $item.Content, $Utf8NoBom)
                    [System.IO.File]::Move($temp, $item.Destination, $true)
                } catch {
                    if (Test-Path -LiteralPath $temp) {
                        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
                    }
                    throw
                }
            } else {
                [System.IO.File]::Copy($item.Absolute, $item.Destination, $true)
            }
        }
        Write-Output '[install] Completed with skip-by-default and backup-before-overwrite rules applied.'
    }
} catch {
    [Console]::Error.WriteLine("Installer error: $($_.Exception.Message)")
    exit 1
}

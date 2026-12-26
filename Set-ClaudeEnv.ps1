param(
    [switch]$NoPause,
    [switch]$Show
)

$ErrorActionPreference = 'Stop'

$LaunchPath = Join-Path $env:LOCALAPPDATA 'Strata\launch\ist-das-2-25bpw-256k.json'
$ClaudeSettingsPath = Join-Path $env:USERPROFILE '.claude\settings.json'
$VsCodeSettingsPath = Join-Path $env:APPDATA 'Code\User\settings.json'
$Capabilities = 'effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking'

function Write-Step([string]$text) {
    Write-Host $text
}

function Read-JsonFile([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    $raw = Get-Content -LiteralPath $path -Raw
    if ([string]::IsNullOrWhiteSpace($raw)) { return [pscustomobject]@{} }
    return $raw | ConvertFrom-Json
}

function Write-JsonFile([string]$path, $object) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir | Out-Null
    }
    $json = $object | ConvertTo-Json -Depth 20
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [System.IO.File]::WriteAllText($path, $json + [Environment]::NewLine, $utf8)
}

function Set-Note($object, [string]$name, $value) {
    if ($null -eq $object) { $object = [pscustomobject]@{} }
    if ($object.PSObject.Properties[$name]) {
        $object.$name = $value
    } else {
        $object | Add-Member -NotePropertyName $name -NotePropertyValue $value
    }
    return $object
}

function Get-LaunchKey {
    if (-not (Test-Path -LiteralPath $LaunchPath)) {
        throw "Launch file not found: $LaunchPath"
    }
    $cfg = Read-JsonFile $LaunchPath
    $key = [string]$cfg.api_key
    if ([string]::IsNullOrWhiteSpace($key)) {
        throw "Launch file has no api_key: $LaunchPath"
    }
    return $key
}

function Get-LaunchPort {
    if (-not (Test-Path -LiteralPath $LaunchPath)) { return 8081 }
    $cfg = Read-JsonFile $LaunchPath
    if ($cfg.port) { return [int]$cfg.port }
    return 8081
}

function Get-ClaudeEnv([string]$key, [int]$port) {
    return [ordered]@{
        ANTHROPIC_BASE_URL = "http://127.0.0.1:$port"
        ANTHROPIC_AUTH_TOKEN = $key
        ANTHROPIC_MODEL = 'strata'
        ANTHROPIC_SMALL_FAST_MODEL = 'strata'
        ANTHROPIC_DEFAULT_SONNET_MODEL = 'strata'
        ANTHROPIC_DEFAULT_OPUS_MODEL = 'strata'
        ANTHROPIC_DEFAULT_HAIKU_MODEL = 'strata'
        ANTHROPIC_DEFAULT_FABLE_MODEL = 'strata'
        ANTHROPIC_DEFAULT_SONNET_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_DEFAULT_HAIKU_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_DEFAULT_FABLE_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_CUSTOM_MODEL_OPTION = 'strata'
        ANTHROPIC_CUSTOM_MODEL_OPTION_SUPPORTED_CAPABILITIES = $Capabilities
        CLAUDE_CODE_SUBAGENT_MODEL = 'strata'
        CLAUDE_CODE_ALWAYS_ENABLE_EFFORT = '1'
        CLAUDE_CODE_MAX_CONTEXT_TOKENS = '1048576'
        CLAUDE_CODE_MAX_OUTPUT_TOKENS = '131072'
        CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = '1'
        CLAUDE_CODE_EFFORT_LEVEL = 'max'
        DISABLE_AUTOUPDATER = '1'
        DISABLE_TELEMETRY = '1'
    }
}

function Show-UserEnv($names) {
    Write-Step 'Windows user environment:'
    foreach ($name in $names) {
        $value = [Environment]::GetEnvironmentVariable($name, 'User')
        if ([string]::IsNullOrEmpty($value)) {
            Write-Step "  $name = <unset>"
        } elseif ($name -match 'TOKEN|KEY') {
            Write-Step "  $name = <set>"
        } else {
            Write-Step "  $name = $value"
        }
    }
}

function Set-UserEnv($envMap) {
    foreach ($name in $envMap.Keys) {
        [Environment]::SetEnvironmentVariable($name, [string]$envMap[$name], 'User')
        Set-Item -Path "Env:$name" -Value ([string]$envMap[$name])
    }
    if (-not ('Win32.NativeMethods' -as [type])) {
        Add-Type -Namespace Win32 -Name NativeMethods -MemberDefinition @'
[DllImport("user32.dll", SetLastError=true, CharSet=CharSet.Auto)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
    }
    $result = [UIntPtr]::Zero
    [void][Win32.NativeMethods]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'Environment', 2, 5000, [ref]$result)
}

function Merge-ClaudeSettings($envMap) {
    $settings = Read-JsonFile $ClaudeSettingsPath
    if ($null -eq $settings) { $settings = [pscustomobject]@{} }

    $envObject = $settings.env
    if ($null -eq $envObject) { $envObject = [pscustomobject]@{} }
    foreach ($name in $envMap.Keys) {
        $envObject = Set-Note $envObject $name ([string]$envMap[$name])
    }
    $settings = Set-Note $settings 'env' $envObject

    $permissions = $settings.permissions
    if ($null -eq $permissions) { $permissions = [pscustomobject]@{} }
    $permissions = Set-Note $permissions 'defaultMode' 'bypassPermissions'
    $settings = Set-Note $settings 'permissions' $permissions

    $settings = Set-Note $settings 'model' 'fable'
    $settings = Set-Note $settings 'enableWorkflows' $true
    $settings = Set-Note $settings 'ultracode' $true

    $modelSettings = $settings.modelSettings
    if ($null -eq $modelSettings) { $modelSettings = [pscustomobject]@{} }
    $strata = $modelSettings.strata
    if ($null -eq $strata) { $strata = [pscustomobject]@{} }
    $strata = Set-Note $strata 'effortLevel' 'max'
    $modelSettings = Set-Note $modelSettings 'strata' $strata
    $settings = Set-Note $settings 'modelSettings' $modelSettings

    Write-JsonFile $ClaudeSettingsPath $settings
}

function Merge-VsCodeSettings($envMap) {
    $settings = Read-JsonFile $VsCodeSettingsPath
    if ($null -eq $settings) { $settings = [pscustomobject]@{} }

    $settings = Set-Note $settings 'claudeCode.newLook' $true
    $settings = Set-Note $settings 'claudeCode.hideOnboarding' $true
    $settings = Set-Note $settings 'claudeCode.disableLoginPrompt' $true
    $settings = Set-Note $settings 'claudeCode.allowDangerouslySkipPermissions' $true
    $settings = Set-Note $settings 'claudeCode.initialPermissionMode' 'bypassPermissions'

    $existing = @()
    if ($settings.PSObject.Properties['claudeCode.environmentVariables'] -and $settings.'claudeCode.environmentVariables') {
        $existing = @($settings.'claudeCode.environmentVariables')
    }

    $kept = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    foreach ($item in $existing) {
        $name = [string]$item.name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        if ($envMap.Contains($name)) { continue }
        $kept.Add($item)
        $seen[$name] = $true
    }
    foreach ($name in $envMap.Keys) {
        $kept.Add([pscustomobject]@{ name = $name; value = [string]$envMap[$name] })
    }
    $settings = Set-Note $settings 'claudeCode.environmentVariables' $kept.ToArray()

    Write-JsonFile $VsCodeSettingsPath $settings
}

try {
    $key = Get-LaunchKey
    $port = Get-LaunchPort
    $envMap = Get-ClaudeEnv $key $port

    if ($Show) {
        Show-UserEnv @($envMap.Keys)
        exit 0
    }

    Set-UserEnv $envMap
    Merge-ClaudeSettings $envMap
    Merge-VsCodeSettings $envMap

    Write-Step "Wrote Windows user environment variables for port $port."
    Write-Step "Merged $ClaudeSettingsPath"
    Write-Step "Merged $VsCodeSettingsPath"
    Write-Step 'The API key was read from the launch file and was not printed.'
    Write-Step 'Open a new terminal and reload VS Code before starting Claude Code.'
    Show-UserEnv @($envMap.Keys)
    $code = 0
} catch {
    Write-Step $_.Exception.Message
    $code = 1
}

if (-not $NoPause) {
    Write-Host ''
    [void](Read-Host 'Press Enter to close')
}
exit $code

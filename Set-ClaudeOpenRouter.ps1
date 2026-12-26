param(
    [switch]$NoPause,
    [switch]$Show,
    [switch]$Yes
)

$ErrorActionPreference = 'Stop'

$ConfigPath = Join-Path $PSScriptRoot 'openrouter-claude.json'
$ClaudeDir = Join-Path $env:USERPROFILE '.claude'
$ClaudeSettingsPath = Join-Path $ClaudeDir 'settings.json'
$VsCodeSettingsPath = Join-Path $env:APPDATA 'Code\User\settings.json'
$Capabilities = 'effort,xhigh_effort,max_effort,thinking,adaptive_thinking,interleaved_thinking'
$OpenRouterConfig = $null

function Write-Step([string]$text) {
    Write-Host $text
}

function Read-JsonFile([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    $raw = Get-Content -LiteralPath $path -Raw
    if ([string]::IsNullOrWhiteSpace($raw)) { return [pscustomobject]@{} }
    return $raw | ConvertFrom-Json
}

function ConvertTo-JsonString([string]$text) {
    $escaped = $text.Replace('\', '\\').Replace('"', '\"').Replace("`r", '\r').Replace("`n", '\n').Replace("`t", '\t')
    return '"' + $escaped + '"'
}

function ConvertTo-PrettyJson($value, [int]$indent = 0) {
    $pad = '  ' * $indent
    $inner = '  ' * ($indent + 1)

    if ($null -eq $value) { return 'null' }
    if ($value -is [bool]) { return $(if ($value) { 'true' } else { 'false' }) }
    if ($value -is [byte] -or $value -is [int16] -or $value -is [int] -or $value -is [long] -or $value -is [decimal] -or $value -is [double] -or $value -is [single]) {
        return [System.Convert]::ToString($value, [System.Globalization.CultureInfo]::InvariantCulture)
    }
    if ($value -is [string]) { return ConvertTo-JsonString $value }

    if ($value -is [System.Collections.IDictionary]) {
        $keys = @($value.Keys)
        if ($keys.Count -eq 0) { return '{}' }
        $lines = foreach ($key in $keys) {
            $inner + (ConvertTo-JsonString ([string]$key)) + ': ' + (ConvertTo-PrettyJson $value[$key] ($indent + 1))
        }
        return "{`n" + ($lines -join ",`n") + "`n" + $pad + '}'
    }

    if (($value -is [System.Collections.IEnumerable]) -and -not ($value -is [string])) {
        $items = @($value)
        if ($items.Count -eq 0) { return '[]' }
        $lines = foreach ($item in $items) {
            $inner + (ConvertTo-PrettyJson $item ($indent + 1))
        }
        return "[`n" + ($lines -join ",`n") + "`n" + $pad + ']'
    }

    $props = @($value.PSObject.Properties | Where-Object { $_.MemberType -eq 'NoteProperty' })
    if ($props.Count -eq 0) { return '{}' }
    $lines = foreach ($prop in $props) {
        $inner + (ConvertTo-JsonString $prop.Name) + ': ' + (ConvertTo-PrettyJson $prop.Value ($indent + 1))
    }
    return "{`n" + ($lines -join ",`n") + "`n" + $pad + '}'
}

function Write-JsonFile([string]$path, $object) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir | Out-Null
    }
    $json = ConvertTo-PrettyJson $object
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

function Format-Value($value) {
    if ($null -eq $value) { return '<unset>' }
    $text = [string]$value
    if ($text -eq '') { return '<blank>' }
    return $text
}

function Get-UserEnvValue([string]$name) {
    $reg = Get-ItemProperty -Path 'HKCU:\Environment' -ErrorAction SilentlyContinue
    if ($reg -and $reg.PSObject.Properties[$name]) { return [string]$reg.$name }
    return [Environment]::GetEnvironmentVariable($name, 'User')
}

function Test-SameValue($left, $right) {
    $a = Format-Value $left
    $b = Format-Value $right
    if ($a -in @('<unset>', '<blank>') -or $b -in @('<unset>', '<blank>')) { return $a -eq $b }
    if ($a -match '^(?i:true|false)$' -and $b -match '^(?i:true|false)$') {
        return $a.ToLowerInvariant() -eq $b.ToLowerInvariant()
    }
    return $a -eq $b
}

function Get-Action($current, $proposed) {
    $haveCurrent = (Format-Value $current) -notin @('<unset>')
    $haveProposed = (Format-Value $proposed) -notin @('<unset>')
    if (-not $haveCurrent -and $haveProposed) { return 'ADD' }
    if ($haveCurrent -and -not $haveProposed) { return 'DELETE' }
    if ($haveCurrent -and $haveProposed -and -not (Test-SameValue $current $proposed)) { return 'UPDATE' }
    return 'KEEP'
}

function Write-PlanLine([string]$action, [string]$name, $current, $proposed) {
    $use = if ((Format-Value $proposed) -ne '<unset>') { Format-Value $proposed } else { Format-Value $current }
    if ($action -eq 'UPDATE') {
        Write-Step ("  {0,-6} {1}" -f $action, $name)
        Write-Step ("         from {0}" -f (Format-Value $current))
        Write-Step ("         to   {0}" -f (Format-Value $proposed))
    } elseif ($action -eq 'DELETE') {
        Write-Step ("  {0,-6} {1} = {2}" -f $action, $name, (Format-Value $current))
    } else {
        Write-Step ("  {0,-6} {1} = {2}" -f $action, $name, $use)
    }
}

function Get-ConfigValue($config, [string]$name, [string]$fallback) {
    if ($config -and $config.PSObject.Properties[$name] -and -not [string]::IsNullOrWhiteSpace([string]$config.$name)) {
        return [string]$config.$name
    }
    return $fallback
}

function Read-OpenRouterConfig {
    if (-not (Test-Path -LiteralPath $ConfigPath)) {
        throw "OpenRouter config not found: $ConfigPath"
    }
    $config = Read-JsonFile $ConfigPath
    $key = [string]$config.api_key
    if ([string]::IsNullOrWhiteSpace($key) -or $key -eq 'YOUR_OPENROUTER_KEY') {
        throw "Put your OpenRouter API key in api_key inside $ConfigPath"
    }
    $model = Get-ConfigValue $config 'model' ''
    if ([string]::IsNullOrWhiteSpace($model)) {
        throw "Put the OpenRouter model slug in model inside $ConfigPath"
    }
    $url = Get-ConfigValue $config 'base_url' 'https://openrouter.ai/api'
    if ($url.TrimEnd('/').EndsWith('/v1')) {
        throw "base_url must be https://openrouter.ai/api with no /v1. Claude Code adds /v1/messages itself."
    }
    return $config
}

function Get-ClaudeEnv($config) {
    $model = [string]$config.model
    return [ordered]@{
        ANTHROPIC_BASE_URL = (Get-ConfigValue $config 'base_url' 'https://openrouter.ai/api')
        ANTHROPIC_AUTH_TOKEN = [string]$config.api_key
        ANTHROPIC_API_KEY = ''
        ANTHROPIC_MODEL = $model
        ANTHROPIC_SMALL_FAST_MODEL = (Get-ConfigValue $config 'small_fast_model' $model)
        ANTHROPIC_DEFAULT_SONNET_MODEL = (Get-ConfigValue $config 'sonnet_model' $model)
        ANTHROPIC_DEFAULT_OPUS_MODEL = (Get-ConfigValue $config 'opus_model' $model)
        ANTHROPIC_DEFAULT_HAIKU_MODEL = (Get-ConfigValue $config 'haiku_model' $model)
        ANTHROPIC_DEFAULT_FABLE_MODEL = (Get-ConfigValue $config 'fable_model' $model)
        ANTHROPIC_DEFAULT_SONNET_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_DEFAULT_OPUS_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_DEFAULT_HAIKU_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_DEFAULT_FABLE_MODEL_SUPPORTED_CAPABILITIES = $Capabilities
        ANTHROPIC_CUSTOM_MODEL_OPTION = (Get-ConfigValue $config 'custom_model' $model)
        ANTHROPIC_CUSTOM_MODEL_OPTION_SUPPORTED_CAPABILITIES = $Capabilities
        CLAUDE_CODE_SUBAGENT_MODEL = (Get-ConfigValue $config 'subagent_model' $model)
        CLAUDE_CODE_ALWAYS_ENABLE_EFFORT = '1'
        CLAUDE_CODE_MAX_CONTEXT_TOKENS = (Get-ConfigValue $config 'max_context_tokens' '1048576')
        CLAUDE_CODE_MAX_OUTPUT_TOKENS = (Get-ConfigValue $config 'max_output_tokens' '131072')
        MAX_THINKING_TOKENS = (Get-ConfigValue $config 'max_thinking_tokens' '65536')
        CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = '1'
        CLAUDE_CODE_EFFORT_LEVEL = (Get-ConfigValue $config 'effort_level' 'max')
        DISABLE_AUTOUPDATER = '1'
        DISABLE_TELEMETRY = '1'
    }
}

function Get-ClaudeSettingTargets {
    $model = [string]$OpenRouterConfig.model
    return [ordered]@{
        model = $model
        enableWorkflows = $true
        ultracode = $true
        'permissions.defaultMode' = 'bypassPermissions'
        'modelSettings.effortLevel' = 'max'
    }
}

function Get-VsCodeSettingTargets {
    return [ordered]@{
        'claudeCode.newLook' = $true
        'claudeCode.hideOnboarding' = $true
        'claudeCode.disableLoginPrompt' = $true
        'claudeCode.allowDangerouslySkipPermissions' = $true
        'claudeCode.initialPermissionMode' = 'bypassPermissions'
    }
}

function Get-ClaudeSettingValue($settings, [string]$name) {
    if ($null -eq $settings) { return $null }
    switch ($name) {
        'permissions.defaultMode' {
            if ($settings.permissions) { return $settings.permissions.defaultMode }
            return $null
        }
        'modelSettings.effortLevel' {
            $model = [string]$OpenRouterConfig.model
            if ($settings.modelSettings -and $model -and $settings.modelSettings.PSObject.Properties[$model]) {
                return $settings.modelSettings.$model.effortLevel
            }
            return $null
        }
        default {
            if ($settings.PSObject.Properties[$name]) { return $settings.$name }
            return $null
        }
    }
}

function Show-EnvScope([string]$title, [string]$scope, $names) {
    Write-Step $title
    foreach ($name in $names) {
        $value = if ($scope -eq 'User') { Get-UserEnvValue $name } else { [Environment]::GetEnvironmentVariable($name, $scope) }
        Write-Step ("  {0} = {1}" -f $name, (Format-Value $value))
    }
}

function Get-ExtraUserEnvNames($known) {
    $extra = New-Object System.Collections.Generic.List[string]
    $user = [Environment]::GetEnvironmentVariables('User')
    foreach ($name in @($user.Keys | Sort-Object)) {
        if ($known -contains $name) { continue }
        if ($name -like 'ANTHROPIC_*' -or $name -like 'CLAUDE_CODE_*' -or $name -eq 'DISABLE_AUTOUPDATER' -or $name -eq 'DISABLE_TELEMETRY' -or $name -eq 'MAX_THINKING_TOKENS') {
            $extra.Add([string]$name)
        }
    }
    return $extra
}

function Show-ClaudeSettings {
    Write-Step "Claude settings folder: $ClaudeDir"
    if (-not (Test-Path -LiteralPath $ClaudeDir)) {
        Write-Step '  folder not found'
        return
    }

    $files = @(Get-ChildItem -LiteralPath $ClaudeDir -File -Filter 'settings*.json' | Sort-Object Name)
    if ($files.Count -eq 0) {
        Write-Step '  no settings*.json files found'
        return
    }

    foreach ($file in $files) {
        Write-Step "  file: $($file.FullName)"
    }

    Write-Step "Claude CLI settings: $ClaudeSettingsPath"
    if (-not (Test-Path -LiteralPath $ClaudeSettingsPath)) {
        Write-Step '  file not found'
        return
    }

    $settings = Read-JsonFile $ClaudeSettingsPath
    foreach ($name in @('model', 'enableWorkflows', 'ultracode', 'permissions.defaultMode', 'modelSettings.effortLevel')) {
        Write-Step ("  {0} = {1}" -f $name, (Format-Value (Get-ClaudeSettingValue $settings $name)))
    }

    Write-Step '  env:'
    if ($null -eq $settings.env) {
        Write-Step '    <unset>'
        return
    }
    foreach ($prop in $settings.env.PSObject.Properties) {
        Write-Step ("    {0} = {1}" -f $prop.Name, (Format-Value $prop.Value))
    }
}

function Show-VsCodeSettings {
    Write-Step "VS Code settings: $VsCodeSettingsPath"
    if (-not (Test-Path -LiteralPath $VsCodeSettingsPath)) {
        Write-Step '  file not found'
        return
    }

    $settings = Read-JsonFile $VsCodeSettingsPath
    $claudeProps = @($settings.PSObject.Properties | Where-Object { $_.Name -like 'claudeCode.*' } | Sort-Object Name)
    if ($claudeProps.Count -eq 0) {
        Write-Step '  no claudeCode settings found'
        return
    }

    foreach ($prop in $claudeProps) {
        if ($prop.Name -eq 'claudeCode.environmentVariables') { continue }
        Write-Step ("  {0} = {1}" -f $prop.Name, (Format-Value $prop.Value))
    }

    Write-Step '  claudeCode.environmentVariables:'
    $vars = $settings.'claudeCode.environmentVariables'
    if (-not $vars) {
        Write-Step '    <unset>'
        return
    }
    foreach ($item in @($vars)) {
        Write-Step ("    {0} = {1}" -f $item.name, (Format-Value $item.value))
    }
}

function Show-CurrentState($names) {
    Write-Step 'Current values before any change:'
    Write-Step ''
    Show-EnvScope 'Windows user environment:' 'User' $names
    $extra = Get-ExtraUserEnvNames $names
    foreach ($name in $extra) {
        Write-Step ("  {0} = {1}" -f $name, (Format-Value (Get-UserEnvValue $name)))
    }
    Write-Step ''
    Show-EnvScope 'Windows machine environment:' 'Machine' $names
    Write-Step ''
    Show-EnvScope 'This process environment:' 'Process' $names
    Write-Step ''
    Show-ClaudeSettings
    Write-Step ''
    Show-VsCodeSettings
}

function Show-ChangePlan($envMap) {
    Write-Step 'Change plan. KEEP leaves the value you already set. ADD writes a missing entry. UPDATE replaces the current value. DELETE removes an entry.'
    Write-Step ''

    Write-Step 'Windows user environment:'
    foreach ($name in $envMap.Keys) {
        $current = Get-UserEnvValue $name
        $proposed = [string]$envMap[$name]
        Write-PlanLine (Get-Action $current $proposed) $name $current $proposed
    }
    foreach ($name in (Get-ExtraUserEnvNames @($envMap.Keys))) {
        $current = Get-UserEnvValue $name
        Write-PlanLine 'KEEP' $name $current $current
    }

    Write-Step ''
    Write-Step 'Windows machine environment:'
    Write-Step '  KEEP   no machine environment values will be changed'

    Write-Step ''
    Write-Step "Claude CLI settings: $ClaudeSettingsPath"
    $claude = Read-JsonFile $ClaudeSettingsPath
    $claudeTargets = Get-ClaudeSettingTargets
    foreach ($name in $claudeTargets.Keys) {
        $current = Get-ClaudeSettingValue $claude $name
        $proposed = $claudeTargets[$name]
        Write-PlanLine (Get-Action $current $proposed) $name $current $proposed
    }
    Write-Step '  env:'
    $claudeEnv = $null
    if ($claude) { $claudeEnv = $claude.env }
    foreach ($name in $envMap.Keys) {
        $current = $null
        if ($claudeEnv -and $claudeEnv.PSObject.Properties[$name]) { $current = $claudeEnv.$name }
        $proposed = [string]$envMap[$name]
        Write-PlanLine (Get-Action $current $proposed) $name $current $proposed
    }
    if ($claudeEnv) {
        foreach ($prop in $claudeEnv.PSObject.Properties) {
            if ($envMap.Contains($prop.Name)) { continue }
            Write-PlanLine 'KEEP' $prop.Name $prop.Value $prop.Value
        }
    }

    Write-Step ''
    Write-Step "VS Code settings: $VsCodeSettingsPath"
    $vscode = Read-JsonFile $VsCodeSettingsPath
    $vscodeTargets = Get-VsCodeSettingTargets
    foreach ($name in $vscodeTargets.Keys) {
        $current = $null
        if ($vscode -and $vscode.PSObject.Properties[$name]) { $current = $vscode.$name }
        $proposed = $vscodeTargets[$name]
        Write-PlanLine (Get-Action $current $proposed) $name $current $proposed
    }
    if ($vscode) {
        foreach ($prop in @($vscode.PSObject.Properties | Where-Object { $_.Name -like 'claudeCode.*' })) {
            if ($prop.Name -eq 'claudeCode.environmentVariables') { continue }
            if ($vscodeTargets.Contains($prop.Name)) { continue }
            Write-PlanLine 'KEEP' $prop.Name $prop.Value $prop.Value
        }
    }
    Write-Step '  claudeCode.environmentVariables:'
    $vscodeVars = @{}
    if ($vscode -and $vscode.'claudeCode.environmentVariables') {
        foreach ($item in @($vscode.'claudeCode.environmentVariables')) {
            $vscodeVars[[string]$item.name] = [string]$item.value
        }
    }
    foreach ($name in $envMap.Keys) {
        $current = $null
        if ($vscodeVars.ContainsKey($name)) { $current = $vscodeVars[$name] }
        $proposed = [string]$envMap[$name]
        Write-PlanLine (Get-Action $current $proposed) $name $current $proposed
    }
    foreach ($name in @($vscodeVars.Keys | Sort-Object)) {
        if ($envMap.Contains($name)) { continue }
        Write-PlanLine 'KEEP' $name $vscodeVars[$name] $vscodeVars[$name]
    }
}

function Test-UserEnvChange($envMap) {
    foreach ($name in $envMap.Keys) {
        $current = Get-UserEnvValue $name
        if ((Get-Action $current ([string]$envMap[$name])) -ne 'KEEP') { return $true }
    }
    return $false
}

function Test-ClaudeSettingsChange($envMap) {
    $claude = Read-JsonFile $ClaudeSettingsPath
    $claudeTargets = Get-ClaudeSettingTargets
    foreach ($name in $claudeTargets.Keys) {
        if ((Get-Action (Get-ClaudeSettingValue $claude $name) $claudeTargets[$name]) -ne 'KEEP') { return $true }
    }
    $claudeEnv = $null
    if ($claude) { $claudeEnv = $claude.env }
    foreach ($name in $envMap.Keys) {
        $current = $null
        if ($claudeEnv -and $claudeEnv.PSObject.Properties[$name]) { $current = $claudeEnv.$name }
        if ((Get-Action $current ([string]$envMap[$name])) -ne 'KEEP') { return $true }
    }
    return $false
}

function Test-VsCodeSettingsChange($envMap) {
    $vscode = Read-JsonFile $VsCodeSettingsPath
    $vscodeTargets = Get-VsCodeSettingTargets
    foreach ($name in $vscodeTargets.Keys) {
        $current = $null
        if ($vscode -and $vscode.PSObject.Properties[$name]) { $current = $vscode.$name }
        if ((Get-Action $current $vscodeTargets[$name]) -ne 'KEEP') { return $true }
    }
    $vscodeVars = @{}
    if ($vscode -and $vscode.'claudeCode.environmentVariables') {
        foreach ($item in @($vscode.'claudeCode.environmentVariables')) {
            $vscodeVars[[string]$item.name] = [string]$item.value
        }
    }
    foreach ($name in $envMap.Keys) {
        $current = $null
        if ($vscodeVars.ContainsKey($name)) { $current = $vscodeVars[$name] }
        if ((Get-Action $current ([string]$envMap[$name])) -ne 'KEEP') { return $true }
    }
    return $false
}

function Get-WriteTargets($envMap) {
    return [ordered]@{
        UserEnv = Test-UserEnvChange $envMap
        ClaudeSettings = Test-ClaudeSettingsChange $envMap
        VsCodeSettings = Test-VsCodeSettingsChange $envMap
    }
}

function Show-WriteTargets($targets) {
    Write-Step 'Locations this script can write:'
    $rows = @(
        @{ Flag = $targets.UserEnv; Label = 'Windows user environment' },
        @{ Flag = $targets.ClaudeSettings; Label = $ClaudeSettingsPath },
        @{ Flag = $targets.VsCodeSettings; Label = $VsCodeSettingsPath }
    )
    foreach ($row in $rows) {
        if ($row.Flag) {
            Write-Step ("  WRITE  {0}" -f $row.Label)
        } else {
            Write-Step ("  KEEP   {0}" -f $row.Label)
        }
    }
    Write-Step '  KEEP   Windows machine environment'
}

function Confirm-Change($targets) {
    Write-Step ''
    Show-WriteTargets $targets
    $writeCount = @($targets.UserEnv, $targets.ClaudeSettings, $targets.VsCodeSettings | Where-Object { $_ }).Count
    if ($writeCount -eq 0) {
        Write-Step 'No location needs a write.'
        return $false
    }
    Write-Step ''
    $answer = Read-Host 'Type YES to write the locations marked WRITE'
    return $answer -eq 'YES'
}

function Set-UserEnv($envMap) {
    foreach ($name in $envMap.Keys) {
        $value = [string]$envMap[$name]
        if ($value -eq '') {
            if (-not (Test-Path -LiteralPath 'HKCU:\Environment')) {
                New-Item -Path 'HKCU:\Environment' | Out-Null
            }
            New-ItemProperty -Path 'HKCU:\Environment' -Name $name -Value '' -PropertyType String -Force | Out-Null
            Set-Item -Path "Env:$name" -Value ''
        } else {
            [Environment]::SetEnvironmentVariable($name, $value, 'User')
            Set-Item -Path "Env:$name" -Value $value
        }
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

    $model = [string]$OpenRouterConfig.model
    $settings = Set-Note $settings 'model' $model
    $settings = Set-Note $settings 'enableWorkflows' $true
    $settings = Set-Note $settings 'ultracode' $true

    $modelSettings = $settings.modelSettings
    if ($null -eq $modelSettings) { $modelSettings = [pscustomobject]@{} }
    $modelEntry = $null
    if ($modelSettings.PSObject.Properties[$model]) { $modelEntry = $modelSettings.$model }
    if ($null -eq $modelEntry) { $modelEntry = [pscustomobject]@{} }
    $modelEntry = Set-Note $modelEntry 'effortLevel' 'max'
    $modelSettings = Set-Note $modelSettings $model $modelEntry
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
    foreach ($item in $existing) {
        $name = [string]$item.name
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        if ($envMap.Contains($name)) { continue }
        $kept.Add($item)
    }
    foreach ($name in $envMap.Keys) {
        $kept.Add([pscustomobject]@{ name = $name; value = [string]$envMap[$name] })
    }
    $settings = Set-Note $settings 'claudeCode.environmentVariables' $kept.ToArray()

    Write-JsonFile $VsCodeSettingsPath $settings
}

try {
    $script:OpenRouterConfig = Read-OpenRouterConfig
    $envMap = Get-ClaudeEnv $OpenRouterConfig
    $names = @($envMap.Keys)
    Write-Step "OpenRouter config: $ConfigPath"
    Write-Step ''

    Show-CurrentState $names
    Write-Step ''
    Show-ChangePlan $envMap
    $targets = Get-WriteTargets $envMap

    if ($Show) {
        Write-Step ''
        Show-WriteTargets $targets
        Write-Step 'Show only. Nothing was changed.'
        $code = 0
    } elseif (-not $Yes -and -not (Confirm-Change $targets)) {
        Write-Step 'Nothing was changed.'
        $code = 0
    } else {
        Write-Step ''
        if ($targets.UserEnv) {
            Set-UserEnv $envMap
            Write-Step 'Wrote Windows user environment variables.'
        } else {
            Write-Step 'Kept Windows user environment.'
        }
        if ($targets.ClaudeSettings) {
            Merge-ClaudeSettings $envMap
            Write-Step "Wrote $ClaudeSettingsPath"
        } else {
            Write-Step "Kept $ClaudeSettingsPath"
        }
        if ($targets.VsCodeSettings) {
            Merge-VsCodeSettings $envMap
            Write-Step "Wrote $VsCodeSettingsPath"
        } else {
            Write-Step "Kept $VsCodeSettingsPath"
        }
        Write-Step 'Open a new terminal and reload VS Code before starting Claude Code.'
        Write-Step ''
        Show-CurrentState $names
        $code = 0
    }
} catch {
    Write-Step $_.Exception.Message
    $code = 1
}

if (-not $NoPause) {
    Write-Host ''
    [void](Read-Host 'Press Enter to close')
}
exit $code

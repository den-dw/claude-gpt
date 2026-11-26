$ErrorActionPreference = 'Stop'
$envFile = Join-Path (Split-Path $PSScriptRoot -Parent) 'secrets/proxy.env'
if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) {
    throw "Не найден файл $envFile. См. README."
}
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
    throw 'Claude Code не найден в PATH.'
}

$line = Get-Content -LiteralPath $envFile | Where-Object { $_ -match '^\s*LITELLM_MASTER_KEY\s*=' } | Select-Object -Last 1
if (-not $line -or $line -notmatch '^\s*LITELLM_MASTER_KEY\s*=\s*(["'']?)([^\s"'']+)\1\s*$') {
    throw 'В secrets/proxy.env отсутствует корректный LITELLM_MASTER_KEY.'
}
$key = $Matches[2]
$values = @{
    ANTHROPIC_BASE_URL = 'http://127.0.0.1:4000'
    ANTHROPIC_AUTH_TOKEN = $key
    ANTHROPIC_MODEL = 'claude-sonnet-4-5'
    ANTHROPIC_DEFAULT_SONNET_MODEL = 'claude-sonnet-4-5'
    ANTHROPIC_DEFAULT_OPUS_MODEL = 'claude-opus-4-5'
    ANTHROPIC_DEFAULT_HAIKU_MODEL = 'claude-haiku-4-5'
}
$previous = @{}
try {
    foreach ($name in $values.Keys) {
        $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
        [Environment]::SetEnvironmentVariable($name, $values[$name], 'Process')
    }
    & claude @args
    $code = $LASTEXITCODE
} finally {
    foreach ($name in $previous.Keys) {
        [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process')
    }
}
exit $code

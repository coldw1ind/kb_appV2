[CmdletBinding()]
param(
    [switch]$LocalAdmin,
    [switch]$Employee,
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
$backend = Join-Path $PSScriptRoot 'kb_backend'
$python = @('.venv\Scripts\python.exe', 'venv\Scripts\python.exe') |
    ForEach-Object { Join-Path $backend $_ } |
    Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (!$python) { $python = (python -c "import sys; print(sys.executable)") }
$flags = @()
if ($LocalAdmin) { $flags += '--local-admin' }
$launcher = Join-Path $backend 'local_api.py'
& $python $launcher --check @flags
if ($LASTEXITCODE) { throw 'API configuration check failed.' }
if ($CheckOnly) { return }

$target = if ($Employee) { 'lib/main.dart' } else { 'lib/admin_main.dart' }
$port = if ($Employee) { 8080 } else { 8081 }
Push-Location (Join-Path $PSScriptRoot 'flutter_application_1')
try {
    flutter pub get
    if ($LASTEXITCODE) { throw 'Flutter dependency installation failed.' }
    $api = Start-Process -FilePath $python -WorkingDirectory $backend -ArgumentList (@('local_api.py') + $flags) -NoNewWindow -PassThru
    try {
        $ready = $false
        for ($i = 0; $i -lt 30; $i++) {
            Start-Sleep -Milliseconds 500
            if ($api.HasExited) { throw 'API stopped. Check database settings and port 8000.' }
            try {
                $null = Invoke-RestMethod 'http://127.0.0.1:8000/openapi.json' -TimeoutSec 2
                $ready = $true
                break
            } catch { continue }
        }
        if (!$ready -or $api.HasExited) { throw 'Local API unavailable.' }
        flutter run -d chrome -t $target --web-hostname 127.0.0.1 --web-port $port
        if ($LASTEXITCODE) { throw 'Flutter stopped with an error.' }
    } finally {
        if (!$api.HasExited) { Stop-Process -InputObject $api }
    }
} finally { Pop-Location }

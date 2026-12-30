# Explicit opt-in on the existing disposable Windows runner. No service registration.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
if (!$IsWindows -or $env:GITHUB_ACTIONS -ne 'true' -or !$env:RUNNER_TEMP) {
    throw 'Only supported in a Windows GitHub Actions job.'
}
$work = Join-Path $env:RUNNER_TEMP ("bloodcast-ollama-" + [guid]::NewGuid())
New-Item -Type Directory -Path $work | Out-Null
$server = $null
function Assert-Digest([string]$Path, [string]$Expected) {
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) {
        throw "Unexpected SHA-256 for $Path"
    }
}
try {
    $archive = Join-Path $work 'ollama.zip'
    $url = 'https://github.com/ollama/ollama/releases/download/v0.40.26/ollama-windows-amd64.zip'
    curl.exe --fail --silent --show-error --location --retry 2 --max-time 300 --proto '=https' $url -o $archive
    Assert-Digest $archive '29af00634c3e9122d0c48bc4973b96b5a1fd62ce359b0a25043c36c522bfc891'
    tar.exe -xf $archive -C $work --exclude '*/cuda*' --exclude '*/vulkan*'
    $cli = Join-Path $work 'ollama.exe'
    $env:USERPROFILE = $work
    $env:HOME = $work
    $env:OLLAMA_MODELS = Join-Path $work 'models'
    $env:OLLAMA_HOST = '127.0.0.1:11434'
    $env:OLLAMA_NO_CLOUD = '1'
    $env:OLLAMA_NUM_PARALLEL = '1'
    $env:GGML_VK_VISIBLE_DEVICES = '-1'
    $env:CUDA_VISIBLE_DEVICES = '-1'
    $env:NO_PROXY = '127.0.0.1,localhost'
    $server = Start-Process -FilePath $cli -ArgumentList 'serve' -WorkingDirectory $work -PassThru -NoNewWindow `
        -RedirectStandardOutput "$work\out.log" -RedirectStandardError "$work\err.log"
    $endpoint = 'http://127.0.0.1:11434/api/version'
    $version = curl.exe --silent --show-error --fail --retry 10 --retry-connrefused --retry-delay 1 --noproxy '*' $endpoint | ConvertFrom-Json
    $listener = Get-NetTCPConnection -State Listen -LocalAddress 127.0.0.1 -LocalPort 11434
    if ($server.HasExited -or $listener.OwningProcess -ne $server.Id -or $version.version -ne '0.40.26') {
        throw 'Expected the pinned Ollama process on loopback.'
    }
    & $cli pull qwen3:0.6b
    $manifest = Join-Path $env:OLLAMA_MODELS 'manifests/registry.ollama.ai/library/qwen3/0.6b'
    Assert-Digest $manifest '7df6b6e09427a769808717c0a93cadc4ae99ed4eb8bf5ca557c90846becea435'
    $model = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
    foreach ($item in @($model.config) + $model.layers) {
        $blob = Join-Path $env:OLLAMA_MODELS ('blobs/' + $item.digest.Replace(':', '-'))
        Assert-Digest $blob $item.digest.Substring(7)
    }
    python scripts/ai-integration.py ./ai-harness.exe --real --model qwen3:0.6b
}
finally {
    if ($server -and !$server.HasExited) {
        $server.Kill($true)
        $server.WaitForExit()
    }
    Remove-Item -LiteralPath $work -Recurse -Force
}

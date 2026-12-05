# Claude Watch Video: let Claude Code (or Codex, Cursor, Windsurf, OpenCode)
# watch YouTube videos, Loom links and local video files. Windows PowerShell 5.1 or 7+.
#
#   irm https://raw.githubusercontent.com/clipy-recorder/claude-watch-video/main/install.ps1 | iex
#
# With options:
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/clipy-recorder/claude-watch-video/main/install.ps1))) -Agent codex
#
# What it does (nothing else):
#   default       adds the Clipy plugin marketplace to Claude Code and installs
#                 the /watch plugin. No account, no sign-in.
#   -Agent NAME   installs the Clipy skill for codex, cursor, windsurf or
#                 opencode instead (`npx @clipy/cli agents install NAME`).
#   -LocalFiles   also downloads the on-device speech model (about 140 MB) so
#                 /watch can transcribe video files on your machine.
#
# Re-running is safe. Read this file before you run it; it is short.

param(
    [string]$Agent = '',
    [switch]$LocalFiles,
    [switch]$DryRun,
    [switch]$Help
)

function Install-ClaudeWatchVideo {
    param([string]$Agent, [bool]$LocalFiles, [bool]$DryRun, [bool]$Help)

    $ErrorActionPreference = 'Stop'

    $cliVersion = if ($env:CLIPY_CLI_VERSION) { $env:CLIPY_CLI_VERSION } else { 'latest' }
    $cliPackage = "@clipy/cli@$cliVersion"
    $minNode = [version]'18.17.0'

    if (-not $Agent) { $Agent = if ($env:CLIPY_AGENT) { $env:CLIPY_AGENT } else { 'claude' } }
    $Agent = $Agent.ToLowerInvariant()

    if ($Help) {
        Write-Host @'
Claude Watch Video installer

Usage: install.ps1 [-Agent NAME] [-LocalFiles] [-DryRun] [-Help]

  (no options)  Install /watch in Claude Code. No account needed.
  -Agent NAME   Install for another agent: codex, cursor, windsurf or opencode.
  -LocalFiles   Also download the on-device speech model for local video files.
  -DryRun       Print the commands without running them.
  -Help         Show this help.

Environment:
  CLIPY_CLI_VERSION  Version of @clipy/cli to run (default: latest).
  CLIPY_AGENT        Same as -Agent (handy with `irm ... | iex`).
'@
        return 0
    }

    function Step([string]$text) { Write-Host ''; Write-Host "==> $text" -ForegroundColor Green }
    function Fail([string]$text) { Write-Host "Error: $text" -ForegroundColor Red }

    # Run a native command, or print it with -DryRun. Returns its exit code.
    function Run([string]$exe, [string[]]$arguments) {
        Write-Host "> $exe $($arguments -join ' ')" -ForegroundColor DarkGray
        if ($DryRun) { return 0 }
        $path = (Get-Command $exe -CommandType Application | Select-Object -First 1).Source
        $process = Start-Process -FilePath $path -ArgumentList $arguments -NoNewWindow -Wait -PassThru
        return $process.ExitCode
    }

    if ($Agent -eq 'gemini') {
        Fail 'Gemini CLI has its own extension: https://github.com/clipy-recorder/clipy/tree/main/plugins/gemini-watch'
        return 2
    }
    if (@('claude', 'codex', 'cursor', 'windsurf', 'opencode') -notcontains $Agent) {
        Fail "Unknown agent: $Agent (use claude, codex, cursor, windsurf or opencode)"
        return 2
    }

    Write-Host 'Claude Watch Video ' -NoNewline
    Write-Host '(powered by Clipy, https://github.com/clipy-recorder/clipy)' -ForegroundColor DarkGray

    Step 'Checking your system'
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
        Fail "Node.js $minNode or later is needed. Install it from https://nodejs.org (or: winget install OpenJS.NodeJS.LTS), then run this again."
        return 1
    }
    $nodeRaw = (& node --version | Select-Object -First 1).Trim()
    $nodeClean = ($nodeRaw -replace '^v', '') -replace '[^0-9.].*$', ''
    $nodeVersion = $null
    if (-not [version]::TryParse($nodeClean, [ref]$nodeVersion) -or $nodeVersion -lt $minNode) {
        Fail "Node.js $minNode or later is needed; you have $nodeRaw. Update it from https://nodejs.org, then run this again."
        return 1
    }
    Write-Host "Node.js: $nodeRaw"
    if (-not (Get-Command npx -ErrorAction SilentlyContinue)) {
        Fail 'npx was not found. It ships with Node.js; reinstall Node.js from https://nodejs.org.'
        return 1
    }

    if ($Agent -eq 'claude') {
        if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
            Fail 'Claude Code was not found on your PATH. Install it first (https://code.claude.com/docs/en/setup), or use -Agent for another agent.'
            return 1
        }
        Write-Host "Claude Code: $((& claude --version | Select-Object -First 1))"

        Step 'Adding the Clipy plugin marketplace to Claude Code'
        foreach ($cmd in @(@('plugin', 'marketplace', 'add', 'clipy-recorder/clipy'), @('plugin', 'marketplace', 'update', 'clipy'))) {
            $code = Run 'claude' $cmd
            if ($code -ne 0) { Fail "claude $($cmd -join ' ') exited with code $code."; return $code }
        }
        Step 'Installing /watch'
        $code = Run 'claude' @('plugin', 'install', 'watch@clipy')
        if ($code -ne 0) { Fail "Installing watch exited with code $code."; return $code }
    }
    else {
        Step "Installing the Clipy skill for $Agent"
        $code = Run 'npx' @('-y', $cliPackage, 'agents', 'install', $Agent)
        if ($code -ne 0) { Fail "npx $cliPackage agents install $Agent exited with code $code."; return $code }
    }

    if ($LocalFiles) {
        Step 'Downloading the on-device speech model for local video files'
        foreach ($cmd in @(@('-y', $cliPackage, 'models', 'download', 'english-fast'), @('-y', $cliPackage, 'speech', 'install'))) {
            $code = Run 'npx' $cmd
            if ($code -ne 0) { Fail "npx $($cmd -join ' ') exited with code $code."; return $code }
        }
    }

    Step 'Done'
    if ($Agent -eq 'claude') {
        Write-Host 'Restart Claude Code, then try:'
        Write-Host '  /watch https://www.youtube.com/watch?v=<id> what are the three main steps?'
        Write-Host '  /watch https://www.loom.com/share/<id> list every bug the speaker points out'
        Write-Host '  /watch .\demo.mov summarize this'
        Write-Host 'Or just paste a video link and ask. Claude picks the watch skill up by itself.'
    }
    else {
        Write-Host "Restart $Agent, then paste a YouTube link, a Loom link or a video file path and ask about it,"
        Write-Host 'for example: "watch https://www.youtube.com/watch?v=<id> and list the setup steps".'
    }
    Write-Host ''
    Write-Host "Something not working? Run: npx -y $cliPackage doctor --local"
    return 0
}

# A function and `return`, never `exit`: under `irm | iex`, exit would close your PowerShell window.
$installExitCode = Install-ClaudeWatchVideo -Agent $Agent -LocalFiles $LocalFiles.IsPresent -DryRun $DryRun.IsPresent -Help $Help.IsPresent

# Report the result as the exit code only when this file was run as a script
# (powershell -File install.ps1, or .\install.ps1). Code that came through
# `irm | iex` or [scriptblock]::Create has no file, and a dot-sourced file
# shares your session: neither may call exit.
$ranFromFile = [bool]${function:Install-ClaudeWatchVideo}.File
if ($ranFromFile -and $MyInvocation.InvocationName -ne '.') {
    exit $installExitCode
}

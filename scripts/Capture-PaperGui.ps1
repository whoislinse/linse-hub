[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $ServerEntry,

    [Parameter(Mandatory)]
    [string] $ClientId,

    [Parameter(Mandatory)]
    [int] $RobloxPid,

    [Parameter(Mandatory)]
    [string] $OutputPath,

    [switch] $ArmorHint,

    [switch] $Published
)

$ErrorActionPreference = 'Stop'
$entryPath = (Resolve-Path -LiteralPath $ServerEntry).Path
$scriptName = if ($Published) { 'Loadstring.luau' } else { 'SuperExternal.luau' }
$bundlePath = Join-Path $PSScriptRoot "../$scriptName"
$bundle = [IO.File]::ReadAllText($bundlePath)
$runId = [Guid]::NewGuid().ToString('N')
$previewPath = Join-Path ([IO.Path]::GetTempPath()) "paper-preview-$runId.luau"
$preview = @"
local function mount()
$bundle
end
local gui = mount()
if gui then
    gui:SetAttribute("CaptureRun", "$runId")
end
"@

$startInfo = [Diagnostics.ProcessStartInfo]::new()
$startInfo.FileName = (Get-Command node -CommandType Application).Source
$startInfo.Arguments = '"' + $entryPath + '"'
$startInfo.WorkingDirectory = Split-Path -Parent $entryPath
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $true
$startInfo.RedirectStandardInput = $true
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
$process = [Diagnostics.Process]::new()
$process.StartInfo = $startInfo
$started = $false
$script:requestId = 0

function Send-McpMessage {
    param([hashtable] $Message)
    $process.StandardInput.WriteLine(($Message | ConvertTo-Json -Depth 12 -Compress))
    $process.StandardInput.Flush()
}

function Invoke-McpRequest {
    param([string] $Method, [hashtable] $Arguments)
    $id = ++$script:requestId
    Send-McpMessage @{ jsonrpc = '2.0'; id = $id; method = $Method; params = $Arguments }
    $timeout = [Diagnostics.Stopwatch]::StartNew()
    while ($timeout.ElapsedMilliseconds -lt 30000) {
        $line = $process.StandardOutput.ReadLineAsync()
        if (-not $line.Wait([Math]::Max(1, 30000 - $timeout.ElapsedMilliseconds))) {
            break
        }
        if ($null -eq $line.Result) {
            throw "The MCP adapter closed while running $Method."
        }
        $message = $line.Result | ConvertFrom-Json
        if ($message.id -eq $id) {
            if ($message.error) {
                throw $message.error.message
            }
            return $message.result
        }
    }
    throw "The MCP adapter timed out while running $Method."
}

function Invoke-McpTool {
    param([string] $Name, [hashtable] $ToolArguments)
    $result = Invoke-McpRequest 'tools/call' @{ name = $Name; arguments = $ToolArguments }
    if ($result.isError) {
        throw (($result.content | ForEach-Object { $_.text }) -join [Environment]::NewLine)
    }
    return $result
}

function Save-RobloxWindow {
    param([int] $TargetPid, [string] $Path)
    Add-Type -AssemblyName System.Drawing
    if (-not ('PaperGuiCapture.Window' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace PaperGuiCapture {
    public static class Window {
        [StructLayout(LayoutKind.Sequential)]
        public struct Rect { public int Left, Top, Right, Bottom; }

        [DllImport("user32.dll")]
        public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);

        [DllImport("user32.dll")]
        public static extern bool GetClientRect(IntPtr handle, out Rect rect);

        [DllImport("user32.dll")]
        public static extern bool PrintWindow(IntPtr handle, IntPtr dc, uint flags);
    }
}
'@
    }
    $target = Get-Process -Id $TargetPid
    if ($target.ProcessName -ne 'RobloxPlayerBeta' -or $target.MainWindowHandle -eq [IntPtr]::Zero) {
        throw 'The selected process has no Roblox client window.'
    }
    $previousDpi = [PaperGuiCapture.Window]::SetThreadDpiAwarenessContext([IntPtr]::new(-4))
    try {
        $rect = New-Object PaperGuiCapture.Window+Rect
        if (-not [PaperGuiCapture.Window]::GetClientRect($target.MainWindowHandle, [ref] $rect)) {
            throw 'Unable to measure the Roblox client window.'
        }
        $bitmap = [Drawing.Bitmap]::new($rect.Right, $rect.Bottom, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
        try {
            $graphics = [Drawing.Graphics]::FromImage($bitmap)
            try {
                $dc = $graphics.GetHdc()
                try {
                    if (-not [PaperGuiCapture.Window]::PrintWindow($target.MainWindowHandle, $dc, 3)) {
                        throw 'Unable to capture the Roblox client window.'
                    }
                }
                finally { $graphics.ReleaseHdc($dc) }
            }
            finally { $graphics.Dispose() }
            $bitmap.Save($Path, [Drawing.Imaging.ImageFormat]::Png)
        }
        finally { $bitmap.Dispose() }
    }
    finally {
        if ($previousDpi -ne [IntPtr]::Zero) {
            [PaperGuiCapture.Window]::SetThreadDpiAwarenessContext($previousDpi) | Out-Null
        }
    }
}

try {
    [IO.File]::WriteAllText($previewPath, $preview, [Text.UTF8Encoding]::new($false))
    $started = $process.Start()
    if (-not $started) { throw 'Unable to start the MCP adapter.' }
    $stderr = $process.StandardError.ReadToEndAsync()
    Invoke-McpRequest 'initialize' @{
        protocolVersion = '2025-03-26'
        capabilities = @{}
        clientInfo = @{ name = 'paper-gui-capture'; version = '1.0.0' }
    } | Out-Null
    Send-McpMessage @{ jsonrpc = '2.0'; method = 'notifications/initialized' }

    $clients = Invoke-McpTool 'list-clients' @{}
    if (-not ($clients.content.text -match [Regex]::Escape($ClientId))) {
        throw 'The requested Roblox client is disconnected.'
    }
    $windows = Invoke-McpTool 'list-roblox-windows' @{}
    if (-not ($windows.content.text -match "PID\s+$RobloxPid\b")) {
        throw 'The requested Roblox window is unavailable.'
    }
    Invoke-McpTool 'execute-file' @{ clientId = $ClientId; filePath = $previewPath; threadContext = 2 } | Out-Null
    $probe = @"
local player = game:GetService("Players").LocalPlayer
local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
local gui = playerGui and playerGui:FindFirstChild("SuperExternalPaperDemo")
if not gui or gui:GetAttribute("CaptureRun") ~= "$runId" then
    return false
end
local safe = gui:FindFirstChild("SafeArea")
local window = safe and safe:FindFirstChild("Window")
local panel = window and window:FindFirstChild("Panel")
if not panel or panel.AbsoluteSize.X < 1 then
    return false
end
local header = panel:FindFirstChild("Header")
local title = header and header:FindFirstChild("BreadcrumbLabel")
local image = title and title:FindFirstChild("PaperText")
local tooltip = panel:FindFirstChild("ArmorTooltip", true)
return {
    run = "$runId",
    x = panel.AbsolutePosition.X,
    y = panel.AbsolutePosition.Y,
    width = panel.AbsoluteSize.X,
    height = panel.AbsoluteSize.Y,
    phraseImage = image ~= nil,
    phraseLoaded = image and image.IsLoaded or false,
    tooltipVisible = tooltip and tooltip.Visible or false,
}
"@
    $mounted = $null
    for ($attempt = 0; $attempt -lt 12; $attempt++) {
        $check = Invoke-McpTool 'get-data-by-code' @{ clientId = $ClientId; code = $probe; threadContext = 2 }
        if ($check.content.text -match $runId) {
            $mounted = ($check.content.text -join ' ')
            if ($mounted -match 'phraseLoaded\s*[:=]\s*true' -or $mounted -match 'phraseImage\s*[:=]\s*false') {
                break
            }
        }
        Start-Sleep -Milliseconds 250
    }
    if (-not $mounted) { throw 'The new ScreenGui did not mount.' }
    if ($ArmorHint) {
        $hover = @"
local player = game:GetService("Players").LocalPlayer
local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
local gui = playerGui and playerGui:FindFirstChild("SuperExternalPaperDemo")
if gui and gui:GetAttribute("CaptureRun") == "$runId" then
    local hit = gui:FindFirstChild("ArmorInfo", true)
    if hit and hit:IsA("TextButton") then
        firesignal(hit.MouseEnter)
    end
end
"@
        Invoke-McpTool 'execute' @{ clientId = $ClientId; code = $hover; threadContext = 2 } | Out-Null
        Start-Sleep -Milliseconds 250
        $check = Invoke-McpTool 'get-data-by-code' @{ clientId = $ClientId; code = $probe; threadContext = 2 }
        $mounted = ($check.content.text -join ' ')
        if ($mounted -notmatch 'tooltipVisible\s*[:=]\s*true') {
            throw 'The armor tooltip did not open for capture.'
        }
    }
    Start-Sleep -Milliseconds 600
    $resolvedOutput = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPath)
    Save-RobloxWindow $RobloxPid $resolvedOutput
    Write-Output $mounted
    Write-Output $resolvedOutput
}
finally {
    if ($started) {
        $process.StandardInput.Close()
        if (-not $process.WaitForExit(1000)) {
            $process.Kill()
        }
    }
    $process.Dispose()
    if (Test-Path -LiteralPath $previewPath) {
        Remove-Item -LiteralPath $previewPath
    }
}

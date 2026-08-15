param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Query
)

$knowledgeRoot = Split-Path -Parent $PSScriptRoot
$rgCommand = Get-Command rg -ErrorAction SilentlyContinue

if (-not $rgCommand) {
    Write-Error 'ripgrep (rg) was not found. Install ripgrep or use VS Code/Obsidian search.'
    exit 1
}

& $rgCommand.Source --line-number --smart-case --glob '*.md' --glob '!.git/**' -- $Query $knowledgeRoot
exit $LASTEXITCODE

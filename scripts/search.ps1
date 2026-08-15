param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Query
)

$knowledgeRoot = Split-Path -Parent $PSScriptRoot

if (-not (Get-Command rg -ErrorAction SilentlyContinue)) {
    Write-Error '未找到 rg（ripgrep）。请安装 ripgrep，或使用 VS Code/Obsidian 搜索。'
    exit 1
}

& rg --line-number --smart-case --glob '*.md' --glob '!.git/**' -- $Query $knowledgeRoot


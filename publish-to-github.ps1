<#
.SYNOPSIS
    Publishes the Nomination Printer app to GitHub and enables GitHub Pages.

.DESCRIPTION
    Creates (or updates) a GitHub repository from this folder using the GitHub CLI,
    pushes the code, enables GitHub Pages, and prints the live site URL.
    Safe to re-run: subsequent runs just commit and push your changes.

.EXAMPLE
    .\publish-to-github.ps1
    .\publish-to-github.ps1 -RepoName my-nominations
    .\publish-to-github.ps1 -Private
#>
[CmdletBinding()]
param(
    [string]$RepoName = "Staff-Nominations",
    [switch]$Private
)

$ErrorActionPreference = "Continue"
Set-Location -Path $PSScriptRoot

function Step($msg)  { Write-Host "==> $msg" -ForegroundColor Cyan }
function Ok($msg)    { Write-Host "    $msg" -ForegroundColor Green }
function Fail($msg)  { Write-Host "ERROR: $msg" -ForegroundColor Red; exit 1 }

# --- prerequisites -----------------------------------------------------------
Step "Checking prerequisites"
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "git is not installed. Get it from https://git-scm.com"
}
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Fail "GitHub CLI (gh) is not installed. Get it from https://cli.github.com"
}

gh auth status 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Step "Not logged in to GitHub - starting login"
    gh auth login
    if ($LASTEXITCODE -ne 0) { Fail "GitHub login failed." }
}

$owner = (gh api user -q .login).Trim()
if ([string]::IsNullOrWhiteSpace($owner)) { Fail "Could not determine your GitHub username." }
Ok "Logged in as $owner"

# --- git repo ----------------------------------------------------------------
Step "Preparing local git repository"
if (-not (Test-Path ".git")) {
    git init | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "git init failed." }
}
git branch -M main 2>&1 | Out-Null

git add -A
$pending = git status --porcelain
if ($pending) {
    git commit -m "Update Nomination Printer" | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "git commit failed. Check 'git config user.name' and 'git config user.email' are set." }
    Ok "Changes committed"
} else {
    Ok "Nothing new to commit"
}

# --- rename migration ----------------------------------------------------------
# If this folder is already linked to a repo with a different name, rename it on
# GitHub (keeps history, settings and Pages) and point the local remote at it.
$originUrl = git remote get-url origin 2>$null
if ($LASTEXITCODE -eq 0 -and $originUrl -match "github\.com[:/]$owner/([^/]+?)(\.git)?/?$") {
    $currentName = $Matches[1]
    if ($currentName -ne $RepoName) {
        Step "Renaming repository $owner/$currentName -> $owner/$RepoName"
        gh repo rename $RepoName -R "$owner/$currentName" --yes
        if ($LASTEXITCODE -ne 0) { Fail "Rename failed. You can rename manually at https://github.com/$owner/$currentName/settings" }
        git remote set-url origin "https://github.com/$owner/$RepoName.git"
        Ok "Renamed (old repo URL now redirects to the new one)"
    }
}

# --- create or push to GitHub repo -------------------------------------------
gh repo view "$owner/$RepoName" 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Step "Creating GitHub repository $owner/$RepoName"
    $visibility = if ($Private) { "--private" } else { "--public" }
    gh repo create $RepoName $visibility --source . --push --description "Double-sided staff nomination sheet printer"
    if ($LASTEXITCODE -ne 0) { Fail "Could not create the repository." }
    Ok "Repository created and pushed"
} else {
    Step "Pushing to existing repository $owner/$RepoName"
    $hasOrigin = git remote | Select-String -Quiet -Pattern "^origin$"
    if (-not $hasOrigin) {
        git remote add origin "https://github.com/$owner/$RepoName.git"
    }
    git push -u origin main
    if ($LASTEXITCODE -ne 0) { Fail "git push failed." }
    Ok "Pushed"
}

# --- enable GitHub Pages ------------------------------------------------------
Step "Enabling GitHub Pages"
if ($Private) {
    Write-Host "    Note: GitHub Pages on private repos requires a paid GitHub plan." -ForegroundColor Yellow
}
gh api "repos/$owner/$RepoName/pages" 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    gh api -X POST "repos/$owner/$RepoName/pages" -f "source[branch]=main" -f "source[path]=/" 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Ok "GitHub Pages enabled (main branch, root folder)"
    } else {
        Write-Host "    Could not enable Pages automatically. Enable it manually:" -ForegroundColor Yellow
        Write-Host "    https://github.com/$owner/$RepoName/settings/pages -> Source: main branch, / (root)" -ForegroundColor Yellow
    }
} else {
    Ok "GitHub Pages already enabled"
}

# --- done ----------------------------------------------------------------------
$siteUrl = "https://$owner.github.io/$RepoName/"
Write-Host ""
Write-Host "Done!" -ForegroundColor Green
Write-Host "Repository: https://github.com/$owner/$RepoName"
Write-Host "Live site:  $siteUrl"
Write-Host "(The site can take a minute or two to go live after the first publish.)"
Write-Host "Tip: open the site in your browser and use the install icon in the address bar to install it as an app."

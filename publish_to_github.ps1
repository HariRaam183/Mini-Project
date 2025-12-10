<#
PowerShell script to initialize a local git repository, create a remote GitHub repository via the GitHub REST API, and push the local repo.

Usage:
1) Run PowerShell as normal; if execution policy is restricted, allow for this session: 
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned
2) Run the script from project root (where this repo lives):
   .\publish_to_github.ps1

It will prompt you for your GitHub username (defaulted from profile URL if provided), repository name, private/public choice, and a Personal Access Token (PAT).

WARNING: This script will use your PAT to create a repo. Treat your PAT like a password — do not paste it into chat or share it.
#>

param(
    [string]$githubProfileUrl = 'https://github.com/Hari-1712',
    [string]$User,
    [string]$RepoName = 'grocery-recommendation',
    [string]$Token,
    [switch]$Public,
    [switch]$Auto
)

# Helper to clear a string variable representing the PAT
function Clear-Secret([string]$name) {
    if (Get-Variable -Name $name -Scope Script -ErrorAction SilentlyContinue) {
        Remove-Variable -Name $name -Scope Script -Force
    }
}

Write-Host "Starting publish_to_github.ps1: create remote repo and push your project"

# Check git and gh availability
$gitAvailable = $false
$ghAvailable = $false
try { git --version > $null; $gitAvailable = $true } catch {}
try { gh --version > $null; $ghAvailable = $true } catch {}

if (-not $gitAvailable -and -not $ghAvailable) {
    Write-Error "Neither 'git' nor 'gh' (GitHub CLI) is available. Please install git or gh and rerun this script. https://git-scm.com/downloads | https://cli.github.com/"
    exit 1
}


# Parse username
$defaultUser = $null
if ($githubProfileUrl) {
    $uri = [Uri]$githubProfileUrl
    $segments = $uri.Segments
    if ($segments.Length -gt 0) {
        $defaultUser = $segments[-1].TrimEnd('/')
    }
}

if (-not $User) { $User = $defaultUser }
if (-not $RepoName) { $RepoName = 'grocery-recommendation' }

# If Auto is set, take values from the environment or parameters. Token can be given as param or via env var GITHUB_TOKEN
if (-not $Token -and $env:GITHUB_TOKEN) { $Token = $env:GITHUB_TOKEN }

if (-not $Auto) {
    if (-not $User) { $User = Read-Host "Enter GitHub username (default: $defaultUser)"; if (-not $User) { $User = $defaultUser } }
    $enteredRepo = Read-Host "Enter a repository name to create (default: $RepoName)"
    if ($enteredRepo) { $RepoName = $enteredRepo }
    $visibilityInput = Read-Host "Make the new repository public? (y/N)"
    if ($visibilityInput -match '^(y|Y)') { $isPublic = $true } else { $isPublic = $false }
    if (-not $Token) {
        $securePAT = Read-Host "Enter a GitHub Personal Access Token (PAT) with 'repo' scope" -AsSecureString
        $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePAT)
        $Token = [Runtime.InteropServices.Marshal]::PtrToStringAuto($ptr)
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    }
}
else {
    # Auto mode — ensure token is present
    if (-not $Token) {
        Write-Error "Auto mode requires a token. Set environment variable GITHUB_TOKEN or pass -Token parameter."
        exit 1
    }
    if ($Public) { $isPublic = $true } else { $isPublic = $false }
}

# Normalize vars
Write-Host "Repository will be created as: $User/$RepoName (public: $isPublic)"

if (-not $Token -and $env:GITHUB_TOKEN) { $Token = $env:GITHUB_TOKEN }
if (-not $Token -and -not $Auto) {
    $securePAT = Read-Host "Enter a GitHub Personal Access Token (PAT) with 'repo' scope" -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePAT)
    $Token = [Runtime.InteropServices.Marshal]::PtrToStringAuto($ptr)
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
}

# Check if .git exists
$root = Get-Location
if (-not (Test-Path (Join-Path $root '.git'))) {
    Write-Host "Initializing a local git repository..."
    git init
}
else {
    Write-Host "Local git repository already initialized."
}

# Create or update .gitignore and README if not present
if (-not (Test-Path (Join-Path $root 'README.md'))) {
    Write-Host "README.md not found. Creating default README.md..."
    Set-Content -Path 'README.md' -Value "# Grocery Recommendation\n\nRepository created from local workspace." -Force
}

if (-not (Test-Path (Join-Path $root '.gitignore'))) {
    Write-Host "Creating default .gitignore..."
    Set-Content -Path '.gitignore' -Value "# See https://github.com/github/gitignore/blob/main/Python.gitignore\n.venv/\n__pycache__/\n*.py[cod]\n.vscode/" -Force
}

# Stage all changes and commit
Write-Host "Adding and committing local files..."
try {
    git add -A
    git commit -m "Initial commit: Add project files" -q
}
catch {
    Write-Host "No staged changes to commit or commit failed. Continuing..."
}

# Create remote repo via REST API
# Use token variable
$createUrl = 'https://api.github.com/user/repos'
$body = @{ name = $RepoName; description = "Grocery recommendation project"; private = (-not $isPublic) } | ConvertTo-Json
$headers = @{ Authorization = "token $Token"; 'User-Agent' = "$($User)-script" }

Write-Host "Creating GitHub repository via API..."
try {
    $res = Invoke-RestMethod -Method Post -Uri $createUrl -Headers $headers -Body $body -ContentType 'application/json'
    Write-Host "Created repository: $($res.html_url)"
}
catch {
    Write-Warning "Failed to create repository via API. It might already exist or token lacks scope. Error: $($_.Exception.Message)"
    # If repo exists, proceed to adding remote
}

# Add remote
$origin = "https://github.com/$User/$RepoName.git"
try {
    git remote remove origin -ErrorAction SilentlyContinue
    git remote add origin $origin
}
catch {
    Write-Warning "Failed to add remote. Please check repository URL and network connectivity."
}

# Create main branch if needed and push
Write-Host "Pushing to GitHub..."
try {
    if ($gitAvailable) {
        git branch -M main
        git push -u origin main
        Write-Host "Pushed via git to $origin"
    }
    elseif ($ghAvailable) {
        Write-Host "Using GitHub CLI (gh) to create and push repo..."
        # If gh is available, attempt to create repo and push source
        # Use --private when not public
        $pubFlag = ""
        if (-not $isPublic) { $pubFlag = "--private" }
        gh repo create "$User/$RepoName" --source=. --remote=origin --push $pubFlag
        Write-Host "Pushed via gh to https://github.com/$User/$RepoName"
    }
    else {
        Write-Warning "No git or gh available; cannot push automatically."
    }
}
catch {
    Write-Warning "Push failed: $($_.Exception.Message)"
}

# Clear PAT from memory
C# Clear PAT from memory
Clear-Secret -name 'Token'
Clear-Secret -name 'securePAT'

Write-Host "Done. Repository should be available at: https://github.com/$User/$RepoName"

# SENTINEL one-run GitHub publisher
# Windows PowerShell 5.1+ or PowerShell 7+
# Run from the extracted SENTINEL-GitHub-Repository folder.

$ErrorActionPreference = 'Stop'

function Write-Stage([string]$Message) {
    Write-Host "`n=== $Message ===" -ForegroundColor Cyan
}

function Select-ProjectFile {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string]$Filter,
        [bool]$MultiSelect = $false
    )

    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = $Title
    $dialog.Filter = $Filter
    $dialog.Multiselect = $MultiSelect
    $dialog.CheckFileExists = $true
    $dialog.CheckPathExists = $true
    $dialog.RestoreDirectory = $true

    $result = $dialog.ShowDialog()
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        if ($MultiSelect) { return @($dialog.FileNames) }
        return $dialog.FileName
    }
    if ($MultiSelect) { return @() }
    return $null
}

function Copy-SelectedFile {
    param(
        [string]$Source,
        [string]$Destination
    )
    if ([string]::IsNullOrWhiteSpace($Source)) { return $false }
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
        throw "Selected file does not exist: $Source"
    }
    $directory = Split-Path -Parent $Destination
    New-Item -ItemType Directory -Force -Path $directory | Out-Null

    $fileInfo = Get-Item -LiteralPath $Source
    if ($fileInfo.Length -gt 100MB) {
        throw "'$($fileInfo.Name)' is larger than 100 MB. GitHub blocks ordinary Git uploads of individual files above 100 MB. Remove it or use Git LFS."
    }
    Copy-Item -LiteralPath $Source -Destination $Destination -Force
    Write-Host "Added: $Destination" -ForegroundColor Green
    return $true
}

function Invoke-Git {
    param([string[]]$Arguments)
    & git @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Git command failed: git $($Arguments -join ' ')"
    }
}

function Invoke-Gh {
    param([string[]]$Arguments)
    & gh @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "GitHub CLI command failed: gh $($Arguments -join ' ')"
    }
}

try {
    $ProjectRoot = $PSScriptRoot
    if ([string]::IsNullOrWhiteSpace($ProjectRoot)) { $ProjectRoot = (Get-Location).Path }
    Set-Location -LiteralPath $ProjectRoot

    Write-Stage 'Checking SENTINEL starter project'
    $requiredFiles = @('README.md', 'docs/index.html', 'docs/assets/styles.css', 'docs/assets/app.js')
    foreach ($file in $requiredFiles) {
        if (-not (Test-Path -LiteralPath (Join-Path $ProjectRoot $file) -PathType Leaf)) {
            throw "Missing starter file '$file'. Extract the complete SENTINEL repository ZIP first, then run this script from its root folder."
        }
    }

    # Prevent accidental uploads of local secrets and generated clutter.
    @'
# Operating-system files
.DS_Store
Thumbs.db
Desktop.ini

# Editors
.vscode/
.idea/

# Temporary exports
*.tmp
*.bak
~$*.docx
~$*.pptx

# Secrets and local environment settings
.env
.env.*
!.env.example
*.pem
*.key
secrets.*
'@ | Set-Content -LiteralPath (Join-Path $ProjectRoot '.gitignore') -Encoding UTF8

    Write-Stage 'Checking required tools'
    $missing = @()
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $missing += 'Git.Git' }
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { $missing += 'GitHub.cli' }

    if ($missing.Count -gt 0) {
        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            throw "Missing $($missing -join ' and '). Install Git and GitHub CLI, reopen PowerShell, then run this script again. GitHub CLI Windows instructions: https://github.com/cli/cli/blob/trunk/docs/install_windows.md"
        }
        Write-Host "This computer needs: $($missing -join ', ')" -ForegroundColor Yellow
        $install = Read-Host 'Install the missing tools automatically using Windows Package Manager? (Y/N)'
        if ($install -match '^(Y|YES)$') {
            foreach ($package in $missing) {
                & winget install --id $package --exact --source winget --accept-package-agreements --accept-source-agreements
                if ($LASTEXITCODE -ne 0) { throw "Could not install $package. Install it manually and rerun this script." }
            }
            Write-Host 'Installation finished. Close this PowerShell window, open a NEW one, and run Publish-SENTINEL.ps1 again.' -ForegroundColor Yellow
            exit 0
        }
        throw 'Install Git and GitHub CLI first, then rerun this script.'
    }

    Write-Host (& git --version)
    Write-Host (& gh --version | Select-Object -First 1)

    Write-Stage 'Sign in to GitHub'
    & gh auth status *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Host 'A browser sign-in will open. Sign in to the GitHub account where you want SENTINEL published.' -ForegroundColor Yellow
        Invoke-Gh @('auth', 'login', '--hostname', 'github.com', '--web', '--git-protocol', 'https')
    }
    Invoke-Gh @('auth', 'setup-git')

    $owner = (& gh api user --jq .login).Trim()
    if ([string]::IsNullOrWhiteSpace($owner)) { throw 'Could not identify the signed-in GitHub account.' }
    Write-Host "Signed in as: $owner" -ForegroundColor Green

    Write-Stage 'Choose repository visibility'
    Write-Host 'PUBLIC = visible to everyone and useful for a portfolio.' -ForegroundColor Yellow
    Write-Host 'PRIVATE = visible only to you and people you authorize.'
    $visibilityAnswer = Read-Host 'Type PUBLIC to publish publicly; press Enter for PRIVATE'
    if ($visibilityAnswer -ceq 'PUBLIC') {
        $confirmation = Read-Host 'Confirm that the report/screenshots contain no private student data, passwords, tokens or personal information. Type YES to continue publicly'
        if ($confirmation -cne 'YES') { throw 'Public publishing was not confirmed. No repository was created or pushed.' }
        $visibility = 'public'
    } else {
        $visibility = 'private'
    }

    Write-Stage 'Select the important original project files'
    Write-Host 'Select your tested Logisim .circ file. This is required for the repository.' -ForegroundColor Yellow
    $circFile = Select-ProjectFile -Title 'Select your FINAL tested SENTINEL Logisim circuit (.circ)' -Filter 'Logisim circuit (*.circ)|*.circ|All files (*.*)|*.*'
    if (-not $circFile) { throw 'The actual .circ circuit is required. Nothing has been published. Run the script again and select it.' }
    if ([IO.Path]::GetExtension($circFile).ToLowerInvariant() -ne '.circ') { throw 'The selected circuit file must have the .circ extension.' }
    [void](Copy-SelectedFile -Source $circFile -Destination (Join-Path $ProjectRoot 'circuit/SENTINEL_DLD_Circuit_FINAL.circ'))

    $addOriginalHtml = Read-Host 'Do you also want to add your earlier original SENTINEL_Studio HTML visualization? (Y/N)'
    if ($addOriginalHtml -match '^(Y|YES)$') {
        $htmlFile = Select-ProjectFile -Title 'Select your original SENTINEL HTML visualization' -Filter 'HTML files (*.html;*.htm)|*.html;*.htm|All files (*.*)|*.*'
        if ($htmlFile) {
            $htmlName = [IO.Path]::GetFileName($htmlFile)
            $htmlDestination = Join-Path $ProjectRoot ("docs/original-visualization/" + $htmlName)
            [void](Copy-SelectedFile -Source $htmlFile -Destination $htmlDestination)
            Write-Host 'If that HTML file depends on external CSS, JavaScript, fonts or image folders, copy those adjacent assets into the same original-visualization folder before publishing.' -ForegroundColor Yellow
        }
    }

    $reportFile = Select-ProjectFile -Title 'Optional: select the final SENTINEL technical report PDF (Cancel to skip)' -Filter 'PDF files (*.pdf)|*.pdf|All files (*.*)|*.*'
    if ($reportFile) { [void](Copy-SelectedFile -Source $reportFile -Destination (Join-Path $ProjectRoot 'report/SENTINEL_Technical_Report.pdf')) }

    $presentationFile = Select-ProjectFile -Title 'Optional: select the final SENTINEL presentation PowerPoint (Cancel to skip)' -Filter 'PowerPoint files (*.pptx)|*.pptx|All files (*.*)|*.*'
    if ($presentationFile) { [void](Copy-SelectedFile -Source $presentationFile -Destination (Join-Path $ProjectRoot 'presentation/SENTINEL_Presentation.pptx')) }

    $presentationPdf = Select-ProjectFile -Title 'Optional: select a PDF export of the presentation (Cancel to skip)' -Filter 'PDF files (*.pdf)|*.pdf|All files (*.*)|*.*'
    if ($presentationPdf) { [void](Copy-SelectedFile -Source $presentationPdf -Destination (Join-Path $ProjectRoot 'presentation/SENTINEL_Presentation.pdf')) }

    $screenshots = Select-ProjectFile -Title 'Optional: select genuine Logisim screenshots (you can select multiple; Cancel to skip)' -Filter 'Image files (*.png;*.jpg;*.jpeg)|*.png;*.jpg;*.jpeg|All files (*.*)|*.*' -MultiSelect $true
    foreach ($shot in $screenshots) {
        $shotName = [IO.Path]::GetFileName($shot)
        [void](Copy-SelectedFile -Source $shot -Destination (Join-Path $ProjectRoot ("screenshots/" + $shotName)))
    }

    # Personalize README and add the live-demo URL after the GitHub account is known.
    $author = Read-Host 'Name to display in README (press Enter to use Syeda Zunaira Shah)'
    if ([string]::IsNullOrWhiteSpace($author)) { $author = 'Syeda Zunaira Shah' }
    $readmePath = Join-Path $ProjectRoot 'README.md'
    $readme = Get-Content -LiteralPath $readmePath -Raw
    $readme = $readme.Replace('[Your Name]', $author)
    if ($readme -notmatch '## Live Demo') {
        $liveSection = @"

## Live Demo

After GitHub Pages is enabled, the interactive behavioural visualization will be available at:

https://$owner.github.io/SENTINEL-Digital-Door-Lock/

The browser visualization is a separate behavioural model. It does not execute or synchronize with the Logisim `.circ` circuit.

## Submitted Project Artifacts

- `circuit/SENTINEL_DLD_Circuit_FINAL.circ` — original editable Logisim circuit.
- `docs/original-visualization/` — original HTML visualization, if selected during publishing.
- `report/` and `presentation/` — final academic documents, if selected.
- `screenshots/` — genuine screenshots selected during publishing.
"@
        Add-Content -LiteralPath $readmePath -Value $liveSection -Encoding UTF8
    }

    # Disable Jekyll processing for a plain static site.
    New-Item -ItemType File -Force -Path (Join-Path $ProjectRoot 'docs/.nojekyll') | Out-Null

    # Ensure the original visualization folder is documented if provided.
    $originalHtmlFolder = Join-Path $ProjectRoot 'docs/original-visualization'
    if (Test-Path -LiteralPath $originalHtmlFolder) {
        $originalHtmlFiles = @(Get-ChildItem -LiteralPath $originalHtmlFolder -Filter '*.htm*' -File -ErrorAction SilentlyContinue)
        if ($originalHtmlFiles.Count -gt 0) {
            Add-Content -LiteralPath $readmePath -Value "`nOriginal HTML visualization file(s) are included under `docs/original-visualization/`." -Encoding UTF8
        }
    }

    Write-Stage 'Review the files before publishing'
    Get-ChildItem -LiteralPath $ProjectRoot -Recurse -File | Where-Object {
        $_.FullName -notmatch '[\\/]\.git[\\/]'
    } | ForEach-Object {
        $relative = $_.FullName.Substring($ProjectRoot.Length).TrimStart('\','/')
        Write-Host ("  " + $relative)
    }

    if ($visibility -eq 'public') {
        Write-Host "`nPUBLIC REPOSITORY WARNING: everything listed above will be visible on the internet. GitHub Pages websites are public too." -ForegroundColor Yellow
        $finalPublicCheck = Read-Host 'Type PUBLISH to upload these files publicly'
        if ($finalPublicCheck -cne 'PUBLISH') { throw 'Final public upload was not confirmed. No push was performed.' }
    }

    Write-Stage 'Prepare local Git repository'
    if (-not (Test-Path -LiteralPath (Join-Path $ProjectRoot '.git'))) {
        Invoke-Git @('init', '-b', 'main')
    } else {
        Invoke-Git @('branch', '-M', 'main')
    }

    $ghUserId = (& gh api user --jq .id).Trim()
    Invoke-Git @('config', 'user.name', $owner)
    Invoke-Git @('config', 'user.email', "$ghUserId+$owner@users.noreply.github.com")
    Invoke-Git @('add', '-A')

    & git diff --cached --quiet
    if ($LASTEXITCODE -eq 1) {
        Invoke-Git @('commit', '-m', 'Publish SENTINEL digital door lock project')
    } elseif ($LASTEXITCODE -ne 0) {
        throw 'Could not check staged Git changes.'
    } else {
        Write-Host 'No new local changes to commit.' -ForegroundColor Yellow
    }

    Write-Stage 'Create or update GitHub repository'
    $repoName = 'SENTINEL-Digital-Door-Lock'
    $repoFullName = "$owner/$repoName"
    & gh repo view $repoFullName *> $null
    $remoteExists = ($LASTEXITCODE -eq 0)
    $originUrl = $null
    & git remote get-url origin *> $null
    if ($LASTEXITCODE -eq 0) { $originUrl = (& git remote get-url origin).Trim() }

    if ($originUrl) {
        $normalizedOrigin = $originUrl.Trim()
        $normalizedOrigin = $normalizedOrigin -replace '^https://github\.com/', ''
        $normalizedOrigin = $normalizedOrigin -replace '^http://github\.com/', ''
        $normalizedOrigin = $normalizedOrigin -replace '^git@github\.com:', ''
        $normalizedOrigin = $normalizedOrigin.TrimEnd('/') -replace '\.git$', ''
        if ($normalizedOrigin -ne $repoFullName) {
            throw "The existing 'origin' remote points somewhere else: $originUrl. This script will not push SENTINEL into another repository."
        }
    }

    if (-not $remoteExists) {
        if ($originUrl) {
            throw "A local origin exists but GitHub repository $repoFullName was not found. Check the remote before proceeding."
        }
        $createArgs = @('repo', 'create', $repoName, '--description', 'A five-state Moore FSM based sequential digital door lock system built with Logisim Evolution and an interactive HTML visualization.', '--source', '.', '--remote', 'origin', '--push')
        if ($visibility -eq 'public') { $createArgs += '--public' } else { $createArgs += '--private' }
        Invoke-Gh $createArgs
    } else {
        if (-not $originUrl) {
            Invoke-Git @('remote', 'add', 'origin', "https://github.com/$repoFullName.git")
        }
        Invoke-Git @('push', '-u', 'origin', 'main')
    }

    $repoUrl = "https://github.com/$repoFullName"
    Write-Host "Repository uploaded: $repoUrl" -ForegroundColor Green

    Write-Stage 'Configure GitHub Pages'
    if ($visibility -eq 'public') {
        & gh api "repos/$repoFullName/pages" *> $null
        if ($LASTEXITCODE -eq 0) {
            & gh api --method PUT "repos/$repoFullName/pages" -f 'source[branch]=main' -f 'source[path]=/docs'
        } else {
            & gh api --method POST "repos/$repoFullName/pages" -f 'source[branch]=main' -f 'source[path]=/docs'
        }
        if ($LASTEXITCODE -eq 0) {
            $pagesUrl = "https://$owner.github.io/$repoName/"
            Write-Host "GitHub Pages configured. Your site will appear at: $pagesUrl" -ForegroundColor Green
            Write-Host 'The first deployment can take a few minutes. Check repository Settings > Pages if it does not appear.' -ForegroundColor Yellow
        } else {
            Write-Host 'The repository upload succeeded, but Pages could not be enabled automatically.' -ForegroundColor Yellow
            Write-Host 'Open Settings > Pages > Deploy from a branch > main > /docs > Save.'
        }
    } else {
        Write-Host 'Repository is private. GitHub Pages was not enabled automatically. You can change visibility or enable Pages according to your GitHub plan.' -ForegroundColor Yellow
    }

    Write-Stage 'Finished'
    Write-Host "GitHub repository: $repoUrl" -ForegroundColor Green
    if ($visibility -eq 'public') { Write-Host "Website (allow initial deployment time): https://$owner.github.io/$repoName/" -ForegroundColor Green }
    Write-Host 'Your actual .circ file was copied from the file you selected. Review the repository page and verify the circuit and HTML files after upload.' -ForegroundColor Cyan
    Start-Process $repoUrl
}
catch {
    Write-Host "`nPUBLISHING STOPPED: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'No unsafe overwrite is attempted. Fix the item above and run the script again.' -ForegroundColor Yellow
    exit 1
}

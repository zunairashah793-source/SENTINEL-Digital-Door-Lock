# One-run Windows PowerShell publishing

The `Publish-SENTINEL.ps1` script automates adding your real project files, creating/updating the GitHub repository, committing and pushing the project, and enabling GitHub Pages when possible.

## Use it

1. Download and extract `SENTINEL-GitHub-Repository.zip`.
2. Open the extracted `SENTINEL-GitHub-Repository` folder in File Explorer.
3. Right-click inside the folder and choose **Open in Terminal** (PowerShell).
4. Run:

   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\Publish-SENTINEL.ps1
   ```

5. If Git or GitHub CLI is missing, the script offers to install them with WinGet. Close and reopen PowerShell after installation, then rerun the script.
6. Sign in to GitHub in the browser when prompted.
7. Select your actual final `.circ` file. This is required. Optionally select your original HTML visualization, report PDF, presentation PPTX/PDF and actual screenshots.
8. Choose Public or Private. Public publishing requires two explicit confirmations because all included files and GitHub Pages content will be publicly accessible.

## Important

- The script does not invent or modify your actual `.circ` file.
- The included `docs/index.html` is a separate behavioural visualization. If you select the older `SENTINEL_Studio.html`, it is copied under `docs/original-visualization/` as an additional artifact.
- If the original HTML depends on CSS, JavaScript, fonts or image folders outside the HTML file, copy those dependent assets into the same `docs/original-visualization/` folder before publishing.
- Review the selected report and presentation for private student details before choosing Public.
- GitHub rejects ordinary Git uploads of individual files larger than 100 MB; the script stops if a selected file exceeds that limit.
- The script checks an existing `origin` remote and refuses to push into a different repository.

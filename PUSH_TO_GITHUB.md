# Push this project to GitHub (Windows PowerShell)

## 1. Prepare the folder

1. Download `SENTINEL-GitHub-Repository.zip`.
2. Extract it.
3. Add your real project artifacts before publishing:
   - Copy your tested `SENTINEL_DLD_Circuit_FINAL.circ` into `circuit/`.
   - Copy your own final report PDF into `report/`.
   - Copy your final presentation PDF into `presentation/`.
   - Add genuine Logisim screenshots into `screenshots/`.
   - If you already have a separate HTML visualization you prefer to keep, merge/copy its actual assets carefully. The included `docs/` app is a reconstructed behavioural model from the known SENTINEL specification.

## 2. Create an empty repository on GitHub

Create a repository named `SENTINEL-Digital-Door-Lock`. Do not initialize it with another README, license or `.gitignore`, because this local folder already contains a README and `.gitignore`.

## 3. Open PowerShell in the extracted project folder

In File Explorer, open the extracted `SENTINEL-GitHub-Repository` folder. Click the address bar, type `powershell`, and press Enter.

Run these commands one at a time:

```powershell
git init
git add .
git commit -m "Initial commit: SENTINEL digital door lock project"
git branch -M main
git remote add origin https://github.com/YOUR-USERNAME/SENTINEL-Digital-Door-Lock.git
git push -u origin main
```

Replace `YOUR-USERNAME` with your GitHub username. Git may ask you to authenticate in a browser.

If Git says `remote origin already exists`, use:

```powershell
git remote set-url origin https://github.com/YOUR-USERNAME/SENTINEL-Digital-Door-Lock.git
git push -u origin main
```

## 4. Publish the browser visualization

In the GitHub repository, choose **Settings → Pages**. Under **Build and deployment**, set **Deploy from a branch**, select branch `main`, folder `/docs`, then save. Wait until GitHub Pages reports a successful deployment.

## 5. Verify the public result

Open the repository page and confirm that README, circuit, screenshots, report and presentation folders are present. Open the published Pages URL and test the password, submit, rising-edge, reset, state diagram, equations and trace views.

Do not upload credentials, access tokens, student ID numbers or private personal details.

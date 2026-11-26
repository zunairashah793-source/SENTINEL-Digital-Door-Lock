# Publish SENTINEL Studio with GitHub Pages

1. Push the repository to GitHub.
2. Open the repository's **Settings** tab.
3. Select **Pages** from the left menu.
4. Under **Build and deployment**, choose **Deploy from a branch**.
5. Select branch `main` and folder `/docs`.
6. Save and wait for deployment to complete.
7. GitHub will display the published URL in the Pages panel.

The site entry point is `docs/index.html`. CSS and JavaScript are stored in `docs/assets/` using relative paths, so the site works from a project subpath.

## Local preview

Double-click `docs/index.html` to open it in a modern browser. The app uses vanilla JavaScript and does not require a build process or package installation. The optional Google Fonts connection may fall back to local system fonts when offline.

# 🏆 Nomination Printer

A small web app for printing double-sided staff nomination sheets: names on the front, messages on the back, always correctly aligned when printed duplex.

## Features

Customisable table layout (rows × columns per A4 page), live preview with pairing verification, long-edge or short-edge duplex flip support, export to PDF or Word ready for printing, dark mode, works offline as an installable PWA, and nominations auto-save in your browser.

## Use it

Open `index.html` directly in a browser, or publish to GitHub Pages (see below) and install it as an app from your browser's address bar.

## Publish to GitHub

Requires [git](https://git-scm.com) and the [GitHub CLI](https://cli.github.com) (`gh`). From this folder, run in PowerShell:

```powershell
.\publish-to-github.ps1
```

Options:

```powershell
.\publish-to-github.ps1 -RepoName my-nominations   # custom repo name
.\publish-to-github.ps1 -Private                    # private repo (Pages needs a paid plan)
```

The script creates the repo (or pushes to it if it exists), enables GitHub Pages, and prints your live site URL.

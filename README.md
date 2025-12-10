# Grocery Recommendation

This is a simple grocery recommendation project. The workspace contains dataset files (CSV) and a recommendation script `grocery_recommendation.py`.

## Files

- `grocery_recommendation.py` — Main script that builds recommendation logic.
- `aisles.csv`, `departments.csv`, `products.csv`, `orders.csv`, `order_products__prior.csv`, `order_products__train.csv` — Datasets.
- `requirements.txt` — Python dependencies.

## Quick start

1. Create or activate a virtual environment:

```powershell
python -m venv .venv
Set-Location "D:\CLG\AML\Mini Project 2"
.\.venv\Scripts\Activate.ps1
```

2. Install dependencies:

```powershell
python -m pip install -r requirements.txt
```

3. Run the script:

```powershell
python grocery_recommendation.py
```

## Publish to GitHub

Use `publish_to_github.ps1` to create a GitHub repo and push all files. The script will prompt for a GitHub Personal Access Token (PAT) and repository details.

### Non-interactive (automated) publish

You can run the publishing script in non-interactive (automated) mode by providing a GitHub token via the `GITHUB_TOKEN` environment variable and passing `-Auto` to the script. This way the script will not prompt and will use provided values.

Example (PowerShell):

```powershell
# From a PowerShell session
$env:GITHUB_TOKEN = 'ghp_xxxxxxYOURTOKEN'
Set-Location "D:\CLG\AML\Mini Project 2"
.\.\publish_to_github.ps1 -User Hari-1712 -RepoName grocery-recommendation -Public -Auto
```

Notes:

- `GITHUB_TOKEN` must have `repo` scope to create and push to repositories.
- If `git` is not installed on your machine, the script will provide instructions; `git` must be available for pushing.

---

If you prefer to create the repo manually, follow these steps:

1. Initialize git: `git init`
2. Add files and commit:
   ```powershell
   git add .
   git commit -m "Initial commit"
   ```
3. Create a remote repo and push:
   ```powershell
   git remote add origin https://github.com/<username>/<repo>.git
   git branch -M main
   git push -u origin main
   ```

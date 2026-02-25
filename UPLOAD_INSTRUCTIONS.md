# Upload Project to GitHub

## Step-by-Step Instructions

### 1. Initialize Git Repository (if not already done)
```bash
git init
```

### 2. Add Remote Repository
```bash
git remote add origin https://github.com/adityavyas0710/database_learning.git
```

### 3. Check Current Branch
```bash
git branch
```

### 4. Add All Files
```bash
git add .
```

### 5. Commit Changes
```bash
git commit -m "Add PostgreSQL user data storage and submission system"
```

### 6. Push to GitHub
```bash
git push -u origin main
```

If your default branch is `master` instead of `main`, use:
```bash
git push -u origin master
```

---

## Alternative: If Repository Already Exists

If the repository already has content and you want to merge:

```bash
git pull origin main --allow-unrelated-histories
git push -u origin main
```

---

## Quick One-Liner (Copy & Paste)

```bash
git init && git remote add origin https://github.com/adityavyas0710/database_learning.git && git add . && git commit -m "Add PostgreSQL user data storage and submission system" && git push -u origin main
```

---

## Troubleshooting

### If you get "remote origin already exists"
```bash
git remote remove origin
git remote add origin https://github.com/adityavyas0710/database_learning.git
```

### If you get authentication errors
You may need to use a Personal Access Token instead of password:
1. Go to GitHub Settings → Developer settings → Personal access tokens
2. Generate new token with `repo` scope
3. Use the token as your password when prompted

### If branch name is different
Check your branch name:
```bash
git branch
```

Then push to the correct branch:
```bash
git push -u origin <your-branch-name>
```

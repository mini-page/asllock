# Quick Start Guide

## 🚀 Get Started in 5 Minutes

### Step 1: Verify Requirements

Check your PowerShell version:
```powershell
$PSVersionTable.PSVersion
```

You need **PowerShell 7.0 or later**. If you don't have it:
- Download from: https://github.com/PowerShell/PowerShell/releases

### Step 2: Test Without Installing

Navigate to the acllock directory:
```powershell
cd C:\Users\umang\Downloads\acllock
```

Run the test suite:
```powershell
.\test.ps1
```

Check the help:
```powershell
.\acllock.ps1 help
```

### Step 3: Try It Out (Safe Test)

Create a test folder:
```powershell
New-Item -ItemType Directory -Path "C:\acllock-demo"
New-Item -ItemType File -Path "C:\acllock-demo\test.txt"
Set-Content -Path "C:\acllock-demo\test.txt" -Value "Hello World"
```

Lock it (run as Administrator):
```powershell
.\acllock.ps1 lock "C:\acllock-demo" -Force -Note "Testing acllock"
```

Check the status:
```powershell
.\acllock.ps1 status "C:\acllock-demo"
```

Try to access the file:
```powershell
Get-Content "C:\acllock-demo\test.txt"
# Should fail with access denied
```

Unlock it:
```powershell
.\acllock.ps1 unlock "C:\acllock-demo" -Force
```

Access should work again:
```powershell
Get-Content "C:\acllock-demo\test.txt"
# Should show "Hello World"
```

Clean up:
```powershell
Remove-Item "C:\acllock-demo" -Recurse -Force
```

### Step 4: Install Globally (Optional)

Run as Administrator:
```powershell
.\install.ps1
```

Now you can use `acllock` from anywhere:
```powershell
acllock help
acllock version
```

### Step 5: Try the TUI

Launch the interactive interface:
```powershell
acllock tui
```

Navigate with the menu:
- **1** - Lock File
- **2** - Unlock File
- **3** - Lock Folder
- **4** - Unlock Folder
- **5** - Check Status
- **H** - Help
- **Q** - Quit

---

## 🎯 Common First Tasks

### Lock a folder during maintenance
```powershell
acllock lock "C:\WebApp\Config" -Note "Maintenance mode"
```

### Check what's locked
```powershell
acllock status "C:\WebApp\Config"
```

### Unlock when done
```powershell
acllock unlock "C:\WebApp\Config" -Force
```

### Preview changes before applying
```powershell
acllock lock "C:\Important" -DryRun
```

---

## 📚 Next Steps

1. Read the full [README.md](README.md) for all features
2. Check [EXAMPLES.md](EXAMPLES.md) for more use cases
3. Review [CONTRIBUTING.md](CONTRIBUTING.md) if you want to contribute

---

## ⚠️ Remember

- This is **ACL-based**, not encryption
- Administrators can always unlock
- Backups are automatic (stored in `.acllock` folders)
- Emergency recovery is always possible

**Emergency unlock command:**
```cmd
takeown /f "C:\LockedPath" /r /d y
icacls "C:\LockedPath" /reset /t
```

---

## 🆘 Troubleshooting

**"Administrator privileges required"**
→ Right-click PowerShell → "Run as Administrator"

**"Path must be on NTFS volume"**
→ acllock only works on NTFS drives (not FAT32, exFAT)

**"Failed to remove inheritance"**
→ File might be in use. Close programs and try again.

**PowerShell version too old**
→ Install PowerShell 7+ from Microsoft

---

## ✅ You're Ready!

You now know how to:
- ✓ Lock and unlock files/folders
- ✓ Check lock status
- ✓ Use dry-run mode
- ✓ Access emergency recovery
- ✓ Use both CLI and TUI interfaces

Happy locking! 🔒

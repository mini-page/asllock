# Contributing to acllock

Thank you for your interest in contributing to acllock! This document provides guidelines for contributing to the project.

## Code of Conduct

- Be respectful and constructive
- Focus on what is best for the community
- Show empathy towards other contributors
- Use welcoming and inclusive language

## How to Contribute

### Reporting Bugs

Before creating bug reports, please check existing issues. When creating a bug report, include:

- **Clear title and description**
- **Steps to reproduce** the issue
- **Expected behavior** vs actual behavior
- **System information**: Windows version, PowerShell version
- **Logs** from `%LOCALAPPDATA%\acllock\acllock.log`
- **Error messages** or screenshots

### Suggesting Enhancements

Enhancement suggestions are tracked as GitHub issues. When creating an enhancement suggestion:

- **Use a clear title** that describes the suggestion
- **Provide detailed description** of the proposed feature
- **Explain why** this enhancement would be useful
- **Provide examples** of how it would work

### Pull Requests

1. **Fork the repository** and create your branch from `main`
2. **Test thoroughly** on Windows systems
3. **Update documentation** if needed
4. **Follow the code style** of the project
5. **Write clear commit messages**
6. **Submit your pull request**

## Development Setup

### Prerequisites

- Windows 10/11 or Windows Server 2016+
- PowerShell 7.0 or later
- Git
- Administrator access (for testing)

### Getting Started

```powershell
# Clone your fork
git clone https://github.com/mini-page/acllock.git
cd acllock

# Create a test environment
New-Item -ItemType Directory -Path "C:\acllock-test"

# Test without installing
.\acllock.ps1 help
```

### Testing

Create test scenarios:

```powershell
# Create test directory structure
New-Item -ItemType Directory -Path "C:\acllock-test\locked"
New-Item -ItemType File -Path "C:\acllock-test\locked\test.txt"
Set-Content -Path "C:\acllock-test\locked\test.txt" -Value "Test content"

# Test lock
.\acllock.ps1 lock "C:\acllock-test\locked" -DryRun

# Test actual lock (safe in test dir)
.\acllock.ps1 lock "C:\acllock-test\locked" -Force

# Test status
.\acllock.ps1 status "C:\acllock-test\locked"

# Test unlock
.\acllock.ps1 unlock "C:\acllock-test\locked" -Force

# Clean up
Remove-Item "C:\acllock-test" -Recurse -Force
```

### Code Style

- Use **4 spaces** for indentation (no tabs)
- Follow **PowerShell best practices**
- Use **meaningful variable names**
- Add **comments** for complex logic
- Keep functions **focused and small**
- Use **proper error handling** (try/catch)
- Follow **cmdlet naming** conventions

### PowerShell Conventions

```powershell
# Good
function Get-LockStatus {
    param([string]$Path)
    # Implementation
}

# Use approved verbs
# Get, Set, New, Remove, Test, etc.

# Proper parameter validation
param(
    [Parameter(Mandatory=$true)]
    [ValidateNotNullOrEmpty()]
    [string]$Path
)

# Error handling
try {
    # Code that might fail
} catch {
    Write-Error "Failed: $($_.Exception.Message)"
    throw
}
```

## Project Structure

```
acllock/
├── acllock.ps1          # Entry point & CLI parsing
├── acllock.cmd          # Windows CMD wrapper
├── install.ps1          # Installation script
├── core/                # Core functionality modules
│   ├── acl.ps1          # ACL operations (lock/unlock)
│   ├── validate.ps1     # Input validation & checks
│   ├── state.ps1        # Application state management
│   ├── backup.ps1       # Backup/restore operations
│   └── logger.ps1       # Logging & output utilities
└── ui/                  # User interface modules
    ├── tui.ps1          # Terminal UI main logic
    └── draw.ps1         # UI rendering functions
```

## Module Guidelines

### core/acl.ps1
- Contains all `icacls` interactions
- Lock/unlock/status operations
- Must maintain admin access preservation

### core/validate.ps1
- Path validation and resolution
- Admin privilege checks
- NTFS volume verification
- Safety checks (system dirs, in-use files)

### core/backup.ps1
- ACL backup creation
- Backup restoration
- Metadata storage (JSON)

### core/logger.ps1
- Colored output functions
- File logging
- Message formatting

### ui/tui.ps1
- Terminal UI state machine
- Screen management
- User input handling

### ui/draw.ps1
- ANSI escape sequences
- Box drawing
- Menu rendering

## Adding Features

### Adding a New Command

1. Add to parameter validation in `acllock.ps1`:
```powershell
[ValidateSet('lock', 'unlock', 'status', 'newcommand')]
[string]$Command
```

2. Add switch case:
```powershell
switch ($Command) {
    'newcommand' {
        Invoke-NewCommand -Path $ResolvedPath
    }
}
```

3. Implement in appropriate module (usually `core/acl.ps1`)

4. Add TUI menu item if applicable

5. Update documentation

### Adding a New Safety Check

Add to `core/validate.ps1`:

```powershell
function Test-NewSafetyCheck {
    param([string]$Path)
    
    # Implement check
    if (# unsafe condition) {
        Write-Warning "Safety issue detected"
        return $false
    }
    
    return $true
}
```

Call in `Resolve-TargetPath` or relevant function.

## Documentation

Update these files when adding features:

- **README.md** - Main documentation
- **EXAMPLES.md** - Usage examples
- **CHANGELOG.md** - Version history
- **Help text** in `acllock.ps1`
- **Code comments** for complex logic

## Testing Checklist

Before submitting a PR, verify:

- [ ] Tested on Windows 10/11
- [ ] Works with PowerShell 7.x
- [ ] Tested as Administrator
- [ ] Tested as normal user (for status checks)
- [ ] CLI commands work correctly
- [ ] TUI interface works correctly
- [ ] Error messages are clear
- [ ] Backup system functions
- [ ] Emergency recovery still works
- [ ] No permanent lockouts possible
- [ ] Documentation updated
- [ ] CHANGELOG updated

## Security Considerations

When contributing, ensure:

- **Admin access is always preserved**
- **Backups are created before destructive operations**
- **Emergency recovery remains possible**
- **System directories have extra protection**
- **No credentials or sensitive data in code**
- **Input validation is thorough**

## Performance Considerations

- Minimize `icacls` calls
- Avoid unnecessary file system scans
- Use `-NoProfile` for PowerShell launches
- Cache results when appropriate
- Provide progress indicators for slow operations

## Commit Messages

Use clear, descriptive commit messages:

```
Add dry-run mode for lock operations

- Implement -DryRun parameter
- Add preview output formatting
- Update help documentation
- Add tests for dry-run functionality
```

Format:
- **First line**: Summary (50 chars or less)
- **Blank line**
- **Detailed description**: What and why

## Release Process

1. Update version in `acllock.ps1`
2. Update CHANGELOG.md
3. Create git tag
4. Test installation process
5. Update documentation if needed

## Questions?

- Open an issue for discussion
- Check existing issues and PRs
- Review documentation

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

# Architecture Documentation

## System Overview

acllock is a modular PowerShell application designed for ACL-based file/folder locking on Windows NTFS systems.

## Design Principles

1. **Safety First** - Never create permanent lockouts
2. **Backup Everything** - Always preserve state before changes
3. **Fail Gracefully** - Clear error messages, safe defaults
4. **Scriptable** - CLI-first with JSON output support
5. **User-Friendly** - Optional TUI for interactive use
6. **Minimal Dependencies** - Pure PowerShell, no external packages

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                        User Interface                        │
├──────────────────────┬──────────────────────────────────────┤
│   CLI (acllock.ps1)  │         TUI (ui/tui.ps1)            │
│   - Argument parsing │   - Interactive menu                 │
│   - Command dispatch │   - State management                 │
│   - JSON output      │   - Visual feedback                  │
└──────────┬───────────┴─────────────────┬────────────────────┘
           │                              │
           ├──────────────────────────────┤
           │      Core Modules            │
           │                              │
┌──────────▼──────────────────────────────▼──────────────────┐
│                     core/acl.ps1                            │
│  - Lock-PathACL: Apply deny rule                           │
│  - Unlock-PathACL: Remove deny rule                        │
│  - Get-LockStatus: Check ACL state                         │
│  - Invoke-Lock/Unlock/Status: High-level operations        │
└────────────────────────┬────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────┐
│                   core/backup.ps1                           │
│  - Save-ACLBackup: Store permissions as JSON               │
│  - Restore-ACLBackup: Restore from backup                  │
│  - Get-BackupInfo: Read backup metadata                    │
└────────────────────────┬────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────┐
│                  core/validate.ps1                          │
│  - Test-IsAdmin: Check privileges                          │
│  - Resolve-TargetPath: Validate and resolve paths          │
│  - Test-PathInUse: Check file locks                        │
│  - Test-GitRepository: Detect version control              │
│  - Confirm-Operation: User confirmation prompts            │
└────────────────────────┬────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────┐
│                   core/logger.ps1                           │
│  - Write-ColorOutput: ANSI colored output                  │
│  - Write-Log: File logging                                 │
│  - Write-Success/Warning/Error/Info/Debug                  │
└────────────────────────┬────────────────────────────────────┘
                         │
┌────────────────────────▼────────────────────────────────────┐
│                  core/state.ps1                             │
│  - Get-AppState: Retrieve current state                    │
│  - Set-AppState: Update state                              │
│  - Reset-AppState: Clear state                             │
└─────────────────────────────────────────────────────────────┘
           │
           ▼
┌─────────────────────────────────────┐
│     Windows ACL System (icacls)     │
│  - ACL manipulation                 │
│  - Permission inheritance           │
│  - Deny/Allow rules                 │
└─────────────────────────────────────┘
```

## Module Descriptions

### Entry Point (acllock.ps1)

**Purpose:** Application entry point, command-line interface

**Responsibilities:**
- Parse command-line arguments
- Validate command and parameters
- Dispatch to appropriate core module
- Handle CLI vs TUI mode selection
- Provide help and version info

**Key Functions:**
- Parameter validation
- Command switching
- Error handling at top level

**Data Flow:**
```
User Command → Parse Arguments → Validate → Dispatch → Execute → Output
```

### Core Module: acl.ps1

**Purpose:** Direct ACL manipulation via icacls

**Responsibilities:**
- Lock paths by denying Everyone access
- Unlock paths by removing deny rules
- Check lock status
- Verify ACL changes

**Key Functions:**
- `Lock-PathACL`: Apply ACL lock
- `Unlock-PathACL`: Remove ACL lock
- `Get-LockStatus`: Query current state
- `Invoke-Lock`: High-level lock with validation
- `Invoke-Unlock`: High-level unlock with validation
- `Invoke-Status`: Format and display status

**ACL Operations:**
```powershell
# Lock sequence
icacls PATH /inheritance:r     # Remove inheritance
icacls PATH /grant "Administrators:(OI)(CI)(F)"  # Ensure admin access
icacls PATH /deny "Everyone:(OI)(CI)(F)"         # Deny all others

# Unlock sequence
icacls PATH /remove:d Everyone  # Remove deny rule
icacls PATH /inheritance:e      # Restore inheritance
```

**Error Handling:**
- Checks exit codes from icacls
- Validates ACL changes were applied
- Preserves administrator access always

### Core Module: backup.ps1

**Purpose:** ACL backup and restoration

**Responsibilities:**
- Save current ACL state before changes
- Store metadata (timestamp, user, note)
- Restore ACL from saved backup
- Manage backup file lifecycle

**Key Functions:**
- `Save-ACLBackup`: Create JSON backup
- `Restore-ACLBackup`: Apply saved ACL
- `Get-BackupInfo`: Read backup metadata
- `Invoke-BackupACL`: CLI backup command
- `Invoke-RestoreACL`: CLI restore command

**Backup Format (JSON):**
```json
{
  "Path": "C:\\Example",
  "Timestamp": "2024-01-27 14:30:22",
  "User": "username",
  "Computer": "MACHINE-NAME",
  "Note": "Optional note",
  "Owner": "DOMAIN\\User",
  "Access": [
    {
      "IdentityReference": "BUILTIN\\Administrators",
      "FileSystemRights": "FullControl",
      "AccessControlType": "Allow",
      "IsInherited": false,
      "InheritanceFlags": "ContainerInherit, ObjectInherit",
      "PropagationFlags": "None"
    }
  ]
}
```

**Storage Location:**
```
ParentDirectory/
├── TargetDirectory/
└── .acllock/
    └── TargetDirectory.acl.backup
```

### Core Module: validate.ps1

**Purpose:** Input validation and safety checks

**Responsibilities:**
- Validate paths exist and are accessible
- Check NTFS file system requirement
- Verify administrator privileges
- Detect system directories
- Check for files in use
- Detect Git repositories
- User confirmation prompts

**Key Functions:**
- `Test-IsAdmin`: Check if running as admin
- `Resolve-TargetPath`: Validate and resolve path
- `Test-PathInUse`: Check if files are locked
- `Test-GitRepository`: Detect .git directory
- `Confirm-Operation`: Get user confirmation

**Validation Flow:**
```
Path Input
  → Exists?
  → NTFS?
  → Not acllock installation?
  → Not critical system path?
  → User confirmation (if needed)
  → Return validated path
```

**Safety Checks:**
1. Path exists
2. NTFS filesystem (not FAT32, exFAT)
3. Not locking acllock itself
4. Warning for system directories
5. Warning for Git repositories
6. Warning for files in use

### Core Module: logger.ps1

**Purpose:** Logging and user output

**Responsibilities:**
- Colored console output
- File logging
- Message formatting
- Output level management

**Key Functions:**
- `Initialize-Logger`: Set up log file
- `Write-Log`: Write to log file
- `Write-ColorOutput`: ANSI colored output
- `Write-Success/Warning/Error/Info/Debug`: Convenience functions
- `Write-DryRun`: Special formatting for dry-run mode

**Log Levels:**
- INFO: General information
- SUCCESS: Operation succeeded
- WARNING: Potential issues
- ERROR: Operation failed
- DEBUG: Verbose diagnostic info

**Output Colors:**
- Green: Success
- Red: Errors
- Yellow: Warnings
- Cyan: Info
- Gray: Debug/secondary info
- Magenta: Dry-run operations

**Log File Location:**
```
%LOCALAPPDATA%\acllock\acllock.log
```

### Core Module: state.ps1

**Purpose:** Application state management (primarily for TUI)

**Responsibilities:**
- Maintain current screen/mode
- Store temporary data
- Manage messages between screens
- Coordinate state transitions

**Key Functions:**
- `Get-AppState`: Retrieve state object
- `Set-AppState`: Update state
- `Clear-Message`: Remove displayed message
- `Reset-AppState`: Return to initial state

**State Structure:**
```powershell
$State = @{
    Screen = "Menu"          # Current TUI screen
    Path = $null             # Target path
    Message = $null          # Status message
    MessageType = "Info"     # Message type
}
```

**State Machine (TUI):**
```
Menu → LockFile → (Action) → Menu
    → UnlockFile → (Action) → Menu
    → LockFolder → (Action) → Menu
    → UnlockFolder → (Action) → Menu
    → Status → (Display) → Menu
    → Backup → (Action) → Menu
    → Restore → (Action) → Menu
    → Help → (Display) → Menu
    → Exit
```

### UI Module: draw.ps1

**Purpose:** Terminal UI rendering

**Responsibilities:**
- Clear screen
- Draw boxes and borders
- Render menus
- Display messages
- Handle keyboard input
- Show progress indicators

**Key Functions:**
- `Clear-Screen`: ANSI clear
- `Draw-Box`: Draw bordered box
- `Draw-Menu`: Render menu with items
- `Draw-Message`: Display status message
- `Read-KeyPress`: Wait for key
- `Read-PathInput`: Get path from user
- `Show-Progress`: Progress bar

**UI Components:**
```
┌─────────────────────────┐
│ Title                   │
├─────────────────────────┤
│ Content line 1          │
│ Content line 2          │
└─────────────────────────┘
```

### UI Module: tui.ps1

**Purpose:** Interactive terminal interface

**Responsibilities:**
- Launch TUI mode
- Handle user input
- Navigate between screens
- Execute operations
- Display results

**Key Functions:**
- `Start-TUI`: Main TUI loop
- `Show-MainMenu`: Display menu
- `Show-LockFile/UnlockFile`: File operations
- `Show-LockFolder/UnlockFolder`: Folder operations
- `Show-Status`: Display lock status
- `Show-Backup/Restore`: ACL backup operations
- `Show-Help`: Help screen

**TUI Flow:**
```
Start-TUI
  → Show-MainMenu
  → Get user choice
  → Navigate to screen
  → Execute operation
  → Show result
  → Return to menu
  → Repeat until exit
```

## Data Flow

### Lock Operation

```
User: acllock lock "C:\Path"
  ↓
1. Parse arguments (acllock.ps1)
  ↓
2. Validate admin (validate.ps1)
  ↓
3. Resolve path (validate.ps1)
  ↓
4. Check NTFS (validate.ps1)
  ↓
5. Safety checks (validate.ps1)
  ↓
6. User confirmation (validate.ps1)
  ↓
7. Create backup (backup.ps1)
  ↓
8. Apply ACL lock (acl.ps1)
    ↓
    - Remove inheritance
    - Grant admin access
    - Deny Everyone
  ↓
9. Verify lock (acl.ps1)
  ↓
10. Log operation (logger.ps1)
  ↓
11. Output success
```

### Unlock Operation

```
User: acllock unlock "C:\Path"
  ↓
1. Parse arguments (acllock.ps1)
  ↓
2. Validate admin (validate.ps1)
  ↓
3. Resolve path (validate.ps1)
  ↓
4. Check lock status (acl.ps1)
  ↓
5. User confirmation (validate.ps1)
  ↓
6. Remove deny rule (acl.ps1)
  ↓
7. Restore inheritance (acl.ps1)
  ↓
8. Verify unlock (acl.ps1)
  ↓
9. Log operation (logger.ps1)
  ↓
10. Output success
```

### Status Check

```
User: acllock status "C:\Path"
  ↓
1. Parse arguments (acllock.ps1)
  ↓
2. Validate path exists (validate.ps1)
  ↓
3. Query ACL (acl.ps1)
  ↓
4. Check for deny rules (acl.ps1)
  ↓
5. Test access (acl.ps1)
  ↓
6. Read backup info (backup.ps1)
  ↓
7. Format output (acl.ps1)
  ↓
8. Display or return JSON
```

## Configuration

### Environment Variables
- None required
- `$env:LOCALAPPDATA` used for log storage

### Files
- **Executable:** `acllock.ps1`, `acllock.cmd`
- **Modules:** `core/*.ps1`, `ui/*.ps1`
- **Logs:** `%LOCALAPPDATA%\acllock\acllock.log`
- **Backups:** `.acllock/*.acl.backup` (next to locked paths)

### Installation
- Default: `C:\Program Files\acllock`
- Added to system PATH
- Requires Administrator for installation

## Security Model

### Privilege Requirements
- **Lock/Unlock:** Administrator required
- **Status:** Normal user (read-only)
- **Backup/Restore:** Administrator required

### Trust Boundaries
```
User (any privilege)
  ↓
acllock (requires admin for changes)
  ↓
icacls (Windows ACL system)
  ↓
NTFS Kernel Driver
  ↓
File System
```

### Attack Surface
- **Input:** Command-line arguments, file paths
- **Output:** Console, log file
- **File System:** Reads/writes ACLs, creates backup files
- **Privilege:** Requires admin elevation

### Mitigations
1. **Path validation:** Prevent directory traversal
2. **Admin check:** Require elevation for changes
3. **System path protection:** Warn before critical paths
4. **Backup before change:** Always preserve state
5. **Admin access preservation:** Never lock out admins
6. **Input sanitization:** Validate all user input

## Performance Characteristics

### Time Complexity
- **Lock/Unlock:** O(1) - Single path operation
- **Status Check:** O(1) - Single ACL query
- **Backup Creation:** O(n) - n = number of ACL entries

### Space Complexity
- **Backup File:** ~1-5 KB per path
- **Log File:** ~100 bytes per operation
- **Memory:** Minimal (PowerShell overhead only)

### Bottlenecks
- **icacls calls:** External process invocation
- **PowerShell startup:** Mitigated with `-NoProfile`
- **File I/O:** JSON backup read/write

### Optimization Strategies
1. `-NoProfile` flag (eliminates ~10s startup delay)
2. Minimize icacls calls (batch operations if possible)
3. Cache ACL queries in status checks
4. Lazy-load UI modules

## Error Handling

### Error Categories
1. **User Errors:** Invalid input, missing paths
2. **Permission Errors:** Non-admin, access denied
3. **System Errors:** NTFS requirement, icacls failure
4. **Logic Errors:** Already locked, no backup found

### Error Flow
```
Operation Start
  ↓
Try {
  Validate input
  Execute operation
  Verify success
}
Catch {
  Log error
  Display user-friendly message
  Provide recovery guidance
  Exit with error code
}
Finally {
  Cleanup resources
}
```

### Exit Codes
- `0`: Success
- `1`: Error occurred
- Proper exit codes enable scripting

## Testing Strategy

### Unit Tests
- Validate individual functions
- Mock icacls calls
- Test error conditions

### Integration Tests
- End-to-end lock/unlock
- Backup/restore cycle
- TUI navigation

### Safety Tests
- Cannot lock acllock installation
- Admin access always preserved
- Backup always created before lock
- Emergency recovery always works

### Test Environments
- Windows 10 (minimum)
- Windows 11 (recommended)
- PowerShell 7.0, 7.1, 7.2+

## Future Enhancements

### Planned (v1.x)
- Recursive locking with depth control
- Exclusion patterns
- Time-based auto-unlock
- Per-user ACL targeting

### Considered (v2.x)
- Password-protected unlock
- Enhanced audit logging
- Configuration file
- WinGet distribution
- Rust rewrite (performance)

### Not Planned
- Encryption (out of scope)
- Network share support (ACL limitations)
- GUI (TUI sufficient)

## Dependencies

### Required
- PowerShell 7.0+
- Windows 10/11 or Server 2016+
- NTFS file system
- Administrator privileges (for lock/unlock)

### External Tools
- `icacls.exe` (built into Windows)
- PowerShell core modules (built-in)

### No External Dependencies
- Pure PowerShell
- No NuGet packages
- No PSGallery modules
- No compilation required

## Deployment

### Installation Methods
1. **Web install:** `iwr URL | iex`
2. **Manual:** Run `install.ps1`
3. **Copy:** Manual file copy + PATH update

### Distribution
- GitHub releases
- Direct download
- Future: WinGet, Chocolatey, PSGallery

### Versioning
- Semantic versioning (MAJOR.MINOR.PATCH)
- Version in `acllock.ps1`
- CHANGELOG.md tracking

---

This architecture supports the core requirements:
- ✅ Safe ACL locking
- ✅ Automatic backups
- ✅ CLI and TUI interfaces
- ✅ Scriptable with JSON output
- ✅ Professional tool quality
- ✅ Minimal dependencies

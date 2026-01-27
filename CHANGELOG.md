# Changelog

All notable changes to acllock will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-01-27

### Added
- Initial release of acllock
- Core ACL locking/unlocking functionality using icacls
- Automatic ACL backup system before locking
- CLI interface with full command support
- Interactive TUI (Terminal User Interface) mode
- Colored console output with status indicators
- JSON output mode for scripting integration
- Dry-run mode for previewing changes
- Force mode to skip confirmation prompts
- Note/reason tracking for lock operations
- Administrator privilege checking
- NTFS volume validation
- System directory protection warnings
- Git repository detection
- File-in-use detection
- Comprehensive logging system
- Emergency recovery documentation
- Lock status checking with detailed information
- Backup/restore commands
- Windows CMD wrapper for compatibility
- Automated installer script
- Professional documentation (README, EXAMPLES, LICENSE)

### Security
- Administrators always retain access (prevents permanent lockouts)
- Backup created before every lock operation
- Emergency recovery commands documented
- Protection against locking critical system directories
- Self-protection (cannot lock acllock installation)

### Performance
- `-NoProfile` flag ensures fast PowerShell startup
- Minimal dependencies (pure PowerShell)
- Efficient ACL operations using native Windows tools

## [Unreleased]

### Planned Features
- Recursive locking with depth control
- Exclusion patterns (regex/glob) for selective locking
- Time-based auto-unlock functionality
- Password-protected unlock mechanism
- Per-user ACL targeting
- Lock history/audit trail export
- WinGet package distribution
- PowerShell Gallery publication
- Batch operations from file lists
- Progress indicators for large directory operations
- Configuration file support (acllock.config.json)
- Plugin/hook system for extensibility
- Enhanced TUI with mouse support
- Lock templates/profiles
- Integration with Windows Event Log

### Under Consideration
- Rust rewrite for improved performance
- GUI version for non-technical users
- Network share support (where feasible)
- Integration with Windows Defender
- Cloud backup of ACL configurations
- Multi-language support

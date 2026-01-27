# Security Considerations

## Overview

`acllock` is an ACL-based file locking utility. Understanding its security model is critical for proper use.

## What acllock IS

✅ **ACL-based access control**
- Uses Windows NTFS permissions
- Denies access at the OS level
- Effective against normal users
- Quick and reversible

✅ **Development/testing tool**
- Useful for preventing accidental access
- Good for permission testing
- Helpful in development workflows

✅ **Administrative convenience**
- Quick lockdown capability
- Backup/restore permissions
- Audit trail via logs

## What acllock IS NOT

❌ **NOT encryption**
- Does not encrypt file contents
- Data is still readable by privileged users
- Does not protect against forensic analysis

❌ **NOT secure against administrators**
- Any admin can unlock files
- Backup/restore doesn't require passwords
- Emergency recovery is always possible

❌ **NOT suitable for**
- Protecting classified information
- Securing financial data
- Compliance-required encryption
- Multi-user secrets
- Protection against system administrators

## Threat Model

### What acllock PROTECTS AGAINST:

✅ **Accidental access**
- User accidentally opening locked files
- Scripts reading protected directories
- Accidental modifications

✅ **Normal user access**
- Non-admin users cannot access locked files
- Standard user accounts are denied
- Works for user-level separation

✅ **Quick permission changes**
- Faster than manual ACL editing
- Consistent permission application
- Automated workflows

### What acllock DOES NOT PROTECT AGAINST:

❌ **Privileged users**
- Administrators can unlock
- SYSTEM account can access
- Anyone with SeBackupPrivilege

❌ **Physical access**
- Boot from USB
- Take ownership via recovery tools
- Direct disk access

❌ **Advanced attacks**
- Malware with admin privileges
- Kernel-level rootkits
- Hardware keyloggers

❌ **Forensic analysis**
- Disk imaging
- Deleted file recovery
- Unencrypted data readable

## Use Cases by Security Level

### ✅ APPROPRIATE Use Cases

**Development & Testing**
```powershell
# Lock config during tests
acllock lock "C:\App\config.json" -Note "Test run"
```

**Temporary Protection**
```powershell
# Lock during maintenance
acllock lock "C:\Data" -Note "Maintenance window"
```

**Permission Testing**
```powershell
# Test app behavior with denied access
acllock lock "C:\TestData"
# Run tests
acllock unlock "C:\TestData"
```

**Workflow Automation**
```powershell
# Lock before deployment
acllock lock "C:\Deploy\Config"
# Deploy
acllock unlock "C:\Deploy\Config"
```

**Accidental Access Prevention**
```powershell
# Prevent users from opening archived projects
acllock lock "C:\Archive\OldProjects"
```

### ❌ INAPPROPRIATE Use Cases

**Storing Passwords** ❌
```powershell
# DON'T DO THIS - use a password manager
acllock lock "C:\passwords.txt"
```
Use: KeePass, 1Password, BitWarden, etc.

**Financial Records** ❌
```powershell
# DON'T DO THIS - use encryption
acllock lock "C:\Financial"
```
Use: BitLocker, VeraCrypt, 7-Zip AES

**Classified Information** ❌
```powershell
# DON'T DO THIS - use proper encryption
acllock lock "C:\Confidential"
```
Use: Government-approved encryption tools

**Multi-User Secrets** ❌
```powershell
# DON'T DO THIS - admins can unlock
acllock lock "C:\SharedSecrets"
```
Use: Proper secret management (Vault, Azure Key Vault)

**Compliance Requirements** ❌
```powershell
# DON'T DO THIS - ACLs don't meet compliance
acllock lock "C:\HIPAA_Data"
```
Use: Compliant encryption solutions

## Security Best Practices

### 1. Understand the Threat Model

Before using acllock, ask:
- What am I protecting?
- Who am I protecting it from?
- What are the consequences of unauthorized access?

If the answer involves:
- **Money** → Use encryption
- **Personal information** → Use encryption
- **Legal compliance** → Use encryption
- **Privileged adversaries** → Use encryption

### 2. Layer Security

acllock works best as part of a layered approach:

```
Layer 1: Physical security (locked room)
Layer 2: OS-level security (BitLocker full disk encryption)
Layer 3: File-level security (acllock for quick access control)
Layer 4: Application security (proper authentication)
```

### 3. Monitor and Audit

```powershell
# Check lock status regularly
acllock status "C:\Protected"

# Review logs
Get-Content "$env:LOCALAPPDATA\acllock\acllock.log"

# Verify backups exist
Test-Path "C:\Protected\.acllock"
```

### 4. Backup Strategy

acllock creates ACL backups, but you still need:
- **File backups** (the actual data)
- **Off-site backups**
- **Tested restore procedures**

```powershell
# acllock backup
acllock backup "C:\Important"

# Your backup
Copy-Item "C:\Important" "D:\Backup" -Recurse
```

### 5. Emergency Procedures

Document recovery procedures:

```powershell
# Standard unlock
acllock unlock "C:\Locked" -Force

# Emergency takeover
takeown /f "C:\Locked" /r /d y
icacls "C:\Locked" /reset /t

# Restore from backup
acllock restore "C:\Locked" -Force
```

## Attack Scenarios

### Scenario 1: Malicious User (Non-Admin)

**Attack:** User tries to access locked folder
**Defense:** ✅ acllock prevents access
**Outcome:** Protected

### Scenario 2: Malicious User (Admin)

**Attack:** Admin user unlocks folder
**Defense:** ❌ acllock cannot prevent
**Outcome:** Not protected

**Mitigation:**
- Use encryption for sensitive data
- Implement least-privilege principle
- Monitor admin actions
- Use separate admin accounts

### Scenario 3: Malware (Non-Admin)

**Attack:** Malware tries to read locked files
**Defense:** ✅ acllock denies access
**Outcome:** Protected (if malware lacks elevation)

### Scenario 4: Malware (Admin)

**Attack:** Malware with admin rights
**Defense:** ❌ acllock cannot prevent
**Outcome:** Not protected

**Mitigation:**
- Antivirus/EDR
- Principle of least privilege
- Network segmentation
- Proper encryption

### Scenario 5: Physical Access

**Attack:** Attacker boots from USB, mounts drive
**Defense:** ❌ acllock cannot prevent (ACLs ignored)
**Outcome:** Not protected

**Mitigation:**
- BitLocker full disk encryption
- BIOS password
- Physical security
- Secure boot

## Compliance Considerations

### GDPR / Data Protection

acllock alone does **NOT** satisfy:
- Encryption requirements
- Data minimization (acllock doesn't delete data)
- Right to erasure (acllock doesn't securely delete)

Use encryption + proper data lifecycle management.

### HIPAA

acllock alone does **NOT** provide:
- Required encryption at rest
- Audit trail requirements (basic logging only)
- Access control logging

Use HIPAA-compliant encryption solutions.

### PCI DSS

acllock alone does **NOT** meet:
- Cardholder data encryption requirements
- Key management requirements
- Cryptographic protection

Use PCI-compliant encryption tools.

### SOC 2

acllock **MAY** support:
- Access control policies (with limitations)
- Change management (via notes/logging)

But you need additional controls for full compliance.

## Comparison with Alternatives

| Solution | Use Case | Strength | Weakness |
|----------|----------|----------|----------|
| **acllock** | Quick ACL control | Fast, reversible | Not encryption |
| **BitLocker** | Full disk encryption | Strong encryption | All-or-nothing |
| **VeraCrypt** | Container encryption | Strong encryption | Performance impact |
| **EFS** | File-level encryption | Per-user encryption | Complexity |
| **7-Zip AES** | Archived files | Portable encryption | Manual process |

## Recommendations

### For Developers
✅ Use acllock for:
- Test data isolation
- Config locking during deployment
- Development workflow automation

❌ Don't use for:
- API keys (use environment variables + secrets management)
- Database credentials (use secure configuration)
- Production secrets

### For System Administrators
✅ Use acllock for:
- Quick access control changes
- Permission testing
- Maintenance workflows

❌ Don't use for:
- Securing against other admins
- Compliance requirements
- Long-term data protection

### For Security Researchers
✅ Use acllock for:
- Testing ACL behavior
- Permission escalation research
- Automation in test environments

❌ Don't use for:
- Securing research data
- CTF flag protection (easily bypassed)
- Production security

## Conclusion

acllock is a **tool**, not a **security solution**.

Think of it like a locked door:
- ✅ Keeps honest people out
- ✅ Prevents accidents
- ❌ Won't stop determined attackers
- ❌ Won't stop someone with a key (admin rights)

For real security, use:
1. **Encryption** (BitLocker, VeraCrypt, etc.)
2. **Proper access control** (least privilege)
3. **Monitoring** (audit logs, SIEM)
4. **Physical security** (locked rooms, secure boot)
5. **Network security** (firewalls, segmentation)

Use acllock as a **convenience tool** in a **comprehensive security strategy**.

---

**Questions?** Open an issue on GitHub.

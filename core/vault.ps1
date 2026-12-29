# Hardened Windows Credential Manager Vault for ASLLock
# Standalone (no external dependencies). Uses Advapi32.dll with BSTR memory zeroing.

if (-not ([System.Management.Automation.PSTypeName]"ASLLockVault").Type) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public class ASLLockVault {
    [DllImport("Advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern bool CredWriteW(ref CREDENTIAL credential, uint flags);

    [DllImport("Advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern bool CredReadW(string target, uint type, uint reserved, out IntPtr credentialPtr);

    [DllImport("Advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    public static extern bool CredDeleteW(string target, uint type, uint flags);

    [DllImport("Advapi32.dll", SetLastError = true)]
    public static extern void CredFree(IntPtr buffer);

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct CREDENTIAL {
        public uint Flags;
        public uint Type;
        public string TargetName;
        public string Comment;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
        public uint CredentialBlobSize;
        public IntPtr CredentialBlob;
        public uint Persist;
        public uint AttributeCount;
        public IntPtr Attributes;
        public string TargetAlias;
        public string UserName;
    }
}
'@
}

$script:VaultTarget = "ASLLock:Master"

function Test-VaultPasswordEnabled {
    $ptr = [IntPtr]::Zero
    $ok = [ASLLockVault]::CredReadW($script:VaultTarget, 1, 0, [ref]$ptr)
    if ($ok -and $ptr -ne [IntPtr]::Zero) {
        [ASLLockVault]::CredFree($ptr)
        return $true
    }
    return $false
}

function Set-VaultPassword {
    param([Parameter(Mandatory)][SecureString]$SecureSecret)

    $cred = New-Object ASLLockVault+CREDENTIAL
    $cred.Type = 1
    $cred.TargetName = $script:VaultTarget
    $cred.Persist = 2
    $cred.UserName = $env:USERNAME

    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($SecureSecret)
    try {
        $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
        $bytes = [Text.Encoding]::Unicode.GetBytes($plain)
        $cred.CredentialBlobSize = $bytes.Length
        $cred.CredentialBlob = [Runtime.InteropServices.Marshal]::AllocCoTaskMem($bytes.Length)
        [Runtime.InteropServices.Marshal]::Copy($bytes, 0, $cred.CredentialBlob, $bytes.Length)
        return [ASLLockVault]::CredWriteW([ref]$cred, 0)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
        if ($cred.CredentialBlob -ne [IntPtr]::Zero) {
            [Runtime.InteropServices.Marshal]::FreeCoTaskMem($cred.CredentialBlob)
        }
    }
}

function Remove-VaultPassword {
    if (Test-VaultPasswordEnabled) {
        return [ASLLockVault]::CredDeleteW($script:VaultTarget, 1, 0)
    }
    return $true
}

function Compare-VaultPassword {
    param([Parameter(Mandatory)][SecureString]$InputSecret)

    $ptr = [IntPtr]::Zero
    if (-not [ASLLockVault]::CredReadW($script:VaultTarget, 1, 0, [ref]$ptr)) {
        return $true
    }

    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($InputSecret)
    try {
        $cred = [Runtime.InteropServices.Marshal]::PtrToStructure($ptr, [ASLLockVault+CREDENTIAL])
        $bytes = New-Object byte[] $cred.CredentialBlobSize
        [Runtime.InteropServices.Marshal]::Copy($cred.CredentialBlob, $bytes, 0, $bytes.Length)
        $stored = [Text.Encoding]::Unicode.GetString($bytes)
        $entered = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
        return ($entered -ceq $stored)
    } finally {
        [ASLLockVault]::CredFree($ptr)
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

function Confirm-VaultAuth {
    param([switch]$Force)
    if ($Force -or -not (Test-VaultPasswordEnabled)) {
        return $true
    }
    $pw = Read-Host "  Enter ASLLock Password" -AsSecureString
    if (-not (Compare-VaultPassword -InputSecret $pw)) {
        Write-Host "  Invalid password!" -ForegroundColor Red
        return $false
    }
    return $true
}

function Invoke-VaultAuthCommand {
    param(
        [ValidateSet('status', 'enable', 'disable', 'change')]
        [string]$Action = 'status',
        [switch]$Json
    )

    $enabled = Test-VaultPasswordEnabled

    switch ($Action) {
        'status' {
            if ($Json) {
                @{ passwordProtected = $enabled; vaultTarget = $script:VaultTarget } | ConvertTo-Json
            } else {
                $stateText = if ($enabled) { "ENABLED (Windows Credential Manager)" } else { "DISABLED" }
                $color = if ($enabled) { "Green" } else { "Yellow" }
                Write-Host "  Password Gate: " -NoNewline
                Write-Host $stateText -ForegroundColor $color
            }
        }
        'enable' {
            if ($enabled) {
                Write-Host "  Password gate is already enabled. Use 'acllock auth change' to update it." -ForegroundColor Yellow
                return
            }
            $p1 = Read-Host "  New password" -AsSecureString
            $p2 = Read-Host "  Confirm password" -AsSecureString
            $b1 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($p1)
            $b2 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($p2)
            try {
                if ([Runtime.InteropServices.Marshal]::PtrToStringBSTR($b1) -cne [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b2)) {
                    Write-Host "  Passwords do not match!" -ForegroundColor Red
                    return
                }
            } finally {
                [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b1)
                [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b2)
            }
            if (Set-VaultPassword -SecureSecret $p1) {
                Write-Host "  Password gate enabled and stored in Windows Credential Manager." -ForegroundColor Green
            }
        }
        'change' {
            if ($enabled -and -not (Confirm-VaultAuth)) { return }
            $p1 = Read-Host "  New password" -AsSecureString
            $p2 = Read-Host "  Confirm password" -AsSecureString
            $b1 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($p1)
            $b2 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($p2)
            try {
                if ([Runtime.InteropServices.Marshal]::PtrToStringBSTR($b1) -cne [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b2)) {
                    Write-Host "  Passwords do not match!" -ForegroundColor Red
                    return
                }
            } finally {
                [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b1)
                [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b2)
            }
            if (Set-VaultPassword -SecureSecret $p1) {
                Write-Host "  Password updated in Windows Credential Manager." -ForegroundColor Green
            }
        }
        'disable' {
            if (-not $enabled) {
                Write-Host "  Password gate is already disabled." -ForegroundColor Gray
                return
            }
            if (-not (Confirm-VaultAuth)) { return }
            if (Remove-VaultPassword) {
                Write-Host "  Password gate disabled." -ForegroundColor Green
            }
        }
    }
}

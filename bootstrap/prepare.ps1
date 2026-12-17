# Pripravi Windows 10/11 na vzdalenou spravu pres SSH. Spustit U POCITACE,
# v PowerShellu otevrenem jako spravce. Lze spustit opakovane.
#
#   irm https://raw.githubusercontent.com/spagr/windiag/main/bootstrap/prepare.ps1 | iex
#
# Co udela: 1) nainstaluje a zapne OpenSSH Server  2) povoli ho ve firewallu pro
# soukromou sit  3) nastavi PowerShell jako vychozi shell  4) povoli prihlaseni
# klici zadaneho GitHub uctu  5) vypise udaje pro ~/.ssh/config.
#
# POZOR: kdo ma soukromy klic k zadanemu GitHub uctu, ziska plna prava spravce.
# Na hesla, ucty ani napajeni skript nesaha. Jak vse vratit: runbooks/06-uklid.md
param([string]$GitHubUser, [switch]$Yes)

function Invoke-WindiagPrepare {
    param([string]$GitHubUser, [switch]$Yes)
    $ErrorActionPreference = 'Stop'
    function Ask($q) { if ($Yes) { return $true }; return ((Read-Host "$q [ano/ne]").Trim() -eq 'ano') }

    $me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host 'CHYBA: otevri PowerShell jako spravce a spust prikaz znovu.' -ForegroundColor Red; return
    }

    # klice nejdriv, aby se pri preklepu ve jmene nic nezmenilo
    if (-not $GitHubUser) { $GitHubUser = (Read-Host 'GitHub ucet, jehoz klice maji mit pristup').Trim() }
    if ($GitHubUser -notmatch '^[A-Za-z0-9-]{1,39}$') { Write-Host 'CHYBA: neplatne jmeno GitHub uctu.' -ForegroundColor Red; return }
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $raw = (Invoke-WebRequest "https://github.com/$GitHubUser.keys" -UseBasicParsing).Content
    $keys = @("$raw" -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -match '^(ssh-|ecdsa-|sk-)\S+ \S+' })
    if (-not $keys.Count) { Write-Host "CHYBA: ucet $GitHubUser nema na GitHubu zadny verejny klic." -ForegroundColor Red; return }
    Write-Host "Klice uctu ${GitHubUser}:"
    foreach ($k in $keys) { $p = $k -split ' '; Write-Host "  $($p[0]) ...$($p[1].Substring([Math]::Max(0, $p[1].Length - 16)))" }
    if (-not (Ask 'Dat drziteli techto klicu plna prava spravce tohoto pocitace?')) { Write-Host 'Zruseno, nic se nezmenilo.'; return }

    Write-Host '1/4 OpenSSH Server...'
    if (-not (Get-Service sshd -ErrorAction SilentlyContinue)) {
        Write-Host '    instaluji (stahuje se z Windows Update, muze trvat par minut)'
        $cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
        if (-not $cap) { throw 'Windows soucast OpenSSH Server nenabizi.' }
        $r = Add-WindowsCapability -Online -Name $cap.Name
        if ($r.RestartNeeded) { Write-Host '    Windows chce restart. Restartuj a spust prikaz znovu.' -ForegroundColor Yellow; return }
    }

    Write-Host '2/4 vychozi shell a klice...'
    if (-not (Test-Path 'HKLM:\SOFTWARE\OpenSSH')) { New-Item 'HKLM:\SOFTWARE\OpenSSH' -Force | Out-Null }
    New-ItemProperty 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -PropertyType String -Force `
        -Value "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" | Out-Null
    Set-Service sshd -StartupType Automatic
    Start-Service sshd    # prvni start zalozi slozku ProgramData\ssh
    $dir = "$env:ProgramData\ssh"; $file = "$dir\administrators_authorized_keys"
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $have = @(if (Test-Path $file) { Get-Content $file | Where-Object { $_.Trim() } })
    $new = @($keys | Where-Object { $b = ($_ -split ' ')[1]; -not ($have | Where-Object { $_ -match [regex]::Escape($b) }) } | ForEach-Object { "$_ github:$GitHubUser" })
    if ($new.Count) { @($have + $new) | Set-Content $file -Encoding Ascii }
    # sshd soubor prijme jen kdyz k nemu maji pristup pouze spravci a SYSTEM (SID = nezavisle na jazyce)
    icacls.exe $file /inheritance:r /grant '*S-1-5-32-544:F' /grant '*S-1-5-18:F' | Out-Null
    if ($LASTEXITCODE) { throw "nepodarilo se nastavit prava k $file" }
    Write-Host "    pridano klicu: $($new.Count), uz tam bylo: $($keys.Count - $new.Count)"

    Write-Host '3/4 firewall...'
    if (Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue) {
        Set-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -Enabled True -Profile Private
    } else {
        New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' -Enabled True `
            -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -Profile Private | Out-Null
    }
    foreach ($n in @(Get-NetConnectionProfile | Where-Object NetworkCategory -eq 'Public')) {
        Write-Host "    sit '$($n.Name)' je vedena jako verejna, SSH na ni nebude dostupne."
        if ((-not $Yes) -and (Ask "    Je '$($n.Name)' vase domaci sit a ma se prepnout na soukromou?")) {
            Set-NetConnectionProfile -InterfaceIndex $n.InterfaceIndex -NetworkCategory Private
        }
    }

    Write-Host '4/4 kontrola...'
    $ok = [bool](Get-NetTCPConnection -LocalPort 22 -State Listen -ErrorAction SilentlyContinue)
    $ip = @(Get-NetIPConfiguration | Where-Object IPv4DefaultGateway | ForEach-Object { $_.IPv4Address.IPAddress })
    if (-not $ok) { Write-Host 'CHYBA: sluzba sshd neposloucha na portu 22.' -ForegroundColor Red; return }
    Write-Host ''
    Write-Host 'HOTOVO. Na pocitaci obsluhy pridej do ~/.ssh/config:' -ForegroundColor Green
    Write-Host ''
    Write-Host "Host $($env:COMPUTERNAME.ToLower())"
    Write-Host "    HostName $($ip | Select-Object -First 1)"
    Write-Host "    User $env:USERNAME"
    Write-Host '    ConnectTimeout 15'
    Write-Host ''
    Write-Host 'Nech pocitac na nabijecce a zapnuty. Pri uspani spojeni prestane fungovat.'
}
try { Invoke-WindiagPrepare -GitHubUser $GitHubUser -Yes:$Yes }
catch { Write-Host "CHYBA: $($_.Exception.Message)" -ForegroundColor Red }

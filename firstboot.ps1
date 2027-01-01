# Pluto Radio: let a new SD card install the program by itself at its first start, without logging in.
# On the PC (Windows PowerShell), after Raspberry Pi Imager wrote the card and BEFORE its first start:
#   irm https://gonkelinx.github.io/plutosdr/firstboot.ps1 | iex
# More than one card in the PC, or to name the drive yourself:
#   & ([scriptblock]::Create((irm https://gonkelinx.github.io/plutosdr/firstboot.ps1))) -Drive E:
#
# What it does: Raspberry Pi Imager writes its settings (user, Wi-Fi, SSH) for Raspberry Pi OS Trixie as
# cloud-init into bootfs\user-data. This adds one command to its "runcmd" list. At the first start the
# Raspberry Pi then waits for the clock (NTP; https refuses a wrong date), downloads install.sh (30 tries),
# runs it with --yes and restarts once a minute later. Log on the Raspberry Pi: /var/log/pluto-install.log.
# A marker file (/var/lib/pluto-radio-firstboot) keeps it from running twice. Nothing else on the card is
# changed; the old file stays as user-data.before-pluto. ASCII only (Windows PowerShell 5.1 reads it).

function Install-PlutoRadioFirstBoot {
    param([string]$Drive)
    $ErrorActionPreference = 'Stop'
    $url = 'https://gonkelinx.github.io/plutosdr'
    $marker = 'pluto-install.sh'
    $command = '[ -e /var/lib/pluto-radio-firstboot ] && exit 0; ' +
        'timeout 600 bash -c "until timedatectl show -p NTPSynchronized --value | grep -q yes; do sleep 5; done"; ' +
        'for i in $(seq 1 30); do curl -fsSL ' + $url + '/install.sh -o /root/pluto-install.sh && break; sleep 10; done; ' +
        'bash /root/pluto-install.sh --yes > /var/log/pluto-install.log 2>&1 && touch /var/lib/pluto-radio-firstboot && shutdown -r +1'
    $item = "- [ bash, -c, '" + $command + "' ]"

    function Stop-WithText([string]$text) {
        Write-Host ''
        Write-Host $text -ForegroundColor Red
        throw 'Pluto Radio: nothing was changed.'
    }

    # The card: the drive called bootfs, or one with the files of a Raspberry Pi boot partition.
    if ($Drive) {
        $root = $Drive
        if ($root -match '^[A-Za-z]:?$') { $root = $root.Substring(0, 1) + ':\' }
        if (-not (Test-Path -LiteralPath $root)) { Stop-WithText "Drive $Drive not found." }
    } else {
        $found = @([System.IO.DriveInfo]::GetDrives() | Where-Object {
            $_.IsReady -and ($_.VolumeLabel -eq 'bootfs' -or
                ((Test-Path -LiteralPath (Join-Path $_.RootDirectory.FullName 'cmdline.txt')) -and
                 (Test-Path -LiteralPath (Join-Path $_.RootDirectory.FullName 'config.txt'))))
        })
        if ($found.Count -eq 0) {
            Stop-WithText ("No SD card of Raspberry Pi Imager found. Take the card out of the PC, put it back, " +
                "wait until Windows shows the drive 'bootfs' and try again.")
        }
        if ($found.Count -gt 1) {
            $names = ($found | ForEach-Object { $_.Name }) -join ', '
            Stop-WithText ("More than one card found ($names). Name the right one, for example:`n" +
                "  & ([scriptblock]::Create((irm $url/firstboot.ps1))) -Drive E:")
        }
        $root = $found[0].RootDirectory.FullName
    }

    $file = Join-Path $root 'user-data'
    if (-not (Test-Path -LiteralPath $file)) {
        if (Test-Path -LiteralPath (Join-Path $root 'firstrun.sh')) {
            Stop-WithText ("This card was written by an older Raspberry Pi Imager. Install the newest Imager " +
                "(raspberrypi.com/software), write the card again with 'Raspberry Pi OS Lite (64-bit)' and try again.")
        }
        Stop-WithText ("The card has no settings of Raspberry Pi Imager (no file user-data). Write it again and " +
            "fill in the user name, the Wi-Fi and the other settings in Imager before writing.")
    }

    $text = [System.IO.File]::ReadAllText($file)
    if ($text.Contains($marker)) {
        Write-Host ''
        Write-Host 'This card installs Pluto Radio at its first start already. Nothing to do.' -ForegroundColor Green
        return
    }
    if (-not $text.TrimStart([char]0xFEFF).StartsWith('#cloud-config')) {
        Stop-WithText "user-data on $root is not a cloud-init file of Raspberry Pi Imager. Write the card again."
    }
    $nl = "`n"
    if ($text.Contains("`r`n")) { $nl = "`r`n" }

    $runcmd = [regex]::Match($text, '(?m)^runcmd:[ \t]*\r?$')
    if ($runcmd.Success) {
        # Imager's own list: our command goes first, with the indentation of the items below it.
        $after = $runcmd.Index + $runcmd.Length
        $rest = $text.Substring($after)
        $indent = '  '
        $next = [regex]::Match($rest, '^\r?\n([ \t]*)- ')
        if ($next.Success) { $indent = $next.Groups[1].Value }
        $text = $text.Substring(0, $after) + $nl + $indent + $item + $rest
    } elseif ([regex]::IsMatch($text, '(?m)^runcmd:')) {
        Stop-WithText ("user-data has a 'runcmd:' this script cannot read. Add the command by hand as shown on " +
            "$url (Installing, 'without logging in').")
    } else {
        if (-not $text.EndsWith("`n")) { $text += $nl }
        $text += 'runcmd:' + $nl + '  ' + $item + $nl
    }

    $backup = Join-Path $root 'user-data.before-pluto'
    if (-not (Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $file -Destination $backup }
    [System.IO.File]::WriteAllText($file, $text, (New-Object System.Text.UTF8Encoding($false)))

    Write-Host ''
    Write-Host "Done: the card on $root installs Pluto Radio at its first start." -ForegroundColor Green
    Write-Host 'Eject the card, put it in the Raspberry Pi and switch it on. It needs internet (the Wi-Fi of Imager'
    Write-Host 'or a network cable). After about 10 minutes it restarts once and Pluto Radio appears on the screen.'
    Write-Host 'If it does not: log in and read /var/log/pluto-install.log.'
}

Install-PlutoRadioFirstBoot @args

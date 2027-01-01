#!/bin/bash
# Installs Pluto Radio on a Raspberry Pi with Raspberry Pi OS Trixie (64-bit):
#   curl -fsSL https://gonkelinx.github.io/plutosdr/install.sh | sudo bash
# Options: --yes (no questions), --url URL (another server). Again = repair or update.
main() {
    set -euo pipefail
    local URL="https://gonkelinx.github.io/plutosdr" yes=0 code arch tmp deb sum size version answer target p installed
    while (($#)); do
        case "$1" in
        --yes) yes=1 ;;
        --url) URL=${2%/}; shift ;;
        *) echo "unknown option $1" >&2; exit 1 ;;
        esac
        shift
    done
    say() { printf '\n\033[1;36m%s\033[0m\n' "$*"; }
    stop() { printf '\n\033[1;31m%s\033[0m\n' "$*" >&2; exit 1; }
    ask() { # question, yes by default
        ((yes)) && return 0
        [[ -r /dev/tty ]] || return 0
        printf '%s [Y/n] ' "$1" > /dev/tty
        read -r answer < /dev/tty || return 0
        [[ ! $answer =~ ^[nN] ]]
    }

    [[ $EUID -eq 0 ]] || stop "Run this with sudo: curl -fsSL $URL/install.sh | sudo bash"
    code=$(. /etc/os-release; echo "${VERSION_CODENAME:-}")
    arch=$(dpkg --print-architecture)
    [[ $arch == arm64 ]] || stop "A 64-bit system is needed (this one is $arch). Choose 'Raspberry Pi OS (64-bit)' in Raspberry Pi Imager."
    [[ " trixie " == *" $code "* ]] || stop "This system is '$code'; Pluto Radio needs: trixie. In Raspberry Pi Imager: 'Raspberry Pi OS Lite (64-bit)'."
    (($(df --output=avail -k / | tail -1) > 900000)) || stop "Less than 900 MB free on the SD card."

    say "1/4  Preparing"
    command -v curl >/dev/null && command -v openssl >/dev/null || { apt-get update; apt-get install -y curl openssl ca-certificates; }
    tmp=$(mktemp -d)
    trap "rm -rf '$tmp'" EXIT # expanded now: tmp is local
    cat > "$tmp/key.pem" <<'KEY'
-----BEGIN PUBLIC KEY-----
MCowBQYDK2VwAyEAf2QxgXlfA3yM5uBNK2Um2Vv87FWtwe7Uk5iTMAIKKvs=
-----END PUBLIC KEY-----
KEY

    say "2/4  Downloading Pluto Radio"
    curl -fsSL "$URL/$code/latest.txt" -o "$tmp/latest.txt" || stop "No answer from $URL"
    curl -fsSL "$URL/$code/latest.txt.sig" -o "$tmp/latest.txt.sig" || stop "No signature on $URL"
    openssl pkeyutl -verify -pubin -inkey "$tmp/key.pem" -rawin -in "$tmp/latest.txt" -sigfile "$tmp/latest.txt.sig" >/dev/null 2>&1 ||
        stop "The signature is wrong. Nothing was installed."
    field() { sed -n "/^\[/q; s/^$1=//p" "$tmp/latest.txt" | head -1; }
    version=$(field version) deb=$(field deb) sum=$(field sha256) size=$(field size)
    [[ $deb =~ ^[A-Za-z0-9][A-Za-z0-9._-]*\.deb$ ]] || stop "The server sent something unreadable."
    installed=$(dpkg-query -W -f '${Version}' pluto-radio 2>/dev/null || true)
    [[ -z $installed ]] || dpkg --compare-versions "$version" ge "$installed" ||
        stop "Version $installed is installed and newer than $version on the server. Nothing was changed."
    echo "version $version, $((size / 1000000)) MB"
    curl -fL --progress-bar "$URL/$code/$deb" -o "$tmp/$deb" || stop "The download failed."
    echo "$sum  $tmp/$deb" | sha256sum -c --status || stop "The download is damaged. Try again."
    chmod 755 "$tmp"
    chmod 644 "$tmp/$deb"

    say "3/4  Installing the program and everything it needs"
    mkdir -p /etc/pluto-radio
    # The standard server is built into the program.
    if [[ $URL == https://gonkelinx.github.io/plutosdr ]]; then rm -f /etc/pluto-radio/update-url; else echo "$URL" > /etc/pluto-radio/update-url; fi
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y --reinstall --no-install-recommends -o Dpkg::Options::=--force-confold "$tmp/$deb"
    # Recommended only, and not in every system: the Pi camera and the network settings.
    # (The tools for network folders, cifs-utils and nfs-common, are dependencies of the package.)
    for p in rpicam-apps-lite network-manager; do
        command -v rpicam-vid >/dev/null && [[ $p == rpicam* ]] && continue
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$p" || echo "$p is not available, going on without it"
    done
    apt-get clean

    say "4/4  Start at power-on"
    target=$(systemctl get-default 2>/dev/null || echo none)
    if [[ $target == graphical.target ]]; then
        echo "This Raspberry Pi starts a desktop. Pluto Radio draws on the whole screen itself and cannot share it."
        if ask "Start Pluto Radio instead of the desktop from now on?"; then
            systemctl set-default multi-user.target
            systemctl enable pluto-radio.service
            echo "Back to the desktop later: sudo systemctl set-default graphical.target; sudo systemctl disable pluto-radio"
            say "Ready: Pluto Radio $version. Restart now with: sudo reboot"
        else
            systemctl disable --now pluto-radio.service
            say "Installed: Pluto Radio $version, but not started (the desktop uses the screen)."
        fi
    else
        say "Ready: Pluto Radio $version runs on the screen of the Raspberry Pi."
    fi
}
main "$@"

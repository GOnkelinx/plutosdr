# Pluto Radio

SDR for the ADALM-Pluto, LimeSDR, HackRF One and RTL-SDR on a Raspberry Pi 4 with the 800x480 touch
screen. Newest version: **0.1.14**

## Installing

### 1. Make the SD card

#### Start Raspberry Pi Imager

Install [Raspberry Pi Imager](https://www.raspberrypi.com/software/) on your PC, put the SD card in the
card reader and start the program. NEXT takes you to the next screen each time.

#### Device

Choose **Raspberry Pi 4**.

<img src="images/1-device.png" alt="Imager: Raspberry Pi 4 selected" width="480">

#### Operating system

Choose **Raspberry Pi OS (other)**.

<img src="images/2-os-other.png" alt="Imager: Raspberry Pi OS (other) selected" width="480">

#### The right version

Choose **Raspberry Pi OS Lite (64-bit)**, at the top of this list. The text below it says "Debian
**Trixie** with **no desktop environment**". A "Legacy" or a 32-bit version does not work.

<img src="images/3-os-lite.png" alt="Imager: Raspberry Pi OS Lite (64-bit) selected" width="480">

#### Storage

Choose your SD card (8 GB or more). **Everything on it is erased**, so check that it is the right one.

#### Hostname

The name of the Raspberry Pi on your network, for example `sdrpluto`. You need it later to log in.

<img src="images/4-hostname.png" alt="Imager: hostname sdrpluto" width="480">

#### Localisation

Choose the capital of your country. The time zone and the keyboard layout follow from it.

<img src="images/5-localisation.png" alt="Imager: Brussels, Europe/Brussels, keyboard be" width="480">

#### User

Choose a user name, for example `pi`, and a password of your own. Remember both: you need them to log in
and to install.

<img src="images/6-user.png" alt="Imager: user name and password" width="480">

#### Wi-Fi

Fill in the name (SSID) and the password of your Wi-Fi network. With a network cable you can leave this
empty.

<img src="images/7-wifi.png" alt="Imager: Wi-Fi name and password" width="480">

#### Remote access (SSH)

Switch **SSH** on and choose to log in with a password. You can then install from your PC, without a
keyboard on the Raspberry Pi.

<img src="images/8-ssh.png" alt="Imager: SSH on, with password" width="480">

#### Write

Raspberry Pi Connect is not needed: leave it off. Write the card, put it in the Raspberry Pi and switch it
on. The first start takes a few minutes.

### 2. Install the program

Log in from your PC: open PowerShell (Windows) or a terminal (Mac, Linux) and type this, with your own user
name and hostname. The first time, answer `yes`. The password stays invisible while you type it.

```sh
ssh pi@sdrpluto.local
```

Or log in with a keyboard on the Raspberry Pi. Then type:

```sh
curl -fsSL https://gonkelinx.github.io/plutosdr/install.sh | sudo bash
```

Everything the program needs is installed too. It then starts by itself, also at every power-on.

### 3. Updates

The program looks for new versions itself: Settings, tab Update. It installs nothing without your
confirmation, and keeps your settings.

### Please note

Transmitting needs a licence for the frequency and mode you use. It is off until you allow it in the
settings. The program comes without any warranty.

## Licence

Free software, GNU General Public License version 3.
The source code is available on request: [open an issue](https://github.com/GOnkelinx/plutosdr/issues).

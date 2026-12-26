# AntFr on phones and tablets

A phone can't run `AntFr.exe`, so the plugin on the phone talks to the program on a computer. Both must be on the same Wi-Fi.

This comes from CassFr and **hasn't been tested on a phone yet**. Please open an issue saying what works.

## Phone and computer

On the computer:

1. Install AntFr as the [README](README.md#install) explains.
2. Open `config.ini` in a text editor and change these two lines:
   ```
   host=0.0.0.0
   access_token=pick-a-long-password
   ```
3. Run `AntFr.exe`.
4. Find the computer's name. Type `hostname` in the Command Prompt to see it.

On the phone:

5. Install `AntFr.rbxmx` in your Studio app for phones, such as Rustudio.
6. In the plugin, open **Settings**. Put the computer's name in **Host** and the password in **Token**, pressing Enter after each.
7. Reupload as usual.

Use the name and not an address like `192.168.1.20`, because Studio refuses addresses of a local network. If the name isn't found, try it with `.local` at the end.

If it still can't connect, check that both devices are on the same Wi-Fi and that the computer's firewall allows AntFr.

## Android without a computer

Run the program on the phone, with [Termux](https://termux.dev):

```
pkg update && pkg install golang git
git clone https://github.com/Deabzys/AntFr
cd AntFr
go build -o antfr ./cmd/assetreuploader
./antfr
```

Leave the plugin's host as `localhost` and don't change `config.ini`.

## Good to know

- Only do this on a network you trust, and never open the port to the internet. The connection between the phone and the computer isn't encrypted.
- Your cookie stays on the computer. The phone only sends asset IDs.
- AntFr won't start with `host=0.0.0.0` while `access_token` is empty.

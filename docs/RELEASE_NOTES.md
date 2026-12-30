First release of Bloodcast, a native command launcher written in Blood.

**Windows 10 and 11:** unpack the zip and run `bloodcast.exe`. It starts hidden, so press **Alt+Space**.

Windows shows "Windows protected your PC" because the program is not signed and few people have downloaded it yet. Check the download first, as described below. If it matches, choose **More info** and then **Run anyway**.

**Linux with X11:** unpack the archive and run `./bloodcast`. It needs a Vulkan driver and glibc 2.38 or newer. The archive includes an icon and a menu entry, and the [README](https://github.com/facuuurz/Bloodcast#on-linux) says how to install them.

**Check your download** against `SHA256SUMS.txt`, one of the files below. On Windows, `Get-FileHash` in PowerShell prints the number to compare:

```powershell
Get-FileHash .\bloodcast-0.1.0-windows-x86_64.zip
```

On Linux, `sha256sum --check --ignore-missing SHA256SUMS.txt` compares it for you.

[Code signing policy](https://github.com/facuuurz/Bloodcast/blob/main/docs/CODE_SIGNING.md) and [privacy policy](https://github.com/facuuurz/Bloodcast/blob/main/docs/PRIVACY.md).

Known gaps are in [LIMITATIONS.md](https://github.com/facuuurz/Bloodcast/blob/main/docs/LIMITATIONS.md).

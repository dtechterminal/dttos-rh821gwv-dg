> **Before you install**
>
> - Read [going back to stock](https://github.com/dtechterminal/dttos-rh821gwv-dg/blob/main/notes/going-back-to-stock.md)
>   first: how the install works, what it needs (a shell on the stock firmware
>   and a copy of the whole flash) and what it cannot save. Do not install it on
>   a router you need: without a serial cable not everything can be undone.
> - **WiFi is off in this image. Connect a computer to a LAN socket by cable**
>   within 10 minutes of the first start and open http://192.168.1.254. Without
>   a device on the LAN the router goes back to the stock firmware by itself.
> - The router's address is http://192.168.1.254 since v2027.1.2, also after a
>   factory reset. It was 192.168.10.1 before. An update does not change it: a
>   router that is set up keeps the address it has.
> - Leave the fibre unplugged until the router has started once.
> - The TEL port of some models does not work.
> - First install: the `.trx` file, with `install/prepare.py` from the repository.
>   Upgrade of a router that already runs DTTOS under this name: the
>   `sysupgrade.bin` file.
>
> What works: the [status table](https://github.com/dtechterminal/dttos-rh821gwv-dg#readme).

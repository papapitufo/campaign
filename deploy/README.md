# Playing with friends over the internet
Everyone needs the same version of the game.

**Build everything** (needs Godot 4.8 export templates): from the project folder run
(the macOS one without `--headless`) `Godot --headless --path . --export-release "Windows" build/windows/Campaign.exe`, and the same for
`"macOS" build/mac/Campaign.zip` and `"Linux server" build/server/campaign-server`.

**Server:** any small x86-64 Linux machine with 1 CPU and 1 GB of memory should do; the match itself uses well under 1 ms of a 16 ms tick on an M4.
1. Copy `campaign-server` and `Dockerfile` into one folder on the machine.
2. `docker build -t campaign . && docker run -d --restart unless-stopped -p 7777:7777/udp campaign`
3. Open UDP port 7777 in the provider's firewall.

Friends type the machine's address in the menu and choose "Join friend". Stop it when nobody plays: `docker stop <id>`.

**What friends need:** a Mac with macOS 14 or later, or a 64-bit Windows PC.

**First start:** the builds are not signed by Apple or Microsoft, so both systems warn about an unknown developer.
On a Mac: open it once, choose Done, then System Settings, Privacy & Security, Open Anyway. On Windows: "More info", then "Run anyway".

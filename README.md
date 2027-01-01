# AetherGround Command, university edition

Mission control for small-satellite teams: telemetry, alarms, commanding,
passes and procedures in one web app that you run on your own machine.
Free for any noncommercial use, such as teaching, research and student
missions, under the PolyForm Noncommercial License 1.0.0 (see LICENSE.txt).

![Load the demo satellite, send a command, then write a Python procedure that the editor checks before saving](docs/demo.gif)

New here? **[Zero to live telemetry in 5 minutes](QUICKSTART.md)**, or watch
the [demo video](https://github.com/AetherGround/command-university/releases/download/v0.8.1/command-university-demo.mp4)
(2 minutes, including the station agent, station alarms and Python procedures). The [full tour](https://github.com/AetherGround/command-university/releases/download/v0.3.0/aetherground-command-demo.mp4)
(3 minutes) shows everything, including several stations per satellite.

## Run it

You need Docker with Compose v2, and about 4 GB of free memory.

```sh
./init.sh               # once: writes .env with random secrets
docker compose up -d
docker compose logs backend | grep -A1 "setup code"
```

Open http://localhost:8080. The first visit goes to a setup page: enter the
setup code from the log, your team name, and an admin username and password.
There are no default accounts.

## Try it with the demo satellite

No satellite yet? On the empty Fleet page, click **Load demo satellite**. It
adds DEMO-3U, a simulated 3U CubeSat that runs inside the app: live
housekeeping every second (power, attitude, radio, experiment), limits and
alarms from its mission database, and commands that it executes and
acknowledges. Try `EXPERIMENT_START` on the Console and watch the payload
status change. Delete it on the Satellites page when you no longer need it.

## Get your satellite's data

**From SatNOGS** (no ground station needed). Make a free account at
https://db.satnogs.org, copy your API key into `SATNOGS_DB_TOKEN` in `.env`,
and run `docker compose up -d` again. In the app, add your satellite
(Satellites), then on the SatNOGS page enter its NORAD ID. Frames that
SatNOGS volunteer stations received appear within a few minutes. If your
satellite sends CCSDS Space Packets inside AX.25, choose "AX.25 carrying a
Space Packet" and they become telemetry: load your packet definitions (XTCE)
on the Mission database page to see parameters, limits and alarms.

SatNOGS data is CC BY-SA 4.0: credit the SatNOGS network and the stations
shown with each frame when you publish it.

**From your SDR, live.** Run gr-satellites (or any decoder with a KISS TCP
server) on this machine. For example, with your SDR program (GQRX, SDR++)
streaming demodulated audio over UDP at 48 kHz:

```sh
gr_satellites YOUR_SATELLITE --udp --samp_rate 48000 --kiss_server 8100 --kiss_server_address 0.0.0.0
```

`--kiss_server_address 0.0.0.0` matters: by default gr-satellites only
accepts connections from the same machine, and the app runs in a container.

On the Ground links page, add a link with **Telemetry input: TCP, we connect
to the source**, host `host.docker.internal`, port `8100`, framing **KISS**,
and tick **AX.25** if your satellite sends AX.25. Frames appear as live
telemetry as soon as they are decoded; if the decoder restarts, the app
reconnects by itself. Tools that connect out instead can send KISS,
sync-word (1ACFFC1D) frames or length-prefixed units to a TCP port from 5010
to 5014 (**TCP, the source connects to us**).

**From your own ground station.** Send each received Space Packet or
transfer frame as a UDP datagram to the port of a ground link (ports 5005 to
5009 by default), or stream them over TCP as above.

**Several stations for one satellite.** Add a ground link per station (your
SDR and a partner university's, say). All of them receive: a frame that two
stations both pick up is stored once. Commands go through one of them, the
active uplink; switch it on the Ground links page with **Use for commands**.

Give each link its ground station (the station's position, from the Passes
page) and the Ground links page shows each station's passes: in contact
now, the next AOS and LOS, and the last pass predicted against what the
station actually heard. Set the uplink to **Follow passes** and the station
in contact takes over by itself; every switch is in the audit log.

Book a pass on the Passes page with the station's name (or from the
Predict panel) and the pass belongs to that station: its report counts only
what that station received, and in **Follow passes** mode the station with
the booked pass gets the uplink first.

## Point your antenna

The station agent points your rotator and Doppler-tunes your receiver for
each pass you book, through [Hamlib](https://hamlib.github.io/). It never
switches a transmitter on: the uplink frequency is worked out and shown, not
set.

1. **On the computer wired to the rotator and radio**, install Hamlib (on
   Debian or Ubuntu: `sudo apt install libhamlib-utils`) and start its two
   network daemons. Find your models with `rotctl -l` and `rigctl -l`:

   ```sh
   rotctld -m ROTATOR_MODEL -r /dev/ttyUSB0 -t 4533
   rigctld -m RADIO_MODEL -r /dev/ttyUSB1 -t 4532
   ```

   No hardware yet? Model 1 of each is Hamlib's simulator: `rotctld -m 1`
   and `rigctld -m 1`.
2. **In the app:** add your station on the Passes page and book passes on it.
   On Ground links, give your satellite's link that station and its carrier
   frequencies (Carriers). On the API keys page, create a key with only the
   **Station agent** scope.
3. **In `.env`:** set `AGENT_API_KEY` to the key and `AGENT_STATION_ID` to the
   station's ID (shown under its name in the Station agents card on Ground
   links). Set `AGENT_AZ_MIN` and `AGENT_AZ_MAX` to your rotator's range as
   rotctld takes it, for example `0` and `450` for a rotator with overlap,
   and `AGENT_EL_MAX=180` if it can tip over the top. If the daemons run on
   another computer, set `AGENT_ROTCTLD` and `AGENT_RIGCTLD` to its
   `address:port`; leave one empty if you have no rotator or no radio.
4. **Start it:** `docker compose --profile antenna up -d`.

The Station agents card shows what the agent is doing, where the antenna
points against where it should, the receive frequency, and whether the
rotator and radio answer. Before a pass that crosses your rotator's end stop
it picks how to follow it (using the overlap, or over the top) or warns that
the antenna will swing round.

The app keeps every agent report and raises a station alarm when the antenna
is off track while tracking (2° warning, 5° critical by default; an Admin can
change them on the card), when the rotator or radio stops answering, or when
the agent goes quiet for 30 seconds (critical close to a booked pass). Station
alarms are on the Alarms page next to your satellite's, where you can
acknowledge or shelve them; critical ones also go to your alert channels.

To work on the antenna, press **Pause** on the card: within 5 seconds the
agent stops the rotator and sends nothing more until you press **Resume**.
Pauses are in the audit log. Your rotator controller's own limits and
emergency stop stay in charge.

## Run Python procedures

Procedures can be Python scripts: send commands, wait for telemetry, ask the
operator, and follow the pass with `ground.wait_for_aos()` and friends. The
editor's **Library** lists every call. Each run happens in its own container
with no network, a read-only disk and 256 MB of memory, and every command
still goes through the app's checks and approvals.

1. **In `.env`:** set `PROCEDURE_RUNNER_URL=http://procedure-runner:8700`.
   `PROCEDURE_RUNNER_SECRET` is already there if `init.sh` wrote your `.env`
   (0.7.0 or later). Upgrading an older install? Add one:

   ```sh
   echo "PROCEDURE_RUNNER_SECRET=$(LC_ALL=C tr -dc A-Za-z0-9 </dev/urandom | head -c 40)" >> .env
   ```

2. **Start it:** `docker compose --profile procedures up -d` (add
   `--profile antenna` too if you use the station agent).

The runner starts the run containers through the Docker socket, which gives
it control of Docker on this machine. It publishes no port; only the backend
talks to it. Leave the profile off if you don't need scripts.

How runs work:

- **Check on save.** Saving lists any command or parameter name that isn't
  in your satellite's database, so a typo shows up before the first run.
  You can still save, for names you'll add later.
- **Versions.** Each save is a new draft. An Admin approves a version; with
  two or more Admins, not the one who wrote it. Real runs use the latest
  approved version.
- **Dry run.** Any version can dry-run: each command is checked as if sent
  but nothing goes to the satellite. The run report says which.
- **Breakpoints, pause, step, abort** from the run view. Abort gives the
  script 60 seconds to clean up.
- **Start at AOS.** Pick a booked pass and the run starts at its AOS (or
  up to an hour before).
- **Libraries.** `use("name")` loads another script of the same satellite.
- **Switch stations.** `ground.set_uplink("station")` sends commands through
  another station, as **Use for commands** on Ground links does. It needs a
  run started by an Admin and the uplink set to Manual.
- **Old step procedures** convert to a Python draft with **Convert to Python**.

## Everyday

| Task | Command |
|---|---|
| Stop / start | `docker compose stop` / `docker compose up -d` |
| Update | set `AETHER_VERSION` in `.env`, then `docker compose pull && docker compose up -d` |
| Logs | `docker compose logs -f backend` |
| Backups | daily into `./backups` (last 7 kept); copy them off this machine |
| Restore a backup | `./restore.sh backups/FILE.dump` (asks first; keeps the old data aside) |

Keep `.env` safe and keep a copy elsewhere: restoring a backup needs
`POSTGRES_PASSWORD`, and two-factor sign-in needs `TWO_FACTOR_KEY`.

The app listens on this machine only (`HTTP_BIND=127.0.0.1`). To let others
on your network use it, put an HTTPS reverse proxy in front and set
`HTTP_BIND=0.0.0.0`.

## What the university edition includes

Everything a university mission control needs: telemetry, alarms and limits,
commanding with PUS verification, passes, procedures (steps or Python scripts), the archive and data
export, SatNOGS, the demo satellite, and the station agent for your antenna. It is built for one team per
install, and it talks to your own stations or radios over UDP or TCP.

Not included (they are part of the commercial edition): several
organisations on one install, provider support access, and station-network
links over SLE (gateway-fed frames, CLTU commanding, COP-1). This is fixed
in the build, not a setting.

## Feedback and help

- Questions and ideas: [Discussions](https://github.com/AetherGround/command-university/discussions).
- Bugs, feature requests, or to tell us about your mission:
  [open an issue](https://github.com/AetherGround/command-university/issues/new/choose).
  The app's **Feedback** link (top bar) goes there too.

The app sends nothing about your use back to us; we only learn what you tell us.

## Licence

PolyForm Noncommercial 1.0.0 (LICENSE.txt). Third-party components keep
their own licences (THIRD_PARTY_NOTICES.txt). For commercial use, contact
AetherGround via https://github.com/AetherGround.

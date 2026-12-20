# Zero to live telemetry in 5 minutes

This guide takes you from nothing to a simulated CubeSat sending live
telemetry and answering commands. You need Docker with Compose v2 and about
4 GB of free memory and 3 GB of disk. The first start downloads the images,
which can take longer than 5 minutes on a slow connection.

## 1. Install

```sh
git clone https://github.com/AetherGround/command-university
cd command-university
./init.sh
docker compose up -d
```

`init.sh` writes `.env` with random secrets. Keep a copy of it somewhere
safe.

## 2. Get the setup code

```sh
docker compose logs backend | grep -A1 "setup code"
```

The second line is a code like `ABCDE-FGHJK-LMNPQ-RSTUV`. If nothing shows
yet, wait a few seconds and run the command again: the backend starts after
the database is ready.

## 3. Create your team (1 minute)

Open http://localhost:8080. The first visit goes to the setup page. Enter:

- the setup code;
- your team name (your lab, club or mission);
- an admin username and a password of at least 12 characters.

You are signed in and land on the empty Fleet page.

## 4. Load the demo satellite

Click **Load demo satellite**. DEMO-3U appears and turns **LIVE** within a
second or two. It is a simulated 3U CubeSat inside the app, with power,
attitude, radio and experiment housekeeping every second.

## 5. Watch it and command it (2 minutes)

1. Click the **DEMO-3U** tile to open the Console. The key readings
   (battery voltage, currents, temperature) update every second, and every
   parameter is checked against its limits.
2. In **Commanding**, type `EXPERIMENT_START`, press Enter to arm it, then
   click **Execute**. The command appears in the history and reaches
   **DONE** when the satellite confirms it.
3. Open the **ADCS**, **EPS** or **COMM** tabs to see each subsystem, or
   **Telemetry archive** to plot any parameter over time.

That's it: live telemetry, limits and commanding, on your own machine.

## Next: your own satellite

- **No ground station?** Pull your satellite's frames from SatNOGS: see
  "Get your satellite's data" in the README.
- **Your own station or radio?** Send each received packet as a UDP datagram
  to a ground link port (5005 to 5009 by default).
- **Your own antenna?** The station agent points it and tunes your receiver
  for each booked pass, through Hamlib: see "Point your antenna" in the
  README.
- **Your packet definitions:** import your XTCE file on the Mission database
  page to get named parameters, limits and alarms.

Stuck, or something didn't work as written here?
[Open an issue](https://github.com/AetherGround/command-university/issues/new/choose)
or ask in [Discussions](https://github.com/AetherGround/command-university/discussions).

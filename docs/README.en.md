<p align="center"><img src="img/banner.webp" width="900" alt="cs2bench"></p>

<p align="center">
<a href="results.md">All results</a> ·
<a href="windows.md">Windows and CS2</a> ·
<a href="bios.md">BIOS</a> ·
<a href="gpu.md">GPU</a> ·
<a href="../data/README.md">Raw data</a> ·
<a href="../README.md">Türkçe</a>
</p>

How CS2 settings change input latency, smoothness and FPS: a test that measures a setting on your own PC, and measurements taken with a Ryzen 7 9800X3D and an RTX 5070 Ti. The linked pages, the test window and its report are in Turkish.

## Test

Open PowerShell **as administrator** and run:

```powershell
iwr https://raw.githubusercontent.com/cullewie/cs2bench/main/cs2bench.ps1 -useb | iex
```

The CS2 Latency Test window opens. The test measures the PC as it is, waits while you change a setting (BIOS, Windows, NVIDIA or CS2), measures again and compares the two. After a restart the window comes back when you sign in. It takes about 40 minutes, or 20 if you choose so in the window.

The result is one zip file on the desktop (`CS2TEST_<date>.zip`). When you close the window, the test's files and CapFrameX are removed. CapFrameX is removed even if it was installed before the test; you are asked about its older recordings.

**You need**

- CS2 installed in Steam, with the developer console on and on its default key (the key below Esc).
- FACEIT closed. The test sends key presses to CS2. Do not run it while FACEIT or another anti-cheat is open.
- The test installs CapFrameX itself if it is missing.

### Ready-made tests

These try the options of a group one after another and put every setting back. One option takes about 10 minutes. The test shows the settings and the time, and changes nothing before you confirm.

```powershell
$Test = 'MENU'; iwr https://raw.githubusercontent.com/cullewie/cs2bench/main/cs2bench.ps1 -useb | iex
```

| `$Test` | Settings |
|---|---|
| `NVIDIA` | Anisotropic filtering, threaded optimization, frame queue, rBAR, texture filtering, power mode, trilinear and anisotropic optimizations, LOD, antialiasing, FXAA |
| `WINDOWS` | Win32PrioritySeparation, Game Mode, HAGS, fullscreen optimizations, CS2 priority, power plans, boost and autonomous mode, interrupt settings, timer and background services, MMCSS values |
| `CS2` | Reflex, launch options, Vulkan |
| `OC` | The parts of the active GPU overclock: stock, core only, memory only, stock power limit |
| `HEPSI` | All of the above |
| `KONTROL` | Changes nothing. Reads the CPU clock, the current settings and the BIOS settings (ROG STRIX X870-A GAMING WIFI). |

If a test is interrupted, the same command continues it.

## Results

Each row is the average of 2 or 3 benchmark recordings with one setting changed. The bold row is the control: the state measured in the same test without the change. PC latency varied between 2.50 and 2.59 ms in the control recordings of 23–24 December. A difference inside this range cannot be read as an effect of the setting.

### CS2 settings

<p><img src="img/cs2-gecikme-en.svg" alt="CS2 settings: average and p99 PC latency" width="900"></p>

<p><img src="img/cs2-fps-en.svg" alt="CS2 settings: average FPS, 1 percent low and 0.1 percent low" width="900"></p>

### Windows settings

<p><img src="img/windows-gecikme-en.svg" alt="Windows settings: average and p99 PC latency" width="900"></p>

<p><img src="img/windows-fps-en.svg" alt="Windows settings: average FPS, 1 percent low and 0.1 percent low" width="900"></p>

### NVIDIA settings

<p><img src="img/nvidia-gecikme-en.svg" alt="NVIDIA settings: average and p99 PC latency" width="900"></p>

<p><img src="img/nvidia-fps-en.svg" alt="NVIDIA settings: average FPS, 1 percent low and 0.1 percent low" width="900"></p>

### GPU overclocking

<p><img src="img/gpu-gecikme-en.svg" alt="Overclock and power limit: average and p99 PC latency" width="900"></p>

<p><img src="img/gpu-capframex-fps-en.svg" alt="Overclock and power limit: average FPS, 1 percent low and 0.1 percent low" width="900"></p>

In the 25 December test, +425 / +3000 shortened the PC latency by 0.15 ms. The highest measured card power was 190 W, so the power limit was not reached. No difference was measured between 350 W and 300 W.

### Latency, second by second

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/gecikme-zaman-en-dark.svg">
<img src="img/gecikme-zaman-en-light.svg" alt="PC latency of eight settings during the 100 second benchmark" width="900">
</picture></p>

The lines are per-second averages over the runs. The benchmark follows the same path in every run. The control of each panel comes from its own test.

### Frame time, frame by frame

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/kare-suresi-en-dark.svg">
<img src="img/kare-suresi-en-light.svg" alt="Frame time over time in deathmatch and in the benchmark" width="900">
</picture></p>

The benchmark had 0–2 frames longer than 5 ms in 100 seconds (3 recordings). Deathmatch had 25–52 in 120 seconds (6 recordings). The long frames are on the CPU side; their source was not found. CapFrameX sensor reading was on in all of these recordings.

### The same settings through the day

<p><picture>
<source media="(prefers-color-scheme: dark)" srcset="img/gun-boyunca-en-dark.svg">
<img src="img/gun-boyunca-en-light.svg" alt="PC latency, 1 percent low and FPS of recordings with unchanged settings, by time of day" width="900">
</picture></p>

Each dot is a 100 second recording with no setting changed.

**PC latency:** Time from CS2 reading the input to the frame being sent to the display. It is calculated in software and does not include the mouse or the display panel. **p99:** 99% of the frames have a latency below this value.

## October–November measurements

Measured with CS2 VProf or PresentMon. CS2, the driver and shadow quality changed between tests. Only rows under the same heading can be compared. The bold row is the control of that heading. The number in brackets is the number of runs. The single runs `G1`, `G2` and `G4` of 23 October (sampler on or no warm-up) are not drawn. Session-to-session variation is usually ±0.6%; once it was 1.2%. From 23 October on, CS2 ran without CPU 0 except where a row or heading says "all cores". **P1 and P0.1:** 99% and 99.9% of the frames are faster than this FPS value. This is not the same calculation as the CapFrameX 1% low.

### Power plan and background

<p><img src="img/guc-plani-fps-en.svg" alt="Power plan, CPU 0 and background priority: average FPS, P1 and P0.1 FPS" width="900"></p>

<p><img src="img/guc-plani-gecikme-en.svg" alt="Power plan, CPU 0 and background priority: average and p99 PC latency" width="900"></p>

### BIOS settings

<p><img src="img/bios-fps-en.svg" alt="BIOS settings: average FPS and P1 FPS" width="900"></p>

<p><img src="img/ram-fps-en.svg" alt="RAM, FCLK and BCLK: average FPS and P1 FPS" width="900"></p>

Latency was not measured in the BIOS tests. The results of 18 and 19 October cannot be compared: runs were started by hand on the first day and by a script on the second. The same BIOS settings gave 868 FPS on the first day and 912 FPS on the second. LUL: Latency Under Load, MLB: Medium Load Boostit, LLC: Load-Line Calibration. Details: [BIOS](bios.md).

### GPU overclocking

<p><img src="img/gpu-fps-en.svg" alt="GPU overclocking: average FPS and P1 FPS" width="900"></p>

<p><img src="img/superposition-en.svg" alt="GPU overclocking: Superposition scores" width="900"></p>

Superposition scores split into two clusters even with the same setting (about 16050 and 16680). The 7 runs without a score ended in a driver error or a crash: [GPU](gpu.md).

### Windows and driver

<p><img src="img/windows-vprof-en.svg" alt="October and November Windows and driver tests: average FPS and P1 FPS" width="900"></p>

> [!WARNING]
> Overclocking, voltage increases and PBO can affect your warranty, make the system unstable and cause data loss. You are responsible for any changes you make. All values were measured on a single system. No long memory test and no per-core CPU stability test was done.

Test system, method and limits: [Method](methodology.md).

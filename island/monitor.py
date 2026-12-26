"""Local, unprivileged Linux telemetry. Expensive collectors run on demand."""
import json
import os
from pathlib import Path
import re
import select
import shutil
import socket
import subprocess
import sys
import time
from collections import defaultdict

import psutil

SYS = Path("/sys/class")
CLOCK_TICKS = os.sysconf("SC_CLK_TCK")
PAGE_SIZE = os.sysconf("SC_PAGE_SIZE")


def read(path, default=""):
    try:
        return Path(path).read_text().strip()
    except (OSError, UnicodeError):
        return default


def number(path, scale=1):
    try:
        return float(read(path)) / scale
    except ValueError:
        return None


def delta(new, old, seconds):
    return max(0, new-old)/max(.001, seconds)


def temperatures():
    result = {}
    for sensor, values in psutil.sensors_temperatures().items():
        valid = [v.current for v in values if v.current is not None and 0 < v.current < 150]
        if not valid:
            continue
        if sensor in ("coretemp", "k10temp", "cpu_thermal", "zenpower"):
            result["temp"] = round(max(valid))
        elif sensor in ("amdgpu", "nouveau", "i915", "xe"):
            result["gpuTemp"] = round(max(valid))
        elif sensor == "nvme":
            result["diskTemp"] = round(valid[0])
    return result


def battery_info():
    bat = next((d for d in SYS.glob("power_supply/*") if read(d/"type") == "Battery"
                and read(d/"scope") != "Device" and read(d/"present") != "0"), None)
    if not bat:
        return {}
    full = number(bat/"energy_full") or number(bat/"charge_full")
    design = number(bat/"energy_full_design") or number(bat/"charge_full_design")
    watts = number(bat/"power_now", 1e6)
    if watts is None:
        current, voltage = number(bat/"current_now", 1e6), number(bat/"voltage_now", 1e6)
        if current is not None and voltage:
            watts = abs(current*voltage)
    return dict(battery=number(bat/"capacity"), status=read(bat/"status"), power=watts,
                health=round(full/design*100, 1) if full and design else None,
                cycles=number(bat/"cycle_count"), batteryTemp=number(bat/"temp", 10),
                energy=number(bat/"energy_now", 1e6), capacity=number(bat/"energy_full", 1e6))


def snapshot():
    ram = psutil.virtual_memory()
    disk = shutil.disk_usage(Path.home())
    pressure = re.search(r"some avg10=([\d.]+)", read("/proc/pressure/memory"))
    zram = [read(p).split() for p in Path("/sys/block").glob("zram*/mm_stat")]
    cpu = psutil.cpu_percent(percpu=True)
    freq = psutil.cpu_freq()
    return dict(cpu=round(sum(cpu)/max(1,len(cpu)),1), cores=cpu,
        mhz=round(freq.current) if freq else None, uptime=int(time.time()-psutil.boot_time()),
        ram=ram.percent, used=ram.total-ram.available, total=ram.total, cache=ram.cached,
        compressed=sum(int(z[1]) for z in zram if len(z)>1) if zram else None,
        swap=psutil.swap_memory().used, pressure=float(pressure[1]) if pressure else None,
        diskFree=100*disk.free/disk.total, disk=100*disk.used/disk.total,
        free=disk.free, diskTotal=disk.total, diskUsed=disk.used,
        **temperatures(), **battery_info())


def network():
    # Count network interfaces, excluding loopback transfers.
    net = psutil.net_io_counters(pernic=True)
    return tuple(sum(getattr(c,k) for n,c in net.items() if n != "lo")
                 for k in ("bytes_recv","bytes_sent"))


def storage():
    stats = psutil.disk_io_counters(perdisk=True)
    drives = [d for n,d in stats.items() if (Path("/sys/block")/n/"device").exists()]
    return tuple(sum(getattr(d,k) for d in drives) for k in ("read_bytes","write_bytes"))


def top_processes():
    cpu, rss = {}, defaultdict(int)
    # One procfs read supplies the name, start time, CPU ticks and RSS.
    # The command field can contain spaces and parentheses.
    for pid in os.listdir("/proc"):
        if not pid.isdecimal():
            continue
        try:
            with open(f"/proc/{pid}/stat", "rb") as f:
                head, _, tail = f.read().rpartition(b") ")
            fields = tail.split()  # starts at stat field 3
            name = head.split(b"(", 1)[1].decode(errors="replace")
            cpu[(pid, fields[19], name)] = (int(fields[11])+int(fields[12]))/CLOCK_TICKS
            rss[name] += int(fields[21])*PAGE_SIZE
        except (OSError, IndexError, ValueError):
            continue
    return cpu, rss


def ranked(now, before, elapsed, factor=1):
    scores = defaultdict(float)
    for key, value in now.items():
        if key in before:
            scores[key[-1]] += delta(value, before[key], elapsed)*factor
    return sorted(((k,v) for k,v in scores.items() if v > 0), key=lambda item:-item[1])[:8]


def tcp_bytes():
    # Only aggregate counters and process names leave this collector.
    result = {}
    try:
        lines = subprocess.run(["ss","-HtinpOe","state","established"],timeout=.7,
                               capture_output=True,text=True,errors="replace").stdout.splitlines()
    except (OSError,subprocess.TimeoutExpired):
        return result
    for line in lines:
        owner = re.search(r'\("([^"]+)",pid=(\d+)',line)
        ino = re.search(r"ino:(\d+)",line)
        if not owner or not ino:
            continue
        fields = dict(re.findall(r"(bytes_received|bytes_sent):(\d+)",line))
        result[ino[1],owner[2],owner[1]] = tuple(int(fields.get(k,0)) for k in ("bytes_received","bytes_sent"))
    return result


def gpu_clients():
    # Deduplicate file descriptors shared by one DRM client.
    result, seen = {}, set()
    for proc in psutil.process_iter(["name","uids"]):
        if not proc.info["uids"] or proc.info["uids"].real != os.getuid():
            continue
        try:
            files = os.listdir(f"/proc/{proc.pid}/fd")
        except OSError:
            continue
        for fd in files:
            try:
                if not os.readlink(f"/proc/{proc.pid}/fd/{fd}").startswith("/dev/dri/"):
                    continue
            except OSError:
                continue
            text = read(f"/proc/{proc.pid}/fdinfo/{fd}")
            ident = re.search(r"drm-client-id:\s*(\d+)",text)
            device = re.search(r"drm-pdev:\s*(\S+)",text)
            if not ident or not device or (device[1],ident[1]) in seen:
                continue
            seen.add((device[1],ident[1]))
            result[device[1],ident[1],proc.info["name"]] = sum(map(int,re.findall(r"drm-engine-[\w-]+:\s*(\d+) ns",text)))
    return result


class Sampler:
    def __init__(self):
        self.net = self.initial_net = network()
        self.io = self.initial_io = storage()
        self.cpu, self.tcp, self.drm = {}, {}, {}
        self.card = next((c for c in SYS.glob("drm/card[0-9]*") if "-" not in c.name and (c/"device").exists()),None)
        self.rc6 = self.card/"gt/gt0/rc6_residency_ms" if self.card else None
        self.idle = number(self.rc6,1000) if self.rc6 else None
        self.then = time.monotonic()
        psutil.cpu_percent(percpu=True)

    def poll(self, detail=""):
        now = time.monotonic()
        dt = now-self.then
        self.then = now
        data = snapshot()
        for keys, fresh, previous, base in [(("down","up"),network(),self.net,self.initial_net),
                                            (("read","write"),storage(),self.io,self.initial_io)]:
            for i,k in enumerate(keys):
                data[k] = delta(fresh[i],previous[i],dt)
                data[k+"Total"] = max(0,fresh[i]-base[i])
            if keys[0]=="down": self.net = fresh
            else: self.io = fresh
        if self.card:
            gpu = number(self.card/"device/gpu_busy_percent")
            idle = number(self.rc6,1000)
            if gpu is None and idle is not None and self.idle is not None and idle >= self.idle:
                gpu = max(0, min(100, 100*(1-(idle-self.idle)/dt)))
                data["gpuSource"] = "Active time outside RC6"
            self.idle = idle
            data.update(gpu=gpu,gpuMHz=number(self.card/"gt/gt0/rps_act_freq_mhz"),
                        gpuMax=number(self.card/"gt/gt0/rps_RP0_freq_mhz"))
        if detail in ("cpu","ram","power"):
            cpu, rss = top_processes()
            data["apps"] = (sorted(rss.items(),key=lambda a:-a[1])[:8] if detail=="ram"
                            else ranked(cpu,self.cpu,dt,100))
            self.cpu = cpu
        else:
            self.cpu = {}
        if detail=="gpu":
            drm = gpu_clients()
            data["apps"] = ranked(drm,self.drm,dt,1e-7)
            self.drm = drm
        else:
            self.drm = {}
        if detail=="down":
            tcp = tcp_bytes()
            scores = defaultdict(lambda:[0,0])
            for key, pair in tcp.items():
                if key in self.tcp:
                    for i in range(2):
                        scores[key[-1]][i] += delta(pair[i],self.tcp[key][i],dt)
            data["apps"] = sorted(([k,*v] for k,v in scores.items() if sum(v)>0),key=lambda a:-sum(a[1:]))[:8]
            self.tcp = tcp
            data["ip"] = next((a.address for row in psutil.net_if_addrs().values() for a in row
                               if a.family == socket.AF_INET and not a.address.startswith("127.")), None)
        else:
            self.tcp = {}
        data["detail"] = detail
        return data


if __name__ == "__main__":
    sampler = Sampler()
    detail = ""
    next_tick = time.monotonic()+.18
    while True:
        timeout = max(0,next_tick-time.monotonic())
        if select.select([sys.stdin],[],[],timeout)[0]:
            line = sys.stdin.readline()
            if not line: break
            detail = line.strip()
            continue
        next_tick = time.monotonic()+1
        print(json.dumps(sampler.poll(detail)),flush=True)

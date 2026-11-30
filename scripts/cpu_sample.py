#!/usr/bin/env python3
# cpu_sample.py <輸出.csv> <UPF 的 PID>　每秒記錄一筆，直到被結束
# 欄位：epoch, usr%, sys%, soft%（softirq，ESP 加解密主要算在這裡）, idle%, upf%（open5gs-upfd 程序，100% = 一顆 CPU）
import sys, time, os
out, pid = sys.argv[1], sys.argv[2]
HZ = os.sysconf("SC_CLK_TCK")
def cpu():
    v = list(map(int, open("/proc/stat").readline().split()[1:]))
    return v                                   # user nice system idle iowait irq softirq steal ...
def proc():
    f = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()
    return int(f[11]) + int(f[12])             # utime + stime（clock ticks）
with open(out, "w") as fp:
    fp.write("epoch,usr,sys,soft,idle,upf\n")
    a, pa, ta = cpu(), proc(), time.time()
    while True:
        time.sleep(1)
        b, pb, tb = cpu(), proc(), time.time()
        d = [y - x for x, y in zip(a, b)]; tot = sum(d) or 1
        fp.write(f"{tb:.3f},{100*(d[0]+d[1])/tot:.2f},{100*d[2]/tot:.2f},{100*d[6]/tot:.2f},"
                 f"{100*(d[3]+d[4])/tot:.2f},{100*(pb-pa)/HZ/(tb-ta):.2f}\n"); fp.flush()
        a, pa, ta = b, pb, tb

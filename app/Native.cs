// CS2 Latency Test: the parts PowerShell cannot do itself. C# 5, compiled by Add-Type in Windows PowerShell 5.1.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace Cs2Test {

// Types into CS2 and brings its window to the front.
public static class Keys {
    [StructLayout(LayoutKind.Sequential)] struct KeyInput { public ushort Vk; public ushort Scan; public uint Flags; public uint Time; public IntPtr Extra; public int Pad1; public int Pad2; }
    [StructLayout(LayoutKind.Sequential)] struct Input { public uint Type; public KeyInput Key; }
    [DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint count, ref Input input, int size);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr window);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr window, int command);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr window);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] static extern bool AttachThreadInput(uint from, uint to, bool attach);
    [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint flags);
    [DllImport("kernel32.dll")] static extern IntPtr GetStdHandle(int which);
    [DllImport("kernel32.dll")] static extern bool GetConsoleMode(IntPtr handle, out uint mode);
    [DllImport("kernel32.dll")] static extern bool SetConsoleMode(IntPtr handle, uint mode);

    static void Send(ushort scan, uint flags) {
        Input i = new Input(); i.Type = 1; i.Key.Scan = scan; i.Key.Flags = flags;
        if (SendInput(1, ref i, Marshal.SizeOf(typeof(Input))) != 1) throw new Exception("SendInput çalışmadı");
    }
    public static void Press(int scan) { Send((ushort)scan, 8); Thread.Sleep(40); Send((ushort)scan, 10); Thread.Sleep(150); }
    public static void Text(string text) { foreach (char c in text) { Send((ushort)c, 4); Send((ushort)c, 6); Thread.Sleep(30); } }
    public static bool InFront(IntPtr window) { return GetForegroundWindow() == window && !IsIconic(window); }
    public static bool ToFront(IntPtr window) {
        for (int i = 0; i < 6; i++) {
            if (IsIconic(window)) { ShowWindow(window, 9); Thread.Sleep(1500); }
            if (InFront(window)) return true;
            if (i > 1) { Send(0x38, 8); Send(0x38, 10); } // an Alt tap lifts Windows' lock on changing the foreground window
            uint pid; uint mine = GetCurrentThreadId(); uint other = GetWindowThreadProcessId(GetForegroundWindow(), out pid);
            bool attached = mine != other && AttachThreadInput(mine, other, true);
            SetForegroundWindow(window);
            if (attached) AttachThreadInput(mine, other, false);
            Thread.Sleep(1500);
        }
        return InFront(window);
    }
    // a click into the console window would otherwise pause the script
    public static void NoQuickEdit() { uint mode; IntPtr h = GetStdHandle(-10); if (GetConsoleMode(h, out mode)) SetConsoleMode(h, (mode & ~0x40u) | 0x80u); }
    // keeps the PC and the display awake while the script runs
    public static void StayAwake() { SetThreadExecutionState(0x80000003); }
}

// NVIDIA driver profiles (NVAPI DRS). Values are written to "Base Profile" and "Counter-strike 2"; "x" means not set.
public static class NvProfile {
    const CallingConvention C = CallingConvention.Cdecl;
    [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = C)] static extern IntPtr Query(uint id);
    [UnmanagedFunctionPointer(C)] delegate int FnVoid();
    [UnmanagedFunctionPointer(C)] delegate int FnSession(IntPtr session);
    [UnmanagedFunctionPointer(C)] delegate int FnCreate(out IntPtr session);
    [UnmanagedFunctionPointer(C)] delegate int FnFile(IntPtr session, IntPtr name);
    [UnmanagedFunctionPointer(C)] delegate int FnFind(IntPtr session, IntPtr name, out IntPtr profile);
    [UnmanagedFunctionPointer(C)] delegate int FnGet(IntPtr session, IntPtr profile, uint id, IntPtr setting);
    [UnmanagedFunctionPointer(C)] delegate int FnSet(IntPtr session, IntPtr profile, IntPtr setting);
    [UnmanagedFunctionPointer(C)] delegate int FnDelete(IntPtr session, IntPtr profile, uint id);
    const int SettingSize = 12320, SettingVersion = 0x13020, NotFound = -160;
    static readonly string[] Profiles = { "Base Profile", "Counter-strike 2" };

    static T Fn<T>(uint id) { IntPtr p = Query(id); if (p == IntPtr.Zero) throw new Exception("NVAPI fonksiyonu yok"); return (T)(object)Marshal.GetDelegateForFunctionPointer(p, typeof(T)); }
    static void Check(int result, string what) { if (result != 0) throw new Exception("NVIDIA profili, " + what + ": hata " + result); }
    static void Zero(IntPtr p, int size) { for (int i = 0; i < size; i += 4) Marshal.WriteInt32(p, i, 0); }
    static IntPtr Name(string text) { IntPtr p = Marshal.AllocHGlobal(4096); Zero(p, 4096); for (int i = 0; i < text.Length; i++) Marshal.WriteInt16(p, i * 2, (short)text[i]); return p; }
    static IntPtr Open(bool load) {
        Check(Fn<FnVoid>(0x0150e828)(), "başlatma"); IntPtr s; Check(Fn<FnCreate>(0x0694d52e)(out s), "oturum");
        if (load) { int r = Fn<FnSession>(0x375dbd6b)(s); if (r != 0) { Close(s); Check(r, "okuma"); } }
        return s;
    }
    static void Close(IntPtr s) { Fn<FnSession>(0xdad9cff8)(s); }
    static void Save(IntPtr s) { Check(Fn<FnSession>(0xfcbc7e14)(s), "kaydetme"); }

    public static void Backup(string file) { IntPtr s = Open(true); try { Check(Fn<FnFile>(0x2be25df8)(s, Name(file)), "yedekleme"); } finally { Close(s); } }
    public static void Restore(string file) { IntPtr s = Open(false); try { Check(Fn<FnFile>(0xd3ede889)(s, Name(file)), "yedekten yükleme"); Save(s); } finally { Close(s); } }
    // ids: "id,id"; returns the values of the "Counter-strike 2" profile in the same order
    public static string Read(string ids) {
        IntPtr s = Open(true); IntPtr m = Marshal.AllocHGlobal(SettingSize);
        try {
            IntPtr p; Check(Fn<FnFind>(0x7e4a9a0b)(s, Name(Profiles[1]), out p), Profiles[1]); List<string> values = new List<string>();
            foreach (string id in ids.Split(',')) {
                Zero(m, SettingSize); Marshal.WriteInt32(m, 0, SettingVersion);
                values.Add(Fn<FnGet>(0x73bf8338)(s, p, uint.Parse(id), m) == 0 ? ((uint)Marshal.ReadInt32(m, 8220)).ToString() : "x");
            }
            return string.Join(",", values.ToArray());
        } finally { Marshal.FreeHGlobal(m); Close(s); }
    }
    // list: "id=value,id=x"
    public static void Write(string list) {
        IntPtr s = Open(true); IntPtr m = Marshal.AllocHGlobal(SettingSize);
        try {
            foreach (string name in Profiles) {
                IntPtr p; Check(Fn<FnFind>(0x7e4a9a0b)(s, Name(name), out p), name);
                foreach (string item in list.Split(',')) {
                    string[] kv = item.Split('='); uint id = uint.Parse(kv[0]); int r;
                    if (kv[1] == "x") { r = Fn<FnDelete>(0xe4a26362)(s, p, id); if (r == NotFound) r = 0; }
                    else { Zero(m, SettingSize); Marshal.WriteInt32(m, 0, SettingVersion); Marshal.WriteInt32(m, 4100, unchecked((int)id)); Marshal.WriteInt32(m, 8220, unchecked((int)uint.Parse(kv[1]))); r = Fn<FnSet>(0x577dd202)(s, p, m); }
                    Check(r, name + " " + item);
                }
            }
            Save(s);
        } finally { Marshal.FreeHGlobal(m); Close(s); }
    }
}

// GPU clock offsets, power limit and clocks (NVML). Domain 0 = core, 2 = memory.
public static class Gpu {
    [StructLayout(LayoutKind.Sequential)] struct ClockOffset { public uint Version; public int Domain; public int State; public int Mhz; public int Min; public int Max; }
    [DllImport("nvml.dll")] static extern int nvmlInit_v2();
    [DllImport("nvml.dll")] static extern IntPtr nvmlErrorString(int result);
    [DllImport("nvml.dll")] static extern int nvmlSystemGetDriverVersion(byte[] text, uint size);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetHandleByIndex_v2(uint index, out IntPtr device);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetName(IntPtr device, byte[] text, uint size);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetClockOffsets(IntPtr device, ref ClockOffset offset);
    [DllImport("nvml.dll")] static extern int nvmlDeviceSetClockOffsets(IntPtr device, ref ClockOffset offset);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetPowerManagementLimit(IntPtr device, out uint limit);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetPowerManagementDefaultLimit(IntPtr device, out uint limit);
    [DllImport("nvml.dll")] static extern int nvmlDeviceSetPowerManagementLimit(IntPtr device, uint limit);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetClockInfo(IntPtr device, int domain, out uint mhz);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetPowerUsage(IntPtr device, out uint milliwatt);
    [DllImport("nvml.dll")] static extern int nvmlDeviceGetTemperature(IntPtr device, int sensor, out uint celsius);
    static IntPtr device;
    public static string Card = "", Driver = "";

    static void Check(int result, string what) { if (result != 0) throw new Exception("ekran kartı, " + what + ": " + Marshal.PtrToStringAnsi(nvmlErrorString(result)) + " (" + result + ")"); }
    static string Text(byte[] b) { int n = Array.IndexOf(b, (byte)0); return Encoding.ASCII.GetString(b, 0, n < 0 ? b.Length : n); }
    public static void Open() {
        Check(nvmlInit_v2(), "sürücü hazır değil"); Check(nvmlDeviceGetHandleByIndex_v2(0, out device), "kart");
        byte[] b = new byte[96]; Check(nvmlSystemGetDriverVersion(b, 80), "sürücü sürümü"); Driver = Text(b);
        b = new byte[96]; Check(nvmlDeviceGetName(device, b, 96), "kart adı"); Card = Text(b);
    }
    static ClockOffset Get(int domain) { ClockOffset o = new ClockOffset(); o.Version = 0x1000018; o.Domain = domain; Check(nvmlDeviceGetClockOffsets(device, ref o), "saat ofseti okunamadı"); return o; }
    public static int Offset(int domain) { return Get(domain).Mhz; }
    public static void SetOffset(int domain, int mhz) { ClockOffset o = new ClockOffset(); o.Version = 0x1000018; o.Domain = domain; o.Mhz = mhz; Check(nvmlDeviceSetClockOffsets(device, ref o), "saat ofseti yazılamadı"); }
    public static int PowerLimit() { uint w; Check(nvmlDeviceGetPowerManagementLimit(device, out w), "güç sınırı okunamadı"); return (int)w; }
    public static int DefaultPowerLimit() { uint w; Check(nvmlDeviceGetPowerManagementDefaultLimit(device, out w), "stok güç sınırı okunamadı"); return (int)w; }
    public static void SetPowerLimit(int milliwatt) { Check(nvmlDeviceSetPowerManagementLimit(device, (uint)milliwatt), "güç sınırı yazılamadı"); }
    // "core MHz,memory MHz,W,°C"
    public static string Sample() { uint w, t; Check(nvmlDeviceGetPowerUsage(device, out w), "güç okunamadı"); Check(nvmlDeviceGetTemperature(device, 0, out t), "sıcaklık okunamadı"); return Clock(0) + "," + Clock(2) + "," + (w + 500) / 1000 + "," + t; }
    public static int Clock(int domain) { uint m; Check(nvmlDeviceGetClockInfo(device, domain, out m), "saat okunamadı"); return (int)m; }
}

// Real CPU clock: a chain of dependent 64-bit multiplications, 3 cycles each, timed. The best window is the clock that was reached.
public static class CpuClock {
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentThread();
    [DllImport("kernel32.dll")] static extern UIntPtr SetThreadAffinityMask(IntPtr thread, UIntPtr mask);
    static double[] best, last; static Thread[] threads; static volatile bool stop; static ulong sink;
    static ulong Chain(ulong x, ulong m, int n) { for (int i = 0; i < n; i++) { x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; x *= m; } return x; }
    static void Work(int k, int cpu) {
        Thread.BeginThreadAffinity(); SetThreadAffinityMask(GetCurrentThread(), (UIntPtr)(1UL << cpu)); ulong x = 3;
        while (!stop) { long a = Stopwatch.GetTimestamp(); x = Chain(x, 0x5851F42D4C957F2DUL, 2000000); double s = (Stopwatch.GetTimestamp() - a) / (double)Stopwatch.Frequency; last[k] = 2000000 * 48.0 / s / 1e9; if (last[k] > best[k]) best[k] = last[k]; }
        sink += x;
    }
    public static void Start(int first, int count, int step) {
        stop = false; best = new double[count]; last = new double[count]; threads = new Thread[count];
        for (int i = 0; i < count; i++) { int k = i; int cpu = first + i * step; threads[i] = new Thread(delegate() { Work(k, cpu); }); threads[i].IsBackground = true; threads[i].Start(); }
    }
    public static double[] Now() { return (double[])last.Clone(); }
    public static double[] Stop() { stop = true; foreach (Thread t in threads) t.Join(); return best; }
}

// Reads BIOS setup variables (UEFI NVRAM). Read only.
public static class Nvram {
    [StructLayout(LayoutKind.Sequential, Pack = 1)] struct Privilege { public int Count; public long Luid; public int Attributes; }
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern uint GetFirmwareEnvironmentVariableExW(string name, string guid, byte[] data, uint size, out uint attributes);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool OpenProcessToken(IntPtr process, uint access, out IntPtr token);
    [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)] static extern bool LookupPrivilegeValueW(string system, string name, out long luid);
    [DllImport("advapi32.dll", SetLastError = true)] static extern bool AdjustTokenPrivileges(IntPtr token, bool disable, ref Privilege p, int length, IntPtr previous, IntPtr needed);
    // hex text, or an empty string when the variable cannot be read
    public static string Read(string name, string guid) {
        IntPtr token; long luid;
        if (OpenProcessToken(GetCurrentProcess(), 0x28, out token) && LookupPrivilegeValueW(null, "SeSystemEnvironmentPrivilege", out luid)) {
            Privilege p = new Privilege(); p.Count = 1; p.Luid = luid; p.Attributes = 2; AdjustTokenPrivileges(token, false, ref p, 0, IntPtr.Zero, IntPtr.Zero);
        }
        byte[] b = new byte[0x80000]; uint attributes; uint n = GetFirmwareEnvironmentVariableExW(name, guid, b, (uint)b.Length, out attributes);
        return n == 0 ? "" : BitConverter.ToString(b, 0, (int)n).Replace("-", "");
    }
}

// Statistics of one CapFrameX recording. Times in ms.
public class Recording {
    public int Frames, Over4, Over5;
    public double Seconds, Fps, Low1, Low01, Latency, LatencyP99, FrameP99, Step, StepP99, Longest, GpuMs, CpuMs;
    // one item per second: longest frame, average frame, average PC latency
    public string Series;
}
public static class Frames {
    static bool Find(string t, string key, out int from, out int to) { from = -1; to = -1; int i = t.IndexOf("\"" + key + "\":"); if (i < 0) return false; from = t.IndexOf('[', i); to = t.IndexOf(']', i); return from >= 0 && to > from && from <= i + key.Length + 5; }
    // values in 1/10000 ms
    static List<int> Column(string t, string key) {
        int a, b; if (!Find(t, key, out a, out b)) throw new Exception("kayıtta " + key + " yok");
        List<int> r = new List<int>(200000);
        foreach (string s in t.Substring(a + 1, b - a - 1).Split(',')) { double v; r.Add(double.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out v) && !double.IsNaN(v) ? (int)Math.Round(v * 10000) : int.MinValue); }
        return r;
    }
    static List<int> Sorted(List<int> l) { List<int> s = new List<int>(l); s.Sort(); return s; }
    static double Mean(List<int> l) { long z = 0; int n = 0; foreach (int x in l) if (x != int.MinValue) { z += x; n++; } return n == 0 ? 0 : z / 1e4 / n; }
    static double WorstFps(List<int> sorted, int k) { long z = 0; for (int i = sorted.Count - k; i < sorted.Count; i++) z += sorted[i]; return k * 1e7 / z; }
    static void Histogram(StringBuilder o, string name, List<int> l) {
        List<int> s = Sorted(l); o.Append(name).Append(' ').Append(s.Count); int p = 0; int i = 0;
        while (i < s.Count) { int v = s[i]; int j = i; while (j < s.Count && s[j] == v) j++; o.Append(' ').Append((long)v - p); if (j - i > 1) o.Append(':').Append(j - i); p = v; i = j; }
        o.Append('\n');
    }
    // Correlation of the frame rate curves of two recordings, second by second. Two runs of the benchmark map give more than 0.75, another scene about 0.
    public static double Similarity(string a, string b) {
        double[] x = Curve(a), y = Curve(b); double best = -1;
        for (int shift = -3; shift <= 3; shift++) {
            int fx = Math.Max(0, shift), fy = Math.Max(0, -shift), n = Math.Min(x.Length - fx, y.Length - fy); if (n < 60) continue;
            double mx = 0, my = 0, xy = 0, xx = 0, yy = 0; for (int i = 0; i < n; i++) { mx += x[fx + i] / n; my += y[fy + i] / n; }
            for (int i = 0; i < n; i++) { double p = x[fx + i] - mx, q = y[fy + i] - my; xy += p * q; xx += p * p; yy += q * q; }
            if (xx > 0 && yy > 0) best = Math.Max(best, xy / Math.Sqrt(xx * yy));
        }
        return best;
    }
    static double[] Curve(string series) { string[] s = series.Split(';'); double[] r = new double[s.Length]; for (int i = 0; i < s.Length; i++) r[i] = 1000 / double.Parse(s[i].Split(',')[1], CultureInfo.InvariantCulture); return r; }
    static string N(double v) { return v.ToString("0.###", CultureInfo.InvariantCulture); }
    // Reads a CapFrameX JSON file, writes a compact summary (all value distributions, seconds, long frames) and returns the statistics.
    public static Recording Analyze(string json, string summary) {
        string t = File.ReadAllText(json);
        List<int> f = Column(t, "MsBetweenPresents"), p = Column(t, "PcLatency"), g = Column(t, "GpuActive"), c = Column(t, "CpuActive");
        if (f.Count < 1000 || p.Count != f.Count || g.Count != f.Count || c.Count != f.Count) throw new Exception("kayıt eksik");
        List<int> lat = new List<int>(p.Count); foreach (int x in p) if (x > 0) lat.Add(x);
        if (lat.Count < 1000) throw new Exception("kayıtta gecikme verisi yok");
        List<int> step = new List<int>(f.Count); for (int i = 1; i < f.Count; i++) step.Add(Math.Abs(f[i] - f[i - 1]));
        Recording r = new Recording(); int n = f.Count; long total = 0;
        foreach (int x in f) { total += x; if (x > 40000) r.Over4++; if (x > 50000) r.Over5++; }
        List<int> sf = Sorted(f), sl = Sorted(lat), ss = Sorted(step);
        r.Frames = n; r.Seconds = total / 1e7; r.Fps = n * 1e7 / total; r.Low1 = WorstFps(sf, Math.Max(1, n / 100)); r.Low01 = WorstFps(sf, Math.Max(1, n / 1000));
        r.Latency = Mean(lat); r.LatencyP99 = sl[(int)(0.99 * sl.Count)] / 1e4; r.FrameP99 = sf[(int)(0.99 * n)] / 1e4; r.Step = Mean(step); r.StepP99 = ss[(int)(0.99 * ss.Count)] / 1e4;
        r.Longest = sf[n - 1] / 1e4; r.GpuMs = Mean(g); r.CpuMs = Mean(c);
        StringBuilder o = new StringBuilder(), series = new StringBuilder(), slow = new StringBuilder();
        Histogram(o, "FT", f); Histogram(o, "PCL", p); Histogram(o, "GPU", g); Histogram(o, "CPU", c); Histogram(o, "FARK", step); o.Append("SANIYE");
        long z = 0, sec = 0, ft = 0, lt = 0; int count = 0, ln = 0, max = 0;
        for (int i = 0; i < n; i++) {
            z += f[i]; ft += f[i]; count++; if (f[i] > max) max = f[i]; if (p[i] > 0) { lt += p[i]; ln++; }
            if (f[i] > 40000) slow.Append("UZUN ").Append(z).Append(' ').Append(f[i]).Append(' ').Append(c[i]).Append(' ').Append(g[i]).Append(' ').Append(p[i]).Append('\n');
            if (z / 10000000 > sec) {
                o.Append(' ').Append(count).Append(':').Append(max).Append(':').Append(ln == 0 ? 0 : lt / ln);
                if (series.Length > 0) series.Append(';'); series.Append(N(max / 1e4)).Append(',').Append(N(ft / 1e4 / count)).Append(',').Append(N(ln == 0 ? 0 : lt / 1e4 / ln));
                sec = z / 10000000; count = 0; max = 0; ft = 0; lt = 0; ln = 0;
            }
        }
        r.Series = series.ToString(); o.Append('\n').Append(slow); File.WriteAllText(summary, o.ToString()); return r;
    }
}

// DPC and ISR durations from a kernel trace file (logman "NT Kernel Logger", flags dpc, isr, img). Times in µs.
public class TraceResult { public string Text; public double Seconds, DpcPerSecond, DpcAverage, DpcP99, DpcMax, DpcBusy, IsrPerSecond, IsrAverage, IsrP99, IsrMax, IsrBusy; public int DpcOver100, IsrOver100; public long Lost; }
public static class KernelTrace {
    delegate void Callback(IntPtr record);
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct LogFile {
        [MarshalAs(UnmanagedType.LPWStr)] public string Name; [MarshalAs(UnmanagedType.LPWStr)] public string Logger; public long Time; public uint Read; public uint Mode;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 88)] public byte[] Event; [MarshalAs(UnmanagedType.ByValArray, SizeConst = 280)] public byte[] Header;
        public IntPtr BufferCallback; public uint BufferSize; public uint Filled; public uint Lost; public IntPtr EventCallback; public uint IsKernel; public IntPtr Context;
    }
    [DllImport("advapi32.dll", CharSet = CharSet.Unicode, EntryPoint = "OpenTraceW", SetLastError = true)] static extern ulong OpenTrace(ref LogFile f);
    [DllImport("advapi32.dll")] static extern uint ProcessTrace(ulong[] handles, uint count, IntPtr start, IntPtr end);
    [DllImport("advapi32.dll")] static extern uint CloseTrace(ulong handle);
    class Image { public ulong Base, Size; public string Name; }
    static Callback keep; static double frequency; static long first, last, invalid; static Dictionary<ulong, List<float>>[] routines; static List<Image> images; static long p1, p2, i1, i2;

    static void Split(string guid, out long a, out long b) { byte[] g = new Guid(guid).ToByteArray(); a = BitConverter.ToInt64(g, 0); b = BitConverter.ToInt64(g, 8); }
    static void OnEvent(IntPtr r) {
        long g1 = Marshal.ReadInt64(r, 24), g2 = Marshal.ReadInt64(r, 32); byte op = Marshal.ReadByte(r, 45); int length = (ushort)Marshal.ReadInt16(r, 86); IntPtr data = Marshal.ReadIntPtr(r, 96);
        if (g1 == p1 && g2 == p2 && length >= 16 && (op == 50 || op == 66 || op == 67 || op == 68 || op == 69)) {
            long time = Marshal.ReadInt64(r, 16); double us = (time - Marshal.ReadInt64(data, 0)) * 1e6 / frequency; if (us < 0 || us > 1e6) { invalid++; return; }
            if (first == 0 || time < first) first = time; if (time > last) last = time;
            Dictionary<ulong, List<float>> d = routines[op == 67 || op == 50 ? 1 : 0]; ulong address = (ulong)Marshal.ReadInt64(data, 8); List<float> l;
            if (!d.TryGetValue(address, out l)) { l = new List<float>(); d[address] = l; } l.Add((float)us);
        } else if (g1 == i1 && g2 == i2 && (op == 3 || op == 4 || op == 10) && length > 58) {
            ulong b = (ulong)Marshal.ReadInt64(data, 0); if (b < 0xFFFF800000000000UL) return;
            Image i = new Image(); i.Base = b; i.Size = (ulong)Marshal.ReadInt64(data, 8); string n = Marshal.PtrToStringUni(data + 56); i.Name = n.Substring(n.LastIndexOf('\\') + 1).ToLowerInvariant(); images.Add(i);
        }
    }
    static double Rank(List<float> sorted, double p) { return sorted.Count == 0 ? 0 : sorted[Math.Min(sorted.Count - 1, (int)Math.Floor(p / 100 * sorted.Count))]; }
    // count per second, average, p99, max, busy ms per second, number over 100 µs
    static double[] Row(StringBuilder o, string kind, string name, List<float> v, double seconds) {
        v.Sort(); double total = 0; int over100 = 0, over250 = 0, over500 = 0; foreach (float f in v) { total += f; if (f > 100) over100++; if (f > 250) over250++; if (f > 500) over500++; }
        double[] r = { v.Count / seconds, total / Math.Max(1, v.Count), Rank(v, 99), v.Count == 0 ? 0 : v[v.Count - 1], total / 1000 / seconds, over100 };
        o.Append(string.Format(CultureInfo.InvariantCulture, "{0};{1};{2};{3:0.0};{4:0.00};{5:0.0};{6:0.0};{7:0.0};{8:0.0};{9};{10};{11};{12:0.000}\n", kind, name, v.Count, r[0], r[1], Rank(v, 50), r[2], Rank(v, 99.9), r[3], over100, over250, over500, r[4]));
        return r;
    }
    public static TraceResult Read(string file) {
        Split("ce1dbfb4-137e-4da6-87b0-3f59aa102cbc", out p1, out p2); Split("2cb15d1d-5fc1-11d2-abe1-00a0c911f518", out i1, out i2); first = 0; last = 0; invalid = 0; images = new List<Image>();
        routines = new Dictionary<ulong, List<float>>[] { new Dictionary<ulong, List<float>>(), new Dictionary<ulong, List<float>>() }; frequency = Stopwatch.Frequency; keep = OnEvent;
        LogFile f = new LogFile(); f.Name = file; f.Mode = 0x10001000; f.Event = new byte[88]; f.Header = new byte[280]; f.EventCallback = Marshal.GetFunctionPointerForDelegate(keep);
        ulong h = OpenTrace(ref f); if (h == ulong.MaxValue) throw new Exception("OpenTrace " + Marshal.GetLastWin32Error()); long hz = BitConverter.ToInt64(f.Header, 256); if (hz > 0) frequency = hz;
        uint rc = ProcessTrace(new ulong[] { h }, 1, IntPtr.Zero, IntPtr.Zero); CloseTrace(h);
        TraceResult t = new TraceResult(); t.Seconds = Math.Max((last - first) / frequency, 1e-9); t.Lost = BitConverter.ToUInt32(f.Header, 48); StringBuilder o = new StringBuilder();
        o.Append(string.Format(CultureInfo.InvariantCulture, "sure={0:0.00};kayip={1};gecersiz={2};surucu={3};rc={4}\n", t.Seconds, t.Lost, invalid, images.Count, rc)).Append("tur;surucu;adet;saniyede;ort_us;p50;p99;p999;en_uzun;100us_ustu;250us_ustu;500us_ustu;saniyede_ms\n");
        for (int k = 0; k < 2; k++) {
            Dictionary<string, List<float>> drivers = new Dictionary<string, List<float>>(); List<float> all = new List<float>(); string kind = k == 0 ? "DPC" : "ISR";
            foreach (KeyValuePair<ulong, List<float>> r in routines[k]) {
                string name = "bilinmiyor"; foreach (Image i in images) if (r.Key >= i.Base && r.Key < i.Base + i.Size) { name = i.Name; break; }
                List<float> l; if (!drivers.TryGetValue(name, out l)) { l = new List<float>(); drivers[name] = l; } l.AddRange(r.Value); all.AddRange(r.Value);
            }
            double[] x = Row(o, kind, "HEPSI", all, t.Seconds); List<string> names = new List<string>(drivers.Keys); names.Sort(delegate(string a, string b) { return drivers[b].Count.CompareTo(drivers[a].Count); });
            foreach (string n in names) Row(o, kind, n, drivers[n], t.Seconds);
            if (k == 0) { t.DpcPerSecond = x[0]; t.DpcAverage = x[1]; t.DpcP99 = x[2]; t.DpcMax = x[3]; t.DpcBusy = x[4]; t.DpcOver100 = (int)x[5]; } else { t.IsrPerSecond = x[0]; t.IsrAverage = x[1]; t.IsrP99 = x[2]; t.IsrMax = x[3]; t.IsrBusy = x[4]; t.IsrOver100 = (int)x[5]; }
        }
        t.Text = o.ToString(); return t;
    }
}
}

using System.Text.Json;
using System.Text.Json.Serialization;

namespace WinNetMon.RiskEngine;

internal static class Program
{
    private static readonly HashSet<int> RiskPorts = new() { 22, 23, 25, 135, 139, 445, 1433, 3389, 5900 };

    private static int Main()
    {
        using var reader = new StreamReader(Console.OpenStandardInput());
        var json = reader.ReadToEnd();
        if (string.IsNullOrWhiteSpace(json))
        {
            Console.Error.WriteLine("No JSON on stdin.");
            return 2;
        }

        ConnectionRow[]? rows;
        try
        {
            rows = JsonSerializer.Deserialize<ConnectionRow[]>(json, ReadOptions);
        }
        catch (JsonException ex)
        {
            Console.Error.WriteLine("JSON parse error: " + ex.Message);
            return 3;
        }

        if (rows is null || rows.Length == 0)
        {
            Console.WriteLine("[]");
            return 0;
        }

        var countsByPid = rows.GroupBy(r => r.OwningProcess).ToDictionary(g => g.Key, g => g.Count());
        var scored = rows.Select(r => ScoreRow(r, countsByPid)).ToArray();
        Console.WriteLine(JsonSerializer.Serialize(scored, WriteOptions));
        return 0;
    }

    private static readonly JsonSerializerOptions ReadOptions = new()
    {
        PropertyNameCaseInsensitive = true
    };

    private static readonly JsonSerializerOptions WriteOptions = new()
    {
        WriteIndented = false,
        DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
    };

    private static ScoredConnection ScoreRow(ConnectionRow r, Dictionary<int, int> countsByPid)
    {
        var factors = new List<string>();
        var score = 0;

        var ra = r.RemoteAddress ?? string.Empty;
        var st = r.State ?? string.Empty;
        var lp = r.LocalPort;

        var isLoopback = ra is "127.0.0.1" or "::1" or "0.0.0.0";
        var isPrivate = isLoopback;
        if (!isPrivate && ra.Length > 0)
        {
            if (ra.StartsWith("10.", StringComparison.Ordinal)) isPrivate = true;
            else if (ra.StartsWith("192.168.", StringComparison.Ordinal)) isPrivate = true;
            else if (ra.StartsWith("172.", StringComparison.Ordinal))
            {
                var parts = ra.Split('.', 4);
                if (parts.Length > 1 && int.TryParse(parts[1], out var second))
                {
                    if (second is >= 16 and <= 31) isPrivate = true;
                }
            }
            if (ra is "::" or "*") isPrivate = true;
        }

        var la = r.LocalAddress ?? string.Empty;
        if (st.Equals("Listen", StringComparison.OrdinalIgnoreCase)
            && lp > 1024
            && (la is "0.0.0.0" or "::"))
        {
            score += 12;
            factors.Add("Listener on all interfaces, non-well-known local port");
        }

        if ((st.Contains("Established", StringComparison.OrdinalIgnoreCase)
             || st.Contains("SynSent", StringComparison.OrdinalIgnoreCase)
             || st.Contains("SynReceived", StringComparison.OrdinalIgnoreCase))
            && !isPrivate && ra.Length > 0 && ra is not "*")
        {
            score += 22;
            factors.Add("Active session to non-RFC1918 / non-loopback remote");
        }

        if (r.RemotePort is int rp && RiskPorts.Contains(rp))
        {
            score += 14;
            factors.Add($"Remote port {rp} is commonly targeted");
        }

        if (countsByPid.TryGetValue(r.OwningProcess, out var pc) && pc > 80)
        {
            score += 10;
            factors.Add("High connection count for same PID");
        }

        var name = r.ProcessName ?? string.Empty;
        if ((name.Contains("powershell", StringComparison.OrdinalIgnoreCase)
             || name.Contains("pwsh", StringComparison.OrdinalIgnoreCase)
             || name.Equals("cmd", StringComparison.OrdinalIgnoreCase)
             || name.Contains("wscript", StringComparison.OrdinalIgnoreCase)
             || name.Contains("cscript", StringComparison.OrdinalIgnoreCase))
            && st.Contains("Established", StringComparison.OrdinalIgnoreCase))
        {
            score += 8;
            factors.Add("Shell-like process with outbound session");
        }

        if (score > 100) score = 100;

        return new ScoredConnection(r, score, factors.ToArray());
    }

    private sealed record ConnectionRow(
        string Protocol,
        string LocalAddress,
        int LocalPort,
        string? RemoteAddress,
        int? RemotePort,
        string? State,
        int OwningProcess,
        string? ProcessName,
        string? Path,
        string? Source);

    private sealed record ScoredConnection(
        string Protocol,
        string LocalAddress,
        int LocalPort,
        string? RemoteAddress,
        int? RemotePort,
        string? State,
        int OwningProcess,
        string? ProcessName,
        string? Path,
        string? Source,
        int RiskScore,
        string[] RiskFactors)
    {
        public ScoredConnection(ConnectionRow r, int risk, string[] factors)
            : this(r.Protocol, r.LocalAddress, r.LocalPort, r.RemoteAddress, r.RemotePort, r.State,
                r.OwningProcess, r.ProcessName, r.Path, r.Source, risk, factors) { }
    }
}

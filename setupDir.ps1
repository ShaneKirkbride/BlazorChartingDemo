# 2. Create folders
New-Item -ItemType Directory -Path ".\Services" -Force
New-Item -ItemType Directory -Path ".\wwwroot\js" -Force
New-Item -ItemType Directory -Path ".\Components\Pages" -Force

# 3. Create IRandomWalkService.cs
@'
namespace BlazorGraphDemo.Services;

public interface IRandomWalkService : IDisposable
{
    event EventHandler<RandomWalkPoint>? PointGenerated;
    void Start();
    void Stop();
}

public sealed record RandomWalkPoint(DateTime Time, double Value);
'@ | Out-File .\Services\IRandomWalkService.cs -Encoding UTF8

# 4. Create RandomWalkService.cs
@'
using System.Timers;

namespace BlazorGraphDemo.Services;

public sealed class RandomWalkService : IRandomWalkService
{
    private readonly object gate = new();
    private readonly Timer timer;
    private readonly Random rng = new();
    private double last;

    public event EventHandler<RandomWalkPoint>? PointGenerated;

    public RandomWalkService(int hz = 20)
    {
        timer = new Timer(1000.0 / Math.Max(1, hz)) { AutoReset = true };
        timer.Elapsed += (_, __) => Tick();
    }

    public void Start() => timer.Start();
    public void Stop()  => timer.Stop();

    private void Tick()
    {
        double next;
        lock (gate)
        {
            last += (rng.NextDouble() - 0.5) * 0.6;
            var t = DateTime.UtcNow.Ticks / 10_000_000.0;
            next = last + Math.Sin(t) * 2.0 + Math.Sin(t / 3.0) * 1.2;
        }
        PointGenerated?.Invoke(this, new RandomWalkPoint(DateTime.UtcNow, next));
    }

    public void Dispose() => timer.Dispose();
}
'@ | Out-File .\Services\RandomWalkService.cs -Encoding UTF8

# 5. Create charting.js
@'
// Minimal interop over Chart.js (MIT)

const charts = new Map();

export function initChart(canvasId, title) {
  const ctx = document.getElementById(canvasId).getContext("2d");

  const chart = new Chart(ctx, {
    type: "line",
    data: {
      labels: [],
      datasets: [{
        label: title ?? "Series",
        data: [],
        fill: true,
        tension: 0.2,
        pointRadius: 0,
        borderWidth: 2
      }]
    },
    options: {
      animation: false,
      responsive: true,
      maintainAspectRatio: false,
      scales: {
        x: { type: "time", time: { tooltipFormat: "HH:mm:ss", unit: "second" } },
        y: { ticks: { precision: 2 } }
      }
    }
  });

  const key = crypto.randomUUID();
  charts.set(key, chart);
  return key;
}

export function addPoint(key, epochMs, value, maxPoints) {
  const chart = charts.get(key);
  if (!chart) return;

  chart.data.labels.push(epochMs);
  chart.data.datasets[0].data.push(value);

  if (chart.data.labels.length > maxPoints) {
    chart.data.labels.shift();
    chart.data.datasets[0].data.shift();
  }
  chart.update("none");
}

export function clearData(key) {
  const chart = charts.get(key);
  if (!chart) return;
  chart.data.labels = [];
  chart.data.datasets[0].data = [];
  chart.update("none");
}

export function destroyChart(key) {
  const chart = charts.get(key);
  if (!chart) return;
  chart.destroy();
  charts.delete(key);
}
'@ | Out-File .\wwwroot\js\charting.js -Encoding UTF8

# 6. Create Charts.razor
@'
@page "/charts"
@rendermode InteractiveWebAssembly
@implements IDisposable
@inject BlazorGraphDemo.Services.IRandomWalkService Walk
@inject IJSRuntime JS

<h3>Live Random-Walk (Chart.js • MIT)</h3>

<div class="mb-2">
    <button class="btn btn-primary btn-sm me-2" @onclick="Start">Start</button>
    <button class="btn btn-secondary btn-sm me-2" @onclick="Pause">Pause</button>
    <button class="btn btn-outline-danger btn-sm" @onclick="Clear">Clear</button>
</div>

<div style="height: 360px;">
    <canvas id="@CanvasId"></canvas>
</div>

@code {
    private const int MaxPoints = 800;
    private const string Title = "Random Walk (Rolling Window)";
    private string? _chartKey;
    private IJSObjectReference? _module;
    private readonly string CanvasId = $"c_{Guid.NewGuid():N}";

    protected override async Task OnAfterRenderAsync(bool firstRender)
    {
        if (firstRender)
        {
            Walk.PointGenerated += OnPointGenerated;
            _module = await JS.InvokeAsync<IJSObjectReference>("import", "/js/charting.js");
            _chartKey = await _module.InvokeAsync<string>("initChart", CanvasId, Title);
            Walk.Start();
        }
    }

    private async void OnPointGenerated(object? sender, BlazorGraphDemo.Services.RandomWalkPoint e)
    {
        if (_module is null || _chartKey is null) return;
        await InvokeAsync(async () =>
        {
            var ms = new DateTimeOffset(e.Time).ToUnixTimeMilliseconds();
            await _module.InvokeVoidAsync("addPoint", _chartKey, ms, e.Value, MaxPoints);
        });
    }

    private void Start() => Walk.Start();
    private Task Pause() { Walk.Stop(); return Task.CompletedTask; }
    private async Task Clear()
    {
        if (_module is not null && _chartKey is not null)
            await _module.InvokeVoidAsync("clearData", _chartKey);
    }

    public async void Dispose()
    {
        Walk.Stop();
        Walk.PointGenerated -= OnPointGenerated;
        if (_module is not null && _chartKey is not null)
        {
            try { await _module.InvokeVoidAsync("destroyChart", _chartKey); } catch { }
        }
    }
}
'@ | Out-File .\Components\Pages\Charts.razor -Encoding UTF8

# 7. Update _Imports.razor
Add-Content .\Components\_Imports.razor "`r`n@using BlazorGraphDemo.Services`r`n@using Microsoft.JSInterop"

# 8. Add Chart.js script to MainLayout.razor (manual edit reminder)
Write-Host ">>> Remember to edit Components/Layout/MainLayout.razor and add:"
Write-Host '<HeadContent>'
Write-Host '  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>'
Write-Host '  <script type="module" src="/js/charting.js"></script>'
Write-Host '</HeadContent>'

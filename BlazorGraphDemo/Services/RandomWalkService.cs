using System.Timers;

namespace BlazorGraphDemo.Services;

public sealed class RandomWalkService : IRandomWalkService
{
    private readonly object gate = new();
    private readonly System.Timers.Timer timer;
    private readonly Random rng = new();
    private double last;

    public event EventHandler<RandomWalkPoint>? PointGenerated;

    public RandomWalkService(int hz = 20)
    {
        timer = new System.Timers.Timer(1000.0 / Math.Max(1, hz)) { AutoReset = true };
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

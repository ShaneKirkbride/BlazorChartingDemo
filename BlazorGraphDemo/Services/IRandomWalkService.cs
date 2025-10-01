namespace BlazorGraphDemo.Services;

public interface IRandomWalkService : IDisposable
{
    event EventHandler<RandomWalkPoint>? PointGenerated;
    void Start();
    void Stop();
}

public sealed record RandomWalkPoint(DateTime Time, double Value);

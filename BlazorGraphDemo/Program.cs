using BlazorGraphDemo.Components;
using BlazorGraphDemo.Services;

var builder = WebApplication.CreateBuilder(args);

// Razor Components + both interactivity modes
builder.Services.AddRazorComponents()
    .AddInteractiveServerComponents()
    .AddInteractiveWebAssemblyComponents();

// DI
builder.Services.AddSingleton<IRandomWalkService, RandomWalkService>();

var app = builder.Build();

if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Error", createScopeForErrors: true);
    app.UseHsts();
}

app.UseHttpsRedirection();

// MUST serve static files so _framework/* and /js/* resolve
app.UseStaticFiles();
app.UseAntiforgery();
// you must map the framework’s static assets before adding the WASM render mode.
// MapStaticAssets() wires up the endpoints that serve _framework/dotnet.js
app.MapStaticAssets();

// Map components and enable both render modes
app.MapRazorComponents<App>()
   .AddInteractiveServerRenderMode()
   .AddInteractiveWebAssemblyRenderMode();

app.Run();

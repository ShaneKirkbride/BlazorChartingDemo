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

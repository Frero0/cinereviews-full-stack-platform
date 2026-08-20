document.addEventListener('DOMContentLoaded', () => {
  const canvas = document.getElementById('actorsChart');
  const dataElement = document.getElementById('actorsData');
  if (!canvas || !dataElement || typeof Chart === 'undefined') return;

  try {
    const actors = JSON.parse(dataElement.textContent);
    if (!Array.isArray(actors) || actors.length === 0) return;
    const counts = actors.map((actor) => actor.actor_count ?? actor.movieCount ?? 0);

    const chart = new Chart(canvas.getContext('2d'), {
      type: 'bar',
      data: {
        labels: actors.map((actor) => actor.name),
        datasets: [{ data: counts, backgroundColor: '#d7452f', borderWidth: 0, borderRadius: 0 }]
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: { legend: { display: false } },
        scales: {
          x: { grid: { display: false } },
          y: { beginAtZero: true, grid: { color: 'rgba(11,11,12,.08)' }, ticks: { precision: 0 } }
        },
        onClick: (event) => {
          const points = chart.getElementsAtEventForMode(event, 'nearest', { intersect: true }, false);
          if (points.length) updateActor(actors[points[0].index]);
        }
      }
    });

    function updateActor(actor) {
      const image = document.getElementById('actorImage');
      image.src = actor.imageUrl || '/public/images/default_actor.png';
      image.alt = `Portrait of ${actor.name}`;
      const link = document.getElementById('actorLink');
      link.textContent = actor.name;
      link.href = `/actors/id?id=${encodeURIComponent(actor.id)}`;
      document.getElementById('actorMovies').textContent = `${actor.actor_count ?? actor.movieCount ?? 0} film appearances`;
    }

    updateActor(actors[0]);
  } catch (error) {
    console.warn('Actor data could not be rendered:', error.message);
  }
});

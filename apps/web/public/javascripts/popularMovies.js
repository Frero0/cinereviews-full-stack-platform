document.addEventListener('DOMContentLoaded', async () => {
  const canvas = document.getElementById('popularMoviesChart');
  if (!canvas || typeof Chart === 'undefined') return;

  const details = document.getElementById('movieDetails');
  const fallback = document.getElementById('chartFallback');

  try {
    const response = await axios.get('/popular-movies', { headers: { Accept: 'application/json' } });
    const movies = response.data;
    if (!Array.isArray(movies) || movies.length === 0) return;

    const points = movies
      .filter((movie) => Number.isFinite(Number(movie.year)) && Number.isFinite(Number(movie.rating)))
      .map((movie) => ({ x: Number(movie.year), y: Number(movie.rating), movie }));

    const chart = new Chart(canvas.getContext('2d'), {
      type: 'scatter',
      data: {
        datasets: [{
          data: points,
          backgroundColor: '#d7452f',
          borderColor: '#d7452f',
          pointRadius: 5,
          pointHoverRadius: 8
        }]
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: { callbacks: { label: (item) => {
            const movie = points[item.dataIndex].movie;
            return `${movie.name} · ${movie.rating}/5`;
          } } }
        },
        scales: {
          x: { grid: { color: 'rgba(11,11,12,.08)' }, ticks: { precision: 0 }, title: { display: true, text: 'Release year' } },
          y: { min: 0, max: 5, grid: { color: 'rgba(11,11,12,.08)' }, title: { display: true, text: 'Rating' } }
        },
        onClick: (_event, elements) => {
          if (!elements.length) return;
          showMovie(points[elements[0].index].movie);
        }
      }
    });

    function showMovie(movie) {
      const image = document.getElementById('moviePoster');
      image.src = movie.poster || '/public/images/default_movie.png';
      image.alt = `Poster for ${movie.name}`;
      const link = document.getElementById('movieLink');
      link.textContent = movie.name;
      link.href = movie.id ? `/movies/id?id=${encodeURIComponent(movie.id)}` : '/movies';
      document.getElementById('movieDescription').textContent = movie.description || 'No description available.';
      document.querySelector('#movieRating span').textContent = Number(movie.rating).toFixed(1);
      details.style.display = 'grid';
      fallback?.setAttribute('hidden', '');
    }

    showMovie(points[0].movie);
    canvas.addEventListener('keydown', (event) => {
      if (event.key === 'Enter') showMovie(points[0].movie);
    });
    chart.resize();
  } catch (error) {
    console.warn('Popular movie data is unavailable:', error.message);
  }
});

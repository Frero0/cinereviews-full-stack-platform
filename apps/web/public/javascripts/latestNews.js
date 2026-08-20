document.addEventListener('DOMContentLoaded', async () => {
  const list = document.getElementById('news-list');
  if (!list) return;

  try {
    const response = await axios.get('/news', { headers: { Accept: 'application/json' } });
    const news = Array.isArray(response.data) ? response.data.slice(0, 5) : [];
    if (!news.length) return;

    list.replaceChildren();
    news.forEach((item, index) => {
      const link = document.createElement('a');
      link.href = item.link;
      link.target = '_blank';
      link.rel = 'noopener noreferrer';
      link.className = 'list-group-item';

      const number = document.createElement('span');
      number.textContent = String(index + 1).padStart(2, '0');

      const copy = document.createElement('div');
      const title = document.createElement('h5');
      title.textContent = item.title;
      const description = document.createElement('p');
      description.textContent = item.description || '';
      copy.append(title, description);

      const date = document.createElement('time');
      date.textContent = item.pubDate || '';
      link.append(number, copy, date);
      list.append(link);
    });
  } catch (error) {
    console.warn('News feed unavailable:', error.message);
  }
});

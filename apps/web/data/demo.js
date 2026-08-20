const demoMovies = [
  {
    id: 1,
    name: 'The Last Frame',
    tagline: 'Every ending leaves something just outside the frame.',
    date: 2024,
    rating: 4.7,
    poster: 'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?auto=format&fit=crop&w=1000&q=85'
  },
  {
    id: 2,
    name: 'Afterlight',
    tagline: 'A city remembers what its people choose to forget.',
    date: 2023,
    rating: 4.5,
    poster: 'https://images.unsplash.com/photo-1517604931442-7e0c8ed2963c?auto=format&fit=crop&w=1000&q=85'
  },
  {
    id: 3,
    name: 'The Quiet Cut',
    tagline: 'Some stories speak loudest between scenes.',
    date: 2022,
    rating: 4.4,
    poster: 'https://images.unsplash.com/photo-1478720568477-152d9b164e26?auto=format&fit=crop&w=1000&q=85'
  },
  {
    id: 4,
    name: 'Midnight Matinee',
    tagline: 'One screen. One night. No second takes.',
    date: 2025,
    rating: 4.3,
    poster: 'https://images.unsplash.com/photo-1485095329183-d0797cdc5676?auto=format&fit=crop&w=1000&q=85'
  }
];

const upcomingMovies = [
  { ...demoMovies[3], date: 2026 },
  { ...demoMovies[1], id: 5, name: 'North of Tomorrow', date: 2026 },
  { ...demoMovies[2], id: 6, name: 'Aperture', date: 2026 }
];

const reviews = [
  {
    critic_name: 'Avery Reed',
    movie_title: 'The Last Frame',
    review_content: 'Patient, visually exact and unexpectedly moving. It trusts the audience enough to leave the final image unresolved.',
    publisher_name: 'The Daily Cut',
    review_date: '2026-02-18',
    top_critic: true
  },
  {
    critic_name: 'Jordan Bell',
    movie_title: 'Afterlight',
    review_content: 'A confident urban mystery whose sound design turns every empty street into a character of its own.',
    publisher_name: 'Close-Up',
    review_date: '2026-01-29',
    top_critic: false
  }
];

const actors = [
  { id: 1, name: 'Maya Hart', movieCount: 18, imageUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=800&q=85' },
  { id: 2, name: 'Theo Grant', movieCount: 16, imageUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=800&q=85' },
  { id: 3, name: 'Elena Ross', movieCount: 14, imageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=85' }
];

module.exports = { demoMovies, upcomingMovies, reviews, actors };

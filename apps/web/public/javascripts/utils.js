function load_default_actor_image(ImgElement){
    ImgElement.setAttribute('src', "/public/images/default_actor.png");
}

function load_default_movie_image(ImgElement){
    ImgElement.setAttribute('src', "/public/images/default_movie.png");
}

function filter_table(inputElement, table){
    var filter = inputElement.value.toUpperCase();
    console.log(table);
    var tr = table.getElementsByTagName("tr");
    for (i = 0; i < tr.length; i++) {
        td = tr[i].getElementsByTagName("td")[0];
        if (td) {
            txtValue = td.textContent || td.innerText;
            if (txtValue.toUpperCase().indexOf(filter) > -1) {
                tr[i].style.display = "";
            } else {
                tr[i].style.display = "none";
            }
        }
    }
}

let tableTemplate;

async function sendMovieSearchFilter(){

    if(tableTemplate == null){
        await loadTableTemplate();
    }

    document.getElementById("searchResult").style.display = "none";

    const country = document.getElementById("countrySelect").value;
    const genre = document.getElementById("genreSelect").value;
    const language = document.getElementById("languageSelect").value;
    const theme = document.getElementById("themeSelect").value;
    const date = document.getElementById("dateInput").value;

    let params = {}

    params = {
        ...params,
        params:{
            ...((country === "") ? {} : {country: country}),
            ...((genre === "") ? {} : {genre: genre}),
            ...((language === "") ? {} : {language: language}),
            ...((theme === "") ? {} : {theme: theme}),
            ...((date === "") ? {} : {date: date})
        }
    }

    let res = document.getElementById("searchResult");

    axios.get("/movies/filter", {params : params.params}).then((response) => {
        res.innerHTML = tableTemplate({movies : response.data});
        res.style.display = "block";
    })
}

function loadTableTemplate(){
    axios.get("/movies/filter/table").then((response) => {
        tableTemplate = Handlebars.compile(response.data);
    })
}



async function sendMoviesSearchWord(){

    if(tableTemplate == null){
        await loadTableTemplate();
    }

    let res = document.getElementById("searchResult");

    const partial = document.getElementById("MovieName").value;
    axios.get("/movies/name", {params : {partial : partial, only_data : true}}).then((response) => {
        console.log(response.data);
        res.innerHTML = tableTemplate({movies : response.data});
        res.style.display = "block";
    })

}

window.addEventListener('load', () => {
    const carousel = document.getElementById('MovieCarouselInner');
    const indicators = document.getElementById('MovieCarouselIndicators');
    carousel?.children[0]?.classList.add('active');
    indicators?.children[0]?.classList.add('active');

    ['searchNameForm', 'movieSearchFilterForm'].forEach((id) => {
        document.getElementById(id)?.addEventListener('submit', (event) => event.preventDefault());
    });
});


function displayTopCountries(data) {
    const container = document.getElementById('topCountriesContainer');
    container.innerHTML = '';
    data.forEach(country => {
        const listItem = document.createElement('li');
        listItem.textContent = `${country.name}: ${country.movie_count} movies`;
        container.appendChild(listItem);
    });
}

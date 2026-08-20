package app;

import app.movies.MoviesController;
import app.movies.MoviesService;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AppTests {

    @Test
    void movieListingUsesSafePaginationDefaults() {
        MoviesService service = mock(MoviesService.class);
        when(service.findAll(any(PageRequest.class))).thenReturn(Page.empty());
        MoviesController controller = new MoviesController(service);

        Page<?> result = controller.findAll(0, 20, "Id", "ASC");

        assertEquals(0, result.getTotalElements());
        verify(service).findAll(any(PageRequest.class));
    }

    @Test
    void emptyMovieSearchReturnsAnEmptyResult() {
        MoviesController controller = new MoviesController(mock(MoviesService.class));
        assertEquals(0, controller.getMovieByName("").size());
    }
}

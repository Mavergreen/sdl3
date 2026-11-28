/* SDL2's API, through sdl2-compat, over the product's SDL3 */
#include <SDL.h>
#include <stdio.h>

int main(int argc, char **argv)
{
    SDL_version linked;
    SDL_Window *window;
    SDL_GLContext context;
    (void)argc; (void)argv;
    SDL_GetVersion(&linked);
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO) != 0) {
        fprintf(stderr, "FAIL SDL_Init: %s\n", SDL_GetError());
        return 1;
    }
    window = SDL_CreateWindow("SDL2 Mavericks smoke", 0, 0, 64, 64, SDL_WINDOW_OPENGL | SDL_WINDOW_HIDDEN);
    context = window ? SDL_GL_CreateContext(window) : NULL;
    if (!context) {
        fprintf(stderr, "FAIL OpenGL window/context: %s\n", SDL_GetError());
        return 1;
    }
    printf("PASS sdl2=%d.%d.%d video=%s audio=%s\n", linked.major, linked.minor, linked.patch,
           SDL_GetCurrentVideoDriver(), SDL_GetCurrentAudioDriver());
    SDL_GL_DeleteContext(context);
    SDL_DestroyWindow(window);
    SDL_Quit();
    return 0;
}

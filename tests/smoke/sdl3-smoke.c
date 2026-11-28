#include <SDL3/SDL.h>
#include <stdio.h>

static int fail(const char *step)
{
    fprintf(stderr, "FAIL %s: %s\n", step, SDL_GetError());
    return 1;
}

int main(void)
{
    SDL_Window *window = NULL, *render_window = NULL;
    SDL_GLContext context = NULL;
    SDL_Renderer *renderer = NULL;
    SDL_Surface *icon = NULL;
    SDL_Tray *tray = NULL;
    SDL_AudioDeviceID *audio_devices = NULL;
    SDL_JoystickID *joysticks = NULL;
    int audio_count = 0, joystick_count = 0, result = 1;

    if (!SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_JOYSTICK)) {
        return fail("SDL_Init");
    }
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 2);
    window = SDL_CreateWindow("SDL3 Mavericks smoke", 160, 90,
                              SDL_WINDOW_OPENGL | SDL_WINDOW_HIDDEN);
    context = window ? SDL_GL_CreateContext(window) : NULL;
    if (!context) { fail("OpenGL window/context"); goto done; }

    render_window = SDL_CreateWindow("SDL3 renderer smoke", 64, 64, SDL_WINDOW_HIDDEN);
    renderer = render_window ? SDL_CreateRenderer(render_window, NULL) : NULL;
    if (!renderer || !SDL_SetRenderDrawColor(renderer, 28, 140, 72, 255) ||
        !SDL_RenderClear(renderer) || !SDL_RenderPresent(renderer)) {
        fail("SDL renderer"); goto done;
    }

    audio_devices = SDL_GetAudioPlaybackDevices(&audio_count);
    if (!audio_devices) { fail("CoreAudio enumeration"); goto done; }
    joysticks = SDL_GetJoysticks(&joystick_count);
    if (!joysticks) { fail("joystick enumeration"); goto done; }

    icon = SDL_CreateSurface(16, 16, SDL_PIXELFORMAT_RGBA32);
    if (!icon || !SDL_FillSurfaceRect(icon, NULL,
                                      SDL_MapSurfaceRGBA(icon, 28, 140, 72, 255))) {
        fail("tray icon"); goto done;
    }
    tray = SDL_CreateTray(icon, "SDL3 for Mavericks");
    if (!tray) { fail("SDL_CreateTray"); goto done; }
    SDL_TrayMenu *menu = SDL_CreateTrayMenu(tray);
    if (!menu || !SDL_InsertTrayEntryAt(menu, -1, "SDL3 Mavericks", SDL_TRAYENTRY_BUTTON)) {
        fail("tray menu"); goto done;
    }
    SDL_PumpEvents();
    SDL_Delay(100);
    printf("PASS video=%s audio=%s renderer=%s OpenGL=3.2 tray=yes audio_devices=%d joysticks=%d\n",
           SDL_GetCurrentVideoDriver(), SDL_GetCurrentAudioDriver(),
           SDL_GetRendererName(renderer), audio_count, joystick_count);
    result = 0;

done:
    if (tray) SDL_DestroyTray(tray);
    if (icon) SDL_DestroySurface(icon);
    SDL_free(joysticks);
    SDL_free(audio_devices);
    if (renderer) SDL_DestroyRenderer(renderer);
    if (render_window) SDL_DestroyWindow(render_window);
    if (context) SDL_GL_DestroyContext(context);
    if (window) SDL_DestroyWindow(window);
    SDL_Quit();
    return result;
}

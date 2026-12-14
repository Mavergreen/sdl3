#include <SDL3/SDL.h>
#include <stdio.h>
#include <objc/message.h>
#include <objc/runtime.h>

static int dialog_answer = 0;  // 0 none yet, 1 cancelled, -1 error or a file

static void SDLCALL dialog_done(void *userdata, const char * const *files, int filter)
{
    (void)userdata; (void)filter;
    dialog_answer = (files && !files[0]) ? 1 : -1;
}

// Cancel the open panel attached to the window as a sheet, as a user would.
static int cancel_sheet(SDL_Window *window)
{
    void *win = SDL_GetPointerProperty(SDL_GetWindowProperties(window),
                                       SDL_PROP_WINDOW_COCOA_WINDOW_POINTER, NULL);
    void *(*send)(void *, SEL) = (void *(*)(void *, SEL))objc_msgSend;
    void (*send1)(void *, SEL, void *) = (void (*)(void *, SEL, void *))objc_msgSend;
    void *sheet = win ? send(win, sel_registerName("attachedSheet")) : NULL;
    if (!sheet) return 0;
    send1(sheet, sel_registerName("cancel:"), NULL);
    return 1;
}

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
    SDL_CameraID *cameras = NULL;
    int audio_count = 0, joystick_count = 0, camera_count = 0, result = 1;

    if (!SDL_Init(SDL_INIT_VIDEO | SDL_INIT_AUDIO | SDL_INIT_JOYSTICK | SDL_INIT_CAMERA)) {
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
    if (SDL_strcmp(SDL_GetCurrentCameraDriver() ? SDL_GetCurrentCameraDriver() : "", "coremedia") != 0) {
        fail("CoreMedia camera driver"); goto done;
    }
    cameras = SDL_GetCameras(&camera_count);
    if (!cameras) { fail("camera enumeration"); goto done; }
    // Where there is a camera (a real Mac; the VM has none), take one frame from it
    const char *captured = "none";
    if (camera_count > 0) {
        SDL_Camera *camera = SDL_OpenCamera(cameras[0], NULL);
        if (!camera) { fail("SDL_OpenCamera"); goto done; }
        SDL_Surface *frame = NULL;
        Uint64 ns = 0;
        for (int i = 0; i < 500 && !frame; i++) {
            SDL_PumpEvents();
            if (SDL_GetCameraPermissionState(camera) == SDL_CAMERA_PERMISSION_STATE_DENIED) break;
            frame = SDL_AcquireCameraFrame(camera, &ns);
            if (!frame) SDL_Delay(10);
        }
        if (frame) {
            captured = frame->w > 0 && frame->h > 0 ? "frame" : "empty";
            SDL_ReleaseCameraFrame(camera, frame);
        }
        SDL_CloseCamera(camera);
        if (SDL_strcmp(captured, "frame") != 0) {
            fprintf(stderr, "FAIL camera capture: %s\n", frame ? "an empty frame" : "no frame in 5 s");
            goto done;
        }
    }

    // A real open panel, as a sheet with a filter, cancelled the way a user would
    const SDL_DialogFileFilter filters[] = { { "Images", "png;jpg" } };
    SDL_ShowWindow(render_window);
    SDL_ShowOpenFileDialog(dialog_done, NULL, render_window, filters, 1, NULL, false);
    int cancelled = 0;
    for (int i = 0; i < 300 && !dialog_answer; i++) {
        SDL_PumpEvents();
        SDL_Delay(10);
        if (!cancelled && i >= 20) cancelled = cancel_sheet(render_window);
    }
    if (dialog_answer != 1) {
        fprintf(stderr, "FAIL file dialog: %s\n", cancelled ? "cancelling gave no empty answer" : "no sheet appeared");
        goto done;
    }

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
    // The AppKit methods SDL calls that 10.9 lacks, which Recaulk's providers add when SDL3 loads
    static const struct { const char *cls, *sel; int meta; } methods[] = {
        { "NSTimer", "timerWithTimeInterval:repeats:block:", 1 },
        { "NSStatusItem", "button", 0 },
        { "NSApplication", "enumerateWindowsWithOptions:usingBlock:", 0 },
        { "NSTouch", "type", 0 },
        { "NSApplication", "effectiveAppearance", 0 },
    };
    for (size_t i = 0; i < SDL_arraysize(methods); i++) {
        Class c = objc_getClass(methods[i].cls);
        SEL s = sel_registerName(methods[i].sel);
        if (!c || !(methods[i].meta ? class_getClassMethod(c, s) : class_getInstanceMethod(c, s))) {
            fprintf(stderr, "FAIL %c[%s %s] is missing\n", methods[i].meta ? '+' : '-', methods[i].cls, methods[i].sel);
            goto done;
        }
    }
    printf("PASS video=%s audio=%s renderer=%s OpenGL=3.2 tray=yes dialog=yes camera=%s audio_devices=%d joysticks=%d cameras=%d capture=%s\n",
           SDL_GetCurrentVideoDriver(), SDL_GetCurrentAudioDriver(),
           SDL_GetRendererName(renderer), SDL_GetCurrentCameraDriver(), audio_count, joystick_count, camera_count, captured);
    result = 0;

done:
    if (tray) SDL_DestroyTray(tray);
    if (icon) SDL_DestroySurface(icon);
    SDL_free(cameras);
    SDL_free(joysticks);
    SDL_free(audio_devices);
    if (renderer) SDL_DestroyRenderer(renderer);
    if (render_window) SDL_DestroyWindow(render_window);
    if (context) SDL_GL_DestroyContext(context);
    if (window) SDL_DestroyWindow(window);
    SDL_Quit();
    return result;
}

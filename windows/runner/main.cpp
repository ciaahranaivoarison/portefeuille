#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  // Fenetre au format telephone, centree et toujours entiere dans l'ecran.
  RECT zone = {0, 0, 1280, 720};
  SystemParametersInfo(SPI_GETWORKAREA, 0, &zone, 0);
  const double echelle = GetDpiForSystem() / 96.0;
  const double largeur_zone = (zone.right - zone.left) / echelle;
  const double hauteur_zone = (zone.bottom - zone.top) / echelle;
  const double hauteur_fenetre = std::min(820.0, hauteur_zone - 16.0);
  const double largeur_fenetre =
      std::min(hauteur_fenetre * 0.56, largeur_zone - 16.0);
  Win32Window::Point origin(
      static_cast<unsigned int>(zone.left / echelle +
                                (largeur_zone - largeur_fenetre) / 2.0),
      static_cast<unsigned int>(zone.top / echelle +
                                (hauteur_zone - hauteur_fenetre) / 2.0));
  Win32Window::Size size(static_cast<unsigned int>(largeur_fenetre),
                         static_cast<unsigned int>(hauteur_fenetre));
  if (!window.Create(L"vola", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}

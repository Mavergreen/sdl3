cmake_minimum_required(VERSION 3.25)
set(CMAKE_OSX_DEPLOYMENT_TARGET 10.9 CACHE STRING "")
set(CMAKE_OSX_ARCHITECTURES x86_64 CACHE STRING "")
project(SDL3Updater LANGUAGES OBJC)
find_package(MavericksShipyard REQUIRED)
set(MAVERICKS_REQUIRE_APPLECLANG OFF)
include(Mavericks)
include(MavericksSparkle)
if(NOT PKG_VERSION MATCHES "-mavericks\\.[0-9]+$")
  message(FATAL_ERROR "PKG_VERSION must be the pkg's <upstream>-mavericks.N (got '${PKG_VERSION}'); build/build-updater.sh passes it")
endif()
mavericks_add_updater_app(
  PRODUCT sdl3
  PRODUCT_NAME "SDL3 for Mavericks"
  ALLOW_GENERIC
  VERSION "${PKG_VERSION}"
  CONFIRM_TITLE "SDL3 for Mavericks updated"
  CONFIRM_BODY "SDL3 was updated. Programs that use it get the new version the next time they start.")

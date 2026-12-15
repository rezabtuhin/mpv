cmake_minimum_required(VERSION 3.21)

project(mpv-desktop VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

find_package(Qt6 REQUIRED COMPONENTS
    Core
    Gui
    Qml
    Quick
    QuickControls2
    QuickDialogs2
    QuickShapes
    OpenGL
    Sql
    Concurrent
    Network
)

find_package(OpenGL REQUIRED)
find_package(PkgConfig QUIET)
if(UNIX AND NOT APPLE)
    find_package(Qt6 QUIET COMPONENTS DBus)
    find_package(KF6WindowSystem QUIET)
endif()

# Locate libmpv: prefer a local build from the parent mpv repo, then pkg-config, then system library.
set(MPV_REPO_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/..")
set(MPV_INCLUDE_DIR "")
set(MPV_LIBRARY "")

foreach(_candidate_build
    "${MPV_REPO_ROOT}/build"
    "${MPV_REPO_ROOT}/builddir"
)
    if(EXISTS "${_candidate_build}/libmpv.so")
        set(MPV_LIBRARY "${_candidate_build}/libmpv.so")
        set(MPV_INCLUDE_DIR "${MPV_REPO_ROOT}/include")
        break()
    endif()
endforeach()

if(NOT MPV_LIBRARY AND PkgConfig_FOUND)
    pkg_check_modules(PKG_MPV QUIET mpv)
    if(PKG_MPV_FOUND)
        set(MPV_LIBRARY "${PKG_MPV_LINK_LIBRARIES}")
        set(MPV_INCLUDE_DIR "${PKG_MPV_INCLUDE_DIRS}")
    endif()
endif()

if(NOT MPV_LIBRARY)
    find_library(MPV_LIBRARY NAMES mpv)
    if(NOT MPV_LIBRARY)
        find_file(MPV_SHARED_LIB
            NAMES libmpv.so.2 libmpv.so
            PATHS /usr/lib64 /lib64 /usr/lib /usr/lib/x86_64-linux-gnu /usr/local/lib
        )
        if(MPV_SHARED_LIB)
            set(MPV_LIBRARY "${MPV_SHARED_LIB}")
        endif()
    endif()
    set(MPV_INCLUDE_DIR "${MPV_REPO_ROOT}/include")
endif()

if(NOT MPV_LIBRARY)
    message(FATAL_ERROR "Could not find libmpv (expected local build or system libmpv.so.2)")
endif()

message(STATUS "Using libmpv library: ${MPV_LIBRARY}")
message(STATUS "Using mpv headers:    ${MPV_INCLUDE_DIR}")

qt_standard_project_setup(REQUIRES 6.5)
if(COMMAND qt_policy)
    qt_policy(SET QTP0004 NEW)
endif()

qt_add_executable(mpv-desktop
    src/main.cpp
    src/MpvController.h
    src/MpvController.cpp
    src/MpvVideoItem.h
    src/MpvVideoItem.cpp
    src/HeroVideoPlayer.h
    src/HeroVideoPlayer.cpp
    src/SeekPreviewItem.h
    src/SeekPreviewItem.cpp
    src/AudioWaveformItem.h
    src/AudioWaveformItem.cpp
    src/LyricsManager.h
    src/LyricsManager.cpp
    src/MediaLibrary.h
    src/MediaLibrary.cpp
    src/MediaProperties.cpp
    src/MediaVisualsManager.h
    src/MediaVisualsManager.cpp
    src/ThumbnailProvider.h
    src/ThumbnailProvider.cpp
    src/AppSettings.h
    src/AppSettings.cpp
    src/FileBrowser.h
    src/FileBrowser.cpp
    src/ScreenInhibitor.h
    src/ScreenInhibitor.cpp
    src/ScreenshotManager.h
    src/ScreenshotManager.cpp
    src/WindowHelper.h
)

set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(mpv-desktop
    URI MpvDesktop
    VERSION 1.0
    QML_FILES
        qml/Theme.qml
        qml/Main.qml
        qml/components/IconGlyph.qml
        qml/components/CustomTitleBar.qml
        qml/components/CommandPalette.qml
        qml/components/Sidebar.qml
        qml/components/MiniPlayer.qml
        qml/components/MediaCard.qml
        qml/components/HeroSlideshow.qml
        qml/components/AudioTheaterView.qml
        qml/components/LyricsPanel.qml
        qml/components/PlayerHud.qml
        qml/components/PlayerPopover.qml
        qml/components/OpenUrlDialog.qml
        qml/components/FileBrowserModal.qml
        qml/components/ColorPickerModal.qml
        qml/components/PropertiesModal.qml
        qml/components/ScreenshotModal.qml
        qml/components/SettingsModal.qml
        qml/components/MediaContextMenu.qml
        qml/components/ViewModeSwitcher.qml
        qml/components/SegmentedTabs.qml
        qml/components/SmoothScrollView.qml
        qml/views/HomeView.qml
        qml/views/VideosView.qml
        qml/views/MusicView.qml
        qml/views/NetworkView.qml
        qml/views/QueueView.qml
        qml/views/PlaylistsView.qml
    RESOURCES
        assets/app-icon.png
        assets/app-icon-tight.png
)

target_include_directories(mpv-desktop PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}/src"
    "${MPV_INCLUDE_DIR}"
)

target_link_libraries(mpv-desktop PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::QuickDialogs2
    Qt6::QuickShapes
    Qt6::OpenGL
    Qt6::Sql
    Qt6::Concurrent
    Qt6::Network
    OpenGL::GL
    ${MPV_LIBRARY}
)

if(UNIX AND NOT APPLE AND Qt6DBus_FOUND)
    target_sources(mpv-desktop PRIVATE
        src/MprisController.h
        src/MprisController.cpp
    )
    target_link_libraries(mpv-desktop PRIVATE Qt6::DBus)
    target_compile_definitions(mpv-desktop PRIVATE MPV_HAS_MPRIS=1 MPV_HAS_DBUS_INHIBIT=1)
endif()

if(UNIX AND NOT APPLE AND KF6WindowSystem_FOUND)
    target_link_libraries(mpv-desktop PRIVATE KF6::WindowSystem)
    target_compile_definitions(mpv-desktop PRIVATE MPV_HAS_KWINDOWEFFECTS=1)
    message(STATUS "Enabling native KDE KWin glass backdrop blur via KF6::WindowSystem")
endif()

# Default self-hosted Cloudflare Worker lyrics proxy URL baked into builds
# (can still be overridden at runtime in Settings -> Lyrics sources, or at configure time via -DRAYHUM_LYRICS_PROXY_URL=...)
set(RAYHUM_LYRICS_PROXY_URL "https://rayhum-lyrics.telosneural.workers.dev/v2/lyrics" CACHE STRING "Default Rayhum lyrics proxy worker URL")

# Optional native display interop headers for zero-copy VAAPI/DMA-BUF hwdec on Wayland/X11
target_compile_definitions(mpv-desktop PRIVATE
    MPV_DESKTOP_VERSION="${PROJECT_VERSION}"
    RAYHUM_DEFAULT_LYRICS_PROXY_URL="${RAYHUM_LYRICS_PROXY_URL}"
)

if(UNIX AND NOT APPLE)
    set_target_properties(mpv-desktop PROPERTIES
        INSTALL_RPATH "$ORIGIN/../lib"
    )
endif()

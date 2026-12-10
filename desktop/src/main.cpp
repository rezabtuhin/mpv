#include <QCommandLineParser>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QUrl>
#include <clocale>

#include "AppSettings.h"
#include "MediaLibrary.h"
#include "MpvController.h"
#include "ThumbnailProvider.h"
#include "WindowHelper.h"

int main(int argc, char *argv[])
{
    // libmpv Render API integrates cleanly with Qt Quick via the OpenGL scene graph backend.
    QQuickWindow::setGraphicsApi(QSGRendererInterface::OpenGL);
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("mpv-desktop"));
    app.setApplicationName(QStringLiteral("mpv"));
    app.setApplicationVersion(QStringLiteral(MPV_DESKTOP_VERSION));
    app.setDesktopFileName(QStringLiteral("mpv-desktop"));
    app.setWindowIcon(QIcon(QStringLiteral(":/qt/qml/MpvDesktop/assets/app-icon.png")));

    // Mandatory for libmpv: Qt sets locale from environment, but libmpv requires C numeric locale.
    std::setlocale(LC_NUMERIC, "C");

    QCommandLineParser parser;
    parser.setApplicationDescription(QStringLiteral("Modern desktop media player powered by libmpv"));
    parser.addHelpOption();
    parser.addVersionOption();
    parser.addPositionalArgument(QStringLiteral("media"), QStringLiteral("Media file(s) or URL(s) to play"), QStringLiteral("[media...]"));
    parser.process(app);

    AppSettings settings;
    MpvController mpv;
    MediaLibrary library;
    WindowHelper windowHelper;

    mpv.applyEngineSettings(settings.toVariantMap());

    QObject::connect(&settings, &AppSettings::settingsChanged, &mpv, [&]() {
        mpv.applyEngineSettings(settings.toVariantMap());
    });

    QObject::connect(&mpv, &MpvController::playbackProgress,
                     &library, &MediaLibrary::recordProgress);

    QQmlApplicationEngine engine;
    engine.addImageProvider(QStringLiteral("thumb"), new ThumbnailProvider(ThumbnailProvider::CardThumb));
    engine.addImageProvider(QStringLiteral("preview"), new ThumbnailProvider(ThumbnailProvider::SeekPreview));

    engine.rootContext()->setContextProperty(QStringLiteral("mpv"), &mpv);
    engine.rootContext()->setContextProperty(QStringLiteral("mediaLib"), &library);
    engine.rootContext()->setContextProperty(QStringLiteral("appSettings"), &settings);
    engine.rootContext()->setContextProperty(QStringLiteral("windowHelper"), &windowHelper);

    const QStringList cliFiles = parser.positionalArguments();
    QStringList resolvedInputs;
    for (const QString &arg : cliFiles) {
        if (arg.contains(QStringLiteral("://"))) {
            resolvedInputs.append(arg);
        } else {
            resolvedInputs.append(QFileInfo(arg).absoluteFilePath());
        }
    }
    engine.rootContext()->setContextProperty(QStringLiteral("startupFiles"), resolvedInputs);

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, []() { QCoreApplication::exit(EXIT_FAILURE); },
                     Qt::QueuedConnection);

    engine.loadFromModule(QStringLiteral("MpvDesktop"), QStringLiteral("Main"));

    if (!engine.rootObjects().isEmpty()) {
        if (auto *win = qobject_cast<QQuickWindow *>(engine.rootObjects().first())) {
            windowHelper.attachWindow(win, &mpv);
        }
    }

    return app.exec();
}

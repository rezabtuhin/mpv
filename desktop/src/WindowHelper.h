#pragma once

#include <QEvent>
#include <QKeyEvent>
#include <QObject>
#include <QQuickItem>
#include <QQuickWindow>
#include <QWindow>

#include "MpvController.h"

class WindowHelper : public QObject {
    Q_OBJECT

public:
    explicit WindowHelper(QObject *parent = nullptr)
        : QObject(parent)
    {
    }

    void attachWindow(QQuickWindow *win, MpvController *mpv)
    {
        m_window = win;
        m_mpv = mpv;
        if (m_window) {
            m_window->installEventFilter(this);
        }
    }

    Q_INVOKABLE bool isFullscreen(QWindow *win) const
    {
        return win && (win->windowStates() & Qt::WindowFullScreen);
    }

    Q_INVOKABLE bool isMaximized(QWindow *win) const
    {
        return win && (win->windowStates() & Qt::WindowMaximized);
    }

    Q_INVOKABLE void enterFullscreen(QWindow *win)
    {
        if (!win) return;
        // Preserve Qt::WindowMaximized bit so Wayland/X11 compositors natively
        // restore maximized state (or exact floating geometry) on exit.
        win->setWindowStates(win->windowStates() | Qt::WindowFullScreen);
    }

    Q_INVOKABLE void exitFullscreen(QWindow *win)
    {
        if (!win) return;
        win->setWindowStates(win->windowStates() & ~Qt::WindowFullScreen);
    }

    Q_INVOKABLE void toggleFullscreen(QWindow *win)
    {
        if (!win) return;
        if (win->windowStates() & Qt::WindowFullScreen) {
            exitFullscreen(win);
        } else {
            enterFullscreen(win);
        }
    }

    Q_INVOKABLE void toggleMaximize(QWindow *win)
    {
        if (!win || (win->windowStates() & Qt::WindowFullScreen)) return;
        if (win->windowStates() & Qt::WindowMaximized) {
            win->setWindowStates(win->windowStates() & ~Qt::WindowMaximized);
        } else {
            win->setWindowStates(win->windowStates() | Qt::WindowMaximized);
        }
    }

    Q_INVOKABLE void clearTextFocus()
    {
        if (!m_window) return;
        if (QQuickItem *focused = m_window->activeFocusItem()) {
            if (focused->inherits("QQuickTextInput") || focused->inherits("QQuickTextEdit")) {
                focused->setFocus(false);
            }
        }
    }

signals:
    void wakeHudRequested();
    void toggleFullscreenRequested();
    void escapeRequested();
    void openFileRequested();
    void openUrlRequested();
    void openTracksDrawerRequested();
    void openCommandPaletteRequested(const QString &initialText);

protected:
    bool eventFilter(QObject *watched, QEvent *event) override
    {
        if (watched != m_window || event->type() != QEvent::KeyPress || !m_mpv) {
            return QObject::eventFilter(watched, event);
        }

        auto *ke = static_cast<QKeyEvent *>(event);
        const int key = ke->key();
        const Qt::KeyboardModifiers mods = ke->modifiers();

        // Command Palette shortcuts (Ctrl+K, Ctrl+P, Ctrl+Shift+P) work from anywhere
        if (mods == Qt::ControlModifier && (key == Qt::Key_K || key == Qt::Key_P)) {
            emit openCommandPaletteRequested(QString());
            return true;
        }
        if (mods == (Qt::ControlModifier | Qt::ShiftModifier) && key == Qt::Key_P) {
            emit openCommandPaletteRequested(QStringLiteral(">"));
            return true;
        }

        // Check if a visible text input currently owns keyboard focus
        QQuickItem *focused = m_window->activeFocusItem();
        const bool typingInText = focused && focused->isVisible()
            && (focused->inherits("QQuickTextInput") || focused->inherits("QQuickTextEdit"));

        if (typingInText) {
            if (key == Qt::Key_Escape) {
                if (m_window->property("modalDialogOpen").toBool()) {
                    return false;
                }
                focused->setFocus(false);
                return false;
            }
            return false;
        }

        // Global app shortcuts (work regardless of whether media is loaded)
        if (mods == Qt::ControlModifier) {
            if (key == Qt::Key_O) {
                emit openFileRequested();
                return true;
            }
            if (key == Qt::Key_U) {
                emit openUrlRequested();
                return true;
            }
        }

        if (key == Qt::Key_Escape) {
            // Let open modal popups handle Escape first if any popup is active
            if (m_window->property("modalDialogOpen").toBool()) {
                return false;
            }
            emit escapeRequested();
            return true;
        }

        if (key == Qt::Key_F11 || (key == Qt::Key_Return && (mods & Qt::AltModifier))) {
            emit toggleFullscreenRequested();
            return true;
        }

        if (!m_mpv->hasMedia()) {
            return QObject::eventFilter(watched, event);
        }

        const bool noCtrlAlt = !(mods & (Qt::ControlModifier | Qt::AltModifier | Qt::MetaModifier));
        const bool shift = (mods & Qt::ShiftModifier) != 0;
        const bool ctrl = (mods & Qt::ControlModifier) != 0;

        switch (key) {
        // Play / Pause
        case Qt::Key_Space:
        case Qt::Key_K:
        case Qt::Key_MediaTogglePlayPause:
            if (noCtrlAlt) {
                m_mpv->togglePause();
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_MediaPlay:
            m_mpv->setPaused(false);
            emit wakeHudRequested();
            return true;
        case Qt::Key_MediaPause:
            m_mpv->setPaused(true);
            emit wakeHudRequested();
            return true;
        case Qt::Key_MediaStop:
            m_mpv->stop();
            return true;

        // Fullscreen
        case Qt::Key_F:
            if (noCtrlAlt && !shift) {
                emit toggleFullscreenRequested();
                return true;
            }
            if (noCtrlAlt && shift) {
                m_mpv->setSubScale(m_mpv->subScale() - 0.1);
                emit wakeHudRequested();
                return true;
            }
            break;

        // Seeking
        case Qt::Key_Left:
            if (ctrl) m_mpv->seekRelative(-30);
            else if (shift) m_mpv->seekRelative(-1);
            else m_mpv->seekRelative(-5);
            emit wakeHudRequested();
            return true;
        case Qt::Key_Right:
            if (ctrl) m_mpv->seekRelative(30);
            else if (shift) m_mpv->seekRelative(1);
            else m_mpv->seekRelative(5);
            emit wakeHudRequested();
            return true;
        case Qt::Key_J:
            if (noCtrlAlt) {
                m_mpv->seekRelative(-10);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_L:
            if (noCtrlAlt) {
                m_mpv->seekRelative(10);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_Home:
            if (noCtrlAlt) {
                m_mpv->seekAbsolute(0.0);
                emit wakeHudRequested();
                return true;
            }
            break;

        // Volume & Mute
        case Qt::Key_Up:
        case Qt::Key_0:
        case Qt::Key_VolumeUp:
            if (noCtrlAlt) {
                m_mpv->adjustVolume(5);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_Down:
        case Qt::Key_9:
        case Qt::Key_VolumeDown:
            if (noCtrlAlt) {
                m_mpv->adjustVolume(-5);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_M:
        case Qt::Key_VolumeMute:
            if (noCtrlAlt) {
                m_mpv->toggleMute();
                emit wakeHudRequested();
                return true;
            }
            break;

        // Chapters & Playlist navigation
        case Qt::Key_PageUp:
            if (noCtrlAlt) {
                m_mpv->nextChapter();
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_PageDown:
            if (noCtrlAlt) {
                m_mpv->prevChapter();
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_N:
        case Qt::Key_Greater:
        case Qt::Key_MediaNext:
            if (noCtrlAlt) {
                m_mpv->next();
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_P:
        case Qt::Key_Less:
        case Qt::Key_MediaPrevious:
            if (noCtrlAlt) {
                m_mpv->previous();
                emit wakeHudRequested();
                return true;
            }
            break;

        // Playback speed
        case Qt::Key_BracketLeft:
            if (noCtrlAlt) {
                m_mpv->setSpeed(m_mpv->speed() - 0.1);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_BracketRight:
            if (noCtrlAlt) {
                m_mpv->setSpeed(m_mpv->speed() + 0.1);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_BraceLeft:
            if (noCtrlAlt) {
                m_mpv->setSpeed(m_mpv->speed() * 0.5);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_BraceRight:
            if (noCtrlAlt) {
                m_mpv->setSpeed(m_mpv->speed() * 2.0);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_Backspace:
            if (noCtrlAlt) {
                m_mpv->setSpeed(1.0);
                emit wakeHudRequested();
                return true;
            }
            break;

        // Frame stepping
        case Qt::Key_Period:
            if (noCtrlAlt && !shift) {
                m_mpv->frameStep();
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_Comma:
            if (noCtrlAlt && !shift) {
                m_mpv->frameBackStep();
                emit wakeHudRequested();
                return true;
            }
            break;

        // Subtitles
        case Qt::Key_V:
            if (noCtrlAlt) {
                m_mpv->setSubVisible(!m_mpv->subVisible());
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_Z:
            if (noCtrlAlt) {
                m_mpv->setSubDelay(m_mpv->subDelay() - 0.1);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_X:
            if (noCtrlAlt) {
                m_mpv->setSubDelay(m_mpv->subDelay() + 0.1);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_G:
            if (noCtrlAlt && shift) {
                m_mpv->setSubScale(m_mpv->subScale() + 0.1);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_C:
            if (noCtrlAlt && !shift) {
                emit openTracksDrawerRequested();
                return true;
            }
            break;

        // Video & Screenshots
        case Qt::Key_S:
            if (noCtrlAlt) {
                m_mpv->takeScreenshot(!shift);
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_A:
            if (noCtrlAlt) {
                m_mpv->toggleAbLoop();
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_D:
            if (noCtrlAlt) {
                m_mpv->setDeinterlace(!m_mpv->deinterlace());
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_B:
            if (noCtrlAlt) {
                m_mpv->setDeband(!m_mpv->deband());
                emit wakeHudRequested();
                return true;
            }
            break;
        case Qt::Key_R:
            if (noCtrlAlt) {
                m_mpv->rotateClockwise();
                emit wakeHudRequested();
                return true;
            }
            break;
        default:
            break;
        }

        return QObject::eventFilter(watched, event);
    }

private:
    QQuickWindow *m_window = nullptr;
    MpvController *m_mpv = nullptr;
};

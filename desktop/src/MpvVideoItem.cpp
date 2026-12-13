#include "MpvVideoItem.h"
#include "MpvController.h"

#include <QGuiApplication>
#include <QOpenGLContext>
#include <QOpenGLFramebufferObject>
#include <QOpenGLFramebufferObjectFormat>
#include <QQuickWindow>
#include <QtGui/qguiapplication_platform.h>

#include <mpv/render_gl.h>

namespace {
void *getProcAddress(void * /*ctx*/, const char *name)
{
    QOpenGLContext *glctx = QOpenGLContext::currentContext();
    if (!glctx) return nullptr;
    return reinterpret_cast<void *>(glctx->getProcAddress(QByteArray(name)));
}

class MpvRenderer : public QQuickFramebufferObject::Renderer {
public:
    explicit MpvRenderer(MpvVideoItem *item)
        : m_item(item)
    {
    }

    ~MpvRenderer() override
    {
        if (m_renderCtx) {
            mpv_render_context_set_update_callback(m_renderCtx, nullptr, nullptr);
            mpv_render_context_free(m_renderCtx);
            m_renderCtx = nullptr;
        }
    }

    QOpenGLFramebufferObject *createFramebufferObject(const QSize &size) override
    {
        if (!m_renderCtx && m_mpv) {
            initRenderContext();
        }
        QOpenGLFramebufferObjectFormat format;
        format.setAttachment(QOpenGLFramebufferObject::NoAttachment);
        return new QOpenGLFramebufferObject(size, format);
    }

    void synchronize(QQuickFramebufferObject *item) override
    {
        auto *videoItem = static_cast<MpvVideoItem *>(item);
        m_window = videoItem->window();
        if (!m_mpv && videoItem->controller()) {
            m_mpv = videoItem->controller()->handle();
        }
        if (!m_renderCtx && m_mpv) {
            initRenderContext();
        }
    }

    void render() override
    {
        if (!m_renderCtx || !m_window) return;

        auto *fbo = framebufferObject();
        if (!fbo) return;

        mpv_render_context_update(m_renderCtx);

        m_window->beginExternalCommands();

        mpv_opengl_fbo mpfbo{
            static_cast<int>(fbo->handle()),
            fbo->width(),
            fbo->height(),
            0
        };
        int flipY = 0;
        int blockForTargetTime = 0;

        mpv_render_param params[] = {
            {MPV_RENDER_PARAM_OPENGL_FBO, &mpfbo},
            {MPV_RENDER_PARAM_FLIP_Y, &flipY},
            {MPV_RENDER_PARAM_BLOCK_FOR_TARGET_TIME, &blockForTargetTime},
            {MPV_RENDER_PARAM_INVALID, nullptr}
        };

        mpv_render_context_render(m_renderCtx, params);

        m_window->endExternalCommands();
    }

private:
    static void onMpvRenderUpdate(void *ctx)
    {
        auto *item = static_cast<MpvVideoItem *>(ctx);
        item->requestRenderUpdate();
    }

    void initRenderContext()
    {
        if (!m_mpv || m_renderCtx) return;

        mpv_opengl_init_params glParams{
            &getProcAddress,
            nullptr
        };

        QVector<mpv_render_param> params;
        params.append({MPV_RENDER_PARAM_API_TYPE, const_cast<char *>(MPV_RENDER_API_TYPE_OPENGL)});
        params.append({MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, &glParams});

#if QT_CONFIG(wayland)
        if (auto *wlApp = qGuiApp->nativeInterface<QNativeInterface::QWaylandApplication>()) {
            if (auto *display = wlApp->display()) {
                params.append({MPV_RENDER_PARAM_WL_DISPLAY, display});
            }
        }
#endif
#if QT_CONFIG(xcb)
        if (auto *x11App = qGuiApp->nativeInterface<QNativeInterface::QX11Application>()) {
            if (auto *display = x11App->display()) {
                params.append({MPV_RENDER_PARAM_X11_DISPLAY, display});
            }
        }
#endif
        params.append({MPV_RENDER_PARAM_INVALID, nullptr});

        if (mpv_render_context_create(&m_renderCtx, m_mpv, params.data()) < 0) {
            qWarning("MpvVideoItem: Failed to create libmpv OpenGL render context");
            m_renderCtx = nullptr;
            return;
        }

        mpv_render_context_set_update_callback(m_renderCtx, &MpvRenderer::onMpvRenderUpdate, m_item);
        QMetaObject::invokeMethod(m_item, &MpvVideoItem::markRenderReady, Qt::QueuedConnection);
    }

    MpvVideoItem *m_item = nullptr;
    QQuickWindow *m_window = nullptr;
    mpv_handle *m_mpv = nullptr;
    mpv_render_context *m_renderCtx = nullptr;
};
} // namespace

MpvVideoItem::MpvVideoItem(QQuickItem *parent)
    : QQuickFramebufferObject(parent)
{
    connect(this, &MpvVideoItem::renderUpdateRequested,
            this, &MpvVideoItem::doUpdate,
            Qt::QueuedConnection);
}

void MpvVideoItem::setController(MpvController *controller)
{
    if (m_controller == controller) return;
    m_controller = controller;
    emit controllerChanged();
    update();
}

QQuickFramebufferObject::Renderer *MpvVideoItem::createRenderer() const
{
    return new MpvRenderer(const_cast<MpvVideoItem *>(this));
}

void MpvVideoItem::markRenderReady()
{
    if (!m_renderReady) {
        m_renderReady = true;
        emit renderReadyChanged();
    }
}

void MpvVideoItem::requestRenderUpdate()
{
    if (!m_updatePending.exchange(true, std::memory_order_acq_rel)) {
        emit renderUpdateRequested();
    }
}

void MpvVideoItem::doUpdate()
{
    m_updatePending.store(false, std::memory_order_release);
    update();
}

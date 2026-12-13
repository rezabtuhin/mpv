#pragma once

#include <QQuickFramebufferObject>
#include <atomic>

class MpvController;

class MpvVideoItem : public QQuickFramebufferObject {
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(MpvController *controller READ controller WRITE setController NOTIFY controllerChanged)
    Q_PROPERTY(bool renderReady READ renderReady NOTIFY renderReadyChanged)

public:
    explicit MpvVideoItem(QQuickItem *parent = nullptr);
    ~MpvVideoItem() override = default;

    MpvController *controller() const { return m_controller; }
    void setController(MpvController *controller);
    bool renderReady() const { return m_renderReady; }

    Renderer *createRenderer() const override;
    void markRenderReady();
    void requestRenderUpdate();

signals:
    void controllerChanged();
    void renderReadyChanged();
    void renderUpdateRequested();

private slots:
    void doUpdate();

private:
    MpvController *m_controller = nullptr;
    bool m_renderReady = false;
    std::atomic<bool> m_updatePending{false};
};

#pragma once

#include <QQuickAsyncImageProvider>
#include <QThreadPool>

class ThumbnailProvider : public QQuickAsyncImageProvider {
public:
    enum Mode {
        CardThumb,
        SeekPreview
    };

    explicit ThumbnailProvider(Mode mode = CardThumb);
    ~ThumbnailProvider() override;

    QQuickImageResponse *requestImageResponse(const QString &id, const QSize &requestedSize) override;

private:
    Mode m_mode;
    QThreadPool m_pool;
};

#include "MpvController.h"

#include <QDir>
#include <QFileInfo>
#include <QMetaObject>
#include <QStandardPaths>
#include <QUrl>
#include <QtMath>
#include <cstring>

namespace {
enum PropId : uint64_t {
    PROP_PAUSE = 1,
    PROP_IDLE_ACTIVE,
    PROP_TIME_POS,
    PROP_DURATION,
    PROP_VOLUME,
    PROP_MUTE,
    PROP_SPEED,
    PROP_MEDIA_TITLE,
    PROP_FILENAME,
    PROP_PATH,
    PROP_TRACK_LIST,
    PROP_CHAPTER_LIST,
    PROP_CHAPTER,
    PROP_PLAYLIST,
    PROP_PLAYLIST_POS,
    PROP_LOOP_FILE,
    PROP_LOOP_PLAYLIST,
    PROP_AB_LOOP_A,
    PROP_AB_LOOP_B,
    PROP_SUB_DELAY,
    PROP_AUDIO_DELAY,
    PROP_SUB_SCALE,
    PROP_SUB_VISIBILITY,
    PROP_DEBAND,
    PROP_DEINTERLACE,
    PROP_VIDEO_ROTATE,
    PROP_VIDEO_ZOOM,
    PROP_ASPECT_OVERRIDE,
    PROP_HWDEC_CURRENT,
    PROP_VIDEO_CODEC,
    PROP_WIDTH,
    PROP_HEIGHT,
    PROP_CONTAINER_FPS,
    PROP_AUDIO_CODEC,
    PROP_PAUSED_FOR_CACHE,
    PROP_CACHE_BUFFERING,
    PROP_METADATA,
    PROP_VID,
    PROP_AID,
    PROP_SID,
    PROP_SECONDARY_SID
};

QString normalizeMediaPath(const QString &input) {
    if (input.startsWith(QStringLiteral("file://"))) {
        return QUrl(input).toLocalFile();
    }
    return input;
}
} // namespace

MpvController::MpvController(QObject *parent)
    : QObject(parent)
{
    m_mpv = mpv_create();
    if (!m_mpv) {
        qFatal("Failed to create libmpv instance");
    }

    mpv_set_option_string(m_mpv, "terminal", "no");
    mpv_set_option_string(m_mpv, "msg-level", "all=warn");
    mpv_set_option_string(m_mpv, "vo", "libmpv");
    mpv_set_option_string(m_mpv, "idle", "yes");
    mpv_set_option_string(m_mpv, "keep-open", "yes");
    mpv_set_option_string(m_mpv, "osc", "no");
    mpv_set_option_string(m_mpv, "osd-level", "0");
    mpv_set_option_string(m_mpv, "hwdec", "auto-safe");
    mpv_set_option_string(m_mpv, "ytdl", "yes");
    mpv_set_option_string(m_mpv, "audio-pitch-correction", "yes");
    mpv_set_option_string(m_mpv, "audio-fallback-to-null", "yes");
    mpv_set_option_string(m_mpv, "sub-auto", "fuzzy");
    mpv_set_option_string(m_mpv, "volume-max", "150");
    mpv_set_option_string(m_mpv, "cache", "yes");
    mpv_set_option_string(m_mpv, "demuxer-max-bytes", "150MiB");
    mpv_set_option_string(m_mpv, "demuxer-max-back-bytes", "50MiB");

    const QString picDir = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
    if (!picDir.isEmpty()) {
        const QString shotDir = QDir(picDir).filePath(QStringLiteral("mpv-screenshots"));
        QDir().mkpath(shotDir);
        mpv_set_option_string(m_mpv, "screenshot-dir", shotDir.toUtf8().constData());
    }

    if (mpv_initialize(m_mpv) < 0) {
        qFatal("Failed to initialize libmpv");
    }

    if (char *ver = mpv_get_property_string(m_mpv, "mpv-version")) {
        m_mpvVersion = QString::fromUtf8(ver);
        mpv_free(ver);
    }

    mpv_observe_property(m_mpv, PROP_PAUSE, "pause", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, PROP_IDLE_ACTIVE, "idle-active", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, PROP_TIME_POS, "time-pos", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_DURATION, "duration", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_VOLUME, "volume", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_MUTE, "mute", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, PROP_SPEED, "speed", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_MEDIA_TITLE, "media-title", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_FILENAME, "filename", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_PATH, "path", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_TRACK_LIST, "track-list", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, PROP_CHAPTER_LIST, "chapter-list", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, PROP_CHAPTER, "chapter", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_PLAYLIST, "playlist", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, PROP_PLAYLIST_POS, "playlist-pos", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_LOOP_FILE, "loop-file", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_LOOP_PLAYLIST, "loop-playlist", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_AB_LOOP_A, "ab-loop-a", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_AB_LOOP_B, "ab-loop-b", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_SUB_DELAY, "sub-delay", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_AUDIO_DELAY, "audio-delay", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_SUB_SCALE, "sub-scale", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_SUB_VISIBILITY, "sub-visibility", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, PROP_DEBAND, "deband", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, PROP_DEINTERLACE, "deinterlace", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, PROP_VIDEO_ROTATE, "video-rotate", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_VIDEO_ZOOM, "video-zoom", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_ASPECT_OVERRIDE, "video-aspect-override", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_HWDEC_CURRENT, "hwdec-current", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_VIDEO_CODEC, "video-codec", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_WIDTH, "width", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_HEIGHT, "height", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_CONTAINER_FPS, "container-fps", MPV_FORMAT_DOUBLE);
    mpv_observe_property(m_mpv, PROP_AUDIO_CODEC, "audio-codec-name", MPV_FORMAT_STRING);
    mpv_observe_property(m_mpv, PROP_PAUSED_FOR_CACHE, "paused-for-cache", MPV_FORMAT_FLAG);
    mpv_observe_property(m_mpv, PROP_CACHE_BUFFERING, "cache-buffering-state", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_METADATA, "metadata", MPV_FORMAT_NODE);
    mpv_observe_property(m_mpv, PROP_VID, "vid", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_AID, "aid", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_SID, "sid", MPV_FORMAT_INT64);
    mpv_observe_property(m_mpv, PROP_SECONDARY_SID, "secondary-sid", MPV_FORMAT_INT64);

    connect(this, &MpvController::mpvEventsPending,
            this, &MpvController::processMpvEvents,
            Qt::QueuedConnection);

    mpv_set_wakeup_callback(m_mpv, &MpvController::onMpvWakeup, this);
    m_progressTimer.start();
}

MpvController::~MpvController()
{
    emitProgressNow();
    if (m_mpv) {
        mpv_set_wakeup_callback(m_mpv, nullptr, nullptr);
        mpv_terminate_destroy(m_mpv);
        m_mpv = nullptr;
    }
}

void MpvController::onMpvWakeup(void *ctx)
{
    auto *self = static_cast<MpvController *>(ctx);
    emit self->mpvEventsPending();
}

void MpvController::processMpvEvents()
{
    while (m_mpv) {
        mpv_event *ev = mpv_wait_event(m_mpv, 0);
        if (!ev || ev->event_id == MPV_EVENT_NONE) {
            break;
        }
        switch (ev->event_id) {
        case MPV_EVENT_PROPERTY_CHANGE:
            handlePropertyChange(ev->reply_userdata, static_cast<mpv_event_property *>(ev->data));
            break;
        case MPV_EVENT_START_FILE:
            emit fileStarted(m_currentPath);
            break;
        case MPV_EVENT_FILE_LOADED:
            emit hasMediaChanged();
            emitProgressNow();
            break;
        case MPV_EVENT_END_FILE:
            emitProgressNow();
            break;
        default:
            break;
        }
    }
}

void MpvController::handlePropertyChange(uint64_t propId, mpv_event_property *prop)
{
    if (!prop) return;

    switch (propId) {
    case PROP_PAUSE:
        if (prop->format == MPV_FORMAT_FLAG) {
            bool val = *static_cast<int *>(prop->data) != 0;
            if (m_paused != val) {
                m_paused = val;
                emit pausedChanged();
                if (m_paused) emitProgressNow();
            }
        }
        break;
    case PROP_IDLE_ACTIVE:
        if (prop->format == MPV_FORMAT_FLAG) {
            bool val = *static_cast<int *>(prop->data) != 0;
            if (m_idleActive != val) {
                m_idleActive = val;
                emit idleActiveChanged();
                emit hasMediaChanged();
            }
        }
        break;
    case PROP_TIME_POS:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            double val = *static_cast<double *>(prop->data);
            if (!qFuzzyCompare(m_position, val)) {
                m_position = val;
                emit positionChanged();
                if (m_progressTimer.elapsed() >= 3000) {
                    emitProgressNow();
                }
            }
        } else if (prop->format == MPV_FORMAT_NONE) {
            m_position = 0.0;
            emit positionChanged();
        }
        break;
    case PROP_DURATION:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            double val = *static_cast<double *>(prop->data);
            if (!qFuzzyCompare(m_duration, val)) {
                m_duration = val;
                emit durationChanged();
            }
        } else if (prop->format == MPV_FORMAT_NONE) {
            m_duration = 0.0;
            emit durationChanged();
        }
        break;
    case PROP_VOLUME:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            double val = *static_cast<double *>(prop->data);
            if (!qFuzzyCompare(m_volume, val)) {
                m_volume = val;
                emit volumeChanged();
            }
        }
        break;
    case PROP_MUTE:
        if (prop->format == MPV_FORMAT_FLAG) {
            bool val = *static_cast<int *>(prop->data) != 0;
            if (m_muted != val) {
                m_muted = val;
                emit mutedChanged();
            }
        }
        break;
    case PROP_SPEED:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            double val = *static_cast<double *>(prop->data);
            if (!qFuzzyCompare(m_speed, val)) {
                m_speed = val;
                emit speedChanged();
            }
        }
        break;
    case PROP_MEDIA_TITLE:
        if (prop->format == MPV_FORMAT_STRING) {
            QString val = QString::fromUtf8(*static_cast<char **>(prop->data));
            if (m_mediaTitle != val) {
                m_mediaTitle = val;
                emit mediaTitleChanged();
            }
        } else if (prop->format == MPV_FORMAT_NONE) {
            m_mediaTitle.clear();
            emit mediaTitleChanged();
        }
        break;
    case PROP_FILENAME:
        if (prop->format == MPV_FORMAT_STRING) {
            QString val = QString::fromUtf8(*static_cast<char **>(prop->data));
            if (m_filename != val) {
                m_filename = val;
                emit filenameChanged();
                emit mediaTitleChanged();
            }
        } else if (prop->format == MPV_FORMAT_NONE) {
            m_filename.clear();
            emit filenameChanged();
        }
        break;
    case PROP_PATH:
        if (prop->format == MPV_FORMAT_STRING) {
            QString val = QString::fromUtf8(*static_cast<char **>(prop->data));
            if (m_currentPath != val) {
                emitProgressNow();
                m_currentPath = val;
                emit currentPathChanged();
                emit hasMediaChanged();
            }
        } else if (prop->format == MPV_FORMAT_NONE) {
            m_currentPath.clear();
            emit currentPathChanged();
            emit hasMediaChanged();
        }
        break;
    case PROP_TRACK_LIST:
        if (prop->format == MPV_FORMAT_NODE) {
            updateTracksFromNode(static_cast<mpv_node *>(prop->data));
        }
        break;
    case PROP_CHAPTER_LIST:
        if (prop->format == MPV_FORMAT_NODE) {
            updateChaptersFromNode(static_cast<mpv_node *>(prop->data));
        }
        break;
    case PROP_CHAPTER:
        if (prop->format == MPV_FORMAT_INT64) {
            int val = static_cast<int>(*static_cast<int64_t *>(prop->data));
            if (m_currentChapter != val) {
                m_currentChapter = val;
                emit currentChapterChanged();
            }
        } else if (prop->format == MPV_FORMAT_NONE) {
            m_currentChapter = -1;
            emit currentChapterChanged();
        }
        break;
    case PROP_PLAYLIST:
        if (prop->format == MPV_FORMAT_NODE) {
            updatePlaylistFromNode(static_cast<mpv_node *>(prop->data));
        }
        break;
    case PROP_PLAYLIST_POS:
        if (prop->format == MPV_FORMAT_INT64) {
            int val = static_cast<int>(*static_cast<int64_t *>(prop->data));
            if (m_playlistPos != val) {
                m_playlistPos = val;
                emit playlistChanged();
            }
        } else if (prop->format == MPV_FORMAT_NONE) {
            m_playlistPos = -1;
            emit playlistChanged();
        }
        break;
    case PROP_LOOP_FILE:
    case PROP_LOOP_PLAYLIST: {
        char *lf = mpv_get_property_string(m_mpv, "loop-file");
        char *lp = mpv_get_property_string(m_mpv, "loop-playlist");
        QString sLf = lf ? QString::fromUtf8(lf) : QStringLiteral("no");
        QString sLp = lp ? QString::fromUtf8(lp) : QStringLiteral("no");
        if (lf) mpv_free(lf);
        if (lp) mpv_free(lp);

        QString mode = QStringLiteral("off");
        if (sLf == QStringLiteral("inf") || sLf == QStringLiteral("yes")) {
            mode = QStringLiteral("one");
        } else if (sLp == QStringLiteral("inf") || sLp == QStringLiteral("yes")) {
            mode = QStringLiteral("all");
        }
        if (m_loopMode != mode) {
            m_loopMode = mode;
            emit loopModeChanged();
        }
        break;
    }
    case PROP_AB_LOOP_A:
        m_abLoopA = (prop->format == MPV_FORMAT_DOUBLE) ? *static_cast<double *>(prop->data) : -1.0;
        emit abLoopChanged();
        break;
    case PROP_AB_LOOP_B:
        m_abLoopB = (prop->format == MPV_FORMAT_DOUBLE) ? *static_cast<double *>(prop->data) : -1.0;
        emit abLoopChanged();
        break;
    case PROP_SUB_DELAY:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            m_subDelay = *static_cast<double *>(prop->data);
            emit subDelayChanged();
        }
        break;
    case PROP_AUDIO_DELAY:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            m_audioDelay = *static_cast<double *>(prop->data);
            emit audioDelayChanged();
        }
        break;
    case PROP_SUB_SCALE:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            m_subScale = *static_cast<double *>(prop->data);
            emit subScaleChanged();
        }
        break;
    case PROP_SUB_VISIBILITY:
        if (prop->format == MPV_FORMAT_FLAG) {
            m_subVisible = *static_cast<int *>(prop->data) != 0;
            emit subVisibleChanged();
        }
        break;
    case PROP_DEBAND:
        if (prop->format == MPV_FORMAT_FLAG) {
            m_deband = *static_cast<int *>(prop->data) != 0;
            emit videoSettingsChanged();
        }
        break;
    case PROP_DEINTERLACE:
        if (prop->format == MPV_FORMAT_FLAG) {
            m_deinterlace = *static_cast<int *>(prop->data) != 0;
            emit videoSettingsChanged();
        }
        break;
    case PROP_VIDEO_ROTATE:
        if (prop->format == MPV_FORMAT_INT64) {
            m_videoRotate = static_cast<int>(*static_cast<int64_t *>(prop->data));
            emit videoSettingsChanged();
        }
        break;
    case PROP_VIDEO_ZOOM:
        if (prop->format == MPV_FORMAT_DOUBLE) {
            m_videoZoom = *static_cast<double *>(prop->data);
            emit videoSettingsChanged();
        }
        break;
    case PROP_ASPECT_OVERRIDE:
        if (prop->format == MPV_FORMAT_STRING) {
            QString val = QString::fromUtf8(*static_cast<char **>(prop->data));
            m_aspectOverride = (val == QStringLiteral("-1") || val == QStringLiteral("no"))
                ? QStringLiteral("auto") : val;
            emit videoSettingsChanged();
        }
        break;
    case PROP_HWDEC_CURRENT:
        m_hwdecCurrent = (prop->format == MPV_FORMAT_STRING)
            ? QString::fromUtf8(*static_cast<char **>(prop->data)) : QStringLiteral("no");
        emit techInfoChanged();
        break;
    case PROP_VIDEO_CODEC:
        m_videoCodec = (prop->format == MPV_FORMAT_STRING)
            ? QString::fromUtf8(*static_cast<char **>(prop->data)) : QString();
        emit techInfoChanged();
        break;
    case PROP_WIDTH:
        m_videoWidth = (prop->format == MPV_FORMAT_INT64)
            ? static_cast<int>(*static_cast<int64_t *>(prop->data)) : 0;
        emit techInfoChanged();
        break;
    case PROP_HEIGHT:
        m_videoHeight = (prop->format == MPV_FORMAT_INT64)
            ? static_cast<int>(*static_cast<int64_t *>(prop->data)) : 0;
        emit techInfoChanged();
        break;
    case PROP_CONTAINER_FPS:
        m_fps = (prop->format == MPV_FORMAT_DOUBLE) ? *static_cast<double *>(prop->data) : 0.0;
        emit techInfoChanged();
        break;
    case PROP_AUDIO_CODEC:
        m_audioCodec = (prop->format == MPV_FORMAT_STRING)
            ? QString::fromUtf8(*static_cast<char **>(prop->data)) : QString();
        emit techInfoChanged();
        break;
    case PROP_PAUSED_FOR_CACHE:
        if (prop->format == MPV_FORMAT_FLAG) {
            m_pausedForCache = *static_cast<int *>(prop->data) != 0;
            emit pausedForCacheChanged();
        }
        break;
    case PROP_CACHE_BUFFERING:
        if (prop->format == MPV_FORMAT_INT64) {
            m_cacheBuffering = static_cast<int>(*static_cast<int64_t *>(prop->data));
            emit cacheBufferingChanged();
        }
        break;
    case PROP_METADATA:
        if (prop->format == MPV_FORMAT_NODE) {
            updateMetadataFromNode(static_cast<mpv_node *>(prop->data));
        }
        break;
    case PROP_VID:
        m_currentVideoId = (prop->format == MPV_FORMAT_INT64) ? static_cast<int>(*static_cast<int64_t *>(prop->data)) : 0;
        emit tracksChanged();
        break;
    case PROP_AID:
        m_currentAudioId = (prop->format == MPV_FORMAT_INT64) ? static_cast<int>(*static_cast<int64_t *>(prop->data)) : 0;
        emit tracksChanged();
        break;
    case PROP_SID:
        m_currentSubId = (prop->format == MPV_FORMAT_INT64) ? static_cast<int>(*static_cast<int64_t *>(prop->data)) : 0;
        emit tracksChanged();
        break;
    case PROP_SECONDARY_SID:
        m_currentSecondarySubId = (prop->format == MPV_FORMAT_INT64) ? static_cast<int>(*static_cast<int64_t *>(prop->data)) : 0;
        emit tracksChanged();
        break;
    default:
        break;
    }
}

QVariant MpvController::nodeToVariant(const mpv_node *node)
{
    if (!node) return {};
    switch (node->format) {
    case MPV_FORMAT_STRING:
        return QString::fromUtf8(node->u.string);
    case MPV_FORMAT_FLAG:
        return node->u.flag != 0;
    case MPV_FORMAT_INT64:
        return static_cast<qlonglong>(node->u.int64);
    case MPV_FORMAT_DOUBLE:
        return node->u.double_;
    case MPV_FORMAT_NODE_ARRAY: {
        QVariantList list;
        if (node->u.list) {
            list.reserve(node->u.list->num);
            for (int i = 0; i < node->u.list->num; ++i) {
                list.append(nodeToVariant(&node->u.list->values[i]));
            }
        }
        return list;
    }
    case MPV_FORMAT_NODE_MAP: {
        QVariantMap map;
        if (node->u.list) {
            for (int i = 0; i < node->u.list->num; ++i) {
                map.insert(QString::fromUtf8(node->u.list->keys[i]),
                           nodeToVariant(&node->u.list->values[i]));
            }
        }
        return map;
    }
    default:
        return {};
    }
}

void MpvController::updateTracksFromNode(const mpv_node *node)
{
    m_videoTracks.clear();
    m_audioTracks.clear();
    m_subtitleTracks.clear();

    bool foundRealVideo = false;
    bool foundAudio = false;

    const QVariantList list = nodeToVariant(node).toList();
    for (const QVariant &item : list) {
        QVariantMap t = item.toMap();
        const QString type = t.value(QStringLiteral("type")).toString();
        const int id = t.value(QStringLiteral("id")).toInt();
        const QString lang = t.value(QStringLiteral("lang")).toString();
        const QString title = t.value(QStringLiteral("title")).toString();
        const QString codec = t.value(QStringLiteral("codec")).toString();
        const bool selected = t.value(QStringLiteral("selected")).toBool();
        const bool isAlbumArt = t.value(QStringLiteral("albumart")).toBool() || t.value(QStringLiteral("image")).toBool();

        QStringList parts;
        if (!title.isEmpty()) parts << title;
        if (!lang.isEmpty()) parts << lang.toUpper();
        if (!codec.isEmpty()) parts << codec.toUpper();
        if (type == QStringLiteral("video")) {
            int w = t.value(QStringLiteral("demux-w")).toInt();
            int h = t.value(QStringLiteral("demux-h")).toInt();
            if (w > 0 && h > 0) parts << QStringLiteral("%1x%2").arg(w).arg(h);
        } else if (type == QStringLiteral("audio")) {
            int ch = t.value(QStringLiteral("demux-channel-count")).toInt();
            if (ch > 0) parts << QStringLiteral("%1ch").arg(ch);
        }
        if (t.value(QStringLiteral("forced")).toBool()) parts << QStringLiteral("Forced");
        if (t.value(QStringLiteral("external")).toBool()) parts << QStringLiteral("External");

        QVariantMap entry;
        entry.insert(QStringLiteral("id"), id);
        entry.insert(QStringLiteral("selected"), selected);
        entry.insert(QStringLiteral("lang"), lang);
        entry.insert(QStringLiteral("title"), title);
        entry.insert(QStringLiteral("codec"), codec);
        entry.insert(QStringLiteral("label"), parts.isEmpty() ? QStringLiteral("Track %1").arg(id) : parts.join(QStringLiteral("  ")));

        if (type == QStringLiteral("video")) {
            if (!isAlbumArt) foundRealVideo = true;
            m_videoTracks.append(entry);
        } else if (type == QStringLiteral("audio")) {
            foundAudio = true;
            m_audioTracks.append(entry);
        } else if (type == QStringLiteral("sub")) {
            m_subtitleTracks.append(entry);
        }
    }

    if (m_hasVideo != foundRealVideo) {
        m_hasVideo = foundRealVideo;
        emit hasVideoChanged();
    }
    if (m_hasAudio != foundAudio) {
        m_hasAudio = foundAudio;
        emit hasAudioChanged();
    }
    emit tracksChanged();
}

void MpvController::updateChaptersFromNode(const mpv_node *node)
{
    m_chapters.clear();
    const QVariantList list = nodeToVariant(node).toList();
    for (int i = 0; i < list.size(); ++i) {
        const QVariantMap ch = list[i].toMap();
        QVariantMap entry;
        entry.insert(QStringLiteral("index"), i);
        entry.insert(QStringLiteral("time"), ch.value(QStringLiteral("time")).toDouble());
        QString title = ch.value(QStringLiteral("title")).toString();
        if (title.isEmpty()) title = QStringLiteral("Chapter %1").arg(i + 1);
        entry.insert(QStringLiteral("title"), title);
        entry.insert(QStringLiteral("timeText"), formatTime(entry.value(QStringLiteral("time")).toDouble()));
        m_chapters.append(entry);
    }
    emit chaptersChanged();
    emit currentChapterChanged();
}

void MpvController::updatePlaylistFromNode(const mpv_node *node)
{
    m_playlistItems.clear();
    const QVariantList list = nodeToVariant(node).toList();
    for (int i = 0; i < list.size(); ++i) {
        const QVariantMap item = list[i].toMap();
        const QString path = item.value(QStringLiteral("filename")).toString();
        QString title = item.value(QStringLiteral("title")).toString();
        if (title.isEmpty()) {
            title = QFileInfo(path).completeBaseName();
            if (title.isEmpty()) title = path;
        }
        QVariantMap entry;
        entry.insert(QStringLiteral("index"), i);
        entry.insert(QStringLiteral("path"), path);
        entry.insert(QStringLiteral("title"), title);
        entry.insert(QStringLiteral("current"), item.value(QStringLiteral("current")).toBool());
        m_playlistItems.append(entry);
    }
    emit playlistChanged();
}

void MpvController::updateMetadataFromNode(const mpv_node *node)
{
    const QVariantMap meta = nodeToVariant(node).toMap();
    auto findMeta = [&](const QStringList &keys) -> QString {
        for (const QString &k : keys) {
            for (auto it = meta.cbegin(); it != meta.cend(); ++it) {
                if (it.key().compare(k, Qt::CaseInsensitive) == 0) {
                    return it.value().toString();
                }
            }
        }
        return {};
    };
    m_artist = findMeta({QStringLiteral("artist"), QStringLiteral("album_artist"), QStringLiteral("performer")});
    m_album = findMeta({QStringLiteral("album")});
    emit metadataChanged();
}

void MpvController::emitProgressNow()
{
    m_progressTimer.restart();
    if (!m_currentPath.isEmpty() && m_duration > 1.0 && m_position > 0.5) {
        emit playbackProgress(m_currentPath, mediaTitle(), m_position, m_duration, m_hasVideo);
    }
}

QString MpvController::mediaTitle() const
{
    if (!m_mediaTitle.isEmpty()) return m_mediaTitle;
    if (!m_filename.isEmpty()) return QFileInfo(m_filename).completeBaseName();
    return QString();
}

QString MpvController::currentChapterTitle() const
{
    if (m_currentChapter >= 0 && m_currentChapter < m_chapters.size()) {
        return m_chapters[m_currentChapter].toMap().value(QStringLiteral("title")).toString();
    }
    return QString();
}

void MpvController::openFile(const QString &path, bool append, double startPos)
{
    const QString clean = normalizeMediaPath(path);
    if (clean.isEmpty()) return;

    const QByteArray pathUtf8 = clean.toUtf8();
    const char *mode = append ? "append-play" : "replace";

    if (!append && startPos > 1.0) {
        const QByteArray opts = QStringLiteral("start=%1").arg(startPos, 0, 'f', 2).toUtf8();
        const char *args[] = {"loadfile", pathUtf8.constData(), mode, "-1", opts.constData(), nullptr};
        if (mpv_command(m_mpv, args) < 0) {
            // Compatibility with libmpv < 0.38 where loadfile had 3 args (no index)
            const char *legacyArgs[] = {"loadfile", pathUtf8.constData(), mode, opts.constData(), nullptr};
            mpv_command(m_mpv, legacyArgs);
        }
    } else {
        const char *args[] = {"loadfile", pathUtf8.constData(), mode, nullptr};
        mpv_command(m_mpv, args);
    }

    if (!append) {
        setPaused(false);
    } else {
        emit toastMessage(QStringLiteral("Added to play queue"));
    }
}

void MpvController::openFiles(const QStringList &paths, int startIndex, bool append)
{
    if (paths.isEmpty()) return;
    if (!append) {
        clearPlaylist();
    }
    int baseOffset = append ? m_playlistItems.size() : 0;
    for (int i = 0; i < paths.size(); ++i) {
        const QString clean = normalizeMediaPath(paths[i]);
        const QByteArray utf8 = clean.toUtf8();
        const char *mode = (!append && i == 0) ? "replace" : "append";
        const char *args[] = {"loadfile", utf8.constData(), mode, nullptr};
        mpv_command(m_mpv, args);
    }
    if (!append && startIndex > 0 && startIndex < paths.size()) {
        playPlaylistIndex(baseOffset + startIndex);
    }
    setPaused(false);
}

void MpvController::openUrl(const QString &url, bool append)
{
    const QString trimmed = url.trimmed();
    if (trimmed.isEmpty()) return;
    openFile(trimmed, append, 0.0);
}

void MpvController::playPlaylistIndex(int index)
{
    int64_t val = index;
    mpv_set_property(m_mpv, "playlist-pos", MPV_FORMAT_INT64, &val);
    setPaused(false);
}

void MpvController::removePlaylistIndex(int index)
{
    const QByteArray idxStr = QByteArray::number(index);
    const char *args[] = {"playlist-remove", idxStr.constData(), nullptr};
    mpv_command(m_mpv, args);
}

void MpvController::movePlaylistItem(int fromIndex, int toIndex)
{
    const QByteArray fromStr = QByteArray::number(fromIndex);
    const QByteArray toStr = QByteArray::number(toIndex);
    const char *args[] = {"playlist-move", fromStr.constData(), toStr.constData(), nullptr};
    mpv_command(m_mpv, args);
}

void MpvController::clearPlaylist()
{
    const char *args[] = {"playlist-clear", nullptr};
    mpv_command(m_mpv, args);
}

void MpvController::togglePause()
{
    setPaused(!m_paused);
}

void MpvController::setPaused(bool pause)
{
    if (m_paused != pause) {
        m_paused = pause;
        emit pausedChanged();
    }
    int flag = pause ? 1 : 0;
    mpv_set_property_async(m_mpv, 0, "pause", MPV_FORMAT_FLAG, &flag);
}

void MpvController::stop()
{
    emitProgressNow();
    const char *args[] = {"stop", nullptr};
    mpv_command_async(m_mpv, 0, args);
}

void MpvController::seekAbsolute(double seconds)
{
    const QByteArray s = QByteArray::number(qMax(0.0, seconds), 'f', 3);
    const char *args[] = {"seek", s.constData(), "absolute", nullptr};
    mpv_command_async(m_mpv, 0, args);
}

void MpvController::seekRelative(double seconds)
{
    const QByteArray s = QByteArray::number(seconds, 'f', 2);
    const char *args[] = {"seek", s.constData(), "relative", nullptr};
    mpv_command_async(m_mpv, 0, args);
    const QString sign = seconds >= 0 ? QStringLiteral("+") : QStringLiteral("");
    emit toastMessage(QStringLiteral("%1%2s").arg(sign).arg(qRound(seconds)));
}

void MpvController::frameStep()
{
    const char *args[] = {"frame-step", nullptr};
    mpv_command_async(m_mpv, 0, args);
    emit toastMessage(QStringLiteral("Next frame"));
}

void MpvController::frameBackStep()
{
    const char *args[] = {"frame-back-step", nullptr};
    mpv_command_async(m_mpv, 0, args);
    emit toastMessage(QStringLiteral("Previous frame"));
}

void MpvController::next()
{
    const char *args[] = {"playlist-next", "weak", nullptr};
    mpv_command_async(m_mpv, 0, args);
}

void MpvController::previous()
{
    if (m_position > 5.0) {
        seekAbsolute(0.0);
        return;
    }
    const char *args[] = {"playlist-prev", "weak", nullptr};
    mpv_command_async(m_mpv, 0, args);
}

void MpvController::nextChapter()
{
    const char *args[] = {"add", "chapter", "1", nullptr};
    mpv_command_async(m_mpv, 0, args);
}

void MpvController::prevChapter()
{
    const char *args[] = {"add", "chapter", "-1", nullptr};
    mpv_command_async(m_mpv, 0, args);
}

void MpvController::jumpToChapter(int index)
{
    int64_t val = index;
    mpv_set_property_async(m_mpv, 0, "chapter", MPV_FORMAT_INT64, &val);
}

void MpvController::setVolume(double vol)
{
    double clamped = qBound(0.0, vol, 150.0);
    if (!qFuzzyCompare(m_volume, clamped)) {
        m_volume = clamped;
        emit volumeChanged();
    }
    mpv_set_property_async(m_mpv, 0, "volume", MPV_FORMAT_DOUBLE, &clamped);
}

void MpvController::adjustVolume(double delta)
{
    double next = qBound(0.0, m_volume + delta, 150.0);
    setVolume(next);
    emit toastMessage(QStringLiteral("Volume %1%").arg(qRound(next)));
}

void MpvController::setMuted(bool mute)
{
    if (m_muted != mute) {
        m_muted = mute;
        emit mutedChanged();
    }
    int flag = mute ? 1 : 0;
    mpv_set_property_async(m_mpv, 0, "mute", MPV_FORMAT_FLAG, &flag);
}

void MpvController::toggleMute()
{
    bool next = !m_muted;
    setMuted(next);
    emit toastMessage(next ? QStringLiteral("Muted") : QStringLiteral("Unmuted"));
}

void MpvController::setSpeed(double speed)
{
    double clamped = qBound(0.25, qRound(speed * 100.0) / 100.0, 8.0);
    if (!qFuzzyCompare(m_speed, clamped)) {
        m_speed = clamped;
        emit speedChanged();
    }
    mpv_set_property_async(m_mpv, 0, "speed", MPV_FORMAT_DOUBLE, &clamped);
    emit toastMessage(QStringLiteral("Speed %1x").arg(clamped, 0, 'g', 3));
}

void MpvController::cycleLoopMode()
{
    if (m_loopMode == QStringLiteral("off")) {
        mpv_set_property_string(m_mpv, "loop-playlist", "inf");
        mpv_set_property_string(m_mpv, "loop-file", "no");
        emit toastMessage(QStringLiteral("Repeat all"));
    } else if (m_loopMode == QStringLiteral("all")) {
        mpv_set_property_string(m_mpv, "loop-playlist", "no");
        mpv_set_property_string(m_mpv, "loop-file", "inf");
        emit toastMessage(QStringLiteral("Repeat one"));
    } else {
        mpv_set_property_string(m_mpv, "loop-playlist", "no");
        mpv_set_property_string(m_mpv, "loop-file", "no");
        emit toastMessage(QStringLiteral("Repeat off"));
    }
}

void MpvController::toggleShuffle()
{
    m_shuffled = !m_shuffled;
    const char *args[] = {m_shuffled ? "playlist-shuffle" : "playlist-unshuffle", nullptr};
    mpv_command_async(m_mpv, 0, args);
    emit shuffledChanged();
    emit toastMessage(m_shuffled ? QStringLiteral("Queue shuffled") : QStringLiteral("Queue order restored"));
}

void MpvController::toggleAbLoop()
{
    const char *args[] = {"ab-loop", nullptr};
    mpv_command(m_mpv, args);
    if (m_abLoopA >= 0 && m_abLoopB < 0) {
        emit toastMessage(QStringLiteral("A-B loop start set"));
    } else if (m_abLoopA >= 0 && m_abLoopB >= 0) {
        emit toastMessage(QStringLiteral("A-B loop active"));
    } else {
        emit toastMessage(QStringLiteral("A-B loop cleared"));
    }
}

void MpvController::selectVideoTrack(int id)
{
    if (id <= 0) {
        mpv_set_property_string(m_mpv, "vid", "no");
    } else {
        int64_t val = id;
        mpv_set_property(m_mpv, "vid", MPV_FORMAT_INT64, &val);
    }
}

void MpvController::selectAudioTrack(int id)
{
    if (id <= 0) {
        mpv_set_property_string(m_mpv, "aid", "no");
    } else {
        int64_t val = id;
        mpv_set_property(m_mpv, "aid", MPV_FORMAT_INT64, &val);
    }
}

void MpvController::selectSubtitleTrack(int id)
{
    if (id <= 0) {
        mpv_set_property_string(m_mpv, "sid", "no");
    } else {
        int64_t val = id;
        mpv_set_property(m_mpv, "sid", MPV_FORMAT_INT64, &val);
        setSubVisible(true);
    }
}

void MpvController::selectSecondarySubtitleTrack(int id)
{
    if (id <= 0) {
        mpv_set_property_string(m_mpv, "secondary-sid", "no");
    } else {
        int64_t val = id;
        mpv_set_property(m_mpv, "secondary-sid", MPV_FORMAT_INT64, &val);
    }
}

void MpvController::addSubtitleFile(const QString &path)
{
    const QString clean = normalizeMediaPath(path);
    if (clean.isEmpty()) return;
    const QByteArray utf8 = clean.toUtf8();
    const char *args[] = {"sub-add", utf8.constData(), "select", nullptr};
    mpv_command(m_mpv, args);
    emit toastMessage(QStringLiteral("Subtitle loaded"));
}

void MpvController::setSubDelay(double sec)
{
    double rounded = qRound(sec * 100.0) / 100.0;
    if (!qFuzzyCompare(m_subDelay, rounded)) {
        m_subDelay = rounded;
        emit subDelayChanged();
    }
    mpv_set_property_async(m_mpv, 0, "sub-delay", MPV_FORMAT_DOUBLE, &rounded);
    emit toastMessage(QStringLiteral("Sub delay %1%2s").arg(rounded >= 0 ? QStringLiteral("+") : QString()).arg(rounded, 0, 'f', 1));
}

void MpvController::setAudioDelay(double sec)
{
    double rounded = qRound(sec * 100.0) / 100.0;
    if (!qFuzzyCompare(m_audioDelay, rounded)) {
        m_audioDelay = rounded;
        emit audioDelayChanged();
    }
    mpv_set_property_async(m_mpv, 0, "audio-delay", MPV_FORMAT_DOUBLE, &rounded);
    emit toastMessage(QStringLiteral("Audio delay %1%2s").arg(rounded >= 0 ? QStringLiteral("+") : QString()).arg(rounded, 0, 'f', 1));
}

void MpvController::setSubScale(double scale)
{
    double clamped = qBound(0.4, qRound(scale * 100.0) / 100.0, 3.0);
    if (!qFuzzyCompare(m_subScale, clamped)) {
        m_subScale = clamped;
        emit subScaleChanged();
    }
    mpv_set_property_async(m_mpv, 0, "sub-scale", MPV_FORMAT_DOUBLE, &clamped);
    emit toastMessage(QStringLiteral("Sub size %1%").arg(qRound(clamped * 100)));
}

void MpvController::setSubVisible(bool visible)
{
    if (m_subVisible != visible) {
        m_subVisible = visible;
        emit subVisibleChanged();
    }
    int flag = visible ? 1 : 0;
    mpv_set_property_async(m_mpv, 0, "sub-visibility", MPV_FORMAT_FLAG, &flag);
    emit toastMessage(visible ? QStringLiteral("Subtitles on") : QStringLiteral("Subtitles hidden"));
}

void MpvController::setDeband(bool enabled)
{
    if (m_deband != enabled) {
        m_deband = enabled;
        emit videoSettingsChanged();
    }
    int flag = enabled ? 1 : 0;
    mpv_set_property_async(m_mpv, 0, "deband", MPV_FORMAT_FLAG, &flag);
    emit toastMessage(enabled ? QStringLiteral("Deband on") : QStringLiteral("Deband off"));
}

void MpvController::setDeinterlace(bool enabled)
{
    if (m_deinterlace != enabled) {
        m_deinterlace = enabled;
        emit videoSettingsChanged();
    }
    int flag = enabled ? 1 : 0;
    mpv_set_property_async(m_mpv, 0, "deinterlace", MPV_FORMAT_FLAG, &flag);
    emit toastMessage(enabled ? QStringLiteral("Deinterlace on") : QStringLiteral("Deinterlace off"));
}

void MpvController::rotateClockwise()
{
    int64_t nextRot = (m_videoRotate + 90) % 360;
    m_videoRotate = static_cast<int>(nextRot);
    emit videoSettingsChanged();
    mpv_set_property_async(m_mpv, 0, "video-rotate", MPV_FORMAT_INT64, &nextRot);
    emit toastMessage(QStringLiteral("Rotation %1°").arg(nextRot));
}

void MpvController::setVideoZoom(double zoom)
{
    double clamped = qBound(-1.0, qRound(zoom * 100.0) / 100.0, 2.0);
    if (!qFuzzyCompare(m_videoZoom, clamped)) {
        m_videoZoom = clamped;
        emit videoSettingsChanged();
    }
    mpv_set_property_async(m_mpv, 0, "video-zoom", MPV_FORMAT_DOUBLE, &clamped);
}

void MpvController::setAspectOverride(const QString &aspect)
{
    const QByteArray val = (aspect == QStringLiteral("auto")) ? QByteArray("no") : aspect.toUtf8();
    mpv_set_property_string(m_mpv, "video-aspect-override", val.constData());
}

void MpvController::resetVideoTransforms()
{
    setVideoZoom(0.0);
    setAspectOverride(QStringLiteral("auto"));
    int64_t zero = 0;
    mpv_set_property_async(m_mpv, 0, "video-rotate", MPV_FORMAT_INT64, &zero);
    emit toastMessage(QStringLiteral("Video geometry reset"));
}

void MpvController::takeScreenshot(bool includeSubtitles)
{
    const char *mode = includeSubtitles ? "subtitles" : "video";
    const char *args[] = {"screenshot", mode, nullptr};
    mpv_command_async(m_mpv, 0, args);
    emit toastMessage(QStringLiteral("Screenshot saved"));
}

void MpvController::applyEngineSettings(const QVariantMap &s)
{
    if (!m_mpv) return;

    auto setStr = [&](const char *prop, const QString &key, const QString &fallback) {
        const QString val = s.value(key, fallback).toString();
        mpv_set_property_string(m_mpv, prop, val.toUtf8().constData());
    };
    auto setBool = [&](const char *prop, const QString &key, bool fallback) {
        int flag = s.value(key, fallback).toBool() ? 1 : 0;
        mpv_set_property(m_mpv, prop, MPV_FORMAT_FLAG, &flag);
    };

    const QString profile = s.value(QStringLiteral("qualityProfile"), QStringLiteral("high-quality")).toString();
    if (profile == QStringLiteral("high-quality") || profile == QStringLiteral("fast") || profile == QStringLiteral("low-latency")) {
        const QByteArray p = profile.toUtf8();
        const char *args[] = {"apply-profile", p.constData(), nullptr};
        mpv_command(m_mpv, args);
    }

    setStr("hwdec", QStringLiteral("hwdec"), QStringLiteral("auto-safe"));
    setStr("tone-mapping", QStringLiteral("toneMapping"), QStringLiteral("auto"));
    setStr("slang", QStringLiteral("preferredSubLang"), QStringLiteral("en,eng"));
    setStr("alang", QStringLiteral("preferredAudioLang"), QStringLiteral("en,eng"));
    setStr("sub-font", QStringLiteral("subFont"), QStringLiteral("Inter"));
    setStr("replaygain", QStringLiteral("replayGain"), QStringLiteral("no"));
    setBool("deband", QStringLiteral("deband"), false);
    setBool("audio-pitch-correction", QStringLiteral("pitchCorrection"), true);
    setBool("sub-filter-sdh", QStringLiteral("filterSdh"), false);

    double subSize = s.value(QStringLiteral("subFontSize"), 42.0).toDouble();
    mpv_set_property(m_mpv, "sub-font-size", MPV_FORMAT_DOUBLE, &subSize);

    const QString ytdlFmt = s.value(QStringLiteral("ytdlMaxRes"), QStringLiteral("best")).toString();
    if (ytdlFmt == QStringLiteral("1080")) {
        mpv_set_property_string(m_mpv, "ytdl-format", "bestvideo[height<=?1080]+bestaudio/best");
    } else if (ytdlFmt == QStringLiteral("720")) {
        mpv_set_property_string(m_mpv, "ytdl-format", "bestvideo[height<=?720]+bestaudio/best");
    } else {
        mpv_set_property_string(m_mpv, "ytdl-format", "bestvideo*+bestaudio/best");
    }
}

void MpvController::setProperty(const QString &name, const QVariant &value)
{
    if (!m_mpv) return;
    const QByteArray n = name.toUtf8();
    if (value.typeId() == QMetaType::Bool) {
        int flag = value.toBool() ? 1 : 0;
        mpv_set_property_async(m_mpv, 0, n.constData(), MPV_FORMAT_FLAG, &flag);
    } else if (value.typeId() == QMetaType::Double || value.typeId() == QMetaType::Float) {
        double d = value.toDouble();
        mpv_set_property_async(m_mpv, 0, n.constData(), MPV_FORMAT_DOUBLE, &d);
    } else if (value.typeId() == QMetaType::Int || value.typeId() == QMetaType::LongLong) {
        int64_t v = value.toLongLong();
        mpv_set_property_async(m_mpv, 0, n.constData(), MPV_FORMAT_INT64, &v);
    } else {
        const QByteArray s = value.toString().toUtf8();
        mpv_set_property_string(m_mpv, n.constData(), s.constData());
    }
}

void MpvController::command(const QVariantList &args)
{
    if (!m_mpv || args.isEmpty()) return;
    QList<QByteArray> storage;
    QVector<const char *> ptrs;
    storage.reserve(args.size());
    ptrs.reserve(args.size() + 1);
    for (const QVariant &a : args) {
        storage.append(a.toString().toUtf8());
        ptrs.append(storage.last().constData());
    }
    ptrs.append(nullptr);
    mpv_command_async(m_mpv, 0, ptrs.data());
}

QString MpvController::formatTime(double seconds)
{
    if (seconds < 0.0 || !qIsFinite(seconds)) return QStringLiteral("0:00");
    qint64 total = static_cast<qint64>(seconds);
    qint64 h = total / 3600;
    qint64 m = (total % 3600) / 60;
    qint64 s = total % 60;
    if (h > 0) {
        return QStringLiteral("%1:%2:%3")
            .arg(h)
            .arg(m, 2, 10, QLatin1Char('0'))
            .arg(s, 2, 10, QLatin1Char('0'));
    }
    return QStringLiteral("%1:%2")
        .arg(m)
        .arg(s, 2, 10, QLatin1Char('0'));
}

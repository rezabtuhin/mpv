#pragma once

#include <QObject>
#include <QSettings>
#include <QString>
#include <QStringList>
#include <QVariantMap>

class AppSettings : public QObject {
    Q_OBJECT

    Q_PROPERTY(QString qualityProfile READ qualityProfile WRITE setQualityProfile NOTIFY settingsChanged)
    Q_PROPERTY(QString hwdec READ hwdec WRITE setHwdec NOTIFY settingsChanged)
    Q_PROPERTY(QString toneMapping READ toneMapping WRITE setToneMapping NOTIFY settingsChanged)
    Q_PROPERTY(bool deband READ deband WRITE setDeband NOTIFY settingsChanged)
    Q_PROPERTY(bool pitchCorrection READ pitchCorrection WRITE setPitchCorrection NOTIFY settingsChanged)
    Q_PROPERTY(QString replayGain READ replayGain WRITE setReplayGain NOTIFY settingsChanged)
    Q_PROPERTY(QString preferredAudioLang READ preferredAudioLang WRITE setPreferredAudioLang NOTIFY settingsChanged)
    Q_PROPERTY(QString preferredSubLang READ preferredSubLang WRITE setPreferredSubLang NOTIFY settingsChanged)
    Q_PROPERTY(QString subFont READ subFont WRITE setSubFont NOTIFY settingsChanged)
    Q_PROPERTY(double subFontSize READ subFontSize WRITE setSubFontSize NOTIFY settingsChanged)
    Q_PROPERTY(bool filterSdh READ filterSdh WRITE setFilterSdh NOTIFY settingsChanged)
    Q_PROPERTY(bool resumePlayback READ resumePlayback WRITE setResumePlayback NOTIFY settingsChanged)
    Q_PROPERTY(QString ytdlMaxRes READ ytdlMaxRes WRITE setYtdlMaxRes NOTIFY settingsChanged)
    Q_PROPERTY(bool autoOpenTheater READ autoOpenTheater WRITE setAutoOpenTheater NOTIFY settingsChanged)
    Q_PROPERTY(bool mediaControls READ mediaControls WRITE setMediaControls NOTIFY settingsChanged)

    // Appearance (default: "system" = Device theme; options: "system", "dark", "light")
    Q_PROPERTY(QString themeMode READ themeMode WRITE setThemeMode NOTIFY themeChanged)
    Q_PROPERTY(bool systemIsDark READ systemIsDark NOTIFY themeChanged)
    Q_PROPERTY(bool darkTheme READ darkTheme NOTIFY themeChanged)
    Q_PROPERTY(QString accentColor READ accentColor WRITE setAccentColor NOTIFY themeChanged)

    // Session persistence (window geometry & audio state — saved silently without re-applying engine profiles)
    Q_PROPERTY(int windowWidth READ windowWidth CONSTANT)
    Q_PROPERTY(int windowHeight READ windowHeight CONSTANT)
    Q_PROPERTY(bool windowMaximized READ windowMaximized CONSTANT)
    Q_PROPERTY(bool sidebarCollapsed READ sidebarCollapsed CONSTANT)
    Q_PROPERTY(double savedVolume READ savedVolume CONSTANT)
    Q_PROPERTY(bool savedMuted READ savedMuted CONSTANT)

public:
    explicit AppSettings(QObject *parent = nullptr);

    QString qualityProfile() const;
    void setQualityProfile(const QString &v);

    QString hwdec() const;
    void setHwdec(const QString &v);

    QString toneMapping() const;
    void setToneMapping(const QString &v);

    bool deband() const;
    void setDeband(bool v);

    bool pitchCorrection() const;
    void setPitchCorrection(bool v);

    QString replayGain() const;
    void setReplayGain(const QString &v);

    QString preferredAudioLang() const;
    void setPreferredAudioLang(const QString &v);

    QString preferredSubLang() const;
    void setPreferredSubLang(const QString &v);

    QString subFont() const;
    void setSubFont(const QString &v);

    double subFontSize() const;
    void setSubFontSize(double v);

    bool filterSdh() const;
    void setFilterSdh(bool v);

    bool resumePlayback() const;
    void setResumePlayback(bool v);

    QString ytdlMaxRes() const;
    void setYtdlMaxRes(const QString &v);

    bool autoOpenTheater() const;
    void setAutoOpenTheater(bool v);

    bool mediaControls() const;
    void setMediaControls(bool v);

    QString themeMode() const;
    void setThemeMode(const QString &v);
    bool systemIsDark() const;
    bool darkTheme() const;
    QString accentColor() const;
    void setAccentColor(const QString &hex);

    int windowWidth() const;
    int windowHeight() const;
    bool windowMaximized() const;
    bool sidebarCollapsed() const;
    double savedVolume() const;
    bool savedMuted() const;

    Q_INVOKABLE void saveWindowState(int width, int height, bool maximized, bool sidebarCollapsed);
    Q_INVOKABLE void saveAudioState(double volume, bool muted);
    Q_INVOKABLE void sync();

    Q_INVOKABLE QVariantMap toVariantMap() const;
    Q_INVOKABLE void resetDefaults();

signals:
    void settingsChanged();
    void themeChanged();

private:
    static bool detectSystemDark();

    QSettings m_settings;
    bool m_systemIsDark = true;
};

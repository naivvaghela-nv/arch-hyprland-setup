#include <QApplication>
#include <QCoreApplication>
#include <QFile>
#include <QStandardPaths>
#include <QTimer>
#include <KColorScheme>
#include <KSharedConfig>
#include <dlfcn.h>
extern "C" int _ZN12QApplication4execEv() {
    using Exec = int (*)();
    auto original = reinterpret_cast<Exec>(dlsym(RTLD_NEXT, "_ZN12QApplication4execEv"));
    if (!original) return 1;
    if (qApp && QCoreApplication::applicationFilePath().endsWith("/dolphin")) {
        qunsetenv("LD_PRELOAD");
        const auto scheme = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + "/color-schemes/Matugen.colors";
        const auto stamp = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + "/dolphin-matugen/reload";
        auto previous = QSharedPointer<QByteArray>::create();
        QFile initial(stamp);
        if (initial.open(QIODevice::ReadOnly)) *previous = initial.readAll();
        auto poll = [scheme, stamp, previous]() {
            QFile marker(stamp);
            if (!marker.open(QIODevice::ReadOnly)) return;
            const auto version = marker.readAll();
            if (version.isEmpty() || version == *previous) return;
            QFile palette(scheme);
            if (!palette.open(QIODevice::ReadOnly) || palette.size() < 100) return;
            auto cfg = KSharedConfig::openConfig(scheme);
            cfg->reparseConfiguration();
            KSharedConfig::openConfig()->reparseConfiguration();
            QApplication::setPalette(KColorScheme::createApplicationPalette(cfg));
            *previous = version;
        };
        auto timer = new QTimer(qApp);
        QObject::connect(timer, &QTimer::timeout, qApp, poll);
        timer->start(250);
    }
    return original();
}

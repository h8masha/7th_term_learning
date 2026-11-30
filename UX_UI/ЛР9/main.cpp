#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickWindow>
#include <QTimer>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine(QUrl("qrc:/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return 1;
    if (app.arguments().contains("--capture")) {
        auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
        if (!window)
            return 1;
        QTimer::singleShot(700, [&, window] {
            const bool initial = window->grabWindow().save("empty.png");
            const bool invoked = QMetaObject::invokeMethod(window, "verifyScenario");
            QTimer::singleShot(600, [&, window, initial, invoked] {
                const bool saved = window->grabWindow().save("result.png");
                app.exit(initial && invoked && saved &&
                         window->property("verified").toBool() ? 0 : 1);
            });
        });
    }
    return app.exec();
}


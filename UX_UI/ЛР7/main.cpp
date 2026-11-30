#include <QtWidgets>

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QWidget window;
    window.setWindowTitle("ЛР7 — Планировщик учебного сеанса");
    window.resize(550, 245);
    auto *form = new QFormLayout(&window);
    auto *topic = new QLineEdit;
    auto *subject = new QComboBox;
    subject->addItems({"Интерфейсы", "Моделирование", "Программирование"});
    auto *minutes = new QSpinBox;
    minutes->setRange(10, 120);
    minutes->setValue(30);
    minutes->setSuffix(" мин");
    auto *pause = new QCheckBox("Добавить 5 минут");
    auto *save = new QPushButton("Составить план");
    auto *summary = new QLabel("Введите тему сеанса.");
    summary->setWordWrap(true);
    summary->setMinimumHeight(50);
    form->addRow("Тема", topic);
    form->addRow("Дисциплина", subject);
    form->addRow("Время", minutes);
    form->addRow("Перерыв", pause);
    form->addRow(save);
    form->addRow(summary);
    QObject::connect(save, &QPushButton::clicked, [&] {
        const QString name = topic->text().trimmed();
        if (name.isEmpty()) {
            summary->setText("Введите тему сеанса.");
            topic->setFocus();
            return;
        }
        const int total = minutes->value() + (pause->isChecked() ? 5 : 0);
        summary->setText(QString("%1 · %2\nОбщее время: %3 мин")
                             .arg(name, subject->currentText()).arg(total));
    });
    window.show();
    if (app.arguments().contains("--capture")) {
        QTimer::singleShot(350, [&] {
            save->click();
            const bool emptyOk = summary->text() == "Введите тему сеанса.";
            window.grab().save("empty.png");
            topic->setText("Макет окна");
            minutes->setValue(45);
            pause->setChecked(true);
            save->click();
            const bool validOk = summary->text().contains("50 мин");
            form->activate();
            const bool saved = window.grab().save("result.png");
            app.exit(emptyOk && validOk && saved ? 0 : 1);
        });
    }
    return app.exec();
}


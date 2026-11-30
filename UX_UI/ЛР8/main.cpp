#include <QtWidgets>

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QWidget window;
    window.setWindowTitle("ЛР8 — Календарь учебных задач");
    window.resize(820, 310);
    auto *layout = new QVBoxLayout(&window);
    auto *split = new QSplitter;
    auto *calendar = new QCalendarWidget;
    calendar->setLocale(QLocale(QLocale::Russian));
    auto *table = new QTableView;
    auto *model = new QStandardItemModel(0, 2, &window);
    model->setHorizontalHeaderLabels({"Срок", "Учебная задача"});
    table->setModel(model);
    table->setEditTriggers(QAbstractItemView::NoEditTriggers);
    table->setSelectionBehavior(QAbstractItemView::SelectRows);
    table->horizontalHeader()->setStretchLastSection(true);
    split->addWidget(calendar);
    split->addWidget(table);
    layout->addWidget(split, 1);
    auto *controls = new QHBoxLayout;
    auto *entry = new QLineEdit;
    entry->setPlaceholderText("Название учебной задачи");
    auto *add = new QPushButton("Добавить");
    auto *remove = new QPushButton("Удалить выбранную");
    auto *status = new QLabel("Выберите дату в календаре.");
    controls->addWidget(entry, 1);
    controls->addWidget(add);
    controls->addWidget(remove);
    layout->addLayout(controls);
    layout->addWidget(status);
    QObject::connect(add, &QPushButton::clicked, [&] {
        const QString name = entry->text().trimmed();
        if (name.isEmpty()) {
            status->setText("Укажите название задачи.");
            return;
        }
        const QString date = calendar->selectedDate().toString("dd.MM.yyyy");
        model->appendRow({new QStandardItem(date), new QStandardItem(name)});
        entry->clear();
        status->setText("Задача добавлена.");
    });
    QObject::connect(remove, &QPushButton::clicked, [&] {
        const int row = table->currentIndex().row();
        if (row < 0) {
            status->setText("Выберите строку таблицы.");
            return;
        }
        model->removeRow(row);
        status->setText("Задача удалена.");
    });
    window.show();
    if (app.arguments().contains("--capture")) {
        QTimer::singleShot(350, [&] {
            add->click();
            bool ok = model->rowCount() == 0;
            calendar->setSelectedDate(QDate(2026, 12, 3));
            entry->setText("Проверить сигналы Qt");
            add->click();
            calendar->setSelectedDate(QDate(2026, 12, 10));
            entry->setText("Подготовить отчёт");
            add->click();
            ok = ok && model->rowCount() == 2 &&
                 model->item(0, 0)->text() == "03.12.2026";
            ok = window.grab().save("result.png") && ok;
            table->selectRow(0);
            remove->click();
            ok = ok && model->rowCount() == 1 &&
                 model->item(0, 1)->text() == "Подготовить отчёт";
            ok = window.grab().save("removed.png") && ok;
            app.exit(ok ? 0 : 1);
        });
    }
    return app.exec();
}


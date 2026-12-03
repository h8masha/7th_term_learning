# Учебные работы за 7-й семестр

В репозитории собраны лабораторные работы и курсовой проект. У каждой дисциплины своя папка. Отчеты лежат рядом с исходниками, данными и примерами результатов.

## Дисциплины

| Дисциплина | Что лежит в папке |
| --- | --- |
| [Администрирование вычислительных сетей](Administrating_computing_networks/) | Отчеты ЛР 1-3, включая работу с DNS. |
| [Анализ данных и методы машинного обучения](Analysing_data_on_ml_methods/) | Отчеты ЛР 1-2, ноутбуки Forest Fires и Banknote Authentication, CSV и разбор для защиты. |
| [Компьютерное моделирование](Computer_Moduling/) | Отчеты ЛР 1-2, расчетная таблица и ноутбук по пуассоновским потокам. |
| [Эволюционные методы программирования](Evolution_method_of_programming/) | Отчеты ЛР 1-2 и пример оптимизации генетическим алгоритмом на Python. |
| [Программирование встраиваемых приложений](programming_embedded_application/) | Техническое задание, схема и курсовой проект калькулятора на STM32. |
| [Теория вычислительных процессов](Theory_of_computing_processes/) | Отчеты ЛР 1-3 и Java-код для сравнения итерации и рекурсии, машины Тьюринга и системы Поста. |
| [UX/UI](UX_UI/) | Отчеты ЛР 1-9, проект Blender для ЛР 6 и проекты Qt для ЛР 7-9. |

## Как запустить

### Java: теория вычислительных процессов

Команды рассчитаны на PowerShell и JDK 17 или новее. Выполняй каждый пример из корня репозитория.

**ЛР 1.** Сравнение итеративного и рекурсивного вычисления.

```powershell
$out = Join-Path $env:TEMP 'tvp-lr1-classes'
javac -encoding UTF-8 -d $out Theory_of_computing_processes/Labwork1.java
java -cp $out ru.tvp.lr1.Labwork1
```

**ЛР 2.** Машина Тьюринга. Пример вычисляет произведение двух чисел в унарной записи. Протокол с шагами сохраняется в указанный файл.

```powershell
Push-Location Theory_of_computing_processes/LR2
$out = Join-Path $env:TEMP 'tvp-lr2-classes'
javac -encoding UTF-8 -d $out src/main/java/ru/tvp/lr/Labwork2.java src/main/java/ru/tvp/lr/Main.java
java -cp $out ru.tvp.lr.Main (Join-Path $env:TEMP 'tvp-lr2-result.txt')
Pop-Location
```

**ЛР 3.** Система Поста. Скопируй входной файл во временную папку, чтобы сохранить новый протокол рядом с копией.

```powershell
$sample = Join-Path $env:TEMP 'tvp-lr3'
New-Item -ItemType Directory -Force $sample | Out-Null
$root = 'Theory_of_computing_processes/LR3/src/main/java'
Copy-Item "$root/resources/instruction_for_lab3.txt" $sample
javac -encoding UTF-8 -d "$sample/classes" "$root/ru/tvp/lr/Labwork3.java" "$root/ru/tvp/lr/Main.java"
java -cp "$sample/classes" ru.tvp.lr.Main "$sample/instruction_for_lab3.txt"
```

### Ноутбуки и Python

- Ноутбуки `.ipynb` можно открывать в Jupyter или Google Colab. Для [Banknote_LR2_V9.ipynb](Analysing_data_on_ml_methods/Banknote_LR2_V9.ipynb) загрузи [CSV варианта 9](Analysing_data_on_ml_methods/V9_classification_lr3.csv), когда ноутбук попросит файл.
- Для [скрипта по эволюционным методам](Evolution_method_of_programming/main_2evolute.py) нужны пакеты `numpy`, `matplotlib` и `pymoo`.

### UX/UI и курсовой проект

- В UX/UI открой файл `.blend` из ЛР 6 в Blender. Для ЛР 7-9 открой `CMakeLists.txt` нужной работы в Qt Creator с Qt 6. Для ЛР 7-8 нужен Qt Widgets, для ЛР 9 - Qt Quick и Quick Controls 2.
- Курсовой проект [калькулятора STM32F103C8T6](programming_embedded_application/Calculator_Keil/) открывается в Keil µVision. Настройка пакетов, сборка и проверка на плате описаны в [инструкции проекта](programming_embedded_application/Calculator_Keil/README.md).
